// Raft Web v1.45 domain 7c: the Computer page's `raft proc` jobs, Runtimes for
// Workers and Computer handover. Chinese taken from
// packages/web/src/i18n/messages/zh-cn.ts.
const Map<String, String> zhCatalogW45D07C = {
  // features/computer/MachineAgentProcJobs.tsx, procJobsCopy.ts and
  // MachineAgentList.tsx (machine.procJobs.*).
  "Jobs": "后台任务",
  "Running {duration}": "已运行 {duration}",
  "{minutes}m": "{minutes} 分钟",
  "{days}d {hours}h": "{days} 天 {hours} 小时",
  "{reason} · {ago}": "{reason} · {ago}",
  "Stopped by @{handle}": "已被 @{handle} 停止",
  "Stopped by a person": "已被他人停止",
  "Stopped at its memory cap": "超出内存上限，已停止",
  "Exited with code {code}": "已退出（代码 {code}）",
  "Exited ({signal})": "已退出（{signal}）",
  "Exited": "已退出",
  "{used} of {cap}": "{used} / {cap}",
  "{cap} cap": "上限 {cap}",
  "Stop {name}": "停止 {name}",
  "Stop {name}?": "停止 {name}？",
  "{agent} started this job. It gets 10 seconds to exit before it is killed, and it is not restarted. {agent} is told you stopped it.":
      "这个任务由 {agent} 启动。停止后它有 10 秒退出，超时将被强制结束，且不会自动重启。{agent} 会收到你停止了它的通知。",
  "Stop job": "停止任务",
  "{name} had already ended.": "{name} 已经结束了。",
  "Couldn’t stop {name}. Try again.": "未能停止 {name}，请重试。",
  "Update this Computer to stop its jobs from here.":
      "请先更新这台 Computer，才能在这里停止它的任务。",
  // W45-07-05: Runtimes for Workers (machine.workerRuntimes.*).
  "Runtimes for Workers": "Worker 可用的运行时",
  "Workers can always use their agent’s own runtime. Turn on another runtime to let Workers of agents on this Computer use it too: they run on this Computer’s sign-in and quota for it.": "Worker 总能用它所属 Agent 自己的运行时。打开另一个运行时后，这台 Computer 上 Agent 的 Worker 也能用它，用的是这台 Computer 上该运行时的登录和额度。",
  "This Computer reports no runtimes yet.": "这台 Computer 还没有报告任何运行时。",
  "@{name}, this Computer’s owner, or a server owner or admin can change this.":
      "@{name}（这台 Computer 的所有者）或服务器的所有者、管理员可以更改此项。",
  "This Computer is Public: any member of this server can change this.":
      "这台 Computer 是公共的：此服务器的任何成员都可以更改此项。",
  "Couldn’t change {runtime} for Workers. Try again.":
      "没能为 Worker 打开或关闭 {runtime}，请重试。",
  // W45-07-06: hand a Computer over (machine.handover.*).
  "Hand over": "更换授权人",
  "Hand over this Computer": "更换这台 Computer 的授权人",
  "Hand over to": "新授权人",
  "Choose an owner or admin": "选择一位所有者或管理员",
  "No owner or admin matches": "没有匹配的所有者或管理员",
  "It will be attached by them once they run raft-computer handover accept /{slug} on that machine and sign in with their own account, within 24 hours. Until then, nothing changes.": "对方要在 24 小时内到那台机器上运行 raft-computer handover accept /{slug}，并用自己的账号登录，之后才成为它的授权人。在那之前什么都不会变。",
  "Your Claude and Codex sign-ins on {computer} stay in use there after the handover: sign out of them on that machine.":
      "交接后，你在 {computer} 上的 Claude 和 Codex 登录仍会被使用：请到那台机器上退出登录。",
  "{name}'s Claude and Codex sign-ins on {computer} stay in use there after the handover. Raft tells {name} to sign out of them on that machine.": "交接后，{name} 在 {computer} 上的 Claude 和 Codex 登录仍会被使用。Raft 会提醒 {name} 到那台机器上退出登录。",
  "This machine is registered to the person who attached it, so it becomes registered to the new person too: they can then delete this Computer, they hold adoption rights on it, its old machine key, if it had one, is retired and stays refused, it appears in their legacy machines list, and they are the person named to ask when someone can't view an agent's context on it.": "这台机器登记在授权人名下，所以也会转到新授权人名下：之后对方可以删除这台 Computer，拥有它的接入权，它的旧机器密钥（如果有）会被停用并一直拒绝；它会出现在对方的旧机器列表里；有人看不了它上面 Agent 的上下文时，会被告知去问对方。",
  "Handing over…": "正在更换授权人…",
  "Couldn't hand over this Computer. Check who you chose and try again.":
      "没能更换授权人。请检查你选的人后再试一次。",
  "Handing over to {name}": "正在交给 {name}",
  "Handing over to you": "正在交给你",
  "{name} has until {expires} to sign in on this machine; then it is attached by them.":
      "{name} 在 {expires} 前到这台机器上登录后，就会成为它的授权人。",
  "To take it over, run raft-computer handover accept /{slug} on this machine and sign in with your account by {expires}. Then switch its Claude and Codex sign-ins to your own.": "要接手，请在 {expires} 前到这台机器上运行 raft-computer handover accept /{slug} 并用你的账号登录。之后把它的 Claude 和 Codex 登录换成你自己的。",
  "Cancel handover": "取消更换",
  "Couldn't cancel the handover. Try again.": "没能取消更换。请再试一次。",
  "Upgrade this Computer first: handing it over needs Raft Computer {version} or later.":
      "请先升级这台 Computer：更换授权人需要 Raft Computer {version} 或更高版本。",
};
