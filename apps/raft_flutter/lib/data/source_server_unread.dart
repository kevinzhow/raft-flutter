import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart' show RaftEvent;
import 'package:raft_sync/raft_sync.dart' show readNotificationPrefsUpdate;
import 'package:raft_ui/raft_ui.dart' show RaftForegroundPeriodic;

import 'activity_attention.dart';
import 'activity_object_rows.dart';
import 'rw_freshness.dart';
import 'server_summary_read_refresh.dart';
import 'workspace_controller.dart';

@immutable
class SourceServerUnread {
  const SourceServerUnread({this.activityUnreadCount, required this.pushMuted});
  final int? activityUnreadCount;
  final bool pushMuted;
}

class SourceServerUnreadStore extends ChangeNotifier {
  SourceServerUnreadStore(this.workspace) {
    _freshness.register(RwSurface.summary, refresh);
  }
  final WorkspaceController workspace;
  late final _freshness = RwFreshnessStore.acquire(workspace.client);
  String? _scope;
  int _request = 0;
  bool _disposed = false;
  Map<String, SourceServerUnread> _accepted = {};
  SourceServerUnread? operator [](String serverId) => _accepted[serverId];
  String get scope => jsonEncode([
    workspace.client.origin,
    workspace.client.generation,
    workspace.client.user?.id,
    workspace.server?.id,
    workspace.server?.string('role'),
  ]);
  void synchronize() {
    if (_scope == scope) return;
    _scope = scope;
    ++_request;
    _accepted = {};
  }

  DateTime? _startedAt;
  int _reading = 0;
  Future<void>? _inFlight;
  String? _inFlightScope;

  static const sweepInterval = Duration(minutes: 2);
  RaftForegroundPeriodic? _sweep;
  StreamSubscription<RaftEvent>? _prefsEvents;
  late final _afterRead = ServerSummaryReadRefresh(() => unawaited(refresh()));

  void _keepFresh() {
    if (_disposed) return;
    _sweep ??= RaftForegroundPeriodic(
      sweepInterval,
      () => unawaited(refresh()),
    );
    _prefsEvents ??= workspace.client.events.listen((event) {
      if (objectActivityChangedServer(event) != null) {
        return unawaited(refresh());
      }
      if (event.name == 'read_state:updated' &&
              ServerSummaryReadRefresh.acceptsSingle(event.payload) ||
          event.name == 'read_state:updated_bulk') {
        return _afterRead.afterRead();
      }
      if (event.name != 'notification_prefs:updated') return;
      final update = readNotificationPrefsUpdate(event.payload);
      if (update != null && update['type'] == 'server') unawaited(refresh());
    });
  }

  @visibleForTesting
  static DateTime Function() clock = DateTime.now;
  static const freshness = Duration(seconds: 5);

  Future<void> refreshOnResume() {
    final at = _startedAt;
    if (_disposed ||
        _reading > 0 ||
        at != null && clock().difference(at) < freshness) {
      return Future.value();
    }
    return refresh();
  }

  Future<void> refresh() {
    synchronize();
    _keepFresh();
    final pending = _inFlight;
    if (pending != null && _inFlightScope == _scope) return pending;
    _inFlightScope = _scope;
    final read = _inFlight = _read();
    unawaited(
      read.whenComplete(() {
        if (identical(_inFlight, read)) _inFlight = null;
      }),
    );
    return read;
  }

  Future<void> _read() async {
    final authority = _scope, ticket = ++_request;
    _startedAt = clock();
    _reading++;
    try {
      final response = await workspace.query('/servers/unread-summary');
      if (_disposed || authority != scope || ticket != _request) return;
      final next = <String, SourceServerUnread>{};
      if (response is List) {
        for (final row in response) {
          if (row is! Map ||
              row['serverId'] is! String ||
              (row['serverId'] as String).isEmpty ||
              !_sourceNumber(row['unreadCount']).isFinite) {
            continue;
          }
          next[row['serverId']] = SourceServerUnread(
            activityUnreadCount: activitySummaryCount(row),
            pushMuted: row['serverPushMuted'] == true,
          );
        }
      }
      _accepted = next;
      notifyListeners();
    } catch (_) {
    } finally {
      _reading--;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _freshness
      ..unregister(RwSurface.summary, refresh)
      ..release();
    ++_request;
    _sweep?.dispose();
    unawaited(_prefsEvents?.cancel());
    _afterRead.dispose();
    super.dispose();
  }
}

num _sourceNumber(Object? value) => switch (value) {
  null => 0,
  num v => v,
  bool v => v ? 1 : 0,
  String v when v.trim().isEmpty => 0,
  String v => num.tryParse(v.trim()) ?? double.nan,
  _ => double.nan,
};
