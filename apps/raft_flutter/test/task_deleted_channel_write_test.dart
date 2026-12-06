// A task whose channel is gone (deleted, or this account removed from it)
// is in neither the channel nor the DM list. Nothing on it is writable: a
// person with deleteAnyTask may only close it out (cleanup) once its history
// is in, and nobody else may change it. Web's "a row not loaded is left to
// the server" (taskChannelWrite.ts) is for a row still loading, which the
// task surface gates on its own (`parentReady`).
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/task_surface_controller.dart';

import 'message_presentation_test.dart' as messages;
import 'task_surface_test.dart' as details;

void main() {
  for (final role in ['member', 'owner', 'guest']) {
    test('a $role cannot write a task whose channel is gone', () async {
      final (w, _) = await messages.fixture(role);
      addTearDown(w.dispose);
      final owner = TaskSurfaceController(
        parent: w,
        row: {
          ...details.modernTask,
          'channelId': 'c-gone',
          'channelName': 'gone',
        },
        valid: () => true,
      );
      addTearDown(owner.dispose);
      expect(owner.parentChannel, isNull);
      expect(owner.cleanup, role != 'guest');
      expect(owner.joined, isFalse);
      expect(owner.writable, isFalse);
      expect(owner.canAmend, isFalse);
      expect(owner.canAssign, isFalse);
      // History still loading: no status change for anyone.
      expect(owner.canStatus, isFalse);
      owner
        ..loading = false
        ..historyLoading = false;
      // Then only deleteAnyTask closes it out, and nothing else opens up.
      expect(owner.canStatus, role == 'owner');
      expect(owner.canCleanupDelete, role == 'owner');
      expect(owner.canAssign, isFalse);
      expect(owner.canAmend, isFalse);
      expect(owner.writable, isFalse);
    });
  }
}
