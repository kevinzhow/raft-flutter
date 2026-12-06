final _prefix = RegExp('^[#@]');

/// A stand-in for the pinned server's core search groups
/// (`GET /search?app=channels|people`): the [channels] rows whose name holds
/// the words, as channel hits, and no people. Null for any other request, so a
/// fixture falls through to its own answers.
Map<String, Object?>? coreSearchAnswer(
  String path,
  Map<String, dynamic>? query, {
  List<Map<String, dynamic>> channels = const [],
}) {
  final app = query?['app'];
  if (path != '/search' || (app != 'channels' && app != 'people')) return null;
  final words = '${query?['q'] ?? ''}'
      .replaceFirst(_prefix, '')
      .trim()
      .toLowerCase();
  final items = [
    if (app == 'channels')
      for (final row in channels)
        if ('${row['name']}'.toLowerCase().contains(words))
          {
            'id': row['id'],
            'name': row['name'],
            'description': row['description'],
            'type': row['type'] ?? 'channel',
            'archived': row['archivedAt'] != null,
            'joined': row['joined'] ?? true,
            'external': false,
            'guest': false,
            'canPost': true,
            'requiredAction': null,
          },
  ];
  return {
    'groups': [
      {'app': app, 'items': items, 'nextCursor': null, 'total': items.length},
    ],
  };
}
