import 'workspace_messages.dart';

abstract final class ThreadRooms {
  static void join(WorkspaceMessages m) {
    final client = m.transport.client;
    for (final id in [m.state.threadChannelId, m.threadParentChannelId]) {
      if (id != null) client.joinChannel(id);
    }
  }

  static void leave(WorkspaceMessages m) {
    final id = m.state.threadChannelId;
    if (id != null) m.transport.client.leaveChannel(id);
  }
}
