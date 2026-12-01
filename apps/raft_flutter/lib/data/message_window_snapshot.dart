import 'dart:convert';

const messageWindowLimit = 500;

String messageWindowAuthority(String? role, Map<String, dynamic> channel) =>
    jsonEncode([
      role,
      channel['id'],
      channel['type'],
      channel['joined'],
      channel['channelCapabilities'],
    ]);

List<Map<String, dynamic>> acceptedWindowRows(dynamic value, String id) {
  if (value is! List || value.length > messageWindowLimit) return const [];
  final result = <Map<String, dynamic>>[];
  final ids = <String>{};
  for (final raw in value) {
    if (raw is! Map ||
        raw['id'] is! String ||
        raw['channelId'] != id ||
        BigInt.tryParse('${raw['seq']}') == null ||
        !ids.add(raw['id'])) {
      return const [];
    }
    result.add(Map<String, dynamic>.from(raw));
  }
  return result;
}

Set<String> reconcileTailWindow(
  Iterable<Map<String, dynamic>> retained,
  Iterable<Map<String, dynamic>> page,
) {
  final fresh = page.toList();
  if (fresh.isEmpty) return {};
  final first = fresh
      .map((row) => BigInt.tryParse('${row['seq']}'))
      .whereType<BigInt>()
      .fold<BigInt?>(null, (a, b) => a == null || b < a ? b : a);
  return {
    if (first != null)
      for (final row in retained)
        if (BigInt.tryParse('${row['seq']}') case final seq?)
          if (seq < first) row['id'] as String,
    for (final row in fresh) row['id'] as String,
  };
}

class AcceptedMessageWindow {
  AcceptedMessageWindow(
    this.authority,
    this.hasMore,
    this.token,
    this.historyLimited,
    this.contextNewer,
  );
  final String authority, token;
  final bool hasMore, historyLimited;
  final bool? contextNewer;
  AcceptedMessageWindow withContext(bool? value) =>
      AcceptedMessageWindow(authority, hasMore, token, historyLimited, value);

  bool matches(String? authority, String? token) =>
      this.authority == authority && this.token == token;
}
