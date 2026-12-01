library;

import 'core.dart';
import 'read_state.dart';

class MessageSync {
  MessageSync() : core = _create();
  SyncCore core;
  Iterable<String> get channelIds => core.scopeIds('messages');
  Iterable<Map<String, dynamic>> messages(String channel) =>
      (core.state('messages', channel) as Map?)?.values
          .cast<Map<String, dynamic>>() ??
      const [];

  void releaseBodies(String channel, Set<String> ids) => core.projectState(
    'messages',
    channel,
    (state) =>
        Map<String, Map<String, dynamic>>.from(state as Map)
          ..removeWhere((id, _) => ids.contains(id)),
  );

  void replaceBodies(String channel, Iterable<Map<String, dynamic>> values) {
    if (!channelIds.contains(channel)) return;
    core.projectState('messages', channel, (state) {
      final rows = Map<String, Map<String, dynamic>>.from(state as Map);
      for (final row in values) {
        final id = row['id'];
        if (row['channelId'] == channel && rows.containsKey(id)) {
          rows[id as String] = Map<String, dynamic>.from(row);
        }
      }
      return rows;
    });
  }

  static SyncCore _create() => SyncCore(
    domains: [
      SyncDomain(
        name: 'messages',
        density: SyncDensity.sparse,
        initialState: () => <String, Map<String, dynamic>>{},
        fold: (state, event, scope, seq) {
          final rows = Map<String, Map<String, dynamic>>.from(state as Map);
          final row = Map<String, dynamic>.from(event as Map);
          final previous = rows[row['id']];
          rows[row['id'] as String] = mergeMessageProjection(previous, row);
          return rows;
        },
        fromSnapshot: (snapshot) => snapshot.state,
      ),
    ],
  );

  Map<String, dynamic>? consumeNew(Map<String, dynamic> row) {
    final value = row['seq'];
    final seq = value is int && value > 0 && value <= maxSafeInteger
        ? BigInt.from(value)
        : canonicalUint64(value);
    final channel = row['channelId'], id = row['id'];
    if (seq == null ||
        seq == BigInt.zero ||
        channel is! String ||
        id is! String) {
      return Map<String, dynamic>.from(row);
    }
    final outcome = core.ingestFrame(
      'messages',
      SyncFrame(scopeId: channel, seq: seq, event: row),
    );
    if (outcome['kind'] == 'duplicate_dropped') return null;
    return Map<String, dynamic>.from(
      (core.state('messages', channel) as Map)[id],
    );
  }

  void revokeChannel(String channel) => core.revokeScope('messages', channel);
  void reset() => core = _create();
}

Map<String, dynamic> mergeMessageProjection(
  Map<String, dynamic>? previous,
  Map<String, dynamic> incoming,
) {
  final merged = <String, dynamic>{...?previous, ...incoming};
  if (previous?['commentRef'] != null && incoming['commentRef'] == null) {
    merged['commentRef'] = previous!['commentRef'];
  }
  return merged;
}
