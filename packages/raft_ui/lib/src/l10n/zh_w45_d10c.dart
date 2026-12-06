// Chinese (zh) strings, see the catalog header in ../localization.dart.
// English source text is the key. Part of `raftChinese` (merged by the generated zh_index.g.dart).
//
// Web v1.45 Apps parity (domain 10, W45-10-07 to -11): who can use an
// installed App, the server vouch, its card buttons and its privacy notes
// (packages/web/src/i18n/messages/zh-cn.ts `apps.detail.access.*`,
// `apps.addDialog.access.*`, `settings.connectedApps.serverVouch.*`,
// `settings.connectedApps.cardButtons.*`, `apps.detail.inRaft.cards.*`,
// `apps.detail.privacy.*`).
const Map<String, String> zhCatalogW45D10c = {
  // InstallAgentAccessChoice.tsx.
  'Who can use it': '使用范围',
  'Selected agents': '选定的 Agent',
  'Every agent in this server, new ones too.': '服务器里的所有 Agent，包括以后新建的。',
  'None at first. Turn agents on in its details after you add it.':
      '先都不开。添加后在它的详情里打开。',
  '{app} suggests Selected agents.': '{app} 建议选「选定的 Agent」。',
  // InstalledAppAgentAccess.tsx, AgentAccessScopeRow.tsx,
  // AgentAccessChangeConfirm.tsx (W45-10-08). Web's plurals are one key per
  // form here.
  'Each signs in as itself, never with anyone’s account.':
      'Agent 用自己的身份登录，不借任何人的账户。',
  'Available to': '开放给',
  'All agents. An owner or admin chooses.': '全部 Agent。由所有者或管理员决定。',
  'Selected agents. An owner or admin chooses.': '选定的 Agent。由所有者或管理员决定。',
  'No agents in {server} yet.': '{server} 里还没有 Agent。',
  'Couldn’t read which agents this changes. Try again.': '没能读到会影响哪些 Agent，请重试。',
  'Turn off {app} for 1 agent?': '为 1 个 Agent 关掉 {app}？',
  'Turn off {app} for {count} agents?': '为 {count} 个 Agent 关掉 {app}？',
  'Switch {app} to selected agents?': '把 {app} 改为选定的 Agent？',
  'Only selected agents will be able to use it. New agents start off.':
      '只有选定的 Agent 能用它。新建的 Agent 默认关闭。',
  'Turn off for 1 agent': '为 1 个 Agent 关掉',
  'Turn off for {count} agents': '为 {count} 个 Agent 关掉',
  'Turn on {app} for 1 agent?': '为 1 个 Agent 打开 {app}？',
  'Turn on {app} for {count} agents?': '为 {count} 个 Agent 打开 {app}？',
  'Switch {app} to all agents?': '把 {app} 改为全部 Agent？',
  'New agents will be able to use it too.': '以后新建的 Agent 也能用它。',
  'Turn on for 1 agent': '为 1 个 Agent 打开',
  'Turn on for {count} agents': '为 {count} 个 Agent 打开',
  'Turns off · {count}': '将关掉 · {count}',
  'They haven’t used it yet. Switching back to All agents turns them on again.':
      '它们还没用过。切回「全部 Agent」会重新打开。',
  'Stays on · {count}': '保持打开 · {count}',
  'They already have access, so they keep it.': '它们已有访问权限，保持打开。',
  'Turns on · {count}': '将打开 · {count}',
  'They can use it right away.': '它们马上就能用。',
  'Stays off · {count}': '保持关闭 · {count}',
  'Someone turned them off. Turn them on one by one in the list.':
      '有人关掉了它们。要打开，请在列表里逐个打开。',
  'Switch': '切换',
  'Changing…': '正在更改…',
  'The agents this changes are different now. Check the lists again.':
      '受影响的 Agent 有变化，请再看一下名单。',
  // AppServerVouchSwitch.tsx, AgentAccessVouchRow.tsx (W45-10-07).
  'All agents on this server can use it': '本服务器的所有 Agent 都可以使用',
  'They get access without anyone approving each agent, even after whoever made the app leaves or stops being an admin. Turning this off stops new access only; access already given stays.':
      '无需逐个批准，Agent 即可获得访问权限，即使创建此应用的人之后离开或不再是管理员。关闭后只停止新的授权，已授予的访问权限保留。',
  'Which agents can use it is set on this app’s details.':
      '能用它的 Agent 在这个应用的详情里设置。',
  'Open details': '打开详情',
  'No approval needed for each agent.': '无需逐个批准 Agent。',
  'No approval needed for each agent. An owner or admin chooses.':
      '无需逐个批准 Agent。由所有者或管理员决定。',
  'New agents will be able to use it too. It keeps working if whoever made it leaves or stops being an admin. Turning it off later only stops new access.':
      '以后新建的 Agent 也能用它。即使创建它的人离开或不再是管理员，它也照常可用。之后关闭只会停止新的访问。',
  // InstalledAppPrivacy.tsx, appPrivacyLines.ts (W45-10-11).
  'Privacy and permissions': '隐私与权限',
  'What it can see in Raft': '在 Raft 里能看到什么',
  'Raft checks it against what was approved': '由 Raft 按权限核对',
  'Your name and avatar': '你的名字和头像',
  'Which server you’re on': '你在哪个服务器',
  'Your email address': '你的邮箱',
  'Agents’ names and avatars (not their conversations)': 'Agent 的名字和头像（不含对话）',
  'Which computer each agent runs on, and the people who own or attached it (only a private ID for people the hidden member list keeps from you)':
      '每个 Agent 在哪台电脑上运行，以及电脑的所有者和授权人（成员列表对你隐藏的人只有私有 ID）',
  'Which Apps this server has': '这个服务器装了哪些应用',
  'Send messages to the agent you authorize': '给你授权的 Agent 发消息',
  'Ask the agent you authorize to take an action': '请你授权的 Agent 执行操作',
  'Ask agents what they’re doing': '问 Agent 在做什么',
  'Another permission: {name}': '其他权限：{name}',
  'Can’t see': '看不到',
  'Only in channels @{handle} is invited to, and DMs sent to it':
      '只在邀请了 @{handle} 的频道里，以及发给它的私信里',
  'Without anyone signing in, it can also read:': '不用有人登录，它自己也能读：',
  'Without anyone signing in, it reads nothing here.': '没人登录时，它在这里什么也读不到。',
  'The server and members’ roles': '服务器与成员角色',
  'The agent list': 'Agent 列表',
  'The channel list': '频道列表',
  'The computer list': '电脑列表',
  'Agent reminders (it can set them)': 'Agent 提醒（它可以设置）',
  'Awaiting approval': '待批准',
  'What it keeps itself': '它自己保留什么',
  'Stated by {developer}': '由 {developer} 声明',
  'The developer hasn’t said.': '开发者没有说明。',
};
