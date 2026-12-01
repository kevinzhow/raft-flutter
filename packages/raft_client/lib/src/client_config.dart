class RaftClientConfig {
  const RaftClientConfig({
    this.appHosts,
    this.privacyMode = false,
    this.artifactsEmbedOrigin,
  });
  static const fallback = RaftClientConfig();
  static const timeout = Duration(seconds: 10);

  final List<String>? appHosts;
  final bool privacyMode;
  final String? artifactsEmbedOrigin;

  factory RaftClientConfig.fromJson(Object? body) {
    if (body is! Map) return fallback;
    final hosts = <String>[];
    if (body['appHosts'] case final List values) {
      for (final value in values) {
        final host = raftHostnameOf(value);
        if (host != null && !hosts.contains(host)) hosts.add(host);
      }
    }
    return RaftClientConfig(
      appHosts: hosts.isEmpty ? null : List.unmodifiable(hosts),
      privacyMode: body['privacyMode'] == true,
      artifactsEmbedOrigin: raftEmbedOriginOf(body['artifactsEmbedOrigin']),
    );
  }
}

String? raftHostnameOf(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final uri = Uri.tryParse('https://$value/');
  return uri != null && uri.host == value && !uri.hasPort ? value : null;
}

String? raftEmbedOriginOf(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;
  final local = uri.host == 'localhost' || uri.host.endsWith('.localhost');
  if (!(uri.scheme == 'https' || uri.scheme == 'http' && local) ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  final origin = uri.origin;
  return value == origin || value == '$origin/' ? origin : null;
}
