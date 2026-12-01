import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show RaftChannel;
import 'package:raft_ui/raft_ui.dart';

import '../data/activity_object_rows.dart';
import '../data/object_activity_api.dart';
import '../data/source_read_all_transport.dart';
import '../data/workspace_controller.dart';
import 'resource_filters.dart' show activityMutation;

Map<String, dynamic>? swipeDoneCommitItem(
  Map<String, dynamic> swiped,
  Map<String, dynamic>? current,
) {
  if (current == null) return swiped;
  if (current['kind'] == 'mention_action' ||
      swiped['kind'] == 'mention_action') {
    return current;
  }
  if (isActivityObjectRow(current) || isActivityObjectRow(swiped)) {
    return isActivityObjectRow(current) &&
            isActivityObjectRow(swiped) &&
            current['doneFrontierSeq'] == swiped['doneFrontierSeq']
        ? current
        : null;
  }
  final moved =
      current['latestActivitySeq'] != swiped['latestActivitySeq'] ||
      current['doneFrontierSeq'] != swiped['doneFrontierSeq'];
  return moved ? null : current;
}

class ActivityUndoDeps {
  const ActivityUndoDeps({
    required this.w,
    required this.context,
    required this.key,
    required this.listed,
    required this.mountedAction,
    required this.accepts,
  });
  final WorkspaceController w;

  final BuildContext? Function() context;

  final String? Function(Map<String, dynamic> row) key;

  final Map<String, dynamic>? Function(String key) listed;

  final bool Function() accepts;

  final Future<void> Function(Map<String, dynamic> row, String action)
  mountedAction;
}

class _Pending {
  _Pending(this.action, this.row, this.key, this.serverId);
  final String action;
  final Map<String, dynamic> row;
  final String key;
  final String? serverId;
  RaftToastHandle? handle;
  bool settled = false;
}

class ActivityUndo extends ChangeNotifier with WidgetsBindingObserver {
  ActivityUndo(this.deps) {
    WidgetsBinding.instance.addObserver(this);
  }
  final ActivityUndoDeps deps;

  _Pending? _pending;
  final _unfollowed = <String>{};
  bool _disposed = false;

  bool hides(String? key) =>
      key != null &&
      (_unfollowed.contains(key) ||
          (_pending?.key == key && !_pending!.settled));

  bool get hasPending => _pending != null;
  bool get hasHidden => _pending != null || _unfollowed.isNotEmpty;

  void done(Map<String, dynamic> row) =>
      _wait('done', row, 'Marked as done', {});

  void unfollow(Map<String, dynamic> row, String conversation) => _wait(
    'unfollow',
    row,
    'Unfollowed thread in {conversation}',
    {'conversation': conversation},
  );

  void _wait(
    String action,
    Map<String, dynamic> row,
    String title,
    Map<String, Object?> args,
  ) {
    final key = deps.key(row);
    if (key == null) return;
    flush();
    final pending = _Pending(action, row, key, deps.w.server?.id);
    _pending = pending;
    notifyListeners();
    final context = deps.context();
    final handle = context == null
        ? null
        : showRaftToastHandle(
            context,
            args.isEmpty ? title : raftFormat(context, title, args),
            tone: RaftToastRecipeTone.success,
            actionLabel: 'Undo',
            onAction: () => _settle(pending, write: false),
            onClose: (reason) {
              if (reason != RaftToastCloseReason.action) {
                _settle(pending, write: true);
              }
            },
          );
    if (handle == null) {
      _settle(pending, write: true);
      return;
    }
    pending.handle = handle;
  }

  void _settle(_Pending pending, {required bool write, bool notify = true}) {
    if (pending.settled) return;
    pending.settled = true;
    if (identical(_pending, pending)) _pending = null;
    if (!write) {
      if (notify && !_disposed) notifyListeners();
      return;
    }
    if (pending.action == 'unfollow') {
      unawaited(_commitUnfollow(pending));
    } else {
      unawaited(_commitDone(pending));
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _commitDone(_Pending pending) async {
    final current = _disposed ? null : deps.listed(pending.key);
    final row = swipeDoneCommitItem(pending.row, current);
    if (row == null) return;
    try {
      if (current != null &&
          deps.context() != null &&
          deps.accepts() &&
          pending.serverId == deps.w.server?.id) {
        await deps.mountedAction(current, 'done');
      } else {
        await _writeDone(row, pending.serverId);
      }
    } catch (_) {}
  }

  Future<void> _commitUnfollow(_Pending pending) async {
    _unfollowed.add(pending.key);
    final current = _disposed ? null : deps.listed(pending.key);
    try {
      if (current != null &&
          deps.context() != null &&
          deps.accepts() &&
          pending.serverId == deps.w.server?.id) {
        await deps.mountedAction(current, 'unfollow');
        if (deps.listed(pending.key)?['isFollowing'] != false) {
          _unfollowed.remove(pending.key);
        }
      } else {
        await _writeUnfollow(pending.row, pending.serverId);
      }
    } catch (_) {
      _unfollowed.remove(pending.key);
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _post(String path, Object? data, String? serverId) =>
      serverId == null || serverId == deps.w.server?.id
      ? deps.w.client.post(path, data: data)
      : deps.w.client.postForServer(serverId, path, data: data);

  Future<void> _writeDone(Map<String, dynamic> row, String? serverId) async {
    if (isActivityObjectRow(row)) {
      return ObjectActivityApi(deps.w.client).done(row, serverId: serverId);
    }
    final mutation = activityMutation(row, 'done');
    if (mutation == null) return;
    await _post(mutation.path, mutation.data, serverId);
    if (row['kind'] == 'thread') {
      final id = row['threadChannelId'];
      if (id is String) {
        unawaited(
          SourceReadAllTransport.of(deps.w.client)
              .threadDone(
                id,
                identity: SourceReadAllIdentity.capture(deps.w.client),
              )
              .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
        );
      }
    }
  }

  Future<void> _writeUnfollow(
    Map<String, dynamic> row,
    String? serverId,
  ) async {
    final mutation = activityMutation(row, 'unfollow');
    if (mutation != null) await _post(mutation.path, mutation.data, serverId);
  }

  void reconcile() {
    final pending = _pending;
    if (pending == null || pending.action != 'done') return;
    final current = deps.listed(pending.key);
    if (current != null && swipeDoneCommitItem(pending.row, current) == null) {
      _cancel(pending);
    }
  }

  void _cancel(_Pending pending) {
    _settle(pending, write: false, notify: false);
    _dismissLater(pending.handle);
  }

  void flush() {
    final pending = _pending;
    if (pending == null) return;
    _settle(pending, write: true);
    _dismissLater(pending.handle);
  }

  void _dismissLater(RaftToastHandle? handle) {
    if (handle == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => handle.dismiss());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      flush();
    }
  }

  Future<void> mute(
    Map<String, dynamic> row,
    RaftChannel channel,
    String conversation, {
    required bool muted,
    bool withToast = false,
  }) async {
    flush();
    final server = deps.w.server?.id;
    final saving = _setMute(channel.id, muted);
    final context = deps.context();
    if (!withToast || !muted || context == null) {
      await saving;
      return;
    }
    RaftToastHandle? handle;
    handle = showRaftToastHandle(
      context,
      raftFormat(context, 'Muted activity in {conversation}', {
        'conversation': conversation,
      }),
      tone: RaftToastRecipeTone.success,
      actionLabel: 'Undo',
      onAction: () => unawaited(
        saving.then((saved) {
          if (!saved || deps.w.server?.id != server) return;
          final now = deps.w.channelById(channel.id);
          if (now?.flag('activityMuted') == true) {
            unawaited(_setMute(channel.id, false));
          }
        }),
      ),
    );
    if (!await saving) _dismissLater(handle);
  }

  Future<bool> _setMute(String id, bool next) async {
    final c = deps.w.channelById(id);
    if (c == null) return false;
    final previous = {
      'activityMuted': c.flag('activityMuted'),
      'muteFromSeq': c.json['muteFromSeq'],
      'prefsVersion': c.json['prefsVersion'],
    };
    deps.w.setActivityMuteState(id, {...previous, 'activityMuted': next});
    try {
      final reply = await deps.w.command(
        'PATCH',
        '/channels/$id/notification-settings',
        data: {'activityMuted': next},
      );
      if (reply is Map) {
        deps.w.setActivityMuteState(id, {
          'activityMuted': reply['activityMuted'] == true,
          'muteFromSeq': reply['muteFromSeq'],
          'prefsVersion': reply['prefsVersion'],
        });
      }
      return true;
    } catch (_) {
      final held = deps.w.channelById(id);
      if (held != null &&
          held.flag('activityMuted') == next &&
          held.json['prefsVersion'] == previous['prefsVersion']) {
        deps.w.setActivityMuteState(id, previous);
        final context = deps.context();
        if (context != null && context.mounted) {
          showRaftToast(
            context,
            next
                ? 'Failed to mute Activity for this conversation.'
                : 'Failed to unmute Activity for this conversation.',
          );
        }
      }
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    flush();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
