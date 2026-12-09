import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart' show RaftUserError;

import '../data/external_invite_api.dart';
import '../data/workspace_controller.dart';
import 'channel_joint_section_actions.dart';
import 'external_invite_channel_dialog.dart';
import 'external_invite_channel_members.dart' show externalInvitable;

const externalInviteCardUnavailable =
    "This card can't be opened now. Reload to see where it stands.";

/// Card recipients see only the address count in the message. The private
/// read and its result are scoped to this opening of the invite dialog.
Future<void> openExternalInviteActionCard({
  required BuildContext context,
  required WorkspaceController workspace,
  required String messageId,
  required String channelId,
  required int addressCount,
  required bool Function() canAct,
  required bool Function(Route<dynamic>?) canRetry,
  required ValueChanged<Route<dynamic>?> onRoute,
  required Future<void> Function(Route<dynamic>?) onHandled,
}) async {
  final api = ExternalInviteApi(workspace.command);
  final List<String> addresses;
  try {
    addresses = await api.actionAddresses(messageId);
  } on RaftApiException catch (error) {
    if (error.status == 404) {
      throw const RaftUserError(externalInviteCardUnavailable);
    }
    rethrow;
  }
  if (!context.mounted || !canAct()) return;
  final channel = workspace.channels
      .where((row) => row.id == channelId)
      .firstOrNull;
  if (channel == null || !externalInvitable(workspace, channel)) {
    throw const RaftUserError(externalInviteCardUnavailable);
  }
  if (addressCount == 0) {
    if (channel.type == 'channel') {
      final servers = await api.ownServers();
      if (!context.mounted || !canAct()) return;
      await showPublicHostConnectDialog(
        context,
        workspace,
        channel,
        servers,
        backToEmails: false,
        sayWhenEmpty: true,
        canAct: canAct,
        canRetry: canRetry,
        onConnected: onHandled,
        onRoute: onRoute,
      );
    } else {
      await showActionServerConnectDialog(
        context,
        workspace,
        channel,
        canAct: canAct,
        canRetry: canRetry,
        onConnected: onHandled,
        onRoute: onRoute,
      );
    }
    return;
  }
  final result = await showExternalInviteDialog(
    context,
    workspace,
    channel,
    initialEmails: addresses,
    canAct: canAct,
    canRetry: canRetry,
    onConnected: onHandled,
    onRoute: onRoute,
  );
  if (result != null &&
      (externalRows(result['sent']).isNotEmpty ||
          externalConnectionSucceeded(result) ||
          result['added'] is List && (result['added'] as List).isNotEmpty)) {
    await onHandled(null);
  }
}
