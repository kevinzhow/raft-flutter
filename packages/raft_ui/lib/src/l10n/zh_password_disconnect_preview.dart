// Web 1.45.0 Settings > Account and auth.disconnectPreview messages.
const Map<String, String> zhCatalogPasswordDisconnectPreview = {
  "Changing your password signs you out everywhere.": "修改密码会让你在所有设备上退出登录。",
  "Setting a new password signs you out everywhere.": "设置新密码会让你在所有设备上退出登录。",
  "{computers, plural, one {# Computer} other {# Computers}}{agents, plural, =0 {} one { with # agent} other { with # agents}} will go offline. You can see which after signing in.": "{computers} 台计算机{agents, plural, =0 {} other {（上面共 # 个 Agent）}}会离线。登录后可以查看具体是哪些。",
  "This will disconnect:": "这会断开：",
  "{server} · {agents, plural, =0 {No agents on it} one {# agent stops} other {# agents stop}}":
      "{server} · {agents, plural, =0 {上面没有 Agent} other {# 个 Agent 会停止运行}}",
  "To reconnect a Computer, run raft-computer setup --machine on it and approve the sign-in with an owner or admin account: its page under Computers shows the exact command, and its agents come back with it.": "之后要重新接入计算机，在那台机器上运行 raft-computer setup --machine，并用所有者或管理员的账户批准登录：「计算机」里它的页面会给出完整命令，上面的 Agent 会一起恢复。",
};
