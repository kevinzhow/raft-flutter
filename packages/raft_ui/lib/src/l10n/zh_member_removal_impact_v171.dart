// Web v1.71.2 MemberRemovalImpactNote / LeaveServerConfirmDialog / RemoveMemberConfirmDialog strings.
const Map<String, String> zhCatalogMemberRemovalImpactV171 = {
  "{name} attached {computers, plural, one {# Computer} other {# Computers}} here: {names} ({agents, plural, one {# agent} other {# agents}} in all).":
      "{name} 是这 {computers} 台 Computer 的授权人：{names}（共 {agents} 个 Agent）。",
  "You attached {computers, plural, one {# Computer} other {# Computers}} here: {names} ({agents, plural, one {# agent} other {# agents}} in all). Delete {computers, plural, one {it} other {them}} before you can leave.": "你是这 {computers} 台 Computer 的授权人：{names}（共 {agents} 个 Agent）。先删除 Computer，才能退出。",
  "You attached {computers, plural, one {# Computer} other {# Computers}} here: {names}. To leave this server later, you'll first delete {computers, plural, one {it} other {them}}.": "你是这里 {computers, plural, other {# 台 Computer}} 的授权人：{names}。之后要离开这个服务器，需要先删除它们。",
  "You handed over {names} here. Your Claude and Codex sign-ins on {computers, plural, one {it} other {them}} stay in use: sign out of them on {computers, plural, one {that machine} other {each machine}}.": "你已把 {names} 交给别人。你在{computers, plural, =1 {那台机器} other {这些机器}}上的 Claude 和 Codex 登录仍在被使用，请到{computers, plural, =1 {那台机器} other {每台机器}}上退出登录。",
  "{agents, plural, =0 {No agents} one {# agent} other {# agents}}{others, plural, =0 {} one {, # of them someone else's} other {, # of them other people's}}":
      "{agents} 个 Agent{others, plural, =0 {} other {，其中 # 个属于其他人}}",
  "Confirming disconnects the Computers listed above, then removes {name}. Their agents stay on them, offline, and have to be moved to another computer.":
      "确认后会先断开上面列出的 Computer，再移除 {name}。上面的 Agent 会留在原处并离线，需要移到另一台 Computer 上。",
  "Can't be reconnected afterwards: setting it up again adds a new Computer.":
      "断开后无法重新连接：重新设置会添加一台新的 Computer。",
  "Disconnect these computers and remove": "断开这些 Computer 并移除",
};
