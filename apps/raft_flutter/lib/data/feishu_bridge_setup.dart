// Web v1.71.2 the Feishu card's steps and form checks (components/settings/
// feishuBridgeSetup.ts, design "飞书 bridge MVP" 1.1), kept apart from the
// view so they can be tested without widgets. Sentences are the Web
// catalog's English source strings for raftText.

import 'dart:convert';

import 'feishu_bridge_provisioning.dart';

/// The five steps of design 1.1, in order.
const List<String> feishuBridgeSteps = [
  'build',
  'credentials',
  'callback',
  'pair',
  'enable',
];

const Map<String, String> feishuBridgeStepLabels = {
  'build': 'Create the app',
  'credentials': 'Enter credentials',
  'callback': 'Add the callback URL',
  'pair': 'Pair channels',
  'enable': 'Enable sync',
};

/// Where the card is. Without a connection, the person moves between the
/// first two steps themselves (`chosen`); once connected, the server's state
/// decides: the callback URL until Feishu has verified it, then connected.
typedef FeishuBridgeStage = ({String kind, String? step});

const FeishuBridgeStage feishuBridgeConnectedStage = (
  kind: 'connected',
  step: null,
);

FeishuBridgeStage feishuBridgeStage(
  FeishuBridgeProvisioningResponse response,
  String chosen,
) {
  final connection = response.connection;
  if (connection == null) return (kind: 'setup', step: chosen);
  // A member never sees the callback (null for them): their card is the
  // connected one.
  if (response.viewer == 'manager' && connection.callbackVerifiedAt == null) {
    return (kind: 'callback', step: null);
  }
  return feishuBridgeConnectedStage;
}

/// F2 saves a pair waiting for its first enable with this reason (F6b
/// enables it).
const String feishuBridgePendingReason = 'provisioning_preflight_pending';

bool isFeishuBridgePairPending(FeishuBridgeChannelPair pair) =>
    pair.state == 'paused' && pair.stateReason == feishuBridgePendingReason;

/// The step the rail marks as current (1-based), or null once set up:
/// connected, with at least one pair and none waiting for its first enable.
int? feishuBridgeStepNumber(
  FeishuBridgeStage stage, [
  List<FeishuBridgeChannelPair> pairs = const [],
]) {
  String? step;
  if (stage.kind == 'setup') {
    step = stage.step;
  } else if (stage.kind == 'callback') {
    step = 'callback';
  } else if (pairs.isEmpty) {
    step = 'pair';
  } else {
    step = pairs.any(isFeishuBridgePairPending) ? 'enable' : null;
  }
  final index = step == null ? -1 : feishuBridgeSteps.indexOf(step);
  return index < 0 ? null : index + 1;
}

/// A pair's state as the card names it.
typedef FeishuBridgePairStatus = String;

/// syncing | pending | paused | stuck
String feishuBridgePairStatus(FeishuBridgeChannelPair pair) {
  if (pair.state == 'active') return 'syncing';
  if (pair.state == 'quarantined') return 'stuck';
  return isFeishuBridgePairPending(pair) ? 'pending' : 'paused';
}

const Map<String, String> feishuBridgePairStatusLabels = {
  'syncing': 'Syncing',
  'pending': 'Waiting to enable',
  'paused': 'Sync paused',
  'stuck': 'Sync stuck',
};

/// Why a paused pair is paused, under its badge; null when the reason says
/// nothing a person can act on.
const Map<String, String> _feishuBridgePauseReasons = {
  'manager_paused': 'Paused by an owner or admin.',
  'provider_bot_removed': 'The bot was removed from the group. Add it back in Feishu; if syncing doesn\'t resume, select Resume.',
  'provider_channel_deleted': 'The group was disbanded. Pair this channel with another group, or unpair it.',
  'provider_conversation_external':
      'The group became an external group. Resume once it\'s internal again.',
};

String? feishuBridgePairReason(
  FeishuBridgeChannelPair pair, {
  bool managing = true,
}) {
  if (pair.state != 'paused' || pair.stateReason == null) return null;
  if (!managing && pair.stateReason == 'provider_bot_removed') {
    return 'The bot was removed from the group. Add it back in Feishu; if syncing doesn\'t resume, ask a server owner or admin.';
  }
  return _feishuBridgePauseReasons[pair.stateReason];
}

/// A pair that may be resumed by hand: paused for a reason other than
/// waiting for its first enable.
bool feishuBridgePairResumable(FeishuBridgeChannelPair pair) =>
    pair.state == 'paused' && !isFeishuBridgePairPending(pair);

/// Preflight's or enable's result for one pair, under it; null when nothing
/// needs saying.
const Map<String, String?> feishuBridgePairResultLabels = {
  'passed': null,
  'enabled': null,
  'external': "External group: can't enable",
  'bot_not_in_chat': "The bot isn't in this group",
  'unverified': "Couldn't check. Try again",
  'state_changed': 'This pair changed. Check it and try again.',
  'channel_unavailable':
      "The Raft channel is archived: can't enable. Unarchive it or unpair.",
  'outbound_unavailable':
      "Can't enable yet. If this doesn't clear, contact Raft support.",
};

class FeishuBridgeCredentialFields {
  const FeishuBridgeCredentialFields({
    required this.appId,
    required this.appSecret,
    required this.encryptKey,
    required this.verificationToken,
  });

  final String appId, appSecret, encryptKey, verificationToken;
}

typedef FeishuBridgeFieldErrors = ({
  String? appId,
  String? appSecret,
  String? encryptKey,
  String? verificationToken,
});

const FeishuBridgeFieldErrors noFeishuBridgeFieldErrors = (
  appId: null,
  appSecret: null,
  encryptKey: null,
  verificationToken: null,
);

/// Design 1.1: each credential is 1 to 256 bytes.
const int feishuBridgeCredentialMaxBytes = 256;

const String _fieldRequired =
    'Enter this value from the Feishu developer console.';
const String _fieldTooLong =
    'This is longer than 256 bytes. Copy it again from the Feishu developer console.';
const String _fieldAppIdInvalid =
    'An App ID starts with cli_ followed by letters and digits.';

String? _credentialError(String value, {required bool required}) {
  if (value.isEmpty) return required ? _fieldRequired : null;
  if (utf8.encode(value).length > feishuBridgeCredentialMaxBytes) {
    return _fieldTooLong;
  }
  return null;
}

/// The connect form's checks on submit (the server checks again).
FeishuBridgeFieldErrors feishuBridgeConnectErrors(
  FeishuBridgeCredentialFields fields,
) {
  final appId = fields.appId.trim();
  final appIdError = appId.isEmpty
      ? _fieldRequired
      : feishuAppIdPattern.hasMatch(appId)
      ? null
      : _fieldAppIdInvalid;
  return (
    appId: appIdError,
    appSecret: _credentialError(fields.appSecret, required: true),
    encryptKey: _credentialError(fields.encryptKey, required: true),
    verificationToken: _credentialError(
      fields.verificationToken,
      required: true,
    ),
  );
}

/// Replacing: any field may stay empty (kept as stored), but at least one is
/// filled in.
({FeishuBridgeFieldErrors errors, bool none}) feishuBridgeReplaceErrors({
  required String appSecret,
  required String encryptKey,
  required String verificationToken,
}) {
  final none =
      appSecret.isEmpty && encryptKey.isEmpty && verificationToken.isEmpty;
  return (
    errors: (
      appId: null,
      appSecret: _credentialError(appSecret, required: false),
      encryptKey: _credentialError(encryptKey, required: false),
      verificationToken: _credentialError(verificationToken, required: false),
    ),
    none: none,
  );
}

const String feishuBridgeReplaceNoneMessage =
    'Fill in at least one credential to replace.';

/// The credential's label, by its purpose.
const Map<String, String> feishuBridgeCredentialLabels = {
  'feishu_app_secret': 'App Secret',
  'feishu_encrypt_key': 'Encrypt Key',
  'feishu_verification_token': 'Verification Token',
};

/// The scopes and events the app is set up with (design 4.2, 8.4);
/// identifiers, never translated.
const List<String> feishuBridgeRequiredScopes = [
  'im:message.group_msg',
  'im:message:send_as_bot',
  'im:chat:readonly',
  'tenant:tenant:readonly',
  // ②: upload images and files sent from Raft.
  'im:resource',
  // ② inbound: download the images and files of messages the bot received,
  // and receive recall events. Never `im:message`; the bridge reads no chat
  // history.
  'im:message:readonly',
  // ③: add and take back the bot's reactions.
  'im:message.reactions:write_only',
  // ③: receive the reactions people add and take back in the group.
  'im:message.reactions:read',
];

const List<String> feishuBridgeRequiredEvents = [
  'im.message.receive_v1',
  'im.chat.member.bot.added_v1',
  'im.chat.member.bot.deleted_v1',
  'im.chat.disbanded_v1',
  'im.message.reaction.created_v1',
  'im.message.reaction.deleted_v1',
];

/// Step 3: how often the card asks whether Feishu has verified the callback
/// URL (visible tab only).
const Duration feishuBridgeCallbackPoll = Duration(seconds: 5);

bool hasFeishuBridgeErrors(FeishuBridgeFieldErrors errors) =>
    errors.appId != null ||
    errors.appSecret != null ||
    errors.encryptKey != null ||
    errors.verificationToken != null;
