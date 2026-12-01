library;

export 'src/core.dart';
export 'src/read_state.dart';
export 'src/reaction_viewer.dart';
export 'src/messages.dart';
export 'src/thread_replies.dart';
export 'src/notification_prefs.dart';
export 'src/live_events.dart';
export 'src/live_gap_fill.dart';
export 'src/sync_changes.dart';

import 'src/messages.dart';

class MessageLedgerChange {
  const MessageLedgerChange({
    required this.revision,
    required this.channelId,
    this.messageId,
    this.removed = false,
  });

  final int revision;
  final String channelId;
  final String? messageId;
  final bool removed;
}

class MessageLedger {
  static const int incrementalChangeLimit = 1000;

  String? _serverId;
  int generation = 0;

  int revision = 0;
  BigInt watermark = BigInt.zero;
  final Map<String, Map<String, Map<String, dynamic>>> _channels = {};
  final Map<String, List<Map<String, dynamic>>> _sorted = {};
  final _sortDirty = <String, Set<String>>{};
  final _sortSequences = Expando<BigInt>();
  final Map<String, DateTime?> _latestCreatedAt = {};
  final _releasedLatest = <String, (String, DateTime)>{};
  final List<MessageLedgerChange> _changes = [];

  int _changeFloor = 0;

  int? _finishedThrough;

  final Map<Object, int> _readThrough = {};

  int get debugChangeCount => _changes.length;
  String? get serverId => _serverId;
  Iterable<String> get channelIds => List.unmodifiable(_channels.keys);
  void switchServer(String? id) {
    if (_serverId == id) return;
    _serverId = id;
    generation++;
    revision++;
    watermark = BigInt.zero;
    _channels.clear();
    _sorted.clear();
    _sortDirty.clear();
    _latestCreatedAt.clear();
    _releasedLatest.clear();
    _changes.clear();
    _changeFloor = revision;
  }

  List<MessageLedgerChange>? changesAfter(int since) {
    if (since < _changeFloor || since > revision) return null;
    var start = 0;
    while (start < _changes.length && _changes[start].revision <= since) {
      start++;
    }
    if (start == _changes.length) return const [];
    if (start == 0) return List<MessageLedgerChange>.unmodifiable(_changes);
    return List<MessageLedgerChange>.unmodifiable(_changes.sublist(start));
  }

  void discardChangesThrough(int through) {
    if (_finishedThrough == null || through > _finishedThrough!) {
      _finishedThrough = through;
    }
    _trimShared();
  }

  void noteChangesRead(Object reader, int through) {
    final current = _readThrough[reader];
    if (current != null && through <= current) return;
    _readThrough[reader] = through;
    _trimShared();
  }

  void _trimShared() {
    final finished = _finishedThrough;
    if (finished == null) return;
    var through = finished;
    for (final read in _readThrough.values) {
      if (read < through) through = read;
    }
    _dropThrough(through);
  }

  void _dropThrough(int through) {
    if (through <= _changeFloor) return;
    _changeFloor = through;
    var start = 0;
    while (start < _changes.length && _changes[start].revision <= through) {
      start++;
    }
    if (start > 0) _changes.removeRange(0, start);
  }

  BigInt _orderSequence(Map<String, dynamic> row) =>
      _sortSequences[row] ??= _seq(row);

  int _compareRows(Map<String, dynamic> a, Map<String, dynamic> b) {
    final order = _orderSequence(a).compareTo(_orderSequence(b));
    return order != 0
        ? order
        : (a['id'] as String).compareTo(b['id'] as String);
  }

  List<Map<String, dynamic>> messages(String channelId) {
    var sorted = _sorted[channelId];
    final dirty = _sortDirty.remove(channelId);
    if (sorted == null) {
      sorted =
          _channels[channelId]?.values.toList() ?? <Map<String, dynamic>>[];
      sorted.sort(_compareRows);
      _sorted[channelId] = sorted;
    } else if (dirty != null && dirty.isNotEmpty) {
      final changed = <Map<String, dynamic>>[
        for (final id in dirty)
          if (_channels[channelId]?[id] case final row?) row,
      ]..sort(_compareRows);
      final next = <Map<String, dynamic>>[];
      var at = 0;
      for (final row in sorted) {
        if (dirty.contains(row['id'])) continue;
        while (at < changed.length && _compareRows(changed[at], row) < 0) {
          next.add(changed[at++]);
        }
        next.add(row);
      }
      next.addAll(changed.skip(at));
      _sorted[channelId] = sorted = next;
    }
    return List.of(sorted);
  }

  DateTime? latestCreatedAt(String channelId) {
    if (_latestCreatedAt.containsKey(channelId)) {
      return _latestCreatedAt[channelId];
    }
    final messages = _channels[channelId];
    if (messages == null) return null;
    DateTime? latest = _releasedLatest[channelId]?.$2;
    for (final message in messages.values) {
      final stamp = DateTime.tryParse('${message['createdAt'] ?? ''}');
      if (stamp != null && (latest == null || stamp.isAfter(latest))) {
        latest = stamp;
      }
    }
    _latestCreatedAt[channelId] = latest;
    return latest;
  }

  bool contains(String channelId, String messageId) =>
      _channels[channelId]?.containsKey(messageId) ?? false;

  Map<String, dynamic>? message(String channelId, String messageId) =>
      _channels[channelId]?[messageId];

  void _changed(
    String channelId, {
    String? messageId,
    bool removed = false,
    bool clearChannel = false,
  }) {
    revision++;
    if (clearChannel || messageId == null) {
      _sorted.remove(channelId);
      _sortDirty.remove(channelId);
    } else if (_sorted.containsKey(channelId)) {
      _sortDirty.putIfAbsent(channelId, () => {}).add(messageId);
    }
    _latestCreatedAt.remove(channelId);
    _remember(
      MessageLedgerChange(
        revision: revision,
        channelId: channelId,
        messageId: clearChannel ? null : messageId,
        removed: removed || clearChannel,
      ),
    );
  }

  void _remember(MessageLedgerChange change) {
    if (_changes.length >= incrementalChangeLimit) {
      _changes.clear();
      _changeFloor = revision;
      return;
    }
    _changes.add(change);
  }

  static BigInt _seq(Map<String, dynamic> m) =>
      BigInt.tryParse('${m['seq']}') ?? BigInt.zero;
  bool ingest(
    Iterable<Map<String, dynamic>> messages, {
    required int expectedGeneration,
    bool complete = false,
  }) {
    if (expectedGeneration != generation || _serverId == null) return false;
    for (final message in messages) {
      final id = message['id'], channelId = message['channelId'];
      if (id is! String || channelId is! String) continue;
      final bucket = _channels[channelId] ??= {};
      bucket[id] = complete
          ? Map<String, dynamic>.from(message)
          : mergeMessageProjection(bucket[id], message);
      _changed(channelId, messageId: id);
      final seq = _seq(message);
      if (seq > watermark) watermark = seq;
    }
    return true;
  }

  bool ingestUpdate(
    Map<String, dynamic> message, {
    required int expectedGeneration,
  }) {
    if (expectedGeneration != generation || _serverId == null) return false;
    final id = message['id'], channelId = message['channelId'];
    if (id is! String ||
        channelId is! String ||
        _channels[channelId]?[id] == null) {
      return false;
    }
    _channels[channelId]![id] = mergeMessageProjection(
      _channels[channelId]![id],
      message,
    );
    _changed(channelId, messageId: id);
    return true;
  }

  void remove(String channelId, String messageId) {
    _channels[channelId]?.remove(messageId);
    if (_releasedLatest[channelId]?.$1 == messageId) {
      _releasedLatest.remove(channelId);
    }
    _changed(channelId, messageId: messageId, removed: true);
  }

  void releaseBodies(String channelId, Set<String> ids) {
    final rows = _channels[channelId];
    if (rows == null || !ids.any(rows.containsKey)) return;
    for (final id in ids) {
      final stamp = DateTime.tryParse('${rows[id]?['createdAt'] ?? ''}');
      if (stamp != null &&
          (_releasedLatest[channelId] == null ||
              stamp.isAfter(_releasedLatest[channelId]!.$2))) {
        _releasedLatest[channelId] = (id, stamp);
      }
    }
    latestCreatedAt(channelId);
    final removed = [
      for (final id in ids)
        if (rows.containsKey(id)) id,
    ];
    rows.removeWhere((id, _) => ids.contains(id));
    if (rows.isEmpty) _channels.remove(channelId);
    _sorted.remove(channelId);
    _sortDirty.remove(channelId);
    revision++;
    for (final id in removed) {
      _remember(
        MessageLedgerChange(
          revision: revision,
          channelId: channelId,
          messageId: id,
          removed: true,
        ),
      );
    }
  }

  void revokeChannel(String id) {
    _channels.remove(id);
    _releasedLatest.remove(id);
    _changed(id, clearChannel: true);
  }
}
