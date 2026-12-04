import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

enum ActivityAnswerStatus { loading, loaded, failed }

typedef ActivityAnswerOutcome = ({String state, String? byName});

/// The mounted Activity filter and its own list. Only this page evaluates the
/// flag. Server rows stop counting as soon as they end or pass their deadline.
class ActivityToAnswerState {
  static const _linger = Duration(seconds: 2);
  static const _maxTimerDelay = Duration(milliseconds: 2147483647);

  (WorkspaceController, String)? _authority;
  int _read = 0, _selection = 0;
  Timer? _refresh, _lifecycle;
  final _ending = <String, ({ActivityAnswerOutcome outcome, DateTime until})>{};

  // Only the in-flight read can return a row that ended before it settled.
  Set<String>? _endedDuringRead;

  bool enabled = false;
  bool chosen = false;
  bool get showing => enabled && chosen;
  int count = 0;
  ActivityAnswerStatus status = ActivityAnswerStatus.loading;
  List<Map<String, dynamic>> items = const [];

  ActivityAnswerOutcome? outcomeFor(String id) => _ending[id]?.outcome;

  void bind(
    WorkspaceController workspace,
    String scope,
    bool Function() accepts,
    VoidCallback changed,
  ) {
    final authority = (workspace, scope);
    if (_authority == authority) return;
    dispose();
    _authority = authority;
    final server = workspace.server?.id;
    final client = workspace.client;
    if (server == null || client.serverId != server || client.user == null) {
      return;
    }
    bool current() => _authority == authority && accepts();
    const key = RaftFeatureFlags.toAnswerList;
    unawaited(
      evaluateServerRollouts(
        client,
        server: server,
        keys: () => const [key],
        isCurrent: current,
        accept: (result) {
          enabled = result[key] == true;
          if (enabled) unawaited(load(workspace, current, changed));
        },
      ),
    );
  }

  Future<void> load(
    WorkspaceController workspace,
    bool Function() accepts,
    VoidCallback changed,
  ) async {
    if (!enabled || !accepts()) return;
    _cancelRefresh();
    final ticket = ++_read;
    final endedDuringRead = _endedDuringRead = <String>{};
    if (status != ActivityAnswerStatus.loaded) {
      status = ActivityAnswerStatus.loading;
      changed();
    }
    bool current() => ticket == _read && accepts();
    try {
      // A replaced permission scope needs its own response, including when
      // the Activity presentation borrows another workspace's query lane.
      final reply = await RaftClient.runFresh(
        () => workspace.client.get('/actions/to-answer'),
      );
      if (!current()) return;
      if (reply case {'count': final int total, 'items': final List rows}) {
        _acceptRows(rows, total, endedDuringRead);
        status = ActivityAnswerStatus.loaded;
      } else {
        throw const FormatException('Invalid To answer response');
      }
    } catch (_) {
      if (!current() || status == ActivityAnswerStatus.loaded) return;
      status = ActivityAnswerStatus.failed;
    } finally {
      if (identical(_endedDuringRead, endedDuringRead)) _endedDuringRead = null;
    }
    if (status == ActivityAnswerStatus.loaded) {
      _scheduleLifecycle(accepts, changed);
    } else {
      changed();
    }
  }

  void _acceptRows(List rows, int total, Set<String> endedDuringRead) {
    var waiting = total;
    final next = <Map<String, dynamic>>[];
    for (final row in rows.whereType<Map<String, dynamic>>()) {
      if ((row['messageId'], row['conversation'])
          case (final String message, {'id': final String id})
          when message.isNotEmpty && id.isNotEmpty) {
        if (endedDuringRead.contains(message) || _ending.containsKey(message)) {
          waiting--;
        } else {
          next.add({...row, 'lastMessageAt': row['createdAt']});
        }
      }
    }
    // A fresh response can omit the ended card before its label has lingered.
    next.addAll(items.where((row) => _ending.containsKey(row['messageId'])));
    items = next;
    count = max(0, waiting);
  }

  void receiveEvent(
    RaftEvent event,
    WorkspaceController workspace,
    bool Function() accepts,
    VoidCallback changed,
  ) {
    if (!enabled || !accepts()) return;
    final payload = event.payload;
    if (payload
        case {
          'serverId': final String server,
          'messageId': final String id,
          'change': 'ended',
          'state': final String state,
        }
        when event.name == 'to-answer:changed' &&
            server == workspace.client.serverId) {
      if (_ending.containsKey(id) ||
          !items.any((row) => row['messageId'] == id)) {
        return;
      }
      final byName = switch (payload) {
        {'byName': final String name} when name.isNotEmpty => name,
        _ => null,
      };
      _end(id, (state: state, byName: byName), sourceTimeNow());
      _scheduleLifecycle(accepts, changed);
      return;
    }
    if (!_refreshes(event, workspace)) return;
    // The HTTP response decides which cards remain. Retire any earlier read
    // now so its response cannot replace the list during the debounce.
    _read++;
    _cancelRefresh();
    _refresh = Timer(const Duration(milliseconds: 500), () {
      _refresh = null;
      unawaited(load(workspace, accepts, changed));
    });
  }

  bool _refreshes(RaftEvent event, WorkspaceController workspace) {
    if (event.name == 'rooms:joined') {
      final owner = workspace.presentationSource ?? workspace;
      return owner.services.liveConnection?.isRoomRejoin(event) == true;
    }
    if (event.name != 'to-answer:changed') return false;
    return switch (event.payload) {
      {
        'serverId': final String server,
        'messageId': String(),
        'change': 'opened',
      } =>
        server == workspace.client.serverId,
      _ => false,
    };
  }

  void _end(String id, ActivityAnswerOutcome outcome, DateTime now) {
    _ending[id] = (outcome: outcome, until: now.add(_linger));
    _endedDuringRead?.add(id);
    count = max(0, count - 1);
  }

  void _scheduleLifecycle(bool Function() accepts, VoidCallback changed) {
    _lifecycle?.cancel();
    _lifecycle = null;
    if (!enabled || !accepts()) return;
    final now = sourceTimeNow();
    final removed = <String>{};
    DateTime? next;
    for (final row in items) {
      final id = row['messageId'] as String;
      final ending = _ending[id];
      final expiresAt = row['expiresAt'];
      var deadline =
          ending?.until ??
          (expiresAt is String ? DateTime.tryParse(expiresAt) : null);
      if (deadline == null) continue;
      if (!deadline.isAfter(now)) {
        if (ending != null) {
          _ending.remove(id);
          removed.add(id);
          continue;
        }
        _end(id, (state: 'expired', byName: null), now);
        deadline = now.add(_linger);
      }
      if (next == null || deadline.isBefore(next)) next = deadline;
    }
    if (removed.isNotEmpty) {
      items = items
          .where((row) => !removed.contains(row['messageId']))
          .toList();
    }
    if (next != null) {
      final delay = next.difference(now);
      _lifecycle = Timer(
        delay > _maxTimerDelay ? _maxTimerDelay : delay,
        () => _scheduleLifecycle(accepts, changed),
      );
    }
    changed();
  }

  void _cancelRefresh() {
    _refresh?.cancel();
    _refresh = null;
  }

  void dispose() {
    _authority = null;
    _read++;
    _selection++;
    _cancelRefresh();
    _lifecycle?.cancel();
    _lifecycle = null;
    _ending.clear();
    _endedDuringRead = null;
    enabled = false;
    count = 0;
    items = const [];
    status = ActivityAnswerStatus.loading;
  }

  void choose(bool value) {
    if (chosen == value) return;
    chosen = value;
    _selection++;
  }

  int select() => ++_selection;

  bool acceptsSelection(int ticket, Map<String, dynamic> row) {
    if (!showing || ticket != _selection) return false;
    final conversation = row['conversation'] as Map;
    // A list refresh can replace the DTO while the same card is still shown.
    return items.any((item) {
      final current = item['conversation'] as Map;
      return item['messageId'] == row['messageId'] &&
          current['id'] == conversation['id'] &&
          current['type'] == conversation['type'];
    });
  }
}
