import 'package:raft_client/raft_client.dart';

import 'message_history.dart';
import 'message_history_pages.dart';
import 'message_window_snapshot.dart';
import 'workspace_message_windows.dart' show MessageWindowRequest;
import 'thread_rooms.dart';
import 'workspace_messages.dart';

String taskConversationKey(String taskId) => 'task:$taskId';

Future<void> authorizeTaskConversation(
  RaftClient client, {
  required String conversationId,
  required String serverId,
  required String taskId,
  required String parentChannelId,
  required bool Function() current,
  Map? channelDetail,
}) async {
  final detail =
      channelDetail ??
      await client.get('/channels/${Uri.encodeComponent(conversationId)}');
  if (!current() ||
      detail is! Map ||
      detail['id'] != conversationId ||
      detail['serverId'] != serverId ||
      detail['type'] != 'task' ||
      detail['taskId'] != taskId ||
      detail['parentChannelId'] != parentChannelId) {
    throw const RaftApiException('Unavailable task conversation.');
  }
}

void taskConversationOpened(WorkspaceMessages m) {
  m.state.threadParent = null;
  m.state.threadParentLoading = false;
  if (m.state.threadChannelId == null) {
    m.state.threadLoading = false;
    m.state.threadResolutionLoading = false;
  }
}

Future<String?> createThreadChannel(WorkspaceMessages m) async {
  final taskId = m.threadIdentity?.taskId;
  if (taskId != null) return createTaskConversation(m, taskId);
  final parentId = m.threadParentMessageId,
      parentChannelId = m.threadParentChannelId;
  if (parentId == null || parentChannelId == null) return null;
  final request = m.windowRequest(
    parentChannelId,
    thread: true,
    checkNavigation: true,
    allowed: () =>
        parentId == m.threadParentMessageId &&
        parentChannelId == m.threadParentChannelId,
  );
  final value = await m.transport.client.post(
    '/channels/$parentChannelId/threads',
    data: {'parentMessageId': parentId},
  );
  if (!request.current) {
    throw const RaftApiException('The thread changed. Try again.');
  }
  m.state.threadChannelId = value['threadChannelId'];
  ThreadRooms.join(m);
  m.context.changed();
  return m.state.threadChannelId;
}

Future<String?> createTaskConversation(
  WorkspaceMessages m,
  String taskId,
) async {
  final identity = m.threadIdentity;
  final value = await m.transport.client.post(
    '/tasks/${Uri.encodeComponent(taskId)}/conversation',
  );
  final id = value is Map ? value['conversationChannelId'] : null;
  if (id is! String || id.isEmpty) {
    throw const RaftApiException(
      'Task conversation creation did not return a channel id',
    );
  }
  if (m.threadIdentity?.taskId != taskId || m.threadIdentity != identity) {
    throw const RaftApiException('The task changed. Try again.');
  }
  m.state.threadChannelId = id;
  ThreadRooms.join(m);
  m.context.changed();
  return id;
}

Future<Map<String, dynamic>?> focusedThreadReplyPage(
  WorkspaceMessages m,
  MessageWindowRequest request,
  String focusedMessageId,
) async {
  try {
    return await MessageHistoryPages.context(
      m,
      request,
      m.state.threadChannelId!,
      focusedMessageId,
      thread: true,
    );
  } on RaftApiException catch (e) {
    if (e.status != 404) rethrow;
    if (!request.current) return null;
    m.state.highlightedMessageId = null;
    if (HiddenTarget.fromError(e)
        case HiddenTarget(target: final target, sequence: final sequence?)
        when target.id == focusedMessageId) {
      const limit = 50;
      final channelId = m.state.threadChannelId!;
      final page = await MessageHistoryPages.read(
        m,
        request,
        channelId,
        thread: true,
        after: sequence,
        limit: limit,
        localFirst: false,
      );
      if (!request.current) return null;
      final wire = page is MessageHistoryPage ? page.remotePage ?? page : page;
      final rows = acceptedWindowRows(wire['messages'], channelId);
      return page
        ..['historyLimited'] = true
        ..['hasOlder'] = false
        ..['hasNewer'] = rows.length >= limit;
    }
    return null;
  }
}

Future<({Map<String, dynamic> page, bool focused})?> loadThreadReplyPage(
  WorkspaceMessages m,
  MessageWindowRequest request, {
  Map<String, dynamic>? readingPage,
  String? focusedMessageId,
}) async {
  var focused = focusedMessageId != null || readingPage != null;
  var page = readingPage;
  if (page == null && focusedMessageId != null) {
    final reply = await focusedThreadReplyPage(m, request, focusedMessageId);
    if (!request.current) return null;
    page = reply;
    focused = reply != null;
  }
  page ??= await MessageHistoryPages.read(
    m,
    request,
    m.state.threadChannelId!,
    thread: true,
  );
  if (!request.current) return null;
  return (page: page, focused: focused);
}
