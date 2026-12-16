import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/failed_turn_store.dart';
import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import 'failed_turn_actions.dart';
import 'composer_directory.dart' show cachedChannelRoster;
import 'failed_turn_flags.dart';
import 'failed_turn_line.dart';
import 'sender_avatar_projection.dart';

String _agentName(Map? agent) {
  final display = '${agent?['displayName'] ?? ''}'.trim();
  return display.isNotEmpty ? display : '${agent?['name'] ?? ''}'.trim();
}

Widget? conversationFailedTurnLine(
  BuildContext context,
  WorkspaceController w,
  (String?, String?) scope, {
  Widget? working,
  bool reserve = false,
}) {
  final (channel, parent) = scope;
  if (channel == null || !FailedTurnFlags.of(w).enabled) return null;
  final store = FailedTurnStore.of(w.client);
  final notices = store.notices((channelId: channel, parentMessageId: parent));
  if (notices.isEmpty) return null;
  final fallback = raftText(context, 'Agent');
  List<Map<String, dynamic>> directory() => [
    ...w.services.entityDirectory.authorAgents,
    ...?cachedChannelRoster(w, channel)?.agents,
    ...?cachedChannelRoster(
      w,
      w.messageDomain.threadSourceChannel?.id ?? channel,
    )?.agents,
  ];
  List<FailedTurnRow> readRows() => [
    for (final held in store.notices((
      channelId: channel,
      parentMessageId: parent,
    )))
      () {
        final n = held.notice;
        final a = directory()
            .where((a) => a['id'] == n.agentId && _agentName(a).isNotEmpty)
            .firstOrNull;
        final resolved = _agentName(a);
        final name = resolved.isEmpty ? fallback : resolved;
        final avatar = projectSenderAvatar(
          origin: w.client.origin,
          senderId: n.agentId,
          senderType: 'agent',
          agents: a == null ? const [] : [a],
          members: const [],
        );
        return FailedTurnRow(
          notice: n,
          agent: RaftWorkingAgent(
            id: n.agentId,
            name: name,
            text: '',
            avatar: RaftAvatarContent(
              name: name,
              kind: RaftAvatarContentKind.agent,
              uploadedUrl: avatar.uploadedUrl,
              pixelKey: avatar.pixelKey,
            ),
          ),
          retrying: store.isRetrying(n.turnId),
          detail: store.detail(n.turnId),
        );
      }(),
  ];
  final rows = readRows();
  if (rows.isEmpty) return null;
  final line = FailedTurnLine(
    rows: rows,
    preferredTimezone:
        w.client.user?.string('preferredTimezone') ??
        w.client.user?.string('timezone'),
    preferredTimeFormat: sourceTimeFormatPreference(
      w.client.user?.string('preferredTimeFormat') ??
          w.client.user?.string('timeFormat'),
    ),
    changes: store,
    readRows: readRows,
    autoResume: FailedTurnFlags.of(w).autoResume,
    working: working,
    onAction: (row, action) =>
        runFailedTurnAction(context, w, store, row, action),
  );
  return reserve
      ? ExcludeFocus(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: TickerMode(
                enabled: false,
                child: Opacity(opacity: 0, child: line),
              ),
            ),
          ),
        )
      : line;
}
