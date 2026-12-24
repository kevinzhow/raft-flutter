// Web v1.71.2 what one linked channel's row says and offers
// (features/settings/im-bridges/imBridgeLinkDisplay.ts): the row follows
// `link.status` first, and a reason code only picks the sentence and the
// next step while the link is not syncing. Reason codes are mapped here, on
// the client; the returned sentences are the Web catalog's English source
// strings (MessageIds) for the view to pass through raftText.

import 'im_bridges.dart';

/// The one next step a row offers (its button).
enum ImBridgeLinkAction {
  /// The same PUT again (idempotent): a link saved and waiting for its first enable.
  enable,

  /// The same PUT again, after something that may pass by itself.
  retry,

  /// The provider's connection page, where its status block says what to do.
  openConnection,

  /// Choose another conversation (the channel's IM bridge dialog).
  change,

  /// Take the link down.
  disconnect,

  /// POST resume (only where the provider pauses one link).
  resume,
}

/// The button's words for an action (`IM_BRIDGE_LINK_ACTION_LABEL_ID`).
const imBridgeLinkActionLabels = <ImBridgeLinkAction, String>{
  ImBridgeLinkAction.enable: 'Enable',
  ImBridgeLinkAction.retry: 'Try again',
  ImBridgeLinkAction.openConnection: 'Open {provider} connection',
  ImBridgeLinkAction.change: 'Change',
  ImBridgeLinkAction.disconnect: 'Disconnect',
  ImBridgeLinkAction.resume: 'Resume',
};

typedef ImBridgeWaitingDisplay = ({
  int group,
  String? reason,
  ImBridgeLinkAction action,
});

const _connectionNeedsAttention = (
  group: 2,
  reason: 'The {provider} connection needs attention.',
  action: ImBridgeLinkAction.openConnection,
);

const _tryAgain = (
  group: 1,
  reason: "Can't start syncing yet. Try again in a moment.",
  action: ImBridgeLinkAction.retry,
);

/// Group 2: the connection must be fixed first.
const _connectionCodes = {
  'provider_needs_attention',
  'im_bridge_provider_needs_attention',
  'preflight_oauth',
  'preflight_endpoint',
  'preflight_scope',
  'callback_unverified',
  'feishu_group_msg_statement_required',
};

/// Group 5: saved and only waiting for its enable; no reason is shown, the
/// row's own Enable is the step.
const _enableOnlyCodes = {
  'preflight_pending',
  'provisioning_preflight_pending',
  'provisioning_preflight_passed',
};

/// A waiting link's code (a PUT's `waitingReason`, or a pending link's stored
/// reason) as its group, sentence and button.
ImBridgeWaitingDisplay imBridgeWaitingDisplay(String? code) {
  if (code == null || _enableOnlyCodes.contains(code)) {
    return (group: 5, reason: null, action: ImBridgeLinkAction.enable);
  }
  if (_connectionCodes.contains(code)) return _connectionNeedsAttention;
  if (code == 'preflight_audience') {
    return (
      group: 3,
      reason: 'Make sure the Raft app is in {remote} in Slack, then try again.',
      action: ImBridgeLinkAction.retry,
    );
  }
  if (code == 'bot_not_in_chat' || code == 'feishu_bot_not_in_chat') {
    return (
      group: 3,
      reason: 'Add the bot to the Feishu group{remoteQ}, then enable.',
      action: ImBridgeLinkAction.enable,
    );
  }
  if (code == 'external' || code == 'feishu_chat_external') {
    return (
      group: 4,
      reason: "External groups can't be connected. Choose a group inside your organization.",
      action: ImBridgeLinkAction.change,
    );
  }
  if (code == 'channel_unavailable' || code == 'channel_archived') {
    return (
      group: 4,
      reason: "This channel can't be connected anymore.",
      action: ImBridgeLinkAction.disconnect,
    );
  }
  return _tryAgain;
}

/// Pauses the IM side caused that a person fixes on the connection.
const _connectionPauseReasons = {
  'provider_tokens_revoked',
  'provider_credentials_invalid',
  'provider_uninstalled',
  'provider_reauthorized_review_required',
};

typedef ImBridgeLinkDisplay = ({
  ({String label, String variant})? badge,
  String? reason,
  ImBridgeLinkAction? action,
  bool needsManager,
});

const _pausedBadge = (label: 'Sync paused', variant: 'warning');

ImBridgeLinkDisplay _pausedDisplay(
  String? reason,
  String provider,
  bool pausable,
) {
  if (reason == 'manager_paused') {
    // Not a fault and nothing to do: grey, no next step (Resume is in the
    // row's menu and the dialog).
    return (
      badge: (label: 'Sync paused', variant: 'muted'),
      reason: 'Paused by an owner or admin',
      action: null,
      needsManager: false,
    );
  }
  if (reason == 'provider_bot_removed') {
    return provider == 'slack'
        // Slack's pair resumes by itself once the app is back in the channel.
        ? (
            badge: _pausedBadge,
            reason: 'The Raft app was removed from {remote} in Slack. Add it back to the channel and syncing resumes on its own.',
            action: ImBridgeLinkAction.openConnection,
            needsManager: true,
          )
        : (
            badge: _pausedBadge,
            reason: 'The bot was removed from the Feishu group{remoteQ}. Add it back, then resume.',
            action: pausable
                ? ImBridgeLinkAction.resume
                : ImBridgeLinkAction.openConnection,
            needsManager: true,
          );
  }
  if (reason == 'provider_channel_deleted') {
    return (
      badge: _pausedBadge,
      reason: provider == 'slack'
          ? 'The {remote} was deleted in Slack'
          : 'The Feishu group{remoteQ} was disbanded',
      action: ImBridgeLinkAction.change,
      needsManager: true,
    );
  }
  if (reason == 'provider_channel_archived') {
    return (
      badge: _pausedBadge,
      reason: '{remote} was archived in Slack. Unarchive it and syncing resumes on its own.',
      action: ImBridgeLinkAction.change,
      needsManager: true,
    );
  }
  if (reason == 'provider_conversation_external') {
    return (
      badge: _pausedBadge,
      reason: "External groups can't be connected. Choose a group inside your organization.",
      action: ImBridgeLinkAction.change,
      needsManager: true,
    );
  }
  if (reason != null && _connectionPauseReasons.contains(reason)) {
    return (
      badge: _pausedBadge,
      reason: _connectionNeedsAttention.reason,
      action: ImBridgeLinkAction.openConnection,
      needsManager: true,
    );
  }
  // Any other reason: no reason text; Resume where one link can be resumed,
  // otherwise the connection.
  return (
    badge: _pausedBadge,
    reason: null,
    action: pausable
        ? ImBridgeLinkAction.resume
        : ImBridgeLinkAction.openConnection,
    needsManager: true,
  );
}

/// One link's row. `pausable`: the provider's `capabilities.pausable` (Resume
/// is offered only then).
ImBridgeLinkDisplay imBridgeLinkDisplay(
  ImBridgeLink link, {
  required bool pausable,
}) {
  switch (link.status) {
    case 'syncing':
      return (badge: null, reason: null, action: null, needsManager: false);
    case 'pending':
      final waiting = imBridgeWaitingDisplay(link.reason);
      return (
        badge: (label: 'Waiting to enable', variant: 'warning'),
        reason: waiting.reason,
        action: waiting.action,
        needsManager: true,
      );
    case 'paused':
      return _pausedDisplay(link.reason, link.provider, pausable);
    case 'stuck':
      return (
        badge: (label: 'Sync blocked', variant: 'warning'),
        reason: "A message couldn't reach {provider}, so later ones are held.",
        action: ImBridgeLinkAction.openConnection,
        needsManager: true,
      );
    default:
      return (badge: null, reason: null, action: null, needsManager: false);
  }
}

/// What an Enable or Try again answered for a link still waiting: its binding,
/// at that epoch, and why.
typedef ImBridgeWaitingAnswer = ({
  String bindingId,
  int bindingEpoch,
  String reason,
});

/// The reason a row shows for a pending link: the one its last Enable
/// answered while that binding and epoch are still pending, else the stored.
String? imBridgePendingReason(
  ImBridgeLink link,
  ImBridgeWaitingAnswer? answer,
) {
  if (link.status == 'pending' &&
      answer != null &&
      answer.bindingId == link.bindingId &&
      answer.bindingEpoch == link.bindingEpoch) {
    return answer.reason;
  }
  return link.reason;
}

/// A link as its row reads it: a pending link carries its last Enable's reason.
ImBridgeLink withImBridgeWaitingAnswer(
  ImBridgeLink link,
  ImBridgeWaitingAnswer? answer,
) {
  final reason = imBridgePendingReason(link, answer);
  if (reason == link.reason) return link;
  return ImBridgeLink(
    provider: link.provider,
    raftChannelId: link.raftChannelId,
    remoteId: link.remoteId,
    remoteName: link.remoteName,
    status: link.status,
    reason: reason,
    bindingId: link.bindingId,
    bindingEpoch: link.bindingEpoch,
  );
}
