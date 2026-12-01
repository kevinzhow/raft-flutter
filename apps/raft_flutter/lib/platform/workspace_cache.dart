import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/workspace_cache.dart';
import '../data/message_history.dart';
import '../data/cache_read_versions.dart';
import '../data/cached_history_window.dart';
import 'message_history.dart';
import '../data/workspace_cache_codec.dart';
import '../data/workspace_draft_index.dart';

part 'workspace_draft_index_sql.dart';

class DriftWorkspaceCache extends GeneratedDatabase
    implements
        WorkspaceCache,
        MessageHistoryProvider,
        CommittedWorkspaceCache,
        WorkspaceDraftIndex {
  DriftWorkspaceCache(
    super.executor, {
    this.windowRetention = 120,
    this.translationRetention = 2000,
    this.historyClock,
    this.historyBudget,
    this.historyHardLimitEnabled = true,
    this.historyAvailableSpace,
    this.automaticHistoryMaintenance = true,
    this.messageHistoryEnabled = const bool.fromEnvironment(
      'RAFT_LOCAL_MESSAGE_HISTORY',
      defaultValue: true,
    ),
  });

  final DateTime Function()? historyClock;

  final int? historyBudget;
  @visibleForTesting
  final bool historyHardLimitEnabled;
  final Future<int?> Function(String)? historyAvailableSpace;
  @visibleForTesting
  final bool automaticHistoryMaintenance;
  @override
  final bool messageHistoryEnabled;

  @override
  late final SqliteMessageHistory messageHistory = SqliteMessageHistory(
    this,
    _ordered,
    readLegacy: _read,
    writeLegacy: _write,
    now: historyClock,
    historyBudget:
        historyBudget ??
        (switch (defaultTargetPlatform) {
          TargetPlatform.android || TargetPlatform.iOS => 1 << 30,
          _ => 2 << 30,
        }),
    automaticMaintenance: automaticHistoryMaintenance,
    hardLimitEnabled: historyHardLimitEnabled,
    historyAvailableSpace: historyAvailableSpace,
  );

  final int windowRetention;
  static const _windowKinds = {'window', 'thread-window'};

  final int translationRetention;
  static Future<DriftWorkspaceCache> open() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'raft'));
    await dir.create(recursive: true);
    if (Platform.isLinux) {
      final result = await Process.run('chmod', ['700', dir.path]);
      if (result.exitCode != 0) {
        throw FileSystemException(
          'Cannot protect local workspace cache',
          dir.path,
        );
      }
    }
    return DriftWorkspaceCache(
      NativeDatabase.createInBackground(
        File(p.join(dir.path, 'workspace.sqlite')),
        readPool: 1,
      ),
    );
  }

  Future<void> _operations = Future<void>.value();
  Future<void>? _closing;
  final _readVersions = CacheReadVersions();
  final _committedReads = <Future<dynamic>>{};

  Future<T> _ordered<T>(Future<T> Function() action) {
    if (_closing != null) return Future<T>.error(StateError('Cache is closed'));
    final result = _operations.then((_) => action());
    _operations = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  @override
  Future<void> close() {
    _readVersions.close();
    return _closing ??= _closeAfterOperations();
  }

  Future<void> _closeAfterOperations() async {
    messageHistory.stop();
    await _operations;
    await Future.wait([
      for (final read in _committedReads)
        read.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    ]);
    await super.close();
  }

  @override
  Future<List<Map<String, dynamic>>> readTranslations(
    String origin,
    String principal,
    String server,
  ) => _ordered(() => _readTranslations(origin, principal, server));

  @override
  Future<List<WorkspaceDraftEntry>> readDrafts(
    String origin,
    String principal,
    String server,
  ) => _ordered(() => _readWorkspaceDrafts(this, origin, principal, server));

  @override
  Future<void> writeTranslations(
    String origin,
    String principal,
    String server,
    List<Map<String, dynamic>> entries,
  ) => _ordered(() => _writeTranslations(origin, principal, server, entries));

  bool _usesHistory(String kind) =>
      messageHistoryEnabled && _windowKinds.contains(kind);

  @override
  Future<dynamic> read(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) => _usesHistory(kind)
      ? messageHistory.readWindow(origin, principal, server, kind, id)
      : _ordered(() => _read(origin, principal, server, kind, id));

  @override
  Future<dynamic> readCommittedWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) {
    if (!_usesHistory(kind)) {
      return read(origin, principal, server, kind, id);
    }
    final reading = _readCommittedWindow(origin, principal, server, kind, id);
    _committedReads.add(reading);
    reading.then<void>(
      (_) => _committedReads.remove(reading),
      onError: (Object _, StackTrace _) => _committedReads.remove(reading),
    );
    return reading;
  }

  Future<dynamic> _readCommittedWindow(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) async {
    final ticket = _readVersions.ticket;
    final current = _readVersions.validator(ticket, origin, principal, server, [
      id,
    ]);
    if (!current()) return null;
    final snapshot = await messageHistory.peekCommittedWindow(
      origin,
      principal,
      server,
      kind,
      id,
    );
    if (snapshot == null) {
      if (!current()) return null;
      final saved = await read(origin, principal, server, kind, id);
      return _readVersions.current(ticket, origin, principal, server, [
            id,
            if (saved is Map) ...[
              '${saved['channelId']}',
              '${saved['parentChannelId']}',
            ],
          ])
          ? saved
          : null;
    }
    final scope = snapshot.scope;
    final valid = _readVersions.validator(ticket, origin, principal, server, [
      scope.channel,
      scope.parentChannel,
    ]);
    if (!valid()) return null;
    messageHistory.touchCommittedWindow(scope, [
      for (final row in snapshot.value['messages'] as List)
        if (row['id'] case final String id) id,
    ], current: valid);
    return CachedHistoryWindow(
      snapshot.value,
      scope: scope,
      positionAbsent: !snapshot.hasPosition,
      positionsUnchanged: snapshot.positionsUnchanged,
      current: valid,
    );
  }

  @override
  Future<void> write(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    dynamic value,
  ) => _usesHistory(kind)
      ? messageHistory.writeWindow(origin, principal, server, kind, id, value)
      : _ordered(() => _write(origin, principal, server, kind, id, value));

  @override
  Future<void> revokeChannel(
    String origin,
    String principal,
    String server,
    String channel,
  ) {
    final complete = _readVersions.invalidateChannel(
      origin,
      principal,
      server,
      channel,
    );
    return _ordered(() => _revokeChannel(origin, principal, server, channel))
        .whenComplete(complete);
  }

  @override
  Future<void> clearAccount(String origin, String principal) {
    final complete = _readVersions.invalidateAccount(origin, principal);
    return _ordered(() => _clearAccount(origin, principal))
        .whenComplete(complete);
  }

  @override
  Future<void> revokeServer(String origin, String principal, String server) {
    final complete = _readVersions.invalidateServer(origin, principal, server);
    return _ordered(() => _revokeServer(origin, principal, server))
        .whenComplete(complete);
  }

  @override
  int get schemaVersion => 2;
  @override
  Iterable<TableInfo> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement('PRAGMA auto_vacuum=INCREMENTAL');
      await customStatement('''CREATE TABLE workspace_cache (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      kind TEXT NOT NULL, id TEXT NOT NULL, payload TEXT NOT NULL,
      PRIMARY KEY (origin, principal, server, kind, id))''');
      await _createTranslations();
    },
    onUpgrade: (_, from, to) async {
      if (from < 2) await _createTranslations();
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA secure_delete = ON');
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );
  Future<void> _createTranslations() =>
      customStatement('''CREATE TABLE IF NOT EXISTS message_translations (
      origin TEXT NOT NULL, principal TEXT NOT NULL, server TEXT NOT NULL,
      message_id TEXT NOT NULL, channel_id TEXT NOT NULL, payload TEXT NOT NULL,
      PRIMARY KEY (origin, principal, server, message_id))''');

  Future<void> _trimRetention(
    String table,
    String where,
    List<Object?> args,
    int limit,
  ) => sqlExec(
    'DELETE FROM $table WHERE $where AND rowid NOT IN '
    '(SELECT rowid FROM $table WHERE $where ORDER BY rowid DESC LIMIT ?)',
    [...args, ...args, limit],
  );

  Future<void> _deleteScopeTables(String where, List<Object?> args) async {
    await sqlExec('DELETE FROM workspace_cache WHERE $where', args);
    await sqlExec('DELETE FROM message_translations WHERE $where', args);
  }

  Future<List<Map<String, dynamic>>> _readTranslations(
    String origin,
    String principal,
    String server,
  ) async {
    final rows = await sqlQuery(
      'SELECT payload FROM message_translations WHERE $historyServerWhere '
      'ORDER BY rowid DESC LIMIT ?',
      [origin, principal, server, translationRetention],
    );
    return decodeWorkspaceTranslations([
      for (final row in rows) row.read<String>('payload'),
    ]);
  }

  Future<void> _writeTranslations(
    String origin,
    String principal,
    String server,
    List<Map<String, dynamic>> entries,
  ) async {
    if (entries.isEmpty) return;
    final payloads = await encodeWorkspaceTranslations(entries);
    await transaction(() async {
      for (var index = 0; index < entries.length; index++) {
        final entry = entries[index];
        await sqlExec(
          'INSERT OR REPLACE INTO message_translations '
          '(origin,principal,server,message_id,channel_id,payload) '
          'VALUES (?,?,?,?,?,?)',
          [
            origin,
            principal,
            server,
            '${entry['messageId']}',
            '${entry['channelId'] ?? ''}',
            payloads[index],
          ],
        );
      }
      await _trimRetention('message_translations', historyServerWhere, [
        origin,
        principal,
        server,
      ], translationRetention);
    });
  }

  Future<dynamic> _read(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) async {
    final row = await sqlFirst(
      'SELECT payload FROM workspace_cache WHERE $historyCacheWhere',
      [origin, principal, server, kind, id],
    );
    return row == null
        ? null
        : decodeWorkspaceCache(row.read<String>('payload'));
  }

  Future<void> _write(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
    dynamic value,
  ) async {
    if (value == null) {
      await sqlExec(
        '''DELETE FROM workspace_cache WHERE $historyServerWhere
           AND (kind=? OR (kind='draft-updated' AND ?='draft')) AND id=?''',
        [origin, principal, server, kind, kind, id],
      );
      return;
    }
    final payload = await encodeWorkspaceCache(value);
    await transaction(() async {
      if (kind == 'draft') {
        await _updateWorkspaceDraftTime(
          this,
          origin,
          principal,
          server,
          id,
          value,
        );
      }
      await sqlExec('DELETE FROM workspace_cache WHERE $historyCacheWhere', [
        origin,
        principal,
        server,
        kind,
        id,
      ]);
      await sqlExec(
        'INSERT INTO workspace_cache (origin,principal,server,kind,id,payload) '
        'VALUES (?,?,?,?,?,?)',
        [origin, principal, server, kind, id, payload],
      );
    });
    if (_windowKinds.contains(kind)) {
      await _trimRetention(
        'workspace_cache',
        "$historyServerWhere AND kind IN ('window','thread-window')",
        [origin, principal, server],
        windowRetention,
      );
    }
  }

  Future<void> _revokeChannel(
    String origin,
    String principal,
    String server,
    String channel,
  ) => messageHistory.revokeChannelNow(
    origin,
    principal,
    server,
    channel,
    () => _purgeLegacyChannel(origin, principal, server, channel),
  );

  Future<void> _purgeLegacyChannel(
    String origin,
    String principal,
    String server,
    String channel,
  ) async {
    await sqlExec(
      'DELETE FROM workspace_cache WHERE $historyServerWhere '
      "AND (id=? OR id=? OR json_extract(payload,'\$.channelId')=? "
      "OR json_extract(payload,'\$.parentChannelId')=? "
      "OR json_extract(payload,'\$.threadChannelId')=?)",
      [
        origin,
        principal,
        server,
        channel,
        'thread:$channel',
        channel,
        channel,
        channel,
      ],
    );
    await sqlExec(
      'DELETE FROM message_translations WHERE $historyServerWhere AND channel_id=?',
      [origin, principal, server, channel],
    );
  }

  Future<void> _clearAccount(String origin, String principal) async {
    messageHistory.cancelAccount(origin, principal);
    await _deleteScopeTables('origin=? AND principal=?', [origin, principal]);
  }

  Future<void> _revokeServer(
    String origin,
    String principal,
    String server,
  ) async {
    messageHistory.receiver.clearServer(origin, principal, server);
    await _deleteScopeTables(historyServerWhere, [origin, principal, server]);
  }
}
