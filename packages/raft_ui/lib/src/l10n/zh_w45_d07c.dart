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
};
