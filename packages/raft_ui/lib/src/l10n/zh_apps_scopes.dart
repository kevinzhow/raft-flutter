// The Apps page's Yours and Discover scopes, its App card and details (Web
// 1.45 apps.card.*, apps.scope.*, apps.filter.*, apps.yours.*,
// apps.detail.*), zh-cn as Web writes it.
const Map<String, String> zhCatalogAppsScopes = <String, String>{
  "Official": "官方",
  "Yours": "你的",
  "Discover": "发现",
  "Source: {value}": "来源：{value}",
  "All apps": "全部应用",
  "Built in-house": "自建",
  "Built in-house · by {name}": "自建 · 由 {name} 创建",
  "Custom MCP": "自定义 MCP",
  "By {publisher}": "由 {publisher} 提供",
  "Listed by Raft": "由 Raft 上架",
  "10+ servers": "10+ 个服务器",
  "100+ servers": "100+ 个服务器",
  "1k+ servers": "1k+ 个服务器",
  "Update needs your approval": "更新需要你批准",
  "Can’t connect": "无法连接",
  "No apps yet": "还没有应用",
  "Server owners and admins add apps here.": "服务器的所有者和管理员可以在这里添加应用。",
  "Browse apps": "浏览应用",
  "No apps match this view": "没有符合此视图的应用",
  "Information": "信息",
  "Listed by": "上架方",
  "Website": "网站",
  "Remove from {server}": "从 {server} 移除",
  "Agents can’t use it anymore. You can add it again later.":
      "Agent 马上不能再用它。以后可以重新添加。",
  "Remove {app}": "移除 {app}",
  "Listed as {name}'s MCP server reports them, in its own words.":
      "按 {name} 的 MCP 服务器报的原样列出，说明也是它自己写的。",
  "Can't reach the server": "连不上这个服务器",
  "Agents can't use its tools until it answers. An admin can check it again.":
      "连上之前，Agent 用不了它的工具。管理员可以重新检查。",
  "checked {when}": "上次检查 {when}",
  "Basic information": "基础信息",
  "Makes changes": "会改动",
  "Not marked by the server": "服务没标",
  // Remove an App from this Server (Web AppRemoveDialog, appRemoveLines).
  "Remove {app} from {server}?": "从 {server} 移除 {app}？",
  "You can add it again later. Members will see it disappear from Apps.":
      "以后可以重新添加。成员会看到它从应用里消失。",
  "Every agent loses it at once.": "所有 Agent 马上不能再用它。",
  "Every agent loses it at once, and its cards in chat stop responding.":
      "所有 Agent 马上不能再用它，它在聊天里的卡片不再响应。",
  "@{handle} is archived, and the tasks it claimed are released.":
      "@{handle} 会被归档，它认领的任务会被释放。",
  "The text it adds to every agent’s system prompt is removed.":
      "它加进 Agent 系统提示的那段文字会被删掉。",
  "Sign-ins to it with Raft on this server end.": "本服务器上用 Raft 登录它的会话会结束。",
  "Which agents can use it won’t be kept.": "不会保留哪些 Agent 能用它。",
  "Raft won’t add it back on its own: it stays removed until an owner or admin adds it again.":
      "Raft 不会再自动把它装回来，除非所有者或管理员再次添加。",
  "What it keeps itself stays with its developer (see {section}).":
      "它自己保存的数据留在开发者那边，见「{section}」。",
  "All its accounts are disconnected: the team's, and the ones members connected.":
      "它的账号都会断开：团队账号，和成员连的个人账号。",
  "Its team accounts are disconnected.": "它的团队账号会断开。",
  "The accounts members connected are disconnected.": "成员连的个人账号会断开。",
  "Nothing in {app} is deleted.": "{app} 里的内容不会被删除。",
  "Agents can’t use it anymore, and its cards stop responding. You can add it again later.":
      "Agent 马上不能再用它，它的卡片不再响应。以后可以重新添加。",
  "Agents can’t use it anymore, and its accounts are disconnected. You can add it again later.":
      "Agent 马上不能再用它，它的账号都会断开。以后可以重新添加。",
};
