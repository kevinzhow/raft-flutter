import 'package:flutter/foundation.dart';

const int raftBuildNumber = int.fromEnvironment(
  'RAFT_BUILD_NUMBER',
  defaultValue: -1,
);

String featureFlagPlatform([TargetPlatform? platform]) =>
    switch (platform ?? defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => 'mobile',
      _ => 'web',
    };

Map<String, Object> featureFlagClientFacts({
  TargetPlatform? platform,
  int? buildNumber,
  bool? release,
  bool? debug,
}) {
  final os = switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => null,
  };
  final build = buildNumber ?? raftBuildNumber;
  final isRelease = release ?? kReleaseMode;
  final isDebug = debug ?? kDebugMode;
  final buildType = isRelease ? 'release' : (isDebug ? 'debug' : null);
  return {
    'os': ?os,
    if (build >= 0) 'buildNumber': build,
    'buildType': ?buildType,
  };
}

Map<String, Object?> featureFlagEvaluateBody({
  required List<String> keys,
  String? serverId,
  TargetPlatform? platform,
  int? buildNumber,
  bool? release,
  bool? debug,
}) => {
  'keys': keys,
  'serverId': ?serverId,
  'platform': featureFlagPlatform(platform),
  ...featureFlagClientFacts(
    platform: platform,
    buildNumber: buildNumber,
    release: release,
    debug: debug,
  ),
};

abstract final class RaftFeatureFlags {
  static const externalChannels = 'external_channels_v1';

  static const agentContextView = 'agent_context_view_v0';

  static const computerVersionEnforcement = 'computer_version_enforcement';

  static const appPromptTextConsent = 'app_prompt_text_consent';

  static const workspaceArtifacts = 'workspace_artifacts_v0';

  static const interactiveLinkCards = 'interactive_link_cards';

  static const proSeatAdd = 'pro_seat_add';

  static const proPrepaid = 'pro_prepaid';

  static const mobileInboxInplace = 'mobile_inbox_inplace_v0';

  static const taskV2Conversations = 'task_v2_conversations_v0';

  static const continuationsPilot = 'continuations_pilot_v0';

  static const agentReadProgress = 'agent_read_progress_v0';

  static const channelThreadSort = 'channel_thread_sort_v0';

  static const agentInboxItems = 'agent_inbox_items_v0';

  static const agentReactionNotices = 'agent_reaction_notices_v0';

  static const agentUsage = 'agent_usage_v0';

  static const channelAnnouncement = 'channel_announcement_v0';

  static const humanAvatarBuilder = 'human_avatar_builder_v0';

  static const claudeLimitReset = 'claude_limit_reset';

  static const personalAssistant = 'personal_assistant';

  static const deepLinks = 'deep_links_v1';

  static const draftsSection = 'drafts_section_v0';

  static const webPreview = 'web_preview_v0';

  static const desktopWebPreviewView = 'desktop_web_preview_view_v0';

  static const agentLounge = 'agent_lounge_v0';

  static const inboxReadInplace = 'inbox_read_inplace_v1';

  static const serverSso = 'server_sso_v1';

  static const legacyMobileOAuthUpgradeRequired =
      'legacy_mobile_oauth_upgrade_required_v0';
}
