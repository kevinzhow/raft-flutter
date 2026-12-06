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
  // Flutter only: a row for an agent the change names that this app can't
  // name (Web leaves it out, so its count and its list can disagree).
  'Unknown agent': '未知 Agent',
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
  // W45-10-10 card buttons
  'Action endpoint': '操作端点',
  'Allow card buttons to run actions': '允许卡片按钮执行操作',
  'Allow card buttons to run actions?': '允许卡片按钮执行操作？',
  'Allowed before': '之前允许的地址',
  'Allowed by {name} on {date}': '{name} 于 {date} 允许',
  "Allowed by {name} on {date}. Members' presses on this App's cards are sent here.":
      '由 {name} 于 {date}允许。成员在此应用卡片上的操作会发送到这里。',
  "Allowed on {date}. Members' presses on this App's cards are sent here.":
      '{date}允许。成员在此应用卡片上的操作会发送到这里。',
  "Card buttons work again once it's back.": '恢复后，按钮会自动可用。',
  'Changed': '已变更',
  "Couldn't save this change. Try again.": '没能保存这项更改，请重试。',
  "Its card buttons only open links for now. Once you allow them, a member's press is sent to this address and the App acts on it.":
      '目前它的卡片按钮只能打开链接。允许后，成员按下按钮时会发送到这个地址，由应用处理。',
  'Off. Cards still unfurl; their buttons only open links.':
      '已关闭。卡片照常展开，按钮只能打开链接。',
  "On by default for an App made in this server. Members' presses on its cards are sent here.":
      '本服务器做的应用默认开启。成员在它的卡片上按按钮，会发到这个地址。',
  'Once {app}’s links unfurl into cards, members can press the buttons on them.':
      '{app} 的链接展开成卡片后，成员可以直接点卡片上的按钮。',
  'Once {app}’s links unfurl into cards, members can press the buttons on them. Once allowed, Raft sends each press, and who pressed it, to {app}.':
      '{app} 的链接展开成卡片后，成员可以直接点卡片上的按钮。允许后，成员点按钮时，Raft 会把这次操作和点的人是谁发给 {app}。',
  "Paused: Raft can't verify this App's domain right now.":
      '已暂停：Raft 暂时验证不了这个应用的域名。',
  'Raft can’t verify {app}’s site right now, so its buttons are paused. They work again once it’s back.':
      'Raft 暂时验证不了 {app} 的网站，按钮先停用，恢复后自动可用。',
  'Raft is reviewing where the buttons send presses. You can turn them on once it’s reviewed; until then they only open links.':
      '按钮的接收地址正在等 Raft 审核。审核通过后才能开启，在那之前按钮只能打开链接。',
  'Revoke card actions?': '撤销卡片操作权限？',
  'Switch off': '关闭',
  'Switch off card buttons?': '关闭卡片按钮？',
  'Switch on': '开启',
  'Switched off by {name} on {date}. Its card buttons only open links until you switch them on.':
      '{name} 于 {date} 关闭。重新开启之前，它的卡片按钮只能打开链接。',
  'Switched off on {date}. Its card buttons only open links until you switch them on.':
      '于 {date} 关闭。重新开启之前，它的卡片按钮只能打开链接。',
  "Switched off: its card buttons only open links. Switch them on to send members' presses to this address.":
      '已关闭：它的卡片按钮只能打开链接。开启后，成员按按钮会发到这个地址。',
  "Switched on by {name} on {date}. Members' presses on this App's cards are sent here.":
      '{name} 于 {date} 开启。成员在这个应用的卡片上按按钮，会发到这个地址。',
  "Switched on on {date}. Members' presses on this App's cards are sent here.":
      '于 {date} 开启。成员在这个应用的卡片上按按钮，会发到这个地址。',
  "The App changed this address. Approve it in Approve update on the App's page; until then its buttons only open links.":
      '应用更改了这个地址。请在应用页面的批准更新中批准；在此之前按钮只能打开链接。',
  "This App hasn't set an action endpoint, so its card buttons only open links.":
      '此应用还没有设置操作端点，卡片按钮只能打开链接。',
  "This App's action endpoint is waiting for Raft's review. You can allow it here once it's reviewed; until then its card buttons only open links.":
      '这个应用的操作地址正在等 Raft 审核。审核通过后可以在这里允许；在那之前，它的卡片按钮只能打开链接。',
  'This update changes where the buttons send presses. Until you approve it, they only open links.':
      '这次更新换了按钮的接收地址。批准更新前按钮先停用，卡片只能打开链接。',
  'Waiting for review': '等待审核',
  'Waiting for update approval': '等批准更新',
  "When a member presses a button on {app}'s cards in {server}, Raft sends the press, and who pressed it, to:":
      '成员在 {server} 中按下 {app} 卡片上的按钮时，Raft 会把这次操作和按下的人发送到：',
  'When a member presses a button on {app}’s cards in {server}, Raft sends the press, and who pressed it, to {app}.':
      '成员在 {server} 点 {app} 卡片上的按钮时，Raft 会把这次操作和点的人是谁发给 {app}。',
  '{app} changed its action endpoint just now. Check the new address before you allow it.':
      '{app} 刚刚更改了操作端点。请先确认新地址再允许。',
  '{app} changed where its card buttons send presses just now. Allow again to turn them on with the change.':
      '{app} 刚刚换了卡片按钮的接收地址。再允许一次，就按新的地址开启。',
  "{app} is an official App: Raft reviewed it, and its card buttons work in every server. There's nothing to change here.":
      '{app} 是官方应用：Raft 审核过它，它的卡片按钮在所有服务器上都能用，这里不需要设置。',
  "{app} then acts on it with its own access. Raft hasn't reviewed this App. This applies in this server only, and if the App changes the address you'll be asked again.":
      '之后由 {app} 用它自己的权限执行。此应用未经 Raft 审核。仅在本服务器生效；应用更改地址后需要重新允许。',
  "{app}'s card buttons go back to only opening links, on cards already posted too. You can allow them again later.":
      '{app} 的卡片按钮将只能打开链接，已发出的卡片也一样。之后可以再次允许。',
  "{app}'s card buttons go back to only opening links, on cards already posted too. You can switch them on again later.":
      '{app} 的卡片按钮将只能打开链接，已发出的卡片也一样。之后可以再次开启。',
};
