import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

void showNothingUnreadToast(State owner) {
  if (!owner.mounted) return;
  showRaftToast(
    owner.context,
    'Nothing new from others here to mark unread.',
    tone: RaftToastRecipeTone.info,
  );
}
