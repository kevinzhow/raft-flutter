// Chinese (zh) strings, see the catalog header in ../localization.dart.
// English source text is the key. Part of `raftChinese` (merged by the generated zh_index.g.dart).
// Web v1.45 Agent Context View (W45-15-15): zh-cn.ts wording verbatim.
const Map<String, String> zhCatalogAgentContextView = <String, String>{
  "Close context": "关闭上下文",
  "{agent} · {time}": "{agent} · {time}",
  "{computer} is offline, so this context can't be read right now. Try again once it's back.":
      "{computer} 离线，现在读不到这段上下文。等它重新上线再试。",
  "The Raft Computer on {computer} is too old to show contexts. Update it, then try again.":
      "{computer} 上的 Raft Computer 版本太旧，还不支持查看上下文。升级后再试。",
  "Not available for this runtime": "这个运行时暂不支持",
  "No session record yet": "还没有会话记录",
  "Not on a computer": "不在 Computer 上运行",
  "Couldn't check whether this context can be shown. Try again.":
      "没能确认这段上下文能否查看。请重试。",
  "{agent} moved to another computer while this was loading. Try again.":
      "加载期间 {agent} 换到了另一台机器。请重试。",
  "This message's context is no longer on {computer}: it may be older than {days, plural, one {# day} other {# days}}, or the session record was removed.":
      "{computer} 上已经没有这条消息的上下文：可能超过了 {days, plural, other {# 天}}，或者会话记录被删了。",
  "Loading took too long and was stopped. Try again.": "加载超时，已停止。请重试。",
  "This context is too large to show: the request, or the session it would be rebuilt from, is too long.":
      "这段上下文太大，无法显示：请求本身或用来重建它的会话太长。",
  "This context is too large to show: this agent's session is too long to rebuild it from.":
      "这段上下文太大，无法显示：这个 Agent 的会话太长，无法用它重建。",
  "This context is too large to show: the request itself is too large.":
      "这段上下文太大，无法显示：这次请求本身太大。",
  "This context is too large to show: rebuilding it went over the memory or record limit.":
      "这段上下文太大，无法显示：重建时超出了内存或记录数上限。",
  "{computer} couldn't read this context. Try again; if it keeps failing, tell {owner}, who owns {computer}.":
      "{computer} 读不出这段上下文。请重试；一直失败的话，告诉 {computer} 的主人 {owner}。",
  "{computer} couldn't read this context. Try again; if it keeps failing, tell whoever owns {computer}.":
      "{computer} 读不出这段上下文。请重试；一直失败的话，告诉这台机器的主人。",
  "This context can't be shown. Rebuilding it from the agent's session didn't match what the model received, and showing it anyway could mislead.":
      "这段上下文不能显示。从 Agent 的会话重建出来的内容和模型实际收到的对不上，硬显示出来可能会误导。",
  "This request was sent again with its images and files removed, so a rebuild wouldn't match what the model received.":
      "这次请求曾去掉图片和文件后重新发送，重建出来的内容不会和模型实际收到的一致。",
  "Update Raft on {computer} to show this session.":
      "在 {computer} 上更新 Raft 后即可显示这段会话。",
  "Raft didn't record this request: recording was off, or it failed, when it was sent. Later requests are recorded while it's on.":
      "Raft 没有记下这次请求：发送时记录没有开启，或者写入失败了。记录开启时，之后的请求都会被记下。",
  "Rebuilt from the agent's own session and checked against what the model received.":
      "从 Agent 自己的会话重建，并已和模型实际收到的内容核对过。",
  "Recorded by Raft when it was sent, and matched against the agent's next request.":
      "Raft 在发送时记下，并和 Agent 的下一次请求核对过。",
  "Rebuilt from this agent's {runtime} session. The system prompt and tools match what the model received exactly; the messages were checked only by count, so a small difference, such as an image the runtime swapped for text, wouldn't show here.":
      "根据这个 Agent 的 {runtime} 会话重建。系统提示词和工具列表与模型实际收到的逐字一致；消息只核对了条数，细小的差别（比如运行时把图片换成了文字）在这里看不出来。",
  "Rebuilt from the {runtime} runtime's own session. It couldn't be checked against what the model actually received.":
      "根据 {runtime} 运行时自己的会话重建，没法和模型实际收到的内容逐字核对。",
  "Raft recorded this when the request was sent, but couldn't confirm that this request is what sent the message.":
      "Raft 在发送请求时记录了这份内容，但没能确认这条消息是由这次请求发出的。",
  "We couldn't find the call that sent this message in this request. This is the last request {agent} made before sending it.":
      "在这次请求里没找到发出这条消息的那个调用。下面是 {agent} 发出这条消息之前的最后一次请求。",
  "This message was sent by this call": "这条消息是这个调用发出的",
  "Copy raw request": "复制原始请求",
  "Raw request copied": "已复制原始请求",
  "Couldn't copy the raw request": "没能复制原始请求",
  "Sent to the model": "发给模型的时间",
  "Read from": "读取自",
  "Contexts kept since": "上下文保留自",
  "Contents": "内容",
  "{total} ({cached} from cache)": "{total}（{cached} 来自缓存）",
  "{messages, plural, one {# message} other {# messages}} · {blocks, plural, =0 {no system prompt} one {system prompt} other {system prompt in # blocks}} · {tools, plural, one {# tool} other {# tools}}":
      "{messages, plural, other {# 条消息}} · {blocks, plural, =0 {没有系统提示词} =1 {系统提示词} other {系统提示词 # 段}} · {tools, plural, other {# 个工具}}",
  "Compacted": "已压缩",
  "{count} redacted · {kinds}": "已遮盖 {count} 处 · {kinds}",
  "System prompt": "系统提示词",
  "{count, plural, one {# block} other {# blocks}}":
      "{count, plural, other {# 段}}",
  "{count, plural, one {# character} other {# characters}}":
      "{count, plural, other {# 个字符}}",
  "Input schema": "输入定义",
  "No input schema kept": "没有保留输入定义",
  "Thinking block": "思考内容",
  "Result": "结果",
  "Image · {type} · {size} · not shown": "图片 · {type} · {size} · 不显示",
  "Earlier conversation compacted": "更早的对话已压缩",
  "The summary is encrypted and not shown.": "摘要已加密，不显示。",
  "Summary": "摘要",
  "A part this version can't show yet ({kind})": "这个版本还显示不了的内容（{kind}）",
  "#{index}": "#{index}",
  "system[{index}]": "system[{index}]",
  "{format} {version}": "{format} {version}",
  "{computer} · {source}": "{computer} · {source}",
  "{count} · {chars}": "{count} · {chars}",
  "Result · {tool}": "结果 · {tool}",
  "Error · {tool}": "错误 · {tool}",
  "Thinking · hidden": "思考 · 已隐藏",
  "Copy call ID {id}": "复制调用 ID {id}",
  "Call ID copied": "已复制调用 ID",
  "User": "用户",
  "Tool": "工具",
  "{name} {index}": "{name} {index}",
  "{count} {kind}": "{count} 处{kind}",
  "private key": "私钥",
  "Raft key": "Raft 密钥",
  "bearer token": "Bearer 令牌",
  "authorization header": "授权头",
  "vendor API key": "服务商 API 密钥",
  "GitHub token": "GitHub 令牌",
  "AWS key": "AWS 密钥",
  "Google API key": "Google API 密钥",
  "xAI key": "xAI 密钥",
  "JWT": "JWT",
  "secret value": "密钥赋值",
  "hex blob": "十六进制串",
  "URL query": "URL 查询参数",
  "URL credentials": "URL 凭据",
  "{name}": "{name}",
  "{name} · you": "{name} · 你",
  "Show all {count} lines": "显示全部 {count} 行",
  "{active} of {total}": "{active}/{total}",
  "{count, plural, one {# match} other {# matches}}": "{count} 处匹配",
  "Raft notices": "Raft 通知",
  "from Raft": "来自 Raft",
  "#{first}–#{last}": "#{first}–#{last}",
  "empty": "空",
  "no result": "无结果",
  "Succeeded": "成功",
  "Step {step} · Sent this message": "第 {step} 步 · 发出了这条消息",
  "Sent this message": "发出了这条消息",
  "to {target}": "发到 {target}",
  "Show command": "显示命令",
  "Hide command": "隐藏命令",
  "Raft delivered {count, plural, one {# notice} other {# notices}}":
      "Raft 送来 {count} 条通知",
  "Inbox {target}": "收件箱 {target}",
  "Inbox · {count, plural, one {# conversation} other {# conversations}}":
      "收件箱 · {count} 个会话",
  "new from @{sender}": "@{sender} 的新消息",
  "Task {ref} · {title}": "任务 {ref} · {title}",
  "{count, plural, one {# task} other {# tasks}} waiting on you":
      "{count} 个任务在等你",
  "@{sender} in {target}": "@{sender} 在 {target}",
  "{name} ({source}) in {target}": "{name}（{source}）在 {target}",
  "Message in {target}": "{target} 里的消息",
  "Raft notice": "Raft 通知",
  "Notice": "通知",
  "Latest from": "最新来自",
  "Latest message": "最新消息",
  "Why": "原因",
  "Sender description": "发送者简介",
  "Attachment": "附件",
  "Task conversation": "任务讨论区",
  "Other ({key})": "其他（{key}）",
  "Not shown": "未显示",
  "{count, plural, one {# attached item} other {# attached items}}":
      "{count, plural, other {# 项附带内容}}",
  "Original text": "原文",
  "Copy original text": "复制原文",
  "Original text copied": "已复制原文",
  "No messages to show with this filter.": "这个筛选下没有可显示的消息。",
  "Go to the call that sent this message": "跳到发出这条消息的调用",
  "Go to the top": "回到顶部",
  "Go to the last message": "跳到最后一条消息",
  "Viewed by": "谁看过",
  "Each view is recorded. Everyone who can open this context can see this list.":
      "每次查看都会留下记录。能打开这段上下文的人都能看到这个列表。",
  "Cancelled": "已取消",
  "Refused": "被拒绝",
  "Agent moved": "Agent 换了机器",
  "Not found": "没找到",
  "Timed out": "超时",
  "Runtime not supported": "运行时不支持",
  "Too large to show": "太大，无法显示",
  "View context": "查看上下文",
  "Retry view context": "重试查看上下文",
  "Couldn't check": "检查失败",
};
