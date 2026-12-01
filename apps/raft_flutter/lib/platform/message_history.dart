import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:raft_sync/raft_sync.dart';
import 'package:raft_ui/raft_ui.dart' show RaftIdleTimer;

import '../data/history_body_proofs.dart';
import '../data/history_capacity.dart';
import '../data/history_damaged_body.dart';
import '../data/history_memory.dart';
import '../data/history_range_digest.dart';
import '../data/history_read_policy.dart';
import '../data/message_history.dart';
import '../data/reading_positions.dart';
import '../data/workspace_cache_codec.dart';
import 'device_storage.dart';
import 'history_capacity.dart';
import 'history_committed_reads.dart';
import 'history_gaps.dart';
import 'history_positions.dart';
import 'history_shadows.dart';
import 'history_summaries.dart';

typedef HistoryOperationOrder = Future<T> Function<T>(
  Future<T> Function() action,
);

const historyScopeWhere = 'origin=? AND principal=? AND server=? AND channel=?';
const historyScopeCols = 'origin,principal,server,channel';
const historyServerWhere = 'origin=? AND principal=? AND server=?';
const historyCacheWhere = '$historyServerWhere AND kind=? AND id=?';

String sqlPlaceholders(int count) => List.filled(count, '?').join(',');

Future<Map<String, dynamic>?> decodeCacheMap(String payload) async {
  final value = await decodeWorkspaceCache(payload);
  return value is Map ? Map<String, dynamic>.from(value) : null;
}

extension HistorySql on GeneratedDatabase {
  List<Variable> _vars(Iterable<Object> values) => [
    for (final v in values) v is int ? Variable(v) : Variable('$v'),
  ];

  Future<List<QueryRow>> sqlQuery(
    String sql, [
    Iterable<Object> args = const [],
  ]) => customSelect(sql, variables: _vars(args)).get();

  Future<QueryRow?> sqlFirst(String sql, [Iterable<Object> args = const []]) =>
      customSelect(sql, variables: _vars(args)).getSingleOrNull();

  Future<int> sqlPragma(String name) async =>
      (await sqlQuery('PRAGMA $name')).single.data.values.single as int;

  Future<void> sqlExec(String sql, [List<Object?> args = const []]) =>
      customStatement(sql, args);

  Future<void> upsertCache(List<Object?> key5, String payload) =>
      customStatement(
        'INSERT INTO workspace_cache(origin,principal,server,kind,id,payload) '
        'VALUES(?,?,?,?,?,?) ON CONFLICT(origin,principal,server,kind,id) '
        'DO UPDATE SET payload=excluded.payload',
        [...key5, payload],
      );
}

/// Additive tables share the workspace connection and its ordered purge queue.
/// The legacy schema version stays readable by the previous client version.
class SqliteMessageHistory implements MessageHistoryStorage {
  SqliteMessageHistory(
    this.db,
    this.order, {
    required this.readLegacy,
    required this.writeLegacy,
    this.historyBudget = 2 << 30,
    this.automaticMaintenance = true,
    this.hardLimitEnabled = true,
    this.historyAvailableSpace,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  final GeneratedDatabase db;
  final HistoryOperationOrder order;
  final Future<dynamic> Function(String, String, String, String, String)
  readLegacy;
  final Future<void> Function(String, String, String, String, String, dynamic)
  writeLegacy;
  final DateTime Function() now;
  final int historyBudget;
  final bool automaticMaintenance, hardLimitEnabled;
  final Future<int?> Function(String)? historyAvailableSpace;
  final _memoryZone = Zone.current;
  final _bodyProofs = HistoryBodyProofs();
  // Database IO and batch codecs run on workers; delay migration between chunks
  // without waiting for animations to stop.
  final _migrationTimer = RaftIdleTimer(yieldToAnimation: false);
  final _migrations = <(String, String), MessageHistoryScope>{};
  Future<void>? _opening;
  bool _closed = false;

  @override
  final receiver = HistoryReceiverQueue();
  @override
  late final HistoryReadPolicy reads = HistoryReadPolicy(now: now);

  late final _positions = SqliteHistoryPositions(
    db,
    order,
    ready: _ready,
    readLegacy: readLegacy,
    writeLegacy: writeLegacy,
    allowed: (s) async => await _authorized(s) != null,
  );
  @override
  Future<void> get positionsSettled => _positions.settled;
  @override
  Future<SavedReadingPosition?> readPosition(MessageHistoryScope scope) =>
      _positions.read(scope);
  @override
  Future<void> savePosition(
    MessageHistoryScope scope,
    SavedReadingPosition? position,
  ) => _positions.save(scope, position);

  @override
  late final SqliteHistoryGaps gaps = SqliteHistoryGaps(
    db,
    order,
    ready: _ready,
    allowed: _positions.allowed,
  );

  @override
  late final HistoryMemoryPool memory = HistoryMemoryPool(
    _inspectMemory,
    backgroundZone: _memoryZone,
    hold: (windows) => capacity.protect(
      memory,
      () => [
        for (final w in windows)
          if (w.current())
            HistoryProtectedRows(
              HistoryAccount(w.scope.origin, w.scope.principal),
              w.scope.server,
              w.scope.channel,
              w.versions.keys,
            ),
      ],
    ),
    releaseHold: () => capacity.release(memory),
  );

  @override
  late final SqliteHistoryCapacity capacity = SqliteHistoryCapacity(
    db,
    order,
    ready: _ready,
    advance: (s) => _revision(s, advance: true),
    now: now,
    defaultBudget: historyBudget,
    automatic: automaticMaintenance,
    hardLimitEnabled: hardLimitEnabled,
    pending: () => receiver.protectedRows,
    availableSpace: historyAvailableSpace ?? availableDeviceStorage,
    coverageChanged: () => gaps.changed(null),
  );

  static const markerKind = 'message-history';
  static const denialKind = 'message-history-denied';
  static const _where = historyScopeWhere;
  static const _cols = historyScopeCols;

  static MessageHistoryScope _probe(
    String o,
    String p,
    String s,
    String c, {
    String? parent,
    String auth = '',
    String? msg,
  }) => MessageHistoryScope(
    origin: o,
    principal: p,
    server: s,
    channel: c,
    parentChannel: parent ?? c,
    authority: auth,
    parentMessage: msg,
  );

  Future<T> _run<T>(Future<T> Function() fn) => order(() async {
    await _ready();
    return fn();
  });

  Future<void> _ready() =>
      _opening ??= _create().catchError((Object e, StackTrace s) {
        _opening = null;
        Error.throwWithStackTrace(e, s);
      });

  Future<List<HistoryBodyProof>> _inspectMemory(
    MessageHistoryScope scope,
    Map<String, List<Map<String, dynamic>>> versions,
  ) async {
    final saved = await _run(() async {
      if (await _authorized(scope) == null) return <String, String>{};
      final stored = await _existing(scope, versions.keys);
      return {
        for (final e in stored.entries)
          if (e.value.read<int>('tombstone') == 0)
            e.key: e.value.read<String>('payload'),
      };
    });
    return _bodyProofs(versions, saved);
  }

  void stop() {
    _closed = true;
    receiver.close();
    reads.close();
    capacity.close();
    memory.close();
    _bodyProofs.clear();
    gaps.dispose();
    _migrationTimer.cancel();
    _migrations.clear();
  }

  void cancelAccount(String origin, String principal) {
    _bodyProofs.clear();
    receiver.clearAccount(origin, principal);
    reads.forgetAccount(origin, principal);
    capacity.cancel(HistoryAccount(origin, principal));
    _memoryZone.run(() => gaps.forgetAccount(origin, principal));
    _migrations.remove((origin, principal));
    if (_migrations.isEmpty) _migrationTimer.cancel();
  }

  void _scheduleMigration(MessageHistoryScope scope) {
    if (_closed) return;
    _migrations[(scope.origin, scope.principal)] = scope;
    if (!_migrationTimer.isActive) {
      _migrationTimer.start(const Duration(milliseconds: 200), _migrateNext);
    }
  }

  void _migrateNext() async {
    if (_closed || _migrations.isEmpty) return;
    final entry = _migrations.entries.first;
    try {
      if (await migrateLegacy(entry.value) < 4) _migrations.remove(entry.key);
    } catch (_) {
      _migrations.remove(entry.key);
    }
    if (!_closed && _migrations.isNotEmpty) {
      _migrationTimer.start(const Duration(milliseconds: 200), _migrateNext);
    }
  }

  // Previous-version deletion triggers cascade to additive history; new-version
  // shadow writes use raft_history_compat_write so the 120-window LRU never
  // evicts accepted per-message history.
  static const _schema = [
    '''CREATE TABLE IF NOT EXISTS raft_history_rows (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      channel TEXT NOT NULL, message_id TEXT NOT NULL, seq_key TEXT NOT NULL,
      payload TEXT NOT NULL, revision INTEGER NOT NULL, tombstone INTEGER NOT NULL,
      byte_size INTEGER NOT NULL, touched INTEGER NOT NULL,
      PRIMARY KEY(origin,principal,server,channel,message_id))''',
    '''CREATE INDEX IF NOT EXISTS raft_history_sequence
      ON raft_history_rows(origin,principal,server,channel,seq_key)''',
    '''CREATE INDEX IF NOT EXISTS raft_history_receipts
      ON raft_history_rows(origin,principal,server,channel,tombstone,revision DESC,message_id DESC)''',
    '''CREATE TABLE IF NOT EXISTS raft_history_ranges (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      channel TEXT NOT NULL, lower_key TEXT NOT NULL, upper_key TEXT NOT NULL,
      verified INTEGER NOT NULL,
      PRIMARY KEY(origin,principal,server,channel,lower_key,upper_key))''',
    '''CREATE TABLE IF NOT EXISTS raft_history_clock (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      revision INTEGER NOT NULL, PRIMARY KEY(origin,principal,server))''',
    '''CREATE TABLE IF NOT EXISTS raft_history_resume (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      sequence TEXT NOT NULL, PRIMARY KEY(origin,principal,server))''',
    '''CREATE TABLE IF NOT EXISTS raft_history_compat_write (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      PRIMARY KEY(origin,principal,server))''',
    '''CREATE TABLE IF NOT EXISTS raft_history_checks (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      channel TEXT NOT NULL, request TEXT NOT NULL, verified INTEGER NOT NULL,
      PRIMARY KEY(origin,principal,server,channel,request))''',
  ];

  static const _triggers = [
    '''CREATE TRIGGER IF NOT EXISTS raft_history_position_purge
      AFTER DELETE ON workspace_cache WHEN OLD.kind='message-history'
      BEGIN
        DELETE FROM workspace_cache WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND kind='history-anchor' AND id=OLD.id;
      END''',
    '''CREATE TRIGGER IF NOT EXISTS raft_history_checks_purge
      AFTER DELETE ON workspace_cache WHEN OLD.kind='message-history'
      BEGIN
        DELETE FROM raft_history_checks WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND channel=OLD.id;
      END''',
    """CREATE TRIGGER IF NOT EXISTS raft_history_old_window_purge
      AFTER DELETE ON workspace_cache
      WHEN OLD.kind IN ('window','thread-window') AND NOT EXISTS (
        SELECT 1 FROM raft_history_compat_write WHERE origin=OLD.origin
          AND principal=OLD.principal AND server=OLD.server)
      BEGIN
        DELETE FROM workspace_cache WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND kind='message-history' AND (
            (OLD.kind='window' AND (id=OLD.id OR json_extract(payload,'\$.parentChannelId')=OLD.id)) OR
            (OLD.kind='thread-window' AND json_extract(payload,'\$.parentMessageId')=OLD.id));
      END""",
    '''CREATE TRIGGER IF NOT EXISTS raft_history_legacy_purge
      AFTER DELETE ON workspace_cache WHEN OLD.kind='message-history'
      BEGIN
        DELETE FROM raft_history_rows WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND channel=OLD.id;
        DELETE FROM raft_history_ranges WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND channel=OLD.id;
        DELETE FROM raft_history_clock WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND NOT EXISTS (
            SELECT 1 FROM workspace_cache WHERE origin=OLD.origin AND principal=OLD.principal
              AND server=OLD.server AND kind='message-history');
        DELETE FROM raft_history_resume WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND NOT EXISTS (
            SELECT 1 FROM workspace_cache WHERE origin=OLD.origin AND principal=OLD.principal
              AND server=OLD.server AND kind='message-history');
      END''',
    """CREATE TRIGGER IF NOT EXISTS raft_history_denial_cleanup
      AFTER DELETE ON workspace_cache WHEN OLD.kind='message-history-denied'
      BEGIN
        DELETE FROM raft_history_clock WHERE origin=OLD.origin AND principal=OLD.principal
          AND server=OLD.server AND NOT EXISTS (
            SELECT 1 FROM workspace_cache WHERE origin=OLD.origin AND principal=OLD.principal
              AND server=OLD.server AND kind IN ('message-history','message-history-denied'));
      END""",
  ];

  Future<void> _create() async {
    for (final sql in _schema) {
      await db.sqlExec(sql);
    }
    await SqliteHistorySummaries.create(db);
    for (final sql in _triggers) {
      await db.sqlExec(sql);
    }
    await capacity.openNow();
  }

  Future<Map<String, dynamic>?> _authorized(MessageHistoryScope scope) async {
    final marker = await _marker(scope);
    if (marker == null ||
        marker['authority'] != scope.authority ||
        await _denial(scope) >= 0) {
      return null;
    }
    return marker;
  }

  @override
  Future<bool> wasEvicted(
    MessageHistoryScope scope, {
    BigInt? before,
    BigInt? after,
    String? target,
  }) => _run(() async {
    final marker = await _authorized(scope);
    if (marker == null) return false;
    if (target != null) {
      final row = (await _existing(scope, [target]))[target];
      return row?.read<int>('tombstone') == 2 ||
          row == null && marker['evictionSequence'] != null;
    }
    if (before == null && after == null) return false;
    final row = await db.sqlFirst(
      'SELECT tombstone FROM raft_history_rows WHERE $_where '
      'AND seq_key${before != null ? '<' : '>'}? '
      'ORDER BY seq_key ${before != null ? 'DESC' : 'ASC'} LIMIT 1',
      [...scope.key, historySequenceKey(before ?? after!)],
    );
    return row?.read<int>('tombstone') == 2;
  });

  @override
  Future<DateTime?> lastVerified(
    MessageHistoryScope scope,
    String queryKey,
  ) => _run(() async {
    if (await _authorized(scope) == null) return null;
    final row = await db.sqlFirst(
      'SELECT verified FROM raft_history_checks WHERE $_where AND request=?',
      [...scope.key, queryKey],
    );
    return row == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(row.read<int>('verified'));
  });

  @override
  Future<Map<String, Map<String, dynamic>?>> projections(
    MessageHistoryScope scope,
    Iterable<String> ids,
  ) => _run(() async {
    if (await _authorized(scope) == null) return {};
    final rows = (await _existing(scope, ids)).values;
    final live = rows.where((r) => r.read<int>('tombstone') == 0).toList();
    final payloads = await decodeWorkspaceTranslations([
      for (final r in live) r.read<String>('payload'),
    ]);
    return {
      for (final r in rows)
        if (r.read<int>('tombstone') != 0) r.read<String>('message_id'): null,
      for (var i = 0; i < live.length; i++)
        if (!historyBodyDamaged(payloads[i]))
          live[i].read<String>('message_id'): payloads[i],
    };
  });

  @override
  Future<int> migrateLegacy(MessageHistoryScope scope, {int limit = 4}) => _run(
    () async {
      if (limit < 1 || limit > 4) throw ArgumentError.value(limit, 'limit');
      dynamic progress;
      try {
        progress = await readLegacy(
          scope.origin,
          scope.principal,
          '',
          'message-history-migration',
          '',
        );
      } on FormatException {
        // A damaged progress record restarts bounded, idempotent imports.
      }
      final value = progress is Map ? progress['lastRowid'] : null;
      final cursor = value is int && value >= 0 ? value : 0;
      final batch = await db.sqlQuery(
        "SELECT rowid,server,kind,id,payload FROM workspace_cache "
        "WHERE origin=? AND principal=? AND kind IN ('window','thread-window') "
        "AND rowid>? ORDER BY rowid LIMIT ?",
        [scope.origin, scope.principal, cursor, limit],
      );
      if (batch.isEmpty) return 0;
      await db.transaction(() async {
        for (final row in batch) {
          Map<String, dynamic>? map;
          try {
            map = await decodeCacheMap(row.read<String>('payload'));
          } on FormatException {
            continue; // Preserve bad record; do not pin the scan cursor.
          }
          if (map == null) continue;
          await _importWindow(
            scope.origin,
            scope.principal,
            row.read<String>('server'),
            row.read<String>('kind'),
            row.read<String>('id'),
            map,
            migration: true,
          );
        }
        await writeLegacy(
          scope.origin,
          scope.principal,
          '',
          'message-history-migration',
          '',
          {'version': 1, 'lastRowid': batch.last.read<int>('rowid')},
        );
      });
      return batch.length;
    },
  );

  @override
  Future<MessageHistoryScope?> knownScope(
    String origin,
    String principal,
    String server,
    String channel,
  ) => _run(() async {
    final m = await _marker(_probe(origin, principal, server, channel));
    if (m == null) return null;
    final scope = _probe(
      origin,
      principal,
      server,
      channel,
      parent: m['parentChannelId'] as String,
      auth: m['authority'] as String,
      msg: m['parentMessageId'] as String?,
    );
    return await _denial(scope) >= 0 ? null : scope;
  });

  @override
  Future<List<(MessageHistoryScope, BigInt)>> savedRanges(
    String origin,
    String principal,
    String server,
  ) async {
    final rows = await _run(
      () => db.sqlQuery(
        'SELECT channel,min(seq_key) AS oldest FROM raft_history_rows '
        'WHERE $historyServerWhere AND tombstone=0 GROUP BY channel',
        [origin, principal, server],
      ),
    );
    return [
      for (final r in rows)
        if (await knownScope(
              origin,
              principal,
              server,
              r.read<String>('channel'),
            )
            case final s?)
          (s, BigInt.parse(r.read<String>('oldest'))),
    ];
  }

  @override
  Future<BigInt> resumeSequence(MessageHistoryScope scope) => _run(() async {
    final row = await db.sqlFirst(
      'SELECT sequence FROM raft_history_resume WHERE $historyServerWhere',
      [scope.origin, scope.principal, scope.server],
    );
    return row == null
        ? BigInt.zero
        : BigInt.parse(row.read<String>('sequence'));
  });

  @override
  Future<void> checkpoint(
    MessageHistoryScope scope,
    BigInt sequence, {
    bool initializeOnly = false,
  }) => _run(() async {
    sequence = receiver.checkpointLimit(scope, sequence);
    final pending = receiver.hasPending(scope);
    if (sequence <= BigInt.zero) return;
    if (scope.channel.isNotEmpty && await _authorized(scope) == null) return;
    final conflict = initializeOnly && !pending
        ? 'ON CONFLICT DO NOTHING'
        : 'ON CONFLICT(origin,principal,server) DO UPDATE '
              'SET sequence=${pending ? 'min' : 'max'}(sequence,excluded.sequence)';
    await db.sqlExec(
      'INSERT INTO raft_history_resume(origin,principal,server,sequence) '
      'VALUES(?,?,?,?) $conflict',
      [
        scope.origin,
        scope.principal,
        scope.server,
        historySequenceKey(sequence),
      ],
    );
  });

  Future<int> _denial(MessageHistoryScope scope) async {
    final rows = await db.sqlQuery(
      'SELECT payload FROM workspace_cache '
      'WHERE $historyServerWhere AND kind=? AND id IN (?,?)',
      [
        scope.origin,
        scope.principal,
        scope.server,
        denialKind,
        scope.channel,
        scope.parentChannel,
      ],
    );
    var rev = -1;
    for (final row in rows) {
      final value = await decodeWorkspaceCache(row.read<String>('payload'));
      final held = value is Map ? value['revision'] : null;
      if (held is int && held > rev) rev = held;
    }
    return rev;
  }

  Future<void> _setClock(String o, String p, String s, int rev) => db.sqlExec(
    'INSERT INTO raft_history_clock(origin,principal,server,revision) '
    'VALUES(?,?,?,?) ON CONFLICT(origin,principal,server) '
    'DO UPDATE SET revision=max(revision,excluded.revision)',
    [o, p, s, rev],
  );

  /// Called inside the cache's ordered operation, never through a second queue.
  Future<void> revokeChannelNow(
    String origin,
    String principal,
    String server,
    String channel,
    Future<void> Function() purgeLegacy,
  ) async {
    await _ready();
    final previous = await _revision(
      _probe(origin, principal, server, channel),
    );
    final descendants = await db.sqlQuery(
      "SELECT id FROM workspace_cache WHERE $historyServerWhere "
      "AND kind=? AND json_extract(payload,'\$.parentChannelId')=?",
      [origin, principal, server, markerKind, channel],
    );
    final ids = {channel, for (final r in descendants) r.read<String>('id')};
    await db.transaction(() async {
      await purgeLegacy();
      final rev = previous + 1;
      await _setClock(origin, principal, server, rev);
      final encoded = jsonEncode({'revision': rev});
      for (final id in ids) {
        await db.upsertCache([
          origin,
          principal,
          server,
          denialKind,
          id,
        ], encoded);
      }
      receiver.revokeScopes(origin, principal, server, ids);
    });
  }

  Future<Map<String, dynamic>?> _marker(MessageHistoryScope scope) async {
    final row = await db.sqlFirst(
      'SELECT payload FROM workspace_cache WHERE $historyCacheWhere',
      [scope.origin, scope.principal, scope.server, markerKind, scope.channel],
    );
    return row == null ? null : decodeCacheMap(row.read<String>('payload'));
  }

  Future<void> _setMarker(
    MessageHistoryScope scope,
    Map<String, dynamic> value,
  ) async => db.upsertCache([
    scope.origin,
    scope.principal,
    scope.server,
    markerKind,
    scope.channel,
  ], await encodeWorkspaceCache(value));

  Future<Map<String, dynamic>?> _scope(
    MessageHistoryScope scope, {
    bool create = false,
  }) async {
    var marker = await _marker(scope);
    var floor = (marker?['permissionFloor'] as int?) ?? 0;
    if (marker != null &&
        (marker['authority'] != scope.authority ||
            marker['parentChannelId'] != scope.parentChannel)) {
      floor = await _revision(scope) + 1;
      await db.sqlExec('DELETE FROM workspace_cache WHERE $historyCacheWhere', [
        scope.origin,
        scope.principal,
        scope.server,
        markerKind,
        scope.channel,
      ]);
      await _setClock(scope.origin, scope.principal, scope.server, floor);
      marker = null;
    }
    if (marker == null && create) {
      marker = {
        'version': 1,
        'windowKind': 'tail',
        'authority': scope.authority,
        'channelId': scope.channel,
        'parentChannelId': scope.parentChannel,
        'hasMore': true,
        'historyLimited': false,
        'windowSize': 50,
        'permissionFloor': floor,
        if (scope.parentMessage != null) ...{
          'parentMessageId': scope.parentMessage,
          'threadChannelId': scope.channel,
        },
      };
      await _setMarker(scope, marker);
    }
    return marker;
  }

  Future<int> _revision(
    MessageHistoryScope scope, {
    bool advance = false,
  }) async {
    final key = [scope.origin, scope.principal, scope.server];
    if (advance) {
      await db.sqlExec(
        'INSERT INTO raft_history_clock(origin,principal,server,revision) '
        'VALUES(?,?,?,1) ON CONFLICT(origin,principal,server) '
        'DO UPDATE SET revision=revision+1',
        key,
      );
    }
    final row = await db.sqlFirst(
      'SELECT revision FROM raft_history_clock WHERE $historyServerWhere',
      key,
    );
    return row?.read<int>('revision') ?? 0;
  }

  @override
  Future<int> revision(MessageHistoryScope scope) => _run(() async {
    if (await _denial(scope) < 0) await _scope(scope, create: true);
    return _revision(scope);
  });

  @override
  Future<int> receiverRevision(MessageHistoryScope scope) =>
      _run(() => _revision(scope));

  Map<String, dynamic>? _valid(Map<String, dynamic> row, String channel) {
    if (row['id'] is! String || row['channelId'] != channel) return null;
    try {
      historySequenceKey(row['seq']);
      return row;
    } on FormatException {
      return null;
    }
  }

  Future<Map<String, QueryRow>> _existing(
    MessageHistoryScope scope,
    Iterable<String> ids,
  ) async {
    final unique = ids.toSet().toList(), result = <String, QueryRow>{};
    for (var i = 0; i < unique.length; i += 200) {
      final part = unique.skip(i).take(200).toList();
      final rows = await db.sqlQuery(
        'SELECT * FROM raft_history_rows WHERE $_where '
        'AND message_id IN (${sqlPlaceholders(part.length)})',
        [...scope.key, ...part],
      );
      for (final row in rows) {
        result[row.read<String>('message_id')] = row;
      }
    }
    return result;
  }

  Future<void> _put(
    MessageHistoryScope scope,
    Iterable<Map<String, dynamic>> values,
    int revision, {
    int? maximumPreviousRevision,
    bool onlyNew = false,
    bool updateOnly = false,
    bool complete = false,
  }) async {
    final incoming = [
      for (final r in values)
        if (_valid(r, scope.channel) != null) r,
    ];
    if (incoming.isEmpty) return;
    final existing = await _existing(
      scope,
      incoming.map((m) => m['id'] as String),
    );
    final evSeq = onlyNew
        ? ((await _marker(scope))?['evictionSequence'] as String?)
        : null;
    final prevIds = existing.keys.toList();
    final prevRows = complete
        ? const <Map<String, dynamic>>[]
        : await decodeWorkspaceTranslations([
            for (final id in prevIds) existing[id]!.read<String>('payload'),
          ]);
    final prev = {
      for (var i = 0; i < prevIds.length; i++)
        if (!complete) prevIds[i]: prevRows[i],
    };
    final accepted = <Map<String, dynamic>>[];
    for (final row in incoming) {
      final old = existing[row['id']];
      if (onlyNew &&
              (old != null ||
                  evSeq != null &&
                      historySequenceKey(row['seq']).compareTo(evSeq) <= 0) ||
          updateOnly && (old == null || old.read<int>('tombstone') != 0) ||
          maximumPreviousRevision != null &&
              old != null &&
              old.read<int>('revision') > maximumPreviousRevision) {
        continue;
      }
      accepted.add(
        complete
            ? Map<String, dynamic>.from(row)
            : mergeMessageProjection(prev[row['id']], row),
      );
    }
    final payloads = await encodeWorkspaceTranslations(accepted);
    final sizes = [for (final p in payloads) utf8.encode(p).length];
    var added = 0;
    for (var i = 0; i < accepted.length; i++) {
      added +=
          sizes[i] - (existing[accepted[i]['id']]?.read<int>('byte_size') ?? 0);
    }
    await capacity.admitNow(scope, added);
    final touched = now().millisecondsSinceEpoch;
    await db.batch((batch) {
      for (var i = 0; i < accepted.length; i++) {
        final row = accepted[i];
        batch.customStatement(
          'INSERT INTO raft_history_rows '
          '($_cols,message_id,seq_key,payload,revision,tombstone,byte_size,touched) '
          'VALUES(?,?,?,?,?,?,?,?,0,?,?) '
          'ON CONFLICT(origin,principal,server,channel,message_id) DO UPDATE SET '
          'seq_key=excluded.seq_key,payload=excluded.payload,revision=excluded.revision,'
          'tombstone=0,byte_size=excluded.byte_size,touched=excluded.touched',
          [
            ...scope.key,
            row['id'],
            historySequenceKey(row['seq']),
            payloads[i],
            revision,
            sizes[i],
            touched,
          ],
        );
      }
    });
    capacity.changed(scope, added);
    memory.changed();
  }

  @override
  Future<bool> acceptEvents(
    MessageHistoryScope scope,
    Iterable<Map<String, dynamic>> rows, {
    bool updateOnly = false,
    int? requestedRevision,
    bool live = false,
  }) => _run(
    () => db.transaction(() async {
      if (await _denial(scope) >= 0) return false;
      final prevMarker = await _marker(scope);
      if (requestedRevision != null &&
          (((prevMarker?['permissionFloor'] as int?) ?? 0) >
                  requestedRevision ||
              ((prevMarker?['evictionRevision'] as int?) ?? 0) >
                  requestedRevision)) {
        return false;
      }
      final marker = await _scope(scope, create: !updateOnly);
      if (marker == null) return false;
      final revision = await _revision(scope, advance: true);
      // A partial update can omit seq; merge it with the persisted projection.
      final values = rows.toList();
      final old = await _existing(scope, values.map((m) => '${m['id']}'));
      final materialized = <Map<String, dynamic>>[];
      for (final row in values) {
        final prior = old[row['id']];
        if (updateOnly &&
            (prior == null || prior.read<int>('tombstone') != 0)) {
          continue;
        }
        final decoded = prior == null
            ? null
            : await decodeCacheMap(prior.read<String>('payload'));
        final merged = mergeMessageProjection(decoded, row);
        if (_valid(merged, scope.channel) != null) materialized.add(merged);
      }
      if (!updateOnly && materialized.length != values.length) return false;
      await _put(scope, materialized, revision, updateOnly: updateOnly);
      var tail = BigInt.tryParse('${marker['tailSequence']}') ?? BigInt.zero;
      final follow = live && !updateOnly && marker['windowKind'] == 'tail';
      for (final row in materialized) {
        final next = BigInt.parse('${row['seq']}');
        if (follow && next > tail) {
          tail = await _extendTail(scope, tail, row);
        } else {
          final key = historySequenceKey(next);
          await _range(scope, key, key);
        }
      }
      if (!updateOnly && materialized.isNotEmpty) {
        final highest = materialized
            .map((m) => BigInt.parse('${m['seq']}'))
            .reduce((a, b) => a > b ? a : b);
        final prevTail =
            BigInt.tryParse('${marker['tailSequence']}') ?? BigInt.zero;
        await _setMarker(scope, {
          ...marker,
          'knownEmpty': false,
          'windowKind': 'tail',
          if (marker['windowKind'] == 'context')
            'tailFloor': historySequenceKey(highest),
          'tailSequence': '${highest > prevTail ? highest : prevTail}',
        });
      }
      await HistoryShadows(db).refresh(scope);
      return true;
    }),
  );

  /// Live room messages arrive in order, so a proved tail extends directly to
  /// the new row instead of leaving a sparse-sequence gap.
  Future<BigInt> _extendTail(
    MessageHistoryScope scope,
    BigInt tail,
    Map<String, dynamic> row,
  ) async {
    final next = BigInt.parse('${row['seq']}');
    // A row the device declined to keep cannot be covered by the proof.
    final flush =
        await db.sqlFirst(
              'SELECT 1 FROM raft_history_rows WHERE $_where AND message_id=? AND tombstone=0',
              [...scope.key, row['id']!],
            ) !=
            null &&
        await db.sqlFirst(
              'SELECT 1 FROM raft_history_ranges WHERE $_where AND upper_key=?',
              [...scope.key, historySequenceKey(tail)],
            ) !=
            null;
    await _range(
      scope,
      historySequenceKey(flush ? tail + BigInt.one : next),
      historySequenceKey(next),
    );
    return next;
  }

  Future<void> _range(
    MessageHistoryScope scope,
    String lower,
    String upper,
  ) async {
    final before = await db.sqlFirst(
      'SELECT lower_key,upper_key,verified FROM raft_history_ranges '
      'WHERE $_where AND lower_key<=? ORDER BY lower_key DESC LIMIT 1',
      [...scope.key, lower],
    );
    final upBig = BigInt.parse(upper);
    final neighbours = <QueryRow>[
      if (before != null &&
          BigInt.parse(before.read<String>('upper_key')) >=
              BigInt.parse(lower) - BigInt.one)
        before,
      ...await db.sqlQuery(
        'SELECT lower_key,upper_key,verified FROM raft_history_ranges '
        'WHERE $_where AND lower_key>? AND lower_key<=? ORDER BY lower_key',
        [
          ...scope.key,
          lower,
          historySequenceKey(
            upBig == historyMaxSequence
                ? historyMaxSequence
                : upBig + BigInt.one,
          ),
        ],
      ),
    ];
    var verified = now().millisecondsSinceEpoch;
    for (final row in neighbours) {
      final lo = row.read<String>('lower_key'),
          hi = row.read<String>('upper_key');
      if (lo.compareTo(lower) < 0) lower = lo;
      if (hi.compareTo(upper) > 0) upper = hi;
      final stamp = row.read<int>('verified');
      if (stamp < verified) verified = stamp;
      await db.sqlExec(
        'DELETE FROM raft_history_ranges WHERE $_where AND lower_key=? AND upper_key=?',
        [...scope.key, lo, hi],
      );
    }
    await db.sqlExec(
      'INSERT INTO raft_history_ranges ($_cols,lower_key,upper_key,verified) '
      'VALUES(?,?,?,?,?,?,?) ON CONFLICT(origin,principal,server,channel,lower_key,upper_key) '
      'DO UPDATE SET verified=excluded.verified',
      [...scope.key, lower, upper, verified],
    );
    final unchanged =
        neighbours.length == 1 &&
        neighbours.single.read<String>('lower_key') == lower &&
        neighbours.single.read<String>('upper_key') == upper;
    if (!unchanged) _memoryZone.run(() => gaps.changed(scope));
  }

  @override
  Future<Map<String, dynamic>?> readContext(
    MessageHistoryScope scope,
    String messageId, {
    int radius = 15,
  }) => _run(() async {
    if (radius < 0 || radius > 100) return null;
    final marker = await _authorized(scope);
    if (marker == null) return null;
    final row = (await _existing(scope, [messageId]))[messageId];
    if (row == null || row.read<int>('tombstone') != 0) return null;
    final seq = BigInt.parse(row.read<String>('seq_key'));
    final older = await _readPage(
      scope,
      before: seq + BigInt.one,
      limit: radius + 1,
      fragments: radius == 0,
    );
    final newer = radius == 0
        ? null
        : await _readPage(scope, after: seq, limit: radius);
    if (radius > 0 && (older == null || newer == null)) return null;
    final targetRow = (await decodeWorkspaceTranslations([
      row.read<String>('payload'),
    ])).single;
    if (historyBodyDamaged(targetRow)) return null;
    return MessageHistoryPage(
      {
        'messages': [
          if (older == null) targetRow else ...older.rows,
          ...?newer?.rows,
        ],
        'threadSummariesByParentMessageId': {
          ...await _summaries(scope, [targetRow]),
          ...?older?.summaries,
          ...?newer?.summaries,
        },
        'targetMessageId': messageId,
        'channelId': scope.channel,
        'hasOlder': older?.hasMore ?? true,
        'hasNewer': newer?.hasMore ?? true,
        'historyLimited': marker['historyLimited'] == true,
      },
      scope: scope,
      revision: row.read<int>('revision'),
      before: null,
      after: null,
      local: true,
      focused: true,
      target: messageId,
      verifiedAt: older?.verifiedAt ?? newer?.verifiedAt,
    );
  });

  @override
  Future<LocalMessageHistoryPage?> readPage(
    MessageHistoryScope scope, {
    BigInt? before,
    BigInt? after,
    int limit = 50,
  }) =>
      _run(() => _readPage(scope, before: before, after: after, limit: limit));

  Future<LocalMessageHistoryPage?> _finishPage(
    MessageHistoryScope scope,
    List<String> payloads, {
    required bool reverse,
    required bool hasMore,
    required bool limited,
    required int verifiedMs,
    void Function()? damaged,
  }) async {
    final decoded = await decodeWorkspaceTranslations(
      reverse ? payloads.reversed.toList() : payloads,
    );
    if (historyAnyBodyDamaged(decoded)) {
      damaged?.call();
      return null;
    }
    await _touchIds(scope, [for (final r in decoded) r['id']]);
    return LocalMessageHistoryPage(
      decoded,
      hasMore: hasMore,
      historyLimited: limited,
      verifiedAt: DateTime.fromMillisecondsSinceEpoch(verifiedMs),
      summaries: await _summaries(scope, decoded),
    );
  }

  Future<LocalMessageHistoryPage?> _readPage(
    MessageHistoryScope scope, {
    BigInt? before,
    BigInt? after,
    int limit = 50,
    bool fragments = false,
    void Function()? damaged,
  }) async {
    if (limit < 1 || limit > 500 || before != null && after != null) {
      throw ArgumentError('Invalid history page.');
    }
    if (await _denial(scope) >= 0) return null;
    final marker = await _scope(scope);
    if (marker == null) return null;
    final limited = marker['historyLimited'] == true;
    LocalMessageHistoryPage emptyPage() => LocalMessageHistoryPage(
      const [],
      hasMore: false,
      historyLimited: limited,
      verifiedAt: DateTime.fromMillisecondsSinceEpoch(
        (marker['verified'] as int?) ?? 0,
      ),
    );
    if (marker['knownEmpty'] == true) return emptyPage();
    final ordered = await db.sqlFirst(
      'SELECT seq_key FROM raft_history_rows WHERE $_where AND tombstone=0 '
      'ORDER BY seq_key DESC LIMIT 1',
      scope.key,
    );
    if (ordered == null) return null;
    final latest = ordered.read<String>('seq_key');
    final target = after != null
        ? historySequenceKey(after + BigInt.one)
        : before != null
        ? historySequenceKey(before - BigInt.one)
        : marker['tailSequence'] is String && marker['tailSequence'] != '0'
        ? historySequenceKey(marker['tailSequence'])
        : latest;
    if (after != null && after >= BigInt.parse(latest)) {
      return BigInt.tryParse('${marker['tailSequence']}') ==
              BigInt.parse(latest)
          ? emptyPage()
          : null;
    }
    if (before == null && after == null) {
      if (marker['windowKind'] == 'context') return null;
      final rows = await db.sqlQuery(
        'SELECT payload FROM raft_history_rows WHERE $_where AND tombstone=0 '
        'AND seq_key>=? AND seq_key<=? ORDER BY seq_key DESC,message_id DESC LIMIT ?',
        [
          ...scope.key,
          marker['tailFloor'] as String? ?? historySequenceKey(BigInt.zero),
          target,
          limit + 1,
        ],
      );
      final range = await db.sqlFirst(
        'SELECT verified FROM raft_history_ranges WHERE $_where '
        'AND lower_key<=? AND upper_key>=?',
        [...scope.key, historySequenceKey(BigInt.zero), target],
      );
      // Present retained tail rows without converting unproven sparse gaps into
      // a complete cached pagination read.
      return _finishPage(
        scope,
        [for (final r in rows.take(limit)) r.read<String>('payload')],
        reverse: true,
        hasMore: !limited && (rows.length > limit || range == null),
        limited: limited,
        verifiedMs: range?.read<int>('verified') ?? 0,
        damaged: damaged,
      );
    }
    // Disjoint intervals: the nearest preceding lower bound is the only match.
    final range = await db.sqlFirst(
      'SELECT lower_key,upper_key,verified FROM raft_history_ranges '
      'WHERE $_where AND lower_key<=? ORDER BY lower_key DESC LIMIT 1',
      [...scope.key, target],
    );
    if (range == null) return null;
    final lo = range.read<String>('lower_key'),
        hi = range.read<String>('upper_key');
    if (hi.compareTo(target) < 0) return null;
    final forward = after != null;
    final dir = forward ? 'ASC' : 'DESC';
    final rows = await db.sqlQuery(
      'SELECT payload FROM raft_history_rows WHERE $_where AND tombstone=0 '
      'AND seq_key>=? AND seq_key<=? ORDER BY seq_key $dir,message_id $dir LIMIT ?',
      [...scope.key, forward ? target : lo, forward ? hi : target, limit + 1],
    );
    final hasMore =
        !limited &&
        (rows.length > limit ||
            (forward
                ? hi.compareTo(latest) < 0
                : BigInt.parse(lo) > BigInt.zero));
    // A short fragment before an unproven gap is not a complete requested page.
    if (!fragments && rows.length < limit && hasMore) return null;
    return _finishPage(
      scope,
      [for (final r in rows.take(limit)) r.read<String>('payload')],
      reverse: !forward,
      hasMore: hasMore,
      limited: limited,
      verifiedMs: range.read<int>('verified'),
      damaged: damaged,
    );
  }

  Future<Map<String, dynamic>> _summaries(
    MessageHistoryScope scope,
    Iterable<Map<String, dynamic>> rows,
  ) => SqliteHistorySummaries.read(
    db,
    scope.origin,
    scope.principal,
    scope.server,
    scope.channel,
    rows.map((r) => r['id']),
  );

  @override
  Future<void> saveSummaries(
    MessageHistoryScope scope,
    Map<String, dynamic> summaries,
  ) => _run(() async {
    if (await _authorized(scope) == null) return;
    await db.transaction(
      () => SqliteHistorySummaries.write(db, scope, summaries),
    );
  });

  Future<void> _touchIds(MessageHistoryScope scope, List<Object?> ids) async {
    if (ids.isEmpty) return;
    final stamp = now().millisecondsSinceEpoch;
    // Repeated paints/reads do not cause a write for every cache hit.
    await db.sqlExec(
      'UPDATE raft_history_rows SET touched=? WHERE $_where AND touched<? '
      'AND message_id IN (${sqlPlaceholders(ids.length)})',
      [stamp, ...scope.key, stamp - 60000, ...ids],
    );
  }

  @override
  Future<Map<String, dynamic>> reconcilePage(
    MessageHistoryScope scope,
    Map<String, dynamic> page, {
    required int requestedRevision,
    BigInt? before,
    BigInt? after,
    bool focused = false,
  }) => _run(() async {
    final marker = await _authorized(scope);
    if (marker == null) return page;
    if (((marker['evictionRevision'] as int?) ?? 0) > requestedRevision) {
      throw const HistoryReadRetired();
    }
    final raw = page['messages'];
    if (raw is! List) return page;
    final values = [
      for (final m in raw)
        if (m is Map) Map<String, dynamic>.from(m),
    ];
    final previous = await _existing(scope, values.map((m) => '${m['id']}'));
    final merged = <Map<String, dynamic>>[];
    for (final row in values) {
      final cur = previous[row['id']];
      if (cur != null && cur.read<int>('revision') > requestedRevision) {
        if (cur.read<int>('tombstone') == 0) {
          final saved = (await decodeCacheMap(cur.read<String>('payload')))!;
          // A blanked body never outranks the server's row.
          merged.add(historyBodyDamaged(saved) ? row : saved);
        }
      } else {
        merged.add(row);
      }
    }
    final seqs = values.map((m) => BigInt.parse('${m['seq']}')).toList()
      ..sort();
    final lower = after != null
        ? after + BigInt.one
        : seqs.isEmpty
        ? BigInt.zero
        : seqs.first;
    final upper = before != null
        ? before - BigInt.one
        : focused
        ? (seqs.isEmpty ? BigInt.zero : seqs.last)
        : historyMaxSequence;
    final arrivals = await db.sqlQuery(
      'SELECT payload FROM raft_history_rows WHERE $_where AND revision>? '
      'AND tombstone=0 AND seq_key>=? AND seq_key<=? ORDER BY seq_key',
      [
        ...scope.key,
        requestedRevision,
        historySequenceKey(lower),
        historySequenceKey(upper),
      ],
    );
    final ids = merged.map((m) => m['id']).toSet();
    for (final row in await decodeWorkspaceTranslations([
      for (final r in arrivals) r.read<String>('payload'),
    ])) {
      if (!historyBodyDamaged(row) && ids.add(row['id'])) merged.add(row);
    }
    merged.sort(
      (a, b) =>
          BigInt.parse('${a['seq']}').compareTo(BigInt.parse('${b['seq']}')),
    );
    return {...page, 'messages': merged};
  });

  @override
  Future<void> acceptPage(MessageHistoryPage page) => _run(() async {
    if (page.local) return;
    await db.transaction(() async {
      final scope = page.scope;
      final deniedAt = await _denial(scope);
      if (deniedAt > page.revision) return;
      final existing = await _marker(scope);
      if (((existing?['evictionRevision'] as int?) ?? 0) > page.revision) {
        return;
      }
      if (existing != null &&
          (existing['authority'] != scope.authority ||
              ((existing['permissionFloor'] as int?) ?? 0) > page.revision)) {
        return;
      }
      // Validate the payload before creating/updating scope or clearing denials.
      final remote = page.remotePage ?? page;
      final raw = remote['messages'];
      if (raw is! List) return;
      final rows = [
        for (final m in raw)
          if (m is Map &&
              _valid(Map<String, dynamic>.from(m), scope.channel) != null)
            Map<String, dynamic>.from(m),
      ];
      if (rows.length != raw.length) return;
      final marker = await _scope(scope, create: true);
      await db.sqlExec(
        'DELETE FROM workspace_cache WHERE $historyServerWhere '
        'AND kind=? AND id IN (?,?)',
        [
          scope.origin,
          scope.principal,
          scope.server,
          denialKind,
          scope.channel,
          scope.parentChannel,
        ],
      );
      final revision = await _revision(scope, advance: true);
      final seqs = rows.map((m) => BigInt.parse('${m['seq']}')).toList()
        ..sort();
      final limited = remote['historyLimited'] == true;
      final isTail = !page.focused && page.before == null && page.after == null;
      final exhausted =
          !limited &&
          (page.focused
              ? remote['hasOlder'] == false
              : rows.length < page.limit);
      final lower = page.after != null
          ? page.after! + BigInt.one
          : exhausted || seqs.isEmpty
          ? BigInt.zero
          : seqs.first;
      final upper = page.before != null
          ? page.before! - BigInt.one
          : seqs.isEmpty
          ? BigInt.zero
          : seqs.last;
      final forwardExhausted =
          !page.focused &&
          page.before == null &&
          page.after != null &&
          exhausted &&
          remote['hasNewer'] != true;
      final deleteUpper = isTail || forwardExhausted
          ? historyMaxSequence
          : upper;
      final localRange = limited
          ? const <QueryRow>[]
          : await db.sqlQuery(
              'SELECT payload FROM raft_history_rows WHERE $_where '
              'AND tombstone=0 AND seq_key>=? AND seq_key<=? ORDER BY seq_key LIMIT ?',
              [
                ...scope.key,
                historySequenceKey(lower),
                historySequenceKey(deleteUpper),
                rows.length + 1,
              ],
            );
      final localBodies = await decodeWorkspaceTranslations([
        for (final r in localRange) r.read<String>('payload'),
      ]);
      final unchanged =
          !limited &&
          HistoryRangeDigest(rows).matches(HistoryRangeDigest(localBodies));
      if (limited) {
        await db.sqlExec(
          'DELETE FROM raft_history_rows WHERE $_where',
          scope.key,
        );
        await db.sqlExec(
          'DELETE FROM raft_history_ranges WHERE $_where',
          scope.key,
        );
      } else if (!unchanged) {
        final ids = [for (final m in rows) m['id'] as String];
        final except = ids.isEmpty
            ? ''
            : ' AND message_id NOT IN (${sqlPlaceholders(ids.length)})';
        await db.sqlExec(
          "UPDATE raft_history_rows SET tombstone=1,revision=?,payload='{}',byte_size=0 "
          "WHERE $_where AND seq_key>=? AND seq_key<=? AND revision<=?$except",
          [
            revision,
            ...scope.key,
            historySequenceKey(lower),
            historySequenceKey(deleteUpper),
            page.revision,
            ...ids,
          ],
        );
      }
      if (!unchanged) {
        await _put(
          scope,
          rows,
          revision,
          maximumPreviousRevision: limited ? null : page.revision,
          complete: true,
        );
        await HistoryShadows(db).refresh(scope);
      }
      // The page is authoritative for parents it carries; absent field on older
      // servers says nothing either way.
      final wireSummaries = remote['threadSummariesByParentMessageId'];
      if (wireSummaries is Map && scope.parentMessage == null) {
        await SqliteHistorySummaries.write(
          db,
          scope,
          wireSummaries,
          absent: [for (final r in rows) r['id'] as String],
        );
      }
      if (lower <= upper) {
        await _range(
          scope,
          historySequenceKey(lower),
          historySequenceKey(upper),
        );
      }
      String? forwardTail;
      if (forwardExhausted) {
        final top = await db.sqlFirst(
          'SELECT seq_key FROM raft_history_rows WHERE $_where AND tombstone=0 '
          'ORDER BY seq_key DESC LIMIT 1',
          scope.key,
        );
        forwardTail = top == null
            ? '0'
            : '${BigInt.parse(top.read<String>('seq_key'))}';
      }
      final prevFloor = (marker?['permissionFloor'] as int?) ?? 0;
      final stamp = now().millisecondsSinceEpoch;
      await _setMarker(scope, {
        ...?marker,
        'permissionFloor': deniedAt > prevFloor ? deniedAt : prevFloor,
        'historyLimited': limited,
        if (isTail) ...{
          'tailSequence': seqs.isEmpty ? '0' : '${seqs.last}',
          'windowKind': 'tail',
          'tailFloor': null,
        },
        'tailSequence': ?forwardTail,
        if (page.focused && marker?['tailSequence'] == null)
          'windowKind': 'context',
        'knownEmpty': isTail && rows.isEmpty,
        'verified': stamp,
      });
      await db.sqlExec(
        'INSERT INTO raft_history_checks ($_cols,request,verified) VALUES(?,?,?,?,?,?) '
        'ON CONFLICT(origin,principal,server,channel,request) '
        'DO UPDATE SET verified=excluded.verified',
        [...scope.key, page.queryKey, stamp],
      );
    });
  });

  @override
  Future<void> importWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    Map<String, dynamic> snapshot,
  ) => _run(() => _importWindow(origin, principal, server, kind, id, snapshot));

  Future<bool> _importWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    Map<String, dynamic> snapshot, {
    bool migration = false,
  }) async {
    final channel = kind == 'thread-window' ? snapshot['threadChannelId'] : id;
    final authority = snapshot['authority'],
        parent = snapshot['parentChannelId'];
    final raw = snapshot['messages'];
    if (channel is! String ||
        authority is! String ||
        parent is! String ||
        raw is! List ||
        snapshot['windowKind'] != 'tail' ||
        snapshot['version'] != 1 ||
        kind == 'window' && parent != channel ||
        raw.any(
          (r) =>
              r is! Map ||
              r.keys.any((k) => k is! String) ||
              _valid(Map<String, dynamic>.from(r), channel) == null,
        )) {
      return false;
    }
    final scope = _probe(
      origin,
      principal,
      server,
      channel,
      parent: parent,
      auth: authority,
      msg: kind == 'thread-window' ? id : null,
    );
    final existing = await _marker(scope);
    if (await _denial(scope) >= 0 ||
        existing != null && (migration || existing['authority'] != authority)) {
      return false;
    }
    await db.transaction(() async {
      final marker = await _scope(scope, create: true);
      await _put(
        scope,
        [
          for (final m in raw)
            if (m is Map) Map<String, dynamic>.from(m),
        ],
        await _revision(scope, advance: true),
        onlyNew: true,
      );
      if (kind == 'window') {
        for (final held in [
          marker?['threadSummaries'],
          snapshot['threadSummaries'],
        ]) {
          if (held is Map) await SqliteHistorySummaries.write(db, scope, held);
        }
      }
      await _setMarker(
        scope,
        {
          ...?marker,
          ...snapshot,
          'messages': <dynamic>[],
          'windowSize': raw.length.clamp(50, 500),
          'channelId': channel,
          if (kind == 'thread-window') 'parentMessageId': id,
        }..remove('threadSummaries'),
      );
    });
    return true;
  }

  /// Rollback snapshot keeps its 500-row bound and legacy window-count policy.
  Future<void> writeWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    dynamic value,
  ) => _run(() async {
    if (value is Map) {
      final snapshot = Map<String, dynamic>.from(value);
      final channel = kind == 'thread-window'
          ? snapshot['threadChannelId']
          : id;
      final parent = snapshot['parentChannelId'];
      if (channel is String && parent is String) {
        final probe = _probe(
          origin,
          principal,
          server,
          channel,
          parent: parent,
          auth: '${snapshot['authority']}',
        );
        final marker = await _marker(probe);
        if (await _denial(probe) >= 0 ||
            marker != null && marker['authority'] != snapshot['authority']) {
          return;
        }
      }
      final indexed = await _importWindow(
        origin,
        principal,
        server,
        kind,
        id,
        snapshot,
      );
      final rows = snapshot['messages'];
      if (indexed && rows is List && rows.length > 500) {
        value = {
          ...snapshot,
          'messages': rows.skip(rows.length - 500).toList(),
        };
      }
    }
    if (value == null) {
      await writeLegacy(origin, principal, server, kind, id, value);
    } else {
      await db.transaction(() async {
        await db.sqlExec(
          'INSERT INTO raft_history_compat_write VALUES(?,?,?)',
          [origin, principal, server],
        );
        await writeLegacy(origin, principal, server, kind, id, value);
        await db.sqlExec(
          'DELETE FROM raft_history_compat_write WHERE $historyServerWhere',
          [origin, principal, server],
        );
      });
    }
  });

  @override
  Future<Map<String, dynamic>?> readWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) => _run(() async {
    _scheduleMigration(_probe(origin, principal, server, id));
    var damaged = false;
    Future<Map<String, dynamic>?> markerWindow() async {
      final records = await db.sqlQuery(
        "SELECT payload FROM workspace_cache WHERE $historyServerWhere AND kind=? "
        "AND ${kind == 'window' ? 'id=?' : "json_extract(payload,'\$.parentMessageId')=?"}",
        [origin, principal, server, markerKind, id],
      );
      if (records.length != 1) return null;
      final marker = (await decodeCacheMap(
        records.single.read<String>('payload'),
      ))!;
      final scope = _probe(
        origin,
        principal,
        server,
        marker['channelId'] as String,
        parent: marker['parentChannelId'] as String,
        auth: marker['authority'] as String,
      );
      final local = await _readPage(
        scope,
        limit: (marker['windowSize'] as int?) ?? 50,
        damaged: () => damaged = true,
      );
      return local == null
          ? null
          : {
              ...marker,
              'messages': local.rows,
              'hasMore': local.hasMore,
              'historyLimited': local.historyLimited,
              'threadSummaries': {
                if (marker['threadSummaries'] case final Map old)
                  ...Map<String, dynamic>.from(old),
                ...local.summaries,
              },
            };
    }

    final present = await markerWindow();
    if (present != null) return present;
    // Blanked rows are a cache miss; the rollback snapshot must not stand in.
    if (damaged) return null;
    final legacy = await readLegacy(origin, principal, server, kind, id);
    if (legacy is! Map) return null;
    if (legacy['messages'] case final List held
        when historyAnyBodyDamaged(held)) {
      return null;
    }
    final channel = kind == 'thread-window' ? legacy['threadChannelId'] : id;
    final parent = legacy['parentChannelId'];
    if (channel is! String || parent is! String) {
      return Map<String, dynamic>.from(legacy);
    }
    final scope = _probe(
      origin,
      principal,
      server,
      channel,
      parent: parent,
      auth: '${legacy['authority']}',
    );
    if (await _denial(scope) >= 0) return null;
    await _importWindow(
      origin,
      principal,
      server,
      kind,
      id,
      Map<String, dynamic>.from(legacy),
      migration: true,
    );
    return await markerWindow() ?? Map<String, dynamic>.from(legacy);
  });

  /// Single SELECT on a read executor; cannot observe partial writes.
  Future<CommittedHistoryWindow?> peekCommittedWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) async {
    final positionsUnchanged = _positions.unchangedGuard();
    await _ready();
    _scheduleMigration(_probe(origin, principal, server, id));
    return SqliteCommittedHistoryReads.read(
      db,
      origin,
      principal,
      server,
      kind,
      id,
      positionsUnchanged: positionsUnchanged,
    );
  }

  /// Retain IDs only while queued. LRU maintenance must not delay first paint.
  void touchCommittedWindow(
    MessageHistoryScope scope,
    List<String> ids, {
    required bool Function() current,
  }) {
    if (ids.isEmpty || _closed) return;
    unawaited(
      order(() async {
        if (!_closed && current()) await _touchIds(scope, ids);
      }).catchError((Object _) {
        // Best-effort LRU; the read is already accepted.
      }),
    );
  }
}
