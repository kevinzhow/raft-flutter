// Web v1.71.2 IM bridge words shared by the pages
// (features/settings/im-bridges/imBridgeCopy.ts): a reason sentence's
// values, a link's IM side, a connection's problem, a change's notice.
// Sentences are the Web catalog's English source strings for raftText.

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'im_bridge_providers.dart';

String _providerName(String id) => imBridgeProviderDefinition(id)?.name ?? id;

/// The values every reason sentence may use: `{provider}`, `{remote}` (Slack's
/// #name), `{remoteQ}` (Feishu's quoted name).
Map<String, String> imBridgeReasonValues(
  BuildContext context,
  String provider,
  String? remoteName,
) {
  final providerName = raftText(context, _providerName(provider));
  final remote = remoteName == null
      ? raftText(context, 'the channel')
      : provider == 'slack'
      ? '#$remoteName'
      : remoteName;
  // A member never reads a Feishu group's name (managers only): the sentence
  // then reads without it.
  final remoteQ = remoteName == null
      ? ''
      : raftFormat(context, ' “{name}”', {'name': remoteName});
  return {'provider': providerName, 'remote': remote, 'remoteQ': remoteQ};
}

/// The `{providers, select, ...}` value of a sentence that names the IMs
/// someone can connect: the one provider when only one is on, else both.
String imBridgeProvidersSelect(BuildContext context, List<String> providers) {
  final distinct = providers.toSet().toList();
  return distinct.length == 1
      ? raftText(context, _providerName(distinct.single))
      : raftText(context, 'Slack or Feishu');
}

/// A link's IM side as the row's second line: "Feishu · Design group" (a
/// member reads only "Feishu").
String imBridgeRemoteLabel(
  BuildContext context,
  String provider,
  String? remoteName,
) {
  final providerName = raftText(context, _providerName(provider));
  if (remoteName == null) return providerName;
  return raftFormat(context, '{provider} · {remote}', {
    'provider': providerName,
    'remote': provider == 'slack' ? '#$remoteName' : remoteName,
  });
}

const _feishuHealthReasonIds = <String, String>{
  'reauth_required': 'Feishu no longer accepts the App Secret',
  'permission_missing': 'Feishu app is missing a permission',
  'binding_quarantined': 'Sync is blocked in a channel',
  'callback_unverified': 'Next: add the callback URL',
};

const _slackHealthReasonIds = <String, String>{
  'healthy': 'Messages are syncing.',
  'install_missing': 'No Slack install exists for this server.',
  'oauth_pending': 'Slack authorization has not completed.',
  'reauth_required': 'The install needs a new Slack authorization.',
  'install_disconnected': 'The Slack install is disconnected.',
  'install_revoked': 'The Slack install was revoked.',
  'install_quarantined': 'Raft paused the Slack connection.',
  'credential_missing': 'No active bridge credential is available.',
  'credential_persist_unknown': "Couldn't confirm the connection was saved.",
  'credential_revoked': 'The bridge credential was revoked.',
  'binding_required': 'Pair at least one channel.',
  'binding_paused': 'A channel pair is paused.',
  'binding_revoked': 'A channel pair was removed.',
  'binding_quarantined': 'Raft paused a channel pair.',
  'audience_mismatch': "A paired Slack channel can't sync. Check that the channel still exists and the Raft app is still in it.",
  'audience_unavailable': 'The channel audience could not be read.',
  'connection_failed': "The connection check didn't pass.",
  'scope_mismatch': 'Raft needs new Slack permissions.',
  'verification_required': 'The current bridge state has not been verified.',
  'delivery_blocked': 'A message may not have reached Slack.',
  'pair_waiting': 'Messages stay in order and resume automatically when the connection is restored.',
};

/// A connection's problem, as its row's third line (null when it isn't
/// normal).
String? imBridgeConnectionProblem(
  BuildContext context,
  String provider,
  String reason,
) {
  if (provider == 'slack') {
    final id = _slackHealthReasonIds[reason];
    return id == null ? null : raftText(context, id);
  }
  final id = _feishuHealthReasonIds[reason];
  return id == null ? null : raftText(context, id);
}

/// A row's reason, and for a member "· An owner or admin can fix it" after
/// it. A reason that ends a sentence drops its full stop before the suffix.
String? imBridgeReasonLine(String? reason, String? suffix) {
  if (reason == null || reason.isEmpty) return suffix;
  if (suffix == null || suffix.isEmpty) return reason;
  final trimmed = reason.endsWith('.') || reason.endsWith('。')
      ? reason.substring(0, reason.length - 1)
      : reason;
  return '$trimmed · $suffix';
}

/// A conversation as the picker lists it: Slack's "#name", a Feishu group's
/// name; its id when the IM gave no name.
String imBridgeConversationLabel(String provider, String? name, String id) {
  if (name == null) return id;
  return provider == 'slack' ? '#$name' : name;
}

/// Why a conversation can't be chosen, under its name in the picker.
String imBridgeUnavailableConversation(
  BuildContext context,
  String provider,
  String? reason,
) => switch (reason) {
  'not_member' || 'bot_not_in_chat' || 'feishu_bot_not_in_chat' => raftText(
    context,
    provider == 'slack'
        ? 'Add the Raft app to it in Slack first'
        : 'Add the bot to it in Feishu first',
  ),
  'linked_elsewhere' => raftText(context, 'Connected to another channel'),
  'external' || 'feishu_chat_external' => raftText(
    context,
    "External groups can't be connected",
  ),
  _ => raftText(context, "Can't be connected"),
};

/// "#design is connected to Design group in Feishu": the toast after a link
/// that syncs.
String imBridgeLinkedToast(
  BuildContext context,
  String channel,
  String provider,
  String? remoteName,
) {
  if (remoteName == null) {
    return raftFormat(context, '{channel} is connected to {provider}', {
      'channel': channel,
      'provider': raftText(context, _providerName(provider)),
    });
  }
  return provider == 'slack'
      ? raftFormat(context, '{channel} is connected to {name} in Slack', {
          'channel': channel,
          'name': '#$remoteName',
        })
      : raftFormat(context, '{channel} is connected to {name} in Feishu', {
          'channel': channel,
          'name': remoteName,
        });
}

/// "#design is connected to Design group.": the first half of a saved-but-
/// waiting banner.
String imBridgeSavedLead(
  BuildContext context,
  String channel,
  String provider,
  String? remoteName,
  bool waitingOnConnection,
) {
  final name = remoteName == null
      ? raftText(context, 'the channel')
      : provider == 'slack'
      ? '#$remoteName'
      : remoteName;
  final id = provider == 'slack'
      ? waitingOnConnection
            ? '{channel} is connected to {name}. Syncing starts once the Slack connection is fixed.'
            : '{channel} is connected to {name}.'
      : waitingOnConnection
      ? '{channel} is connected to {name}. Syncing starts once the Feishu connection is fixed.'
      : '{channel} is connected to {name}.';
  return raftFormat(context, id, {'channel': channel, 'name': name});
}

/// A link change's notice (`useImBridgeLinkChanges`).
sealed class ImBridgeLinkChangeNotice {
  const ImBridgeLinkChangeNotice();
}

/// Someone else changed this link meanwhile: show it as it is now, redo nothing.
class ImBridgeLinkChangedNotice extends ImBridgeLinkChangeNotice {
  const ImBridgeLinkChangedNotice();
}

/// The read after a change failed: what is shown may be old.
class ImBridgeLinkUnreadNotice extends ImBridgeLinkChangeNotice {
  const ImBridgeLinkUnreadNotice({required this.changed});
  final bool changed;
}

/// The provider's connection must be fixed first.
class ImBridgeLinkConnectionNotice extends ImBridgeLinkChangeNotice {
  const ImBridgeLinkConnectionNotice(this.provider);
  final String provider;
}

/// A change that didn't go through.
class ImBridgeLinkFailedNotice extends ImBridgeLinkChangeNotice {
  const ImBridgeLinkFailedNotice();
}

String imBridgeNoticeText(
  BuildContext context,
  ImBridgeLinkChangeNotice notice,
) => switch (notice) {
  ImBridgeLinkChangedNotice() => raftText(
    context,
    "Someone just changed this channel's link. Check the current link, then decide whether to change it.",
  ),
  ImBridgeLinkUnreadNotice(changed: true) => raftText(
    context,
    "Someone just changed this channel's link, but the current link couldn't be loaded.",
  ),
  ImBridgeLinkUnreadNotice() => raftText(
    context,
    "Couldn't load the latest state of IM bridges.",
  ),
  ImBridgeLinkConnectionNotice(:final provider) => raftFormat(
    context,
    'The {provider} connection needs attention.',
    {'provider': raftText(context, _providerName(provider))},
  ),
  ImBridgeLinkFailedNotice() => raftText(
    context,
    "That didn't go through. Try again in a moment.",
  ),
};

/// The connection page path under Settings › IM bridges (`null` while that
/// provider's page is not ported yet).
String? imBridgeConnectionSubPage(String provider, {String? section}) =>
    switch (provider) {
      'slack' => 'im-bridges/slack',
      'feishu' => 'im-bridges/feishu',
      _ => null,
    };
