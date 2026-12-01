class ContentLinks {
  static const officialWebOrigins = <String, String>{
    'https://api.raft.build': 'https://app.raft.build',
    'https://api.slock.ai': 'https://app.slock.ai',
  };

  static Uri? officialWebOrigin(String coordinator) {
    final origin = Uri.tryParse(coordinator.trim());
    if (origin == null || !origin.hasScheme || origin.host.isEmpty) return null;
    final web = officialWebOrigins[origin.origin];
    return web == null ? null : Uri.parse(web);
  }

  static List<Uri> loginWebOriginsFor(String coordinator, Uri frontend) {
    final paired = officialWebOrigins[coordinator];
    if (paired == null ||
        frontend.userInfo.isNotEmpty ||
        frontend.origin != paired) {
      return [frontend];
    }
    return [for (final origin in officialWebOrigins.values) Uri.parse(origin)];
  }

  static Uri originFor(String coordinator, {String? frontend, String? api}) {
    final origin = Uri.parse(coordinator);
    final compiled =
        frontend ?? const String.fromEnvironment('RAFT_FRONTEND_ORIGIN');
    final boundApi =
        api ??
        const String.fromEnvironment(
          'RAFT_ORIGIN',
          defaultValue: 'https://api.raft.build',
        );
    return _explicit(origin, compiled, boundApi) ??
        officialWebOrigin(coordinator) ??
        origin;
  }

  static Uri? _explicit(Uri origin, String compiled, String boundApi) {
    if (compiled.isEmpty || Uri.tryParse(boundApi)?.origin != origin.origin) {
      return null;
    }
    final value = Uri.tryParse(compiled);
    if (value == null ||
        !['https', 'http'].contains(value.scheme) ||
        value.host.isEmpty ||
        value.userInfo.isNotEmpty ||
        value.query.isNotEmpty ||
        value.fragment.isNotEmpty ||
        value.path.isNotEmpty && value.path != '/' ||
        value.scheme == 'http' &&
            !['localhost', '127.0.0.1', '::1'].contains(value.host)) {
      return null;
    }
    return Uri.parse(value.origin);
  }

  static Uri messageUrl({
    required Uri origin,
    required String slug,
    required String channelId,
    required String messageId,
    String kind = 'channel',
    String? parentMessageId,
  }) => origin.replace(
    path: '/s/$slug/${kind == 'dm' ? 'dm' : 'channel'}/$channelId',
    queryParameters: {
      'msg': messageId,
      if (parentMessageId != null) 'thread': '$channelId:$parentMessageId',
    },
    fragment: null,
  );
}
