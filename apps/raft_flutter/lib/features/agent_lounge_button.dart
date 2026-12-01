import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_lounge.dart';

mixin AgentLoungeListener<T extends StatefulWidget> on State<T> {
  WorkspaceController get loungeWorkspace;
  AgentLoungeFlag? _loungeFlag;

  @override
  void initState() {
    super.initState();
    _watchLounge();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watchLounge();
  }

  void _watchLounge() {
    final flag = AgentLoungeFlag.of(loungeWorkspace);
    if (identical(flag, _loungeFlag)) return;
    _loungeFlag?.removeListener(_loungeChanged);
    _loungeFlag = flag..addListener(_loungeChanged);
  }

  void _loungeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _loungeFlag?.removeListener(_loungeChanged);
    super.dispose();
  }
}

RaftMenuEntry? agentLoungeMenuEntry(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> agent,
) => !canOpenAgentLounge(w, agent)
    ? null
    : RaftMenuEntry(
        label: raftText(context, 'Lounge'),
        glyph: RaftGlyph.users,
        onPressed: () => openAgentLounge(context, w, '${agent['id']}'),
      );

Widget? agentLoungeInlineAction(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> agent,
) => !canOpenAgentLounge(w, agent)
    ? null
    : raftConversationHeaderAction(
        key: const Key('agent-profile-inline-lounge'),
        glyph: RaftGlyph.users,
        tooltip: raftText(context, 'Lounge'),
        onPressed: () => openAgentLounge(context, w, '${agent['id']}'),
      );
