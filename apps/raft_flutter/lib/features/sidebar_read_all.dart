import 'dart:async';

import '../data/source_read_all_transport.dart';
import '../data/workspace_controller.dart';
import 'sidebar_thread_unread.dart';

/// (`POST /channels/:id/conversation-read-all`). The answer lists every scope it
Future<void> markConversationRead(
  WorkspaceController w,
  String channelId,
) async {
  final identity = SourceReadAllIdentity.capture(w.client);
  try {
    final receipt = await w.command(
      'POST',
      '/channels/$channelId/conversation-read-all',
    );
    if (w.services.isDisposed() || !identity.current(w.client)) return;
    final scopes = receipt is Map ? receipt['scopes'] : null;
    if (scopes is List) {
      for (final scope in scopes) {
        if (scope is! Map || scope['scopeId'] is! String) continue;
        w.conversationReads.acceptReadAllAck(
          scope['scopeId'] as String,
          {
            'maxReadSeq': scope['maxReadSeq'],
            'readStateVersion': scope['readStateVersion'],
          },
          serverId: identity.serverId!,
          principalId: identity.principalId!,
        );
      }
    }
    void settleThreads() {
      if (scopes is! List) return;
      for (final scope in scopes) {
        if (scope is Map && scope['scopeId'] is String) {
          w.followedThreads.applyReadStateHint({
            'scopeId': scope['scopeId'],
            'unreadCount': 0,
            'maxReadSeq': scope['maxReadSeq'],
          });
        }
      }
    }

    settleThreads();
    await Future.wait([w.refreshUnread(), w.followedThreads.refresh()]);
    settleThreads();
  } catch (_) {
    if (w.services.isDisposed() || !identity.current(w.client)) return;
    rethrow;
  }
}

/// (`conversation-read-all`, "Mark all as read") and counts the thread unread
class SidebarReadToggle {
  SidebarReadToggle(
    this.w,
    this.id, {
    required bool channel,
    this.summaryUnread = 0,
  }) : all = channel && SidebarThreadUnread.of(w).readsConversation;
  final WorkspaceController w;
  final String id;
  final bool all;
  final int summaryUnread;

  bool get unread =>
      (w.conversationReads.unread[id] ?? summaryUnread) > 0 ||
      w.conversationReads.marks.contains(id) ||
      all && SidebarThreadUnread.of(w).forChannel(id, joined: true).count > 0;

  String get label =>
      unread ? (all ? 'Mark all as read' : 'Mark as read') : 'Mark as unread';

  Future<void> run() async {
    final reading = unread;
    try {
      if (!reading) return await w.conversationReads.markUnread(id);
      if (all) return await markConversationRead(w, id);
      final identity = SourceReadAllIdentity.capture(w.client);
      final receipt = await w.command('POST', '/channels/$id/read-all');
      if (w.services.isDisposed() || !identity.current(w.client)) return;
      w.conversationReads.acceptReadAllAck(
        id,
        receipt,
        serverId: identity.serverId!,
        principalId: identity.principalId!,
      );
    } catch (_) {
      if (reading && !w.services.isDisposed()) unawaited(w.refreshUnread());
    }
  }
}
