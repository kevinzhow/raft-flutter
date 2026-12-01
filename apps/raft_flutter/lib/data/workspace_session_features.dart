import 'package:raft_sync/raft_sync.dart';

import 'workspace_domain_ports.dart';
import 'workspace_session_bindings.dart';
import 'workspace_session_context.dart';

class WorkspaceSessionFeatures {
  WorkspaceSessionFeatures({
    required this.context,
    required this.transport,
    required this.directory,
    required this.messages,
  });
  final WorkspaceSessionContext context;
  final WorkspaceTransportPort transport;
  final WorkspaceSessionChannels directory;
  final WorkspaceSessionMessages messages;
  String syncIdentity() => context.syncIdentity();
  ThreadRepliesSync get threadRepliesSync => messages.threadRepliesSync;
  NotificationPrefsSync get notificationPrefsSync =>
      directory.notificationPrefsSync;
  void ensureSyncIdentity() {
    final next = syncIdentity();
    if (messages.replyIdentity == next) return;
    final hadIdentity = messages.replyIdentity != null;
    messages.assignReplyIdentity(next);
    threadRepliesSync.reset();
    notificationPrefsSync.reset();
    if (hadIdentity) messages.clearReplySummaries();
  }

  Future<void> refreshMessageSyncFlag() async => ensureSyncIdentity();
}
