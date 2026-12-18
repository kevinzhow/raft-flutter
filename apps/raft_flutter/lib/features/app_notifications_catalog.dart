/// Pinned mounted App Notifications permission catalog (Web v1.71.2
/// packages/shared/src/appNotifications.ts).
const appNotificationGroups = [
  "server",
  "agent",
  "channel",
  "computer",
  "agent_reminder_write",
  "server_admins",
  "bot_tasks",
];

/// Groups that let an App write (not read): a settings row says "Write" for
/// these, "Read" for the rest (Web `APP_WRITE_GROUPS`).
const appNotificationWriteGroups = <String>{
  "agent_reminder_write",
  "bot_tasks",
};

bool isAppWriteGroup(String group) =>
    appNotificationWriteGroups.contains(group);

const appNotificationEventGroups = <String, List<String>>{
  "server.member_added": ["server"],
  "server.member_removed": ["server"],
  "server.member_role_changed": ["server"],
  "server.config_updated": ["server"],
  "server.public_channel_created": ["server", "channel"],
  "server.public_channel_archived": ["server", "channel"],
  "server.plan_changed": ["server"],
  "agent.status_changed": ["agent"],
  "agent.profile_updated": ["agent"],
  "agent.runtime_changed": ["agent"],
  "agent.model_changed": ["agent"],
  "agent.removed": ["agent"],
  "channel.member_added": ["channel"],
  "channel.member_removed": ["channel"],
  "channel.config_updated": ["channel"],
  "channel.archived": ["channel"],
  "thread.created": ["channel"],
  "thread.resolved": ["channel"],
  "computer.online": ["computer"],
  "computer.offline": ["computer"],
  "computer.version_changed": ["computer"],
  "computer.agent_started": ["computer", "agent"],
  "computer.agent_stopped": ["computer", "agent"],
};

/// AppNotificationsControls.tsx GROUP_META labels (English catalog).
const appNotificationGroupLabels = <String, String>{
  "server": "Server",
  "agent": "Agent",
  "channel": "Channel",
  "computer": "Computer",
  "agent_reminder_write": "Agent reminders",
  "server_admins": "Owners and admins",
  "bot_tasks": "Tasks",
};

/// AppNotificationsControls.tsx GROUP_META summaries (English catalog).
const appNotificationGroupSummaries = <String, String>{
  "server": "Server information",
  "agent": "Directory, profiles, and status",
  "channel": "Public channel information",
  "computer": "Status and version",
  "agent_reminder_write": "Write due reminders (official apps only)",
  "server_admins": "See which people are owners and admins of this server",
  "bot_tasks": "Create tasks as the App in channels it has joined, and assign and update the ones it created",
};

/// AppNotificationsControls.tsx EVENT_LABEL_ID (English catalog).
const appNotificationEventLabels = <String, String>{
  "server.member_added": "Member added",
  "server.member_removed": "Member removed",
  "server.member_role_changed": "Member role changed",
  "server.config_updated": "Server configuration updated",
  "server.public_channel_created": "Public channel created",
  "server.public_channel_archived": "Public channel archived",
  "server.plan_changed": "Plan status changed",
  "agent.status_changed": "Agent status changed",
  "agent.profile_updated": "Agent profile updated",
  "agent.runtime_changed": "Agent runtime changed",
  "agent.model_changed": "Agent model changed",
  "agent.removed": "Agent removed",
  "channel.member_added": "Public channel member added",
  "channel.member_removed": "Public channel member removed",
  "channel.config_updated": "Public channel configuration updated",
  "channel.archived": "Public channel archived",
  "thread.created": "Public thread created",
  "thread.resolved": "Public thread resolved",
  "computer.online": "Computer online",
  "computer.offline": "Computer offline",
  "computer.version_changed": "Computer version changed",
  "computer.agent_started": "Agent process started",
  "computer.agent_stopped": "Agent process stopped",
};
