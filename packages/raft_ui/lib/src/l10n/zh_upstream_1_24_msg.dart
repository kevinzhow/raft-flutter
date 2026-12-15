// Chinese (zh) strings, see the catalog header in ../localization.dart.
// English source text is the key. Part of `raftChinese` (merged by the generated zh_index.g.dart).
// Web v1.24.0-source.1 en.ts / zh-cn.ts wording verbatim: WP-MSG (message rows).
const Map<String, String> zhCatalogUpstream124Msg = <String, String>{
  // Hover toolbar (message.messageItem.quickReaction.*; moreActions is in
  // zh_upstream_1_24_pin.dart).
  "Like": "点赞",
  "Remove like": "取消点赞",
  "Remove {emoji}": "取消 {emoji}",
  "{action} · hover for more reactions": "{action} · 悬停选择其他表情",
  // Agent typing line (message.agentTyping.typing.*). The Web "many" form
  // counts every agent in Chinese, the others past two in English: the
  // caller passes the whole count as {others} in Chinese.
  "{first} is typing…": "{first} 正在输入…",
  "{first} and {second} are typing…": "{first} 和 {second} 正在输入…",
  "{first}, {second} and {third} are typing…":
      "{first}、{second} 和 {third} 正在输入…",
  "{first}, {second} and {others} other agent are typing…":
      "{first}、{second} 等 {others} 个 Agent 正在输入…",
  "{first}, {second} and {others} other agents are typing…":
      "{first}、{second} 等 {others} 个 Agent 正在输入…",
  // RFC 077 delegated messages (message.delegated.*).
  "sent by {name}": "由 {name} 代发",
  "(sent by {name})": "（由 {name} 代发）",
  "sent by a deleted assistant": "由已删除的助理代发",
  "(sent by a deleted assistant)": "（由已删除的助理代发）",
  "This message was retracted.": "这条消息已撤回。",
  // The edited marker and its tooltip (message.edited.*), Web
  // v1.63.0-source.1 zh-cn.ts.
  "(edited)": "（已编辑）",
  "Edited {time}": "编辑于 {time}",
  // A deleted message's line, worded by who deleted it (message.deleted.*),
  // Web v1.63.0-source.1 zh-cn.ts.
  "You deleted this message (only for you)": "你删除了这条消息（只对你）",
  "You deleted this message": "你删除了这条消息",
  "{name} deleted a message": "{name} 删除了一条消息",
  // An edit that can't be saved hands its text to the composer with one of
  // these (message.edit.expired, limitReached, deletedElsewhere), Web
  // v1.63.0-source.1 zh-cn.ts.
  "Sent more than {minutes, plural, one {# minute} other {# minutes}} ago, so it can't be edited. Your edited text is in the box, to send as a new message.":
      "发出已超过 {minutes} 分钟，不能再编辑。改好的文字放进了输入框，可以作为新消息发出。",
  "This message has been edited {count} times and can't be edited again. Your edited text is in the box, to send as a new message.":
      "这条消息已经改过 {count} 次，不能再改。改好的文字放进了输入框，可以作为新消息发出。",
  "This message was deleted on another device. Your edited text is in the box.":
      "这条消息已在别的设备上删除，改好的文字放进了输入框。",
  // The message edit box and its notices (message.edit.placeholder, hint,
  // rateLimited, conflict, showCurrent, overwrite, readOnlyUnsaved, readOnly,
  // copyText, unavailable, openFailed), Web v1.63.0-source.1 zh-cn.ts.
  "Edit message": "编辑消息",
  "Esc to <cancel>cancel</cancel> · {saveKey} to <save>save</save>":
      "Esc <cancel>取消</cancel> · {saveKey} <save>保存</save>",
  "You're editing too fast. Save again in {seconds, plural, one {# second} other {# seconds}}.":
      "改得太快了，{seconds} 秒后再保存。",
  "This message was just edited on another device.": "这条消息刚在别的设备上改过。",
  "See current version": "看看现在的版本",
  "Overwrite with mine": "用我的覆盖",
  "You can't post here now, so your edit wasn't saved.": "你现在不能在这里发言，修改没有保存。",
  "You can't post here now.": "你现在不能在这里发言。",
  "Copy edited text": "复制改好的文字",
  "This message can't be edited": "这条消息不能编辑",
  "Couldn't start editing. Try again.": "没能开始编辑，请再试一次。",
  // The phone's edit bar (message.edit.editing, cancel), Web v1.63.0-source.1
  // zh-cn.ts.
  "Editing": "正在编辑",
  "Cancel edit": "取消编辑",
  // External identities (message.externalIdentity.*, message.author.*).
  // The chat app a bridge connects (message.externalIdentity.provider.feishu),
  // Web v1.63.0-source.1 zh-cn.ts. Slack's own label is already in the catalog.
  "Feishu": "飞书",
  "App": "应用",
  "{provider} · {kind}": "{provider} · {kind}",
  "Posted as {name}": "以 {name} 名义发送",
  "Slack user {id}": "Slack 用户 {id}",
  // Card messages (message.messageCard.updated).
  "Updated {time}": "更新于 {time}",
  // Typing line in a channel (message.agentTyping.workingHere, typingAndOthers,
  // typingRow).
  "{count} agent working here": "{count} 个 Agent 正在这里工作",
  "{count} agents working here": "{count} 个 Agent 正在这里工作",
  "{typing} · {others} other working": "{typing} · 另外 {others} 个在工作",
  "{typing} · {others} others working": "{typing} · 另外 {others} 个在工作",
  "Typing…": "正在输入…",
  // Forwarded bundles (message.forwardedBundle.fromTask).
  "from {target} · {title}": "来自 {target} · {title}",
  // Mention hover activity (activity.log.freshnessHold.*).
  "Reading new messages before sending": "发送前先读新消息",
  "Reading new messages before claiming the task": "认领任务前先读新消息",
  "Reading new messages before changing the task": "修改任务前先读新消息",
  "Reading new messages before updating the task": "更新任务前先读新消息",
  // Select mode Copy links (message.forward.linkCopied, other form; the one
  // form is "Link copied." in zh_upstream_1_24_art1.dart).
  "{count} links copied.": "已复制 {count} 条链接。",
};
