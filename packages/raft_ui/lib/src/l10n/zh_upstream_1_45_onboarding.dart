// Web v1.45 server setup onboarding and the slow session restore
// (ServerSetupComputerRuntimeStep, RuntimesNotReportedHint,
// ServerSetupRuntimeRows, FirstAgentStartFailureNotice,
// ServerSetupHandoffStep, AuthBootstrapStatus). English key -> Web zh-cn
// wording, verbatim (packages/web/src/i18n/messages/zh-cn.ts, tag v1.45.0).
const Map<String, String> zhCatalogUpstream145Onboarding = {
  // auth.bootstrap.restoreSlow
  'This is taking longer than usual.': '比平时慢了一些。',
  // onboarding.computerRuntime.runtimesNotReported
  "{computer} is online but hasn't listed its runtimes yet. Restart Raft Computer there.":
      '{computer} 已在线，但还没列出它的运行时。请在那台电脑上重启 Raft Computer。',
  // onboarding.computerRuntime.runtimeDetectionIncomplete
  "Runtime detection didn't finish.": '运行时检测没有完成。',
  // onboarding.computerRuntime.runtimesCheckAgainNotAllowed
  "Ask this Computer's creator or someone with the Edit Machines capability to check again.":
      '请让这台 Computer 的创建者或有「编辑计算机」权限的人重新检查。',
  // onboarding.computerRuntime.runtimesNotReportedStartOver
  'Still stuck? <link>Start over</link>.': '还是不行？<link>重新开始</link>。',
  // onboarding.computerRuntime.signInTitle
  'Sign in to a runtime': '登录一个运行时',
  // onboarding.computerRuntime.signInBody
  "The runtimes on {computer} aren't signed in yet. Sign in to one so {name} can start.":
      '{computer} 上的运行时都还没登录。登录其中一个，{name} 才能启动。',
  // onboarding.computerRuntime.detectedNotSignedIn
  'Detected · not signed in': '已检测到 · 未登录',
  // onboarding.computerRuntime.runtimeNameNotSignedIn
  '{runtime} (not signed in)': '{runtime}（未登录）',
  // runtime.picker.limited
  'Limited': '能力有限',
  // runtime.capabilityHint.*
  "May take longer on complex tasks in Raft, because it can't split work into parallel tasks.":
      '在 Raft 里处理复杂任务可能更慢，因为它不能把工作拆成并行任务。',
  'May use more tokens in Raft than recommended runtimes for the same work.':
      '做同样的工作，在 Raft 里可能比推荐的运行时更费 token。',
  "May take longer and may use more tokens in Raft than recommended runtimes, because it can't split work into parallel tasks.":
      '在 Raft 里可能比推荐的运行时更慢、更费 token，因为它不能把工作拆成并行任务。',
  "May use more tokens in Raft, and can't take new instructions until it finishes the current task.":
      '在 Raft 里可能更费 token，而且做完当前任务前不能接收新指令。',
  "May be harder to correct in Raft: it can't take new instructions mid-task or split work into parallel tasks.":
      '在 Raft 里可能更难及时纠正：它干活时不能接收新指令，也不能分头并行。',
  "May be harder to correct and may use more tokens in Raft: it can't take new instructions mid-task or work in parallel.":
      '在 Raft 里可能更难及时纠正，也可能更费 token：它干活时不能接收新指令，也不能分头并行。',
  // W45-14-06 the handoff when the first agent could not start.
  'One more step': '还差一步',
  'Skip for now': '先跳过',
  "{name} couldn't start": '{name} 没能启动',
  "{runtime} isn't signed in on {computer}. Sign in, and {name} will start.":
      '{runtime} 在 {computer} 上还没登录。登录后，{name} 就会启动。',
  "{runtime} on {computer} didn't start. Switch {name} to another runtime, or restart Raft Computer there.": '{computer} 上的 {runtime} 没能启动。可以把 {name} 换到其他运行时，或者在那台电脑上重启 Raft Computer。',
  "{runtime} on {computer} didn't start. Restart Raft Computer there, or skip for now and switch {name} to another runtime from {name}'s profile.": '{computer} 上的 {runtime} 没能启动。请在那台电脑上重启 Raft Computer，或者先跳过，再到 {name} 的资料页换一个运行时。',
  'Or <link>switch to another runtime</link>.': '或者<link>换一个运行时</link>。',
  'Switch runtime': '换运行时',
};
