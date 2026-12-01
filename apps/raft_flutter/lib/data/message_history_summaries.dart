import 'package:raft_sync/raft_sync.dart' show ThreadRebaselineRequest;

import 'message_history_pages.dart';
import 'workspace_message_host.dart';

class MessageHistorySummaries {
  static dynamic unheld(
    WorkspaceMessageHost host,
    String channelId,
    dynamic rows,
  ) {
    final w = host.messageDomain;
    if (rows is! Map || rows.isEmpty) return rows;
    final held = w.threadSummariesFor(channelId);
    return {
      for (final entry in rows.entries)
        if (!held.containsKey(entry.key)) entry.key: entry.value,
    };
  }

  static void restore(
    WorkspaceMessageHost host,
    String channelId,
    dynamic page,
  ) {
    final w = host.messageDomain;
    final rows = unheld(
      w,
      channelId,
      page is Map ? page['threadSummariesByParentMessageId'] : null,
    );
    if (rows is Map && rows.isNotEmpty) {
      w.mergeThreadSummaries(channelId, rows);
    }
  }

  static void store(
    WorkspaceMessageHost host,
    String channelId,
    Map<String, dynamic> summaries,
  ) {
    final w = host.messageDomain;
    final device = MessageHistoryPages.storage(w.device.cache);
    if (device == null ||
        !w.device.writable ||
        w.transport.client.user == null ||
        w.transport.client.serverId == null ||
        !w.messageWindows.notRevoked(channelId)) {
      return;
    }
    final scope = MessageHistoryPages.scope(w, channelId);
    if (scope == null) return;
    device.saveSummaries(scope, summaries).ignore();
  }

  static void rebaselined(
    WorkspaceMessageHost host,
    ThreadRebaselineRequest request,
    Map<String, dynamic>? summary,
  ) {
    final w = host.messageDomain;
    if (summary == null) return;
    store(w, request.parentChannelId, {request.parentMessageId: summary});
  }

  static void accept(
    WorkspaceMessageHost host,
    String channelId,
    List<Map<String, dynamic>> retained,
    List<Map<String, dynamic>> rows,
    Map<String, dynamic> fresh,
  ) {
    final w = host.messageDomain;
    final carried = fresh['threadSummariesByParentMessageId'];
    final held = w.threadSummariesFor(channelId);
    final Set<dynamic> answered = carried is Map
        ? {for (final row in rows) row['id']}
        : const {};
    w.threadSummaries = {
      for (final row in retained)
        if (held[row['id']] != null && !answered.contains(row['id']))
          row['id'] as String: held[row['id']],
    };
    w.mergeThreadSummaries(channelId, carried);
  }
}
