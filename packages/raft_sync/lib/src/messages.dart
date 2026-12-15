/// Mounted Web messageSyncDomain.ts compatibility domain. Message sequence is
/// sparse per channel; the existing socket resume transport owns replay repair.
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

  /// Replace retained body copies after an authoritative read. This does not
  /// hydrate new scopes or change applied sequences, epochs or repair state.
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

  /// Null means a duplicate/regression; a missing sequence keeps the legacy
  /// fallback, exactly as the mounted Web consumer does.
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

/// Mounted Web messageStore.ts `STICKY_MESSAGE_FACT_KEYS`: RFC 077's
/// delegation and deletion, and #proj-chat:#55's `deletedBy` and `editedAt`,
/// never go away once known. A copy that lacks them (a `/messages/sync` page,
/// another producer's update) must not erase a live "sent by", reword a
/// message its author deleted as the owner's retraction, or take the
/// "(edited)" marker off a message its author changed.
const _stickyMessageFacts = [
  'deletedAt',
  'deletedBy',
  'delegatedBy',
  'delegatedByAgentId',
  'editedAt',
];

/// What the server's own placeholder carries beside the ids
/// (personalMessageVisibility.ts `personalTimelineWireRows`): where the row
/// sits in its channel, when it was written, and the thread it opened. A
/// placeholder this client builds from a live event has the ids alone, so
/// these come from the copy it replaces: without them the hidden row sorts to
/// the top of the channel and loses its clock and its thread.
const _placeholderStructure = ['seq', 'createdAt', 'threadId'];

final _bodyRevisionText = RegExp(r'^[1-9][0-9]{0,18}$');

/// Web messageMutation.ts `bodyRevisionOf`: a positive whole number as a
/// string or an integer, else null.
BigInt? _bodyRevision(Object? value) => switch (value) {
  final int n when n > 0 => BigInt.from(n),
  final String s when _bodyRevisionText.hasMatch(s) => BigInt.parse(s),
  _ => null,
};

/// Web `isOlderBodyRevision`: an author's edit or delete puts its
/// `bodyRevision` on the copies it sends (the save's answer,
/// `message:updated`); lists and other producers don't. Compared only when
/// both carry one (absent is not revision 1), so a slow save answer that
/// arrives after a newer edit's echo changes nothing.
bool _olderBodyRevision(
  Map<String, dynamic>? previous,
  Map<String, dynamic> incoming,
) {
  final known = _bodyRevision(previous?['bodyRevision']);
  final next = _bodyRevision(incoming['bodyRevision']);
  return known != null && next != null && next < known;
}

/// Whether [mergeMessageProjection] drops [incoming] whole, keeping
/// [previous]: an author's copy older than the body held. A placeholder for
/// a hide always applies.
bool isOlderMessageCopy(
  Map<String, dynamic>? previous,
  Map<String, dynamic> incoming,
) => incoming['hiddenForMe'] != true && _olderBodyRevision(previous, incoming);

Map<String, dynamic> mergeMessageProjection(
  Map<String, dynamic>? previous,
  Map<String, dynamic> incoming,
) {
  // A message this reader hid arrives as the server's placeholder
  // (personalMessageVisibility.ts: id, channelId, seq, threadId, createdAt,
  // `hiddenForMe`, empty content). It replaces the row outright, as a reload
  // would: a sender, delegation, comment reference or card kept from the
  // loaded copy would be drawn on the hidden line, and a kept sender would let
  // the author's next message continue it as one group.
  if (incoming['hiddenForMe'] == true) {
    final placeholder = Map<String, dynamic>.of(incoming);
    for (final key in _placeholderStructure) {
      if (placeholder[key] == null && previous?[key] != null) {
        placeholder[key] = previous![key];
      }
    }
    return placeholder;
  }
  if (_olderBodyRevision(previous, incoming)) {
    return Map<String, dynamic>.of(previous!);
  }
  final merged = <String, dynamic>{...?previous, ...incoming};
  // Canonical manifest's shared-null-preserve policy. Partial task updates
  // must not erase loaded text/author/attachments or the existing commentRef.
  if (previous?['commentRef'] != null && incoming['commentRef'] == null) {
    merged['commentRef'] = previous!['commentRef'];
  }
  for (final fact in _stickyMessageFacts) {
    if (previous?[fact] != null && incoming[fact] == null) {
      merged[fact] = previous![fact];
    }
  }
  return merged;
}
