import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_previews/previews.dart';

FailedTurnRow _row(String id, FailedTurnClass type) => FailedTurnRow(
  notice: FailedTurnNotice(
    turnId: 'turn-$id',
    agentId: id,
    serverId: 'preview',
    channelId: 'preview',
    parentMessageId: null,
    failureClass: type,
    resetsAt: null,
    partialOutput: false,
    canRetry: type == FailedTurnClass.runtime,
    canManage: true,
    managerDisplayName: null,
    providerName: null,
    runtimeName: 'Codex',
    authKind: FailedTurnAuthKind.machineSignIn,
    createdAt: DateTime(2026),
  ),
  agent: RaftWorkingAgent(
    id: id,
    name: id,
    text: '',
    avatar: RaftAvatarContent(
      name: id,
      kind: RaftAvatarContentKind.agent,
      pixelKey: id,
    ),
  ),
);
@RaftPreviews('Failed turn inline', size: Size(390, 240))
Widget failedTurnSinglePreview() => Center(
  child: FailedTurnLine(
    rows: [_row('Niko', FailedTurnClass.runtime)],
    onAction: (_, _) {},
  ),
);
@RaftPreviews('Failed turn multiple', size: Size(390, 360))
Widget failedTurnMultiplePreview() => Center(
  child: FailedTurnLine(
    rows: [
      _row('Niko', FailedTurnClass.runtime),
      _row('Kirby', FailedTurnClass.auth),
    ],
    onAction: (_, _) {},
  ),
);
