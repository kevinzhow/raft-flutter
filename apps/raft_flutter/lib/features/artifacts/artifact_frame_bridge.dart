import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Color;

const artifactFrameSandbox = 'allow-scripts allow-same-origin';

class ArtifactFrameLocation {
  const ArtifactFrameLocation({
    required this.url,
    required this.origin,
    this.reports = false,
    this.door,
    this.instanceVersion,
  });

  static ArtifactFrameLocation? parse(Object? json) {
    if (json is! Map) return null;
    final url = json['url'], origin = json['origin'], door = json['door'];
    if (url is! String || origin is! String) return null;
    final doorUrl = door is Map ? door['url'] : null;
    if (doorUrl is! String) return null;
    final version = json['instanceVersion'];
    return ArtifactFrameLocation(
      url: url,
      origin: origin,
      reports: json['reports'] == true,
      door: doorUrl,
      instanceVersion: version is String && _instanceVersion.hasMatch(version)
          ? version
          : null,
    );
  }

  final String url, origin;
  final bool reports;
  final String? door;
  final String? instanceVersion;

  static final _instanceVersion = RegExp(
    r'^v_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  Map<String, Object?> toJson() => {
    'url': url,
    'origin': origin,
    'reports': reports,
    'door': {'url': door},
    'instanceVersion': ?instanceVersion,
  };
}

String? artifactFrameContentSource({
  required String artifactId,
  required String? contentDomain,
  required ArtifactFrameLocation location,
  required bool allowLoopback,
}) {
  final domain = contentDomain?.trim().toLowerCase() ?? '';
  if (domain.isEmpty) return null;
  final uuid = RegExp(
    r'^pt_([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$',
  ).firstMatch(artifactId)?.group(1);
  if (uuid == null) return null;
  final origin = Uri.tryParse(location.origin);
  final url = Uri.tryParse(location.url);
  final door = Uri.tryParse(location.door ?? '');
  if (origin == null || url == null || door == null) return null;
  String originOf(Uri uri) => uri.hasAuthority ? uri.origin : '';
  if (origin.path.isNotEmpty && origin.path != '/') return null;
  if (originOf(origin) != location.origin) return null;
  if (originOf(url) != location.origin || originOf(door) != location.origin) {
    return null;
  }
  final domainHost = domain.replaceFirst(RegExp(r':\d+$'), '');
  final loopback =
      allowLoopback &&
      origin.scheme == 'http' &&
      domainHost.endsWith('.localhost');
  if (origin.scheme != 'https' && !loopback) return null;
  final host = origin.hasPort ? '${origin.host}:${origin.port}' : origin.host;
  if (host != 'w-$uuid.$domain') return null;
  return '${origin.scheme}://*.$domain';
}

Uri? artifactFrameLink(Object? raw) {
  if (raw is! String) return null;
  final uri = Uri.tryParse(raw);
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return null;
  return uri;
}

enum ArtifactBridgeMessageType {
  ready,
  compiled,
  initialized,
  outcome,
  fallback,
  resize,
  contentError,
  hostError,
  navigated,
  navigationBlocked,
  refused,
  muted,
  storage,
  annotation,
  annotationsAck,
  findRequested,
  findUpdated,
  findResult,
  locate,
  openLink,
  copyText,
  comments,
  confirm,
}

class ArtifactBridgeMessage {
  const ArtifactBridgeMessage(this.type, this.detail);
  final ArtifactBridgeMessageType type;
  final Map<String, Object?> detail;

  int? get callId => switch (detail['id']) {
    final int id when id > 0 => id,
    _ => null,
  };
}

class ArtifactBridgeGate {
  ArtifactBridgeGate({String? nonce, this.maxMessageBytes = 256 * 1024})
    : nonce = nonce ?? _randomToken();

  final String nonce;
  final int maxMessageBytes;

  int refused = 0;
  final refusedSamples = <String>[];

  ArtifactBridgeMessage? accept(String raw) {
    ArtifactBridgeMessage? refuse(String why) {
      refused++;
      if (refusedSamples.length < 5) refusedSamples.add(why);
      return null;
    }

    if (raw.length > maxMessageBytes) return refuse('too long');
    Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return refuse('not json');
    }
    if (json is! Map) return refuse('not an object');
    final map = json;
    final given = map['nonce'];
    if (given is! String || !_constantTimeEquals(given, nonce)) {
      return refuse('bad nonce');
    }
    final type = ArtifactBridgeMessageType.values
        .where((each) => each.name == map['type'])
        .firstOrNull;
    if (type == null) return refuse('unknown type');
    final detail = map['detail'];
    return ArtifactBridgeMessage(
      type,
      detail is Map ? detail.cast<String, Object?>() : const {},
    );
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

String _randomToken() {
  final random = Random.secure();
  final bytes = List<int>.generate(24, (_) => random.nextInt(256));
  return base64Url.encode(bytes).replaceAll('=', '');
}

String artifactWrapperHtml({
  required String contentSource,
  required ArtifactBridgeGate gate,
  required bool dark,
}) {
  final background = dark ? '#121212' : '#ffffff';
  final csp = [
    "default-src 'none'",
    "script-src 'none'",
    "style-src 'unsafe-inline'",
    'frame-src $contentSource',
    "base-uri 'none'",
    "form-action 'none'",
  ].join('; ');
  return '<!doctype html><html data-bridge-nonce="${gate.nonce}"><head>'
      '<meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<meta http-equiv="Content-Security-Policy" content="$csp">'
      '<meta name="referrer" content="no-referrer">'
      '<style>html,body{margin:0;height:100%;background:$background}'
      '#frame{position:fixed;inset:0}#frame iframe{border:0}</style>'
      '</head><body><div id="frame"></div></body></html>';
}

abstract final class ArtifactHostCalls {
  static String mount({
    required ArtifactFrameLocation location,
    required String artifactId,
    required int version,
    required String title,
    required String contentDomain,
    required bool dark,
    Map<String, String> theme = const {},
  }) =>
      'RaftArtifactHost.mount(${jsonEncode({'location': location.toJson(), 'id': artifactId, 'version': version, 'title': title, 'contentDomain': contentDomain, 'scheme': dark ? 'dark' : 'light', 'theme': theme})})';

  static String answer(int id, {required bool ok, Object? value}) =>
      'RaftArtifactHost.answer($id, $ok, ${jsonEncode(value)})';

  static String setScheme({required bool dark, Map<String, String>? theme}) =>
      'RaftArtifactHost.setScheme(${jsonEncode(dark ? 'dark' : 'light')}, '
      '${jsonEncode(theme)})';

  static String find(String query, {String? direction}) =>
      'RaftArtifactHost.find(${jsonEncode(query)}, ${jsonEncode(direction)})';

  static const clearFind = 'RaftArtifactHost.clearFind()';
  static const reload = 'RaftArtifactHost.reload()';
  static const destroy = 'RaftArtifactHost.destroy()';

  static String annotations(String action, [Object? arg]) =>
      'RaftArtifactHost.annotations(${jsonEncode(action)}, ${jsonEncode(arg)})';
}

enum ArtifactFrameSupport { webView, browser }

ArtifactFrameSupport artifactFrameSupportFor(
  String operatingSystem, {
  bool voiceOver = false,
}) => switch (operatingSystem) {
  'macos' when voiceOver => ArtifactFrameSupport.browser,
  'android' || 'ios' || 'macos' => ArtifactFrameSupport.webView,
  _ => ArtifactFrameSupport.browser,
};

bool artifactInitialWrapperNavigation(
  String url, {
  required Uri appOrigin,
  required bool alreadyAllowed,
  required bool injected,
}) {
  if (alreadyAllowed || injected) return false;
  final target = Uri.tryParse(url);
  return target != null &&
      (target.scheme == 'http' || target.scheme == 'https') &&
      target.hasAuthority &&
      target.host.isNotEmpty &&
      target.origin == appOrigin.origin &&
      (target.path.isEmpty || target.path == '/') &&
      !target.hasQuery &&
      !target.hasFragment &&
      target.userInfo.isEmpty;
}

const artifactPageTokens = [
  'layer-canvas',
  'layer-sidebar',
  'layer-card',
  'layer-code',
  'layer-backdrop',
  'foreground',
  'foreground-muted',
  'foreground-hint',
  'foreground-link',
  'line-hairline',
  'line-seam',
  'fill-muted',
  'fill-medium',
  'brand-400',
  'sticker-ink',
  'warning-soft',
];

Map<String, String> artifactPageTheme(Map<String, Color> colors) => {
  for (final token in artifactPageTokens)
    if (colors[token] case final Color color) '--raft-$token': cssColor(color),
};

String cssColor(Color color) {
  int channel(double value) => (value * 255).round().clamp(0, 255);
  final alpha = color.a;
  final rgb = '${channel(color.r)}, ${channel(color.g)}, ${channel(color.b)}';
  return alpha >= 1 ? 'rgb($rgb)' : 'rgba($rgb, ${alpha.toStringAsFixed(3)})';
}
