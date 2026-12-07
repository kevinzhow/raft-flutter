// MCP App accounts (Web 1.45 settings.tabs.appAuthorizations,
// settings.authorizedAccounts.*, settings.mcpApp.accounts.*,
// settings.mcpApp.accountPicker.*, agent.mcpApps.accounts.*,
// actionCard.mcp.accounts.*), zh-cn as Web writes it.
const Map<String, String> zhCatalogMcpAccounts = <String, String>{
  "App authorizations": "应用授权",
  "Former member": "已离开的成员",
  "A member": "某位成员",
  "Disconnect {owner}'s {app} account?": "断开 {owner} 的 {app} 账号？",
  "Disconnect your {app} account": "断开你的 {app} 账号",
  "This signs the account out, removes it from every agent that uses it, and tells {owner}. Only {owner} can connect it again.":
      "这会退出该账号的登录，把它从所有使用它的 Agent 上移除，并通知 {owner}。只有 {owner} 能重新连接。",
  "Its agents stop using it right away. They can use another account if they're given one.":
      "使用它的 Agent 会立即停止使用。如果被授予了其他账号，它们可以改用那个账号。",
  "{owner}'s {app} account was disconnected.": "{owner} 的 {app} 账号已断开。",
  "Your {app} account was disconnected.": "你的 {app} 账号已断开。",
  "{name} was signed out.": "已退出 {name} 的登录。",
  "{name} was deleted.": "已删除 {name}。",
  "Couldn't load the accounts.": "无法加载账号。",
  "Accounts you connected": "你连接的账号",
  "Your own accounts you connected to apps, for agents to work as you. They disconnect if you leave {serverName}.":
      "你自己连给应用的账号，Agent 用它替你办事。你离开 {serverName} 时会断开。",
  "Team accounts": "团队账号",
  "One account for the whole server. Only admins see this part.":
      "整个服务器共用的账号。只有管理员能看到这一部分。",
  "Members' accounts": "成员的账号",
  "Accounts other members signed in to for agents in {serverName}. Only admins see this part. Disconnecting signs the account out and takes it away from every agent; the member is told.": "其他成员为 {serverName} 里的 Agent 登录的账号。只有管理员能看到这一部分。断开会退出该账号的登录，并从所有 Agent 上移除；该成员会收到通知。",
  "You haven't connected an account of your own to any app yet. Connect one from an app in Apps, or when an agent asks for it.":
      "还没有把自己的账号连给任何应用。可以到“应用”里的某个应用中连接，或在 Agent 请求时连接。",
  "Some use their own account": "部分 Agent 使用自己的账号",
  "New agents get it too": "新 Agent 也会使用",
  "{names} and {count} more": "{names} 和另外 {count} 个",
  "Sign-in expired": "登录已过期",
  "Signed in by {name}": "由 {name} 登录",
  "Fix it from {app}'s page in Apps.": "请在“应用”里的 {app} 页面处理。",
  "Sign in again to {name}": "重新登录 {name}",
  "Edit agents": "编辑 Agent",
  "Edit agents of {name}": "编辑 {name} 的 Agent",
  "another member": "其他成员",
  "Your account is signed out; this agent can't use the App until you sign in again":
      "你的账号已退出登录。你重新登录前，这个 Agent 无法使用此应用",
  "{owner}'s account is signed out; this agent can't use the App until they sign in again":
      "{owner} 的账号已退出登录。{owner} 重新登录前，这个 Agent 无法使用此应用",
  "{owner}'s account no longer works; saving switches it to yours":
      "{owner} 的账号已失效，保存后会改用你的账号",
  "Your own account takes priority": "优先使用你的个人账号",
  "{owner}'s own account takes priority": "优先使用 {owner} 的个人账号",
  "Uses your other account": "正在使用你的另一个账号",
  "Uses {owner}'s account": "正在使用 {owner} 的账号",
  "Uses {account}": "正在使用 {account}",
  "another team account": "另一个团队账号",
  "The App is turned off for this agent; saving turns it on":
      "已为这个 Agent 关闭此应用，保存后会重新开启",
  "The App is turned off for this agent": "已为这个 Agent 关闭此应用",
  "Doesn't have this App yet; saving turns it on": "还没有这个应用，保存后会为它开启",
  "In external channels": "在外部频道中",
  "Who uses the team account": "谁使用团队账号",
  "Who uses your account": "谁使用你的账号",
  "{app} · {account}": "{app} · {account}",
  "This is the default: agents without an account picked use it.":
      "这是默认账号：没有指定账号的 Agent 都用它。",
  "Search agents by name": "按名称搜索 Agent",
  "No agents match": "没有匹配的 Agent",
  "Also turns {app} on for {names}.": "同时为 {names} 开启 {app}。",
  "{names} will move to this account.": "{names} 将改用这个账号。",
  "Members can connect their own account": "成员可以连接自己的账号",
  "Each member chooses which agents use it. Admins can always connect their own account and a team account.":
      "每位成员自行选择哪些 Agent 使用它。管理员始终可以连接自己的账号和团队账号。",
  "Team account": "团队账号",
  "Your account": "你的账号",
  "{owner}'s account": "{owner} 的账号",
  "{agent} already uses it": "{agent} 已在使用",
  "Default for all agents": "所有 Agent 的默认账号",
  "Chosen by an admin": "由管理员选择",
  "{owner} gave it to {agent}": "{owner} 把它给了 {agent}",
  "Sign in with another {app} account": "用另一个 {app} 账号登录",
  "Sign in with your {app} account": "用你的 {app} 账号登录",
  "Connect a new team account": "连接新的团队账号",
  "Opens {app}'s sign-in page": "会打开 {app} 的登录页面",
  "{owner}'s account comes first. Only {owner} can take it back from {agent}.":
      "{owner} 的账号优先。只有 {owner} 可以从 {agent} 收回。",
  "Another member's account comes first. Only they can take it back from {agent}.":
      "另一位成员的账号优先。只有他们可以从 {agent} 收回。",
  "No team account yet.": "还没有团队账号。",
  "The team account an admin chose for {agent} can't be used now. Ask an admin.":
      "管理员为 {agent} 选择的团队账号现在无法使用。请联系管理员。",
  "Only an admin can choose which team account {agent} uses.":
      "只有管理员可以选择 {agent} 使用哪个团队账号。",
  "No account it can use": "没有可用的账号",
  "{who} · {account}": "{who} · {account}",
  "Uses now: {account}": "当前使用：{account}",
  "No one has given {agent} their own {app} account. A member can give theirs from App authorizations.":
      "还没有人把自己的 {app} 账号给 {agent}。成员可以在“应用授权”里给出自己的账号。",
  "No one has given {agent} their own {app} account.":
      "还没有人把自己的 {app} 账号给 {agent}。",
  "API-key connections are added in the App's settings.": "API 密钥连接需要在应用设置中添加。",
  "Sign in with {app}": "用 {app} 登录",
  "A personal account can only be given by the person who signed in to it.":
      "个人账号只能由登录它的人给出。",
};
