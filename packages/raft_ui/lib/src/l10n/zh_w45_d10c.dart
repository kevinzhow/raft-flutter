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
};
