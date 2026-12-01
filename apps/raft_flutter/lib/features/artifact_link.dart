class ArtifactLinks {
  const ArtifactLinks._();

  static const defaultOrigin = 'https://raft-artifacts.com';

  static const extraOriginsDefine = String.fromEnvironment(
    'RAFT_ARTIFACT_ORIGINS',
  );

  static List<Uri> origins([String extra = extraOriginsDefine]) => [
    Uri.parse(defaultOrigin),
    for (final value in extra.split(','))
      if (Uri.tryParse(value.trim()) case final Uri origin?
          when origin.hasScheme && origin.host.isNotEmpty)
        origin,
  ];

  static bool matches(Uri uri, {List<Uri>? origins}) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return false;
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) return false;
    for (final origin in origins ?? ArtifactLinks.origins()) {
      if (origin.scheme.toLowerCase() == scheme &&
          origin.host.toLowerCase() == uri.host.toLowerCase() &&
          _port(origin) == _port(uri)) {
        return true;
      }
    }
    return false;
  }

  static int _port(Uri uri) => uri.hasPort
      ? uri.port
      : uri.scheme.toLowerCase() == 'https'
      ? 443
      : 80;
}
