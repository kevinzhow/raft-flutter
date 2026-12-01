import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

class ImmediateSave {
  ImmediateSave(this._changed);

  final VoidCallback _changed;
  int _sequence = 0;

  // ignore: raft_lints/avoid_imperative_notice_state -- Web useImmediateSave: cleared when the next save of the same setting starts, and only the latest save may set it; the section is remounted on server/account change.
  String? failure;
  bool saving = false;

  Future<bool> run(
    Future<void> Function() apply,
    String Function(Object error) failureMessage,
  ) async {
    final id = ++_sequence;
    saving = true;
    failure = null;
    _changed();
    try {
      await apply();
      if (id == _sequence) {
        saving = false;
        _changed();
      }
      return true;
    } catch (error) {
      if (id == _sequence) {
        saving = false;
        failure = failureMessage(error);
        _changed();
      }
      return false;
    }
  }
}

void showUndoToast(
  BuildContext context,
  WorkspaceController w, {
  required String title,
  required String serverId,
  required VoidCallback undo,
}) {
  final host = RaftToastHost.maybeOf(context);
  if (host == null) return;
  final wrongServer = raftText(
    context,
    "Not undone: you've switched to another server",
  );
  var used = false;
  host.show(
    raftText(context, title),
    tone: RaftToastRecipeTone.success,
    actionLabel: raftText(context, 'Undo'),
    onAction: () {
      if (used) return;
      used = true;
      if (w.server?.id != serverId) {
        host.show(wrongServer, tone: RaftToastRecipeTone.error);
        return;
      }
      undo();
    },
  );
}
