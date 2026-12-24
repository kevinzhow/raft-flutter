// Web v1.71.2 Settings › IM bridges (settings.imBridges.* in
// packages/web/src/i18n/messages/{en,zh-cn}.ts).

const Map<String, String> zhCatalogImBridgesV171 = <String, String>{
  " “{name}”": "「{name}」",
  "@ mentions": "@ 提及",
  "A channel you can't see": "你看不到的频道",
  "A message couldn't reach {provider}, so later ones are held.":
      "有一条消息发不到{provider}，后面的消息在排队。",
  "A server owner or admin can connect {providers, select, slack {Slack} feishu {Feishu} other {Slack or Feishu}}.": "服务器所有者或管理员可以连接{providers, select, slack { Slack} feishu {飞书} other { Slack 或飞书}}。",
  "A server owner or admin can connect {providers}.":
      "服务器所有者或管理员可以连接 {providers}。",
  "Add the Raft app to it in Slack first": "先在 Slack 里把 Raft 应用加进这个频道",
  "Add the bot to it in Feishu first": "先在飞书里把机器人拉进这个群",
  "Add the bot to the Feishu group{remoteQ}, then enable.":
      "先把机器人拉进飞书群{remoteQ}，然后启用。",
  "An owner or admin can fix it": "所有者或管理员可以处理",
  "Ask your Feishu admin to approve the version in Feishu Admin → Workplace → App review. If the app's creator is the admin, it takes effect when published.":
      "请飞书企业管理员在「飞书管理后台 → 工作台 → 应用审核」里通过这个版本。如果建应用的人就是企业管理员，发布后就生效。",
  "Can't be connected": "不能连接",
  "Can't read its status right now": "暂时读不到状态",
  "Can't read {provider}'s status, so its channels aren't listed below for now":
      "读不到{provider}的状态，下面暂时不列出{provider}的频道",
  "Can't start syncing yet. Try again in a moment.": "还不能开始同步，请稍后重试。",
  "Card updates": "卡片更新",
  "Change the IM bridge of {channel}": "更换 {channel} 的 IM 桥接",
  "Change the {provider, select, slack {Slack channel} feishu {Feishu group} other {IM bridge}} for {channel}": "更换 {channel} 连接的{provider, select, slack { Slack 频道} feishu {飞书群} other { IM 桥接}}",
  "Confirm access": "去确认",
  "Confirmed by {who} on {date}": "{who} 于 {date}确认",
  "Confirming…": "正在确认…",
  "Connect a channel": "连接频道",
  "Connect an IM": "连接 IM",
  "Connect {channel} to an IM": "把 {channel} 连接到 IM",
  "Connect {channel} to {provider}": "把 {channel} 连到 {provider}",
  "Connect {providers, select, slack {Slack} feishu {Feishu} other {Slack or Feishu}} in Settings › IM bridges first.": "先在「设置 › IM 桥接」里连接{providers, select, slack { Slack} feishu {飞书} other { Slack 或飞书}}。",
  "Connected channels": "已连接的频道",
  "Connected to another channel": "已连接到另一个频道",
  "Connected · {name}": "已连接 · {name}",
  "Continue to Slack": "前往 Slack",
  "Continuing…": "正在继续…",
  "Couldn't check the app's permissions and files": "没能检查应用的权限和文件",
  "Couldn't check the latest state of the {provider} connection.":
      "没能检查{provider}连接的最新状态。",
  "Couldn't confirm Slack's authorization. Try again.": "没能确认 Slack 的授权，请重试。",
  "Couldn't load IM bridges.": "没能读到 IM 桥接。",
  "Couldn't load the latest state of IM bridges.": "没能读到 IM 桥接的最新状态。",
  "Couldn't load this channel's IM bridge.": "没能读到这个频道的 IM 桥接。",
  "Couldn't load which permissions are missing, or which files didn't reach Feishu.":
      "没能读到缺少哪些权限、哪些文件没发到飞书。",
  "Couldn't load {provider}'s {noun}s.": "没能读到{provider}的{noun}。",
  "Couldn't start connecting. Try again in a moment.": "没能开始连接，请稍后重试。",
  "Create an app on the Feishu Open Platform": "在飞书开放平台创建应用",
  "Deletions": "撤回和删除",
  "Disconnect and connect": "断开并连接",
  "Disconnect {channel} from {remote}?": "断开 {channel} 和 {remote}？",
  "Disconnect “{old}” and connect “{new}”?": "断开「{old}」，改连「{new}」？",
  "Doesn't apply in this direction": "这个方向不适用",
  "Doesn't sync": "不同步",
  "Edits": "编辑",
  "External groups can't be connected": "外部群不能连接",
  "External groups can't be connected. Choose a group inside your organization.":
      "外部群不能连接，请换一个企业内部的群。",
  "Feishu group": "飞书群",
  "Feishu members show without their real names and can't be @-mentioned from Raft.":
      "飞书成员不显示真实名字，在 Raft 里也不能 @ 他们。",
  "Fix the {provider} connection to choose a {noun}.":
      "{provider}的连接需要处理，处理好才能选择{noun}。",
  "Give the app Feishu's “Read all messages in associated group chat” permission (im:message.group_msg), then confirm here. Once covers your whole organization.":
      "给应用开通飞书的「获取群组中所有消息」权限（im:message.group_msg），然后在这里确认。整个企业确认一次就行。",
  "IM": "IM",
  "IM bridge": "IM 桥接",
  "If the Feishu app doesn't have “Read all messages in associated group chat” yet, only messages that @ the bot come into Raft.":
      "如果飞书应用还没有「获取群组中所有消息」权限，群里只有 @ 机器人的消息会同步到 Raft。",
  "Images and files": "图片和文件",
  "Images and files from Raft show in Feishu as a link to Raft.":
      "从 Raft 发出的图片和文件，在飞书里只显示为 Raft 链接。",
  "Images and files sent in Feishu show in Raft as unavailable. Raft uses this only for files in messages the bot receives, never to read chat history.":
      "飞书里发送的图片和文件，在 Raft 里显示为不可用。这个权限只用来下载机器人收到的文件，不会读取聊天记录。",
  "In the Feishu developer console, add the permission to the app and publish a new version.":
      "在飞书开发者后台给应用加上这个权限，发布新版本。",
  "Make sure the Raft app is in {remote} in Slack, then try again.":
      "请确认 Raft 应用已加入 Slack 的 {remote}，然后重试。",
  "Messages aren't syncing.": "消息没有在同步。",
  "Messages here appear in the channel or group you choose, and theirs appear here.":
      "这个频道的消息会出现在你选的频道或群里，那边的消息也会出现在这里。",
  "Messages here appear in the {provider, select, slack {Slack channel} feishu {Feishu group} other {channel or group}} you choose, and theirs appear here.": "这里的消息会出现在你选的{provider, select, slack { Slack 频道} feishu {飞书群} other {频道或群}}里，那边的消息也会出现在这里。",
  "Messages still sync.": "消息照常同步。",
  "Messages still sync. Add these under Permissions in the Feishu developer console, publish a new version, and have a Feishu tenant admin approve it under Admin Console › Workplace › App Review.": "消息照常同步。在飞书开发者后台的「权限管理」里开通这些权限，再发布新版本，并请飞书企业管理员在「飞书管理后台 › 工作台 › 应用审核」里通过。",
  "My Feishu admin approved “Read all messages in associated group chat”":
      "飞书企业管理员已通过「获取群组中所有消息」权限",
  "Next: add the callback URL": "下一步：添加回调地址",
  "Next: confirm the “Read all messages in associated group chat” permission":
      "下一步：确认「获取群组中所有消息」权限",
  "No IMs connected yet": "还没有连接 IM",
  "No channels are connected yet.": "还没有连接任何频道。",
  "Not confirmed yet.": "还没有确认。",
  "Only a server owner or admin can change these.": "只有服务器所有者或管理员可以修改这里的设置。",
  "Only groups the bot is in are listed. To use another, add the bot to it in Feishu.":
      "只列出机器人所在的群。要连别的群，先在飞书里把机器人拉进群。",
  "Open {provider} connection": "打开{provider}连接",
  "Pause sync": "暂停同步",
  "Paused by an owner or admin": "由所有者或管理员暂停",
  "Raft → {provider}": "Raft → {provider}",
  "Reactions": "表情回应",
  "Resume sync": "恢复同步",
  "Search Feishu groups": "搜索飞书群",
  "Search IMs": "搜索 IM",
  "Search Slack channels": "搜索 Slack 频道",
  "Sender avatars": "发送者头像",
  "Setup not finished": "未完成设置",
  "Someone just changed this channel's link, but the current link couldn't be loaded.":
      "这个频道的关联刚被别人改了，但没能读到现在的关联。",
  "Someone just changed this channel's link. Check the current link, then decide whether to change it.":
      "这个频道的关联刚被别人改了。看一下现在的关联，再决定要不要更换。",
  "Sync blocked": "同步受阻",
  "Sync is blocked in a channel": "有频道的同步受阻",
  "Sync paused": "同步已暂停",
  "Syncs": "会同步",
  "Text and formatting": "文字和格式",
  "That didn't go through. Try again in a moment.": "没有成功，请稍后重试。",
  "The Feishu connection changed. Here's how it is now; confirm again if you still need to.":
      "飞书的连接刚刚变了，下面是最新的状态；如果还需要，请再确认一次。",
  "The Feishu connection was just updated. Confirm its access again before changing the link.":
      "飞书连接刚更新过，要先重新确认它的权限，才能更换关联。",
  "The Feishu group{remoteQ} was disbanded": "飞书群{remoteQ}已解散",
  "The Raft app was removed from {remote} in Slack. Add it back to the channel and syncing resumes on its own.":
      "Raft 应用已被移出 Slack 的 {remote}。把它加回频道后，同步会自动恢复。",
  "The bot was removed from the Feishu group{remoteQ}. Add it back, then resume.":
      "机器人已被移出飞书群{remoteQ}。把它拉回群，然后恢复。",
  "The two stop syncing; messages already synced stay.": "两边停止同步，已经同步的消息留在频道里。",
  "The {provider} connection needs attention.": "{provider}的连接需要处理。",
  "This channel can't be connected anymore.": "这个频道已经不能连接了。",
  "This {noun} can't be connected. Choose another one.": "这个{noun}连不上，换一个吧。",
  "Thread replies": "消息列回复",
  "Waiting to enable": "待启用",
  "What": "内容",
  "What syncs": "能同步什么",
  "Without it, only messages that @ the bot come into Raft.":
      "没有这个权限时，群里只有 @ 机器人的消息会同步到 Raft。",
  "Without it, only messages that @ the bot come into Raft. Your name and the time you confirm show on this connection.":
      "没有这个权限的话，群里只有 @ 机器人的消息会同步到 Raft。你的名字和确认时间会显示在这个连接上。",
  "a channel": "一个频道",
  "a former member": "一位已离开的成员",
  "about 1 minute": "约 1 分钟",
  "about 10 minutes": "约 10 分钟",
  "group": "群",
  "the channel": "该频道",
  "{channel} is connected to {name} in Feishu": "{channel} 已连接到飞书「{name}」",
  "{channel} is connected to {name} in Slack": "{channel} 已连接到 Slack 的 {name}",
  "{channel} is connected to {name}.": "{channel} 已连接到 {name}。",
  "{channel} is connected to {name}. Syncing starts once the Feishu connection is fixed.":
      "{channel} 已连接到「{name}」，处理好飞书的连接后才会开始同步。",
  "{channel} is connected to {name}. Syncing starts once the Slack connection is fixed.":
      "{channel} 已连接到 {name}，处理好 Slack 的连接后才会开始同步。",
  "{channel} is connected to {provider}": "{channel} 已连接到{provider}",
  "{channel} stops syncing with “{old}”. Messages already synced stay.":
      "{channel} 不再和「{old}」同步，已经同步过来的消息会保留。",
  "{count, plural, one {# channel} other {# channels}}": "{count} 个频道",
  "{count, plural, one {Feishu app is missing a permission} other {Feishu app is missing # permissions}}":
      "{count, plural, one {飞书应用缺少权限} other {飞书应用缺少 # 个权限}}",
  "{how}, {duration}": "{how}，{duration}",
  "{lead} {reason}": "{lead}{reason}",
  "{provider} has no {noun} to choose yet.": "{provider}还没有可以选择的{noun}。",
  "{provider} · Needs attention": "{provider} · 需要处理",
  "{provider} · {account}": "{provider} · {account}",
  "{provider} · {remote}": "{provider} · {remote}",
  "{provider} → Raft": "{provider} → Raft",
  "{reason} · {suffix}": "{reason} · {suffix}",
  "{remote} was archived in Slack. Unarchive it and syncing resumes on its own.":
      "Slack 的 {remote} 已归档。取消归档后，同步会自动恢复。",
  "{remote} was deleted in Slack": "Slack 的 {remote} 已删除",
  "{scope}: {consequence}": "{scope}：{consequence}",
  "—: doesn't apply in this direction": "—：这个方向不适用",
  "“Read all messages in associated group chat” confirmed by {who} on {date}":
      "「获取群组中所有消息」权限由 {who} 于 {date}确认",
  "“Read all messages in associated group chat” permission": "「获取群组中所有消息」权限",
  "“{name}” is already connected to another channel. Choose another one.":
      "「{name}」已经连到别的频道了，换一个吧。",
  "Feishu no longer accepts the App Secret": "飞书不再接受这个 App Secret",
  "Feishu app is missing a permission": "飞书应用缺少权限",
  "Pair at least one channel.": "至少需要配对一个频道。",
  "A paired Slack channel can't sync. Check that the channel still exists and the Raft app is still in it.":
      "有一个已配对的 Slack 频道没法同步。请确认这个频道还在，Raft 应用也还在里面。",
  "Raft needs new Slack permissions.": "Raft 需要新的 Slack 权限。",
  "The connection check didn't pass.": "连接检查没通过。",
  "Connect {providers} in Settings › IM bridges first.":
      "请先在「设置 › IM 桥接」中连接{providers}。",
  "channel or group": "频道或群聊",
  "Change the {noun} for {channel}": "更改 {channel} 的{noun}",
  "Messages here appear in the {noun} you choose, and theirs appear here.":
      "这里的消息会出现在你选择的{noun}里，那边的消息会出现在这里。",
  "Slack or Feishu": "Slack 或飞书",
};
