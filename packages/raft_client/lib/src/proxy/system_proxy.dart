import 'dart:async';
import 'dart:io';

import 'proxy_types.dart';
import 'resolver.dart';

enum ProxySource { direct, manual, environment, system, pac }

class ProxyStatus {
  const ProxyStatus({
    required this.source,
    this.proxy,
    this.pacUrl,
    this.socksOnly = false,
    this.pacUnsupported = false,
    this.hasCredentials = false,
    this.credentialsProblem,
  });
  final ProxySource source;
  final String? proxy, pacUrl, credentialsProblem;
  final bool socksOnly, pacUnsupported, hasCredentials;

  @override
  String toString() =>
      'ProxyStatus(${source.name}, ${proxy ?? '-'}'
      '${socksOnly ? ', socks-only' : ''})';
}

class SystemProxy {
  SystemProxy({
    SystemProxyResolver? resolver,
    Map<String, String>? environment,
    DateTime Function()? now,
    this.maxAge = const Duration(seconds: 60),
    this.readyTimeout = const Duration(milliseconds: 750),
  }) : _resolver = resolver ?? const NoSystemProxyResolver(),
       _environment = environment,
       _now = now ?? DateTime.now {
    _subscription = _resolver.changes.listen((_) => unawaited(refresh()));
  }

  static SystemProxy instance = SystemProxy();

  SystemProxyResolver _resolver;
  final Map<String, String>? _environment;
  final DateTime Function() _now;
  StreamSubscription<void>? _subscription;
  final Duration maxAge, readyTimeout;

  ProxySettings _settings = ProxySettings.system;
  SystemProxySnapshot? _snapshot;
  DateTime? _snapshotAt;
  Future<void>? _snapshotLoad;
  final Map<String, ({List<ProxyEntry> entries, DateTime at})> _pac = {};
  final Map<String, Future<void>> _pacLoads = {};
  final _changes = StreamController<void>.broadcast();

  ProxySettings get settings => _settings;
  SystemProxySnapshot? get snapshotOrNull => _snapshot;
  Stream<void> get changes => _changes.stream;
  Map<String, String> get _env => _environment ?? Platform.environment;

  void useResolver(SystemProxyResolver resolver) {
    _subscription?.cancel();
    _resolver = resolver;
    _subscription = resolver.changes.listen((_) => unawaited(refresh()));
    _snapshot = null;
    _snapshotAt = null;
    _pac.clear();
  }

  void configure(ProxySettings settings) {
    if (settings == _settings) return;
    _settings = settings;
    _changes.add(null);
  }

  String findProxy(Uri url) => _decide(url).decision.findProxyString;

  ({ProxyDecision decision, ProxySource source, bool authenticated}) _decide(
    Uri url,
  ) {
    ({ProxyDecision decision, ProxySource source, bool authenticated}) ans(
      ProxyDecision d,
      ProxySource s, [
      bool auth = false,
    ]) => (decision: d, source: s, authenticated: auth);

    switch (_settings.mode) {
      case ProxyMode.direct:
        return ans(ProxyDecision.direct, ProxySource.direct);
      case ProxyMode.manual:
        if (!_settings.hasManualTarget ||
            ProxyBypass(_settings.bypass).matches(url)) {
          return ans(ProxyDecision.direct, ProxySource.manual);
        }
        final host = _settings.host.trim();
        return ans(
          ProxyDecision([
            ProxyEntry(
              ProxyKind.http,
              host.startsWith('[') && host.endsWith(']')
                  ? host.substring(1, host.length - 1)
                  : host,
              _settings.port,
            ),
          ]),
          ProxySource.manual,
          _settings.hasCredentials && _settings.credentialsProblem == null,
        );
      case ProxyMode.system:
        break;
    }
    final fromEnv = _environmentDecision(url);
    if (fromEnv != null) return ans(fromEnv, ProxySource.environment);
    _refreshIfStale();
    final snapshot = _snapshot;
    if (snapshot == null) return ans(ProxyDecision.direct, ProxySource.system);
    if (snapshot.isPac && _resolver.canResolvePac) {
      if (ProxyBypass.isLoopback(url.host)) {
        return ans(ProxyDecision.direct, ProxySource.pac);
      }
      final cached = _pac[_key(url)];
      if (cached == null || _now().difference(cached.at) > maxAge) {
        _loadPac(url);
      }
      return ans(
        cached != null
            ? decisionFromEntries(cached.entries)
            : snapshot.decide(url),
        ProxySource.pac,
      );
    }
    return ans(
      snapshot.decide(url),
      snapshot.isPac ? ProxySource.pac : ProxySource.system,
    );
  }

  ProxyDecision? _environmentDecision(Uri url) {
    final env = _env;
    bool set(String name) =>
        (env[name] ?? env[name.toUpperCase()] ?? '').trim().isNotEmpty;
    if (!set('http_proxy') && !set('https_proxy')) return null;
    if (ProxyBypass.isLoopback(url.host)) return ProxyDecision.direct;
    try {
      return decisionFromEntries(
        parsePacResult(
          // ignore: raft_lints/avoid_unproxied_network_client -- The proxy hook itself: the HttpClient factory and the environment override of the proxy decision.
          HttpClient.findProxyFromEnvironment(url, environment: env),
        ),
      );
    } catch (_) {
      return ProxyDecision.direct;
    }
  }

  static String _key(Uri url) {
    final secure = url.scheme == 'https' || url.scheme == 'wss';
    final port = url.hasPort ? url.port : (secure ? 443 : 80);
    return '${secure ? 'https' : 'http'}://${url.host.toLowerCase()}:$port';
  }

  static Uri _origin(Uri url) => Uri(
    scheme: url.scheme == 'https' || url.scheme == 'wss' ? 'https' : 'http',
    host: url.host,
    port: url.hasPort ? url.port : null,
    path: '/',
  );

  void _refreshIfStale() {
    if (_snapshotLoad == null &&
        (_snapshotAt == null || _now().difference(_snapshotAt!) > maxAge)) {
      unawaited(refresh());
    }
  }

  Future<void> refresh() => _snapshotLoad ??= () async {
    try {
      final next = await _resolver.snapshot();
      final changed = !_sameSnapshot(_snapshot, next);
      _snapshot = next;
      _snapshotAt = _now();
      if (changed) {
        _pac.clear();
        _changes.add(null);
      }
    } catch (_) {
      _snapshotAt = _now();
    } finally {
      _snapshotLoad = null;
    }
  }();

  static bool _sameSnapshot(SystemProxySnapshot? a, SystemProxySnapshot b) =>
      a != null &&
      a.mode == b.mode &&
      a.http == b.http &&
      a.https == b.https &&
      a.socks == b.socks &&
      a.pacUrl == b.pacUrl &&
      a.autoDetect == b.autoDetect &&
      a.bypass.excludeSimpleHostnames == b.bypass.excludeSimpleHostnames &&
      a.bypass.patterns.join('\n') == b.bypass.patterns.join('\n');

  void _loadPac(Uri url) {
    final key = _key(url);
    _pacLoads[key] ??= () async {
      try {
        final entries = await _resolver.resolve(_origin(url));
        if (entries.isNotEmpty) {
          final before = _pac[key]?.entries.join(',');
          _pac[key] = (entries: entries, at: _now());
          if (before != entries.join(',')) _changes.add(null);
        }
      } catch (_) {
      } finally {
        _pacLoads.remove(key);
      }
    }();
  }

  Future<void> warm(Iterable<Uri> urls, {Duration? timeout}) async {
    if (_settings.mode != ProxyMode.system) return;
    final limit = timeout ?? const Duration(seconds: 2);
    try {
      await refresh().timeout(limit);
      final snapshot = _snapshot;
      if (snapshot == null || !snapshot.isPac || !_resolver.canResolvePac) {
        return;
      }
      await Future.wait([
        for (final url in urls)
          if (!ProxyBypass.isLoopback(url.host))
            () {
              _loadPac(url);
              return _pacLoads[_key(url)] ?? Future<void>.value();
            }(),
      ]).timeout(limit);
    } on TimeoutException {
      // Static fallback / DIRECT answers while warming finishes.
    }
  }

  Future<void> ready(Uri url) async {
    if (_settings.mode != ProxyMode.system ||
        _environmentDecision(url) != null) {
      return;
    }
    var snapshot = _snapshot;
    if (snapshot == null) {
      try {
        await refresh().timeout(readyTimeout);
      } on TimeoutException {
        return;
      }
      snapshot = _snapshot;
    }
    if (snapshot == null ||
        !snapshot.isPac ||
        !_resolver.canResolvePac ||
        ProxyBypass.isLoopback(url.host) ||
        _pac.containsKey(_key(url))) {
      return;
    }
    _loadPac(url);
    try {
      await (_pacLoads[_key(url)] ?? Future<void>.value()).timeout(
        readyTimeout,
      );
    } on TimeoutException {}
  }

  ProxyStatus status([Uri? sample]) {
    final decided = _decide(sample ?? Uri.parse('https://example.com/'));
    final firstHttp = decided.decision.entries
        .where((e) => e.isHttp)
        .map((e) => e.authority)
        .firstOrNull;
    final snapshot = _snapshot;
    final sysNoEnv =
        _settings.mode == ProxyMode.system &&
        decided.source != ProxySource.environment;
    return ProxyStatus(
      source: decided.source,
      proxy: firstHttp,
      pacUrl: decided.source == ProxySource.pac ? snapshot?.pacUrl : null,
      socksOnly: sysNoEnv && (snapshot?.socksOnly ?? false),
      pacUnsupported:
          sysNoEnv &&
          (snapshot?.isPac ?? false) &&
          !_resolver.canResolvePac &&
          snapshot?.http == null &&
          snapshot?.https == null,
      hasCredentials:
          _settings.mode == ProxyMode.manual && _settings.hasCredentials,
      credentialsProblem: _settings.mode == ProxyMode.manual
          ? _settings.credentialsProblem
          : null,
    );
  }

  String findProxyForClient(Uri url) {
    final decided = _decide(url);
    if (decided.source == ProxySource.manual &&
        decided.authenticated &&
        !decided.decision.isDirect) {
      return 'PROXY ${_settings.username}:${_settings.password}@${decided.decision.entries.first.authority}';
    }
    return decided.decision.findProxyString;
  }

  HttpClient apply(HttpClient client) => client..findProxy = findProxyForClient;

  HttpClient createHttpClient([SecurityContext? context]) =>
      // ignore: raft_lints/avoid_unproxied_network_client -- The proxy hook itself: the HttpClient factory and the environment override of the proxy decision.
      apply(HttpClient(context: context));

  void installGlobally() {
    var previous = HttpOverrides.current;
    while (previous is ProxyHttpOverrides) {
      previous = previous.previous;
    }
    HttpOverrides.global = ProxyHttpOverrides(this, previous);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _changes.close();
  }
}

class ProxyHttpOverrides extends HttpOverrides {
  ProxyHttpOverrides(this.proxy, this.previous);
  final SystemProxy proxy;
  final HttpOverrides? previous;

  @override
  HttpClient createHttpClient(SecurityContext? context) => proxy.apply(
    previous?.createHttpClient(context) ?? super.createHttpClient(context),
  );

  @override
  String findProxyFromEnvironment(Uri url, Map<String, String>? environment) =>
      proxy.findProxy(url);
}
