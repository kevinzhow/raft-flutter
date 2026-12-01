enum ProxyKind { http, socks, unsupported, direct }

class ProxyEntry {
  const ProxyEntry.direct() : kind = ProxyKind.direct, host = '', port = 0;
  const ProxyEntry(this.kind, this.host, this.port);
  final ProxyKind kind;
  final String host;
  final int port;
  bool get isHttp => kind == ProxyKind.http;
  String get authority => host.contains(':') ? '[$host]:$port' : '$host:$port';

  @override
  String toString() => switch (kind) {
    ProxyKind.direct => 'DIRECT',
    ProxyKind.http => 'PROXY $authority',
    ProxyKind.socks => 'SOCKS $authority',
    ProxyKind.unsupported => 'UNSUPPORTED $authority',
  };

  @override
  bool operator ==(Object other) =>
      other is ProxyEntry &&
      other.kind == kind &&
      other.host == host &&
      other.port == port;

  @override
  int get hashCode => Object.hash(kind, host, port);
}

({String host, int port})? parseHostPort(String text, {int defaultPort = 80}) {
  var value = text.trim();
  final scheme = value.indexOf('://');
  if (scheme >= 0) value = value.substring(scheme + 3);
  final slash = value.indexOf('/');
  if (slash >= 0) value = value.substring(0, slash);
  final at = value.lastIndexOf('@');
  if (at >= 0) value = value.substring(at + 1);
  if (value.isEmpty) return null;
  String host;
  String? portText;
  if (value.startsWith('[')) {
    final close = value.indexOf(']');
    if (close < 0) return null;
    host = value.substring(1, close);
    final rest = value.substring(close + 1);
    if (rest.startsWith(':')) portText = rest.substring(1);
  } else {
    final colon = value.lastIndexOf(':');
    if (colon >= 0 && value.indexOf(':') == colon) {
      host = value.substring(0, colon);
      portText = value.substring(colon + 1);
    } else {
      host = value;
    }
  }
  host = host.trim();
  if (host.isEmpty) return null;
  var port = defaultPort;
  if (portText != null && portText.trim().isNotEmpty) {
    final parsed = int.tryParse(portText.trim());
    if (parsed == null || parsed <= 0 || parsed > 65535) return null;
    port = parsed;
  }
  return (host: host, port: port);
}

List<ProxyEntry> parsePacResult(String result) {
  final entries = <ProxyEntry>[];
  for (final raw in result.split(';')) {
    final token = raw.trim();
    if (token.isEmpty) continue;
    final space = token.indexOf(RegExp(r'\s'));
    final word = (space < 0 ? token : token.substring(0, space)).toUpperCase();
    final rest = space < 0 ? '' : token.substring(space + 1);
    if (word == 'DIRECT') {
      entries.add(const ProxyEntry.direct());
      continue;
    }
    final target = parseHostPort(
      rest,
      defaultPort: word.startsWith('SOCKS') ? 1080 : 80,
    );
    if (target == null) continue;
    final kind = switch (word) {
      'PROXY' || 'HTTP' => ProxyKind.http,
      'SOCKS' || 'SOCKS4' || 'SOCKS5' => ProxyKind.socks,
      'HTTPS' => ProxyKind.unsupported,
      _ => null,
    };
    if (kind != null) entries.add(ProxyEntry(kind, target.host, target.port));
  }
  return entries;
}

class ProxyDecision {
  const ProxyDecision(this.entries, {this.skippedUnsupported = false});
  static const direct = ProxyDecision([ProxyEntry.direct()]);
  final List<ProxyEntry> entries;
  final bool skippedUnsupported;
  bool get isDirect => entries.every((e) => e.kind == ProxyKind.direct);
  String get findProxyString => entries.map((e) => '$e').join('; ');
}

ProxyDecision decisionFromEntries(List<ProxyEntry> entries) {
  final usable = <ProxyEntry>[];
  var skipped = false;
  for (final e in entries) {
    if (e.kind == ProxyKind.http || e.kind == ProxyKind.direct) {
      usable.add(e);
    } else {
      skipped = true;
    }
    if (e.kind == ProxyKind.direct) break;
  }
  return ProxyDecision(
    usable.isEmpty ? const [ProxyEntry.direct()] : usable,
    skippedUnsupported: skipped,
  );
}

class ProxyBypass {
  const ProxyBypass(this.patterns, {this.excludeSimpleHostnames = false});
  const ProxyBypass.none()
    : patterns = const [],
      excludeSimpleHostnames = false;
  final List<String> patterns;
  final bool excludeSimpleHostnames;

  static bool isLoopback(String host) {
    final h = host.toLowerCase();
    return h == 'localhost' ||
        h.endsWith('.localhost') ||
        h == '::1' ||
        h == '0:0:0:0:0:0:0:1' ||
        RegExp(r'^127\.\d+\.\d+\.\d+$').hasMatch(h);
  }

  bool matches(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host.isEmpty || isLoopback(host)) return true;
    if (excludeSimpleHostnames && !host.contains('.') && !host.contains(':')) {
      return true;
    }
    final port = uri.hasPort
        ? uri.port
        : (uri.scheme == 'https' || uri.scheme == 'wss' ? 443 : 80);
    for (final raw in patterns) {
      var pattern = raw.trim().toLowerCase();
      if (pattern.isEmpty) continue;
      if (pattern == '<local>') {
        if (!host.contains('.') && !host.contains(':')) return true;
        continue;
      }
      if (pattern == '*') return true;
      if (pattern.startsWith('<')) continue;
      final cidr = _cidr(pattern);
      if (cidr != null) {
        if (_inCidr(host, cidr.$1, cidr.$2)) return true;
        continue;
      }
      int? wantPort;
      if (!pattern.startsWith('[')) {
        final colon = pattern.lastIndexOf(':');
        if (colon > 0 && pattern.indexOf(':') == colon) {
          wantPort = int.tryParse(pattern.substring(colon + 1));
          if (wantPort != null) pattern = pattern.substring(0, colon);
        }
      } else if (pattern.contains(']:')) {
        final close = pattern.indexOf(']');
        wantPort = int.tryParse(pattern.substring(close + 2));
        pattern = pattern.substring(0, close + 1);
      }
      if (wantPort != null && wantPort != port) continue;
      if (pattern.startsWith('[') && pattern.endsWith(']')) {
        pattern = pattern.substring(1, pattern.length - 1);
      }
      if (_hostMatches(host, pattern)) return true;
    }
    return false;
  }

  static bool _hostMatches(String host, String pattern) {
    if (pattern.contains('*')) {
      return RegExp('^${pattern.split('*').map(RegExp.escape).join('.*')}\$')
          .hasMatch(host);
    }
    if (pattern.startsWith('.')) {
      return host.endsWith(pattern) || host == pattern.substring(1);
    }
    return host == pattern || host.endsWith('.$pattern');
  }

  static (List<int>, int)? _cidr(String pattern) {
    final slash = pattern.indexOf('/');
    if (slash < 0) return null;
    final bits = int.tryParse(pattern.substring(slash + 1));
    final addr = _ipv4(pattern.substring(0, slash));
    return bits != null && addr != null && bits >= 0 && bits <= 32
        ? (addr, bits)
        : null;
  }

  static List<int>? _ipv4(String text) {
    final parts = text.split('.');
    if (parts.length != 4) return null;
    final bytes = <int>[];
    for (final p in parts) {
      final v = int.tryParse(p);
      if (v == null || v < 0 || v > 255) return null;
      bytes.add(v);
    }
    return bytes;
  }

  static bool _inCidr(String host, List<int> net, int bits) {
    final addr = _ipv4(host);
    if (addr == null) return false;
    for (var i = 0, rem = bits; i < 4 && rem > 0; i++) {
      final take = rem >= 8 ? 8 : rem;
      final mask = (0xff << (8 - take)) & 0xff;
      if ((addr[i] & mask) != (net[i] & mask)) return false;
      rem -= take;
    }
    return true;
  }
}

enum SnapshotMode { none, staticProxy, pac }

class SystemProxySnapshot {
  const SystemProxySnapshot({
    this.mode = SnapshotMode.none,
    this.http,
    this.https,
    this.socks,
    this.bypass = const ProxyBypass.none(),
    this.pacUrl,
    this.autoDetect = false,
  });
  static const none = SystemProxySnapshot();
  final SnapshotMode mode;
  final ProxyEntry? http, https, socks;
  final ProxyBypass bypass;
  final String? pacUrl;
  final bool autoDetect;

  bool get isPac => mode == SnapshotMode.pac;
  bool get socksOnly =>
      mode == SnapshotMode.staticProxy &&
      http == null &&
      https == null &&
      socks != null;

  ProxyDecision decide(Uri uri) {
    if (mode == SnapshotMode.none || bypass.matches(uri)) {
      return ProxyDecision.direct;
    }
    final secure = uri.scheme == 'https' || uri.scheme == 'wss';
    final entry = secure ? (https ?? http) : http;
    if (entry != null) return ProxyDecision([entry]);
    return ProxyDecision(const [
      ProxyEntry.direct(),
    ], skippedUnsupported: socks != null);
  }

  factory SystemProxySnapshot.fromMap(Map<Object?, Object?> map) {
    ProxyEntry? entry(
      Object? value, [
      ProxyKind kind = ProxyKind.http,
      int defPort = 80,
    ]) {
      if (value is! String || value.isEmpty) return null;
      final t = parseHostPort(value, defaultPort: defPort);
      return t == null ? null : ProxyEntry(kind, t.host, t.port);
    }

    final pac = map['pacUrl'];
    final pacUrl = pac is String && pac.isNotEmpty ? pac : null;
    final auto = map['autoDetect'] == true;
    final http = entry(map['http']), https = entry(map['https']);
    final socks = entry(map['socks'], ProxyKind.socks, 1080);
    return SystemProxySnapshot(
      mode: pacUrl != null || auto
          ? SnapshotMode.pac
          : (http != null || https != null || socks != null)
          ? SnapshotMode.staticProxy
          : SnapshotMode.none,
      http: http,
      https: https,
      socks: socks,
      bypass: ProxyBypass([
        for (final v in (map['bypass'] as List?) ?? const []) '$v',
      ], excludeSimpleHostnames: map['excludeSimple'] == true),
      pacUrl: pacUrl,
      autoDetect: auto,
    );
  }
}

({ProxyEntry? http, ProxyEntry? https, ProxyEntry? socks}) parseWinHttpProxy(
  String text,
) {
  ProxyEntry? http, https, socks, bare;
  for (final raw in text.split(RegExp(r'[;\s]+'))) {
    final token = raw.trim();
    if (token.isEmpty) continue;
    final eq = token.indexOf('=');
    final scheme = eq >= 0 ? token.substring(0, eq).toLowerCase() : '';
    final value = eq >= 0 ? token.substring(eq + 1) : token;
    final isSocks =
        scheme == 'socks' || value.toLowerCase().startsWith('socks');
    final t = parseHostPort(value, defaultPort: isSocks ? 1080 : 80);
    if (t == null) continue;
    final http1 = ProxyEntry(ProxyKind.http, t.host, t.port);
    if (isSocks) {
      socks ??= ProxyEntry(ProxyKind.socks, t.host, t.port);
    } else if (scheme == 'http') {
      http ??= http1;
    } else if (scheme == 'https') {
      https ??= http1;
    } else if (scheme.isEmpty) {
      bare ??= http1;
    }
  }
  return (http: http ?? bare, https: https ?? bare, socks: socks);
}

enum ProxyMode { system, manual, direct }

class ProxySettings {
  const ProxySettings({
    this.mode = ProxyMode.system,
    this.host = '',
    this.port = 0,
    this.username = '',
    this.password = '',
    this.bypass = const [],
  });
  static const system = ProxySettings();
  final ProxyMode mode;
  final String host, username, password;
  final int port;
  final List<String> bypass;

  bool get hasManualTarget =>
      host.trim().isNotEmpty && port > 0 && port <= 65535;
  bool get hasCredentials => username.isNotEmpty;

  String? get credentialsProblem {
    if (!hasCredentials) return null;
    if (username.contains(':')) return 'username-colon';
    if (password.isEmpty) return 'password-empty';
    if (password.contains(';') || username.contains(';')) return 'semicolon';
    if (password != password.trim() || username != username.trim()) {
      return 'whitespace';
    }
    return null;
  }

  ProxySettings copyWith({
    ProxyMode? mode,
    String? host,
    int? port,
    String? username,
    String? password,
    List<String>? bypass,
  }) => ProxySettings(
    mode: mode ?? this.mode,
    host: host ?? this.host,
    port: port ?? this.port,
    username: username ?? this.username,
    password: password ?? this.password,
    bypass: bypass ?? this.bypass,
  );

  @override
  bool operator ==(Object other) =>
      other is ProxySettings &&
      other.mode == mode &&
      other.host == host &&
      other.port == port &&
      other.username == username &&
      other.password == password &&
      other.bypass.length == bypass.length &&
      [for (var i = 0; i < bypass.length; i++) other.bypass[i] == bypass[i]]
          .every((b) => b);

  @override
  int get hashCode =>
      Object.hash(mode, host, port, username, password, Object.hashAll(bypass));

  @override
  String toString() =>
      'ProxySettings(${mode.name}, ${host.isEmpty ? '-' : '$host:$port'}'
      '${hasCredentials ? ', user set' : ''})';
}

List<String> parseBypassList(String text) => [
  for (final part in text.split(RegExp(r'[,;\s]+')))
    if (part.trim().isNotEmpty) part.trim(),
];
