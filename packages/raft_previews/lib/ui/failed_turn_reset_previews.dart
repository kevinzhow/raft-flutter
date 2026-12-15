import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../previews.dart';

@RaftPreviews('Failed turn reset session', size: Size(460, 600))
Widget failedTurnResetPreview() => RaftResetAgentDialog(
  agentName: 'Niko',
  canFullReset: false,
  initialMode: 'session',
  onConfirm: (_) async {},
);

@RaftPreviews('Failed turn inline working summary', size: Size(390, 180))
Widget failedTurnWorkingPreview() => Center(
  child: RaftWorkingSummary(
    inline: true,
    sentence: 'Niko is typing…',
    agents: [
      RaftWorkingAgent(
        id: 'niko',
        name: 'Niko',
        text: 'Typing…',
        avatar: RaftAvatarContent(
          name: 'Niko',
          kind: RaftAvatarContentKind.agent,
          pixelKey: 'niko',
        ),
      ),
    ],
    onOpenAgent: (_) {},
  ),
);

@RaftPreviews('Failed turn line', size: Size(390, 240))
Widget failedTurnLinePreview() => Center(
  child: RaftFailedTurnLine(
    rows: [
      RaftFailedTurnRow(
        agent: RaftWorkingAgent(
          id: 'niko',
          name: 'Niko',
          text: '',
          avatar: RaftAvatarContent(
            name: 'Niko',
            kind: RaftAvatarContentKind.agent,
            pixelKey: 'niko',
          ),
        ),
        sentence: "Niko couldn't reply: something went wrong.",
        actionLabel: 'Retry',
        retryAriaLabel: "Retry Niko's reply",
        onAction: () {},
      ),
    ],
    title: "Couldn't reply",
    multipleLabel: "1 agent couldn't reply",
    viewLogsLabel: 'View logs',
  ),
);
