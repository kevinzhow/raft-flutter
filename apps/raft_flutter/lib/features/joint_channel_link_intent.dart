import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import 'create_channel_dialog.dart';

bool isJointChannelLinkIntent(Uri uri) =>
    uri.queryParametersAll['dialog']?.firstOrNull == 'create-joint-channel';

Uri withoutJointChannelLinkIntent(Uri uri) => isJointChannelLinkIntent(uri)
    ? raftRemoveQueryParameters(uri, const {'dialog'})
    : uri;

void showJointChannelLink(
  GlobalKey<NavigatorState> navigator,
  WorkspaceController workspace,
) {
  final overlay = navigator.currentState?.overlay;
  if (overlay != null) {
    unawaited(openJointChannelLinkIntent(overlay.context, workspace));
  }
}

Future<void> openJointChannelLinkIntent(
  BuildContext context,
  WorkspaceController workspace,
) async {
  if (!context.mounted ||
      workspace.services.isDisposed() ||
      workspace.server == null ||
      !workspace.can('federateChannels')) {
    return;
  }
  await CreateChannelDialog.show(
    context,
    controller: workspace,
    prefilledVisibility: 'external',
    onCreated: workspace.selectChannel,
  );
}
