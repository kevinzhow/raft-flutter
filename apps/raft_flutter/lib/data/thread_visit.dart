import 'workspace_message_windows.dart';
import 'workspace_messages.dart';

abstract final class ThreadVisit {
  static MessageWindowRequest request(
    WorkspaceMessages m,
    String parentChannelId,
  ) {
    final navigationWindow = m.presentation.navigationRevision,
        requestAuthority = m.replyToken(parentChannelId),
        messageAuthority = m.threadResourceAuthority(parentChannelId);
    return m.messageWindows.request(
      thread: true,
      allowed: () =>
          navigationWindow == m.presentation.navigationRevision &&
          requestAuthority == m.replyToken(parentChannelId) &&
          (messageAuthority == null ||
              messageAuthority == m.threadResourceAuthority(parentChannelId)) &&
          !m.session.revocations.revokedChannels.contains(parentChannelId) &&
          !m.session.revocations.revokedChannels.contains(
            m.state.threadChannelId,
          ) &&
          m.context.can(
            'viewChannel',
            resource: m.threadChannelResource(parentChannelId),
          ),
    );
  }

  static void renew(WorkspaceMessages m) {
    final identity = m.state.threadIdentity;
    if (identity == null || m.state.threadVisit == null) return;
    m.state.threadVisit = request(m, identity.parentChannelId);
  }
}
