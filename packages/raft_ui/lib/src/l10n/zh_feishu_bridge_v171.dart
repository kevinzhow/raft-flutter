// Web v1.71.2 IM bridges › Feishu (settings.feishuBridge.* in
// packages/web/src/i18n/messages/{en,zh-cn}.ts). Keys already in another
// zh catalog are left there (a key lives in one catalog only).

const Map<String, String> zhCatalogFeishuBridgeV171 = <String, String>{
  "Add the callback URL": "填写回调地址",
  "Add the callback URL in Feishu": "在飞书里填写回调地址",
  "Add these permissions. im:message.group_msg needs approval from your Feishu admin.":
      "申请下面这些权限。其中 im:message.group_msg 需要飞书管理员审批。",
  "An App ID starts with cli_ followed by letters and digits.":
      "App ID 以 cli_ 开头，后面是字母和数字。",
  "App ID": "App ID",
  "App Secret": "App Secret",
  "Callback URL": "回调地址",
  "Can't enable yet. If this doesn't clear, contact Raft support.":
      "暂时还不能启用。如果一直这样，请联系 Raft 支持。",
  "Change them in Feishu and here within a few minutes. Until both match, Feishu messages reach Raft late.":
      "请在几分钟内把飞书和这里都改完。两边一致之前，飞书的消息会晚一些到 Raft。",
  "Choose a group": "选择群",
  "Connect Feishu": "连接飞书",
  "Copy callback URL": "复制回调地址",
  "Couldn't check whether the bot is in the group. Try again.":
      "没能确认机器人是否在群里，请重试。",
  "Couldn't check. Try again": "没能确认，请重试",
  "Couldn't copy the URL. Select it and copy it manually.": "没能复制，请选中地址手动复制。",
  "Couldn't load the Feishu connection. Refresh to try again.":
      "没能加载飞书连接，请刷新页面重试。",
  "Couldn't reach Feishu. Try again in a moment.": "连不上飞书，请稍后再试。",
  "Couldn't read the Feishu deliveries.": "无法读取飞书投递。",
  "Couldn't read your Feishu groups. Try again.": "没能读取飞书群，请重试。",
  "Create the app": "创建应用",
  "Create the app in Feishu": "在飞书里创建应用",
  "Disconnect Feishu": "断开飞书",
  "Disconnect Feishu?": "断开飞书？",
  "Enable sync": "启用同步",
  "Enable {count, plural, one {# pair} other {# pairs}}": "启用 {count} 个配对",
  "Enable {count, plural, one {# pair} other {# pairs}}?": "启用 {count} 个配对？",
  "Encrypt Key": "Encrypt Key",
  "Enter credentials": "填写凭据",
  "Enter the app's credentials": "填写应用凭据",
  "Enter this value from the Feishu developer console.": "请填写这一项，在飞书开放平台可以找到。",
  "Events": "事件",
  "External group: can't enable": "外部群，无法启用",
  "External groups can't sync, so they aren't listed.": "外部群不能同步，不会列出。",
  "Failed ({count})": "发送失败（{count}）",
  "Feishu deliveries that need attention": "需要处理的飞书投递",
  "Feishu didn't accept this App ID and App Secret. Check them in the Feishu developer console and enter them again.":
      "飞书不接受这个 App ID 和 App Secret。请在飞书开放平台核对后重新填写。",
  "Feishu hasn't verified the callback URL with the current Encrypt Key and Verification Token yet. Save the URL in the Feishu developer console again, then try again.":
      "飞书还没有用当前的 Encrypt Key 和 Verification Token 验证回调地址。请在飞书开放平台重新保存这个地址后再试。",
  "Feishu is disconnected": "已断开飞书",
  "Feishu may already have these messages.": "飞书那边可能已经有这些消息。",
  "Feishu no longer accepts the App Secret. Replace it to continue.":
      "飞书不再接受这个 App Secret，请替换后继续。",
  "Feishu setup progress": "飞书接入进度",
  "Fill in at least one credential to replace.": "请至少填写一项要替换的凭据。",
  "I approved im:message.group_msg in the Feishu admin console":
      "我已在飞书管理后台批准 im:message.group_msg 权限",
  "If an earlier attempt reached Feishu, the group will show this message twice.":
      "如果之前某次已经送到飞书，群里会出现两条。",
  "In the Feishu developer console, create a custom app for your organization and turn on its bot.":
      "在飞书开放平台创建企业自建应用，并开启机器人能力。",
  "In the Feishu developer console, reset the App Secret, Encrypt Key and Verification Token, or turn off the app.":
      "请在飞书开放平台重置 App Secret、Encrypt Key 和 Verification Token，或者直接停用这个应用。",
  "In the Feishu developer console, under Events and callbacks, paste this URL as the request URL and save. Feishu checks it right away.":
      "在飞书开放平台的「事件与回调」里，把这个地址填为请求地址并保存，飞书会马上验证它。",
  "Loading Feishu setup…": "正在加载飞书设置…",
  "Make the app available to the people in your groups, then publish a version and approve it.":
      "把可用范围设为群里的成员，然后发布版本并审批通过。",
  "Messages aren't syncing. Enter the app's current App Secret to continue.":
      "消息已停止同步。请填写应用当前的 App Secret 后继续。",
  "Messages from paired groups become messages in their Raft channels and are kept like any other message.":
      "已配对群里的消息会变成对应 Raft 频道里的消息，和频道里的其他消息一样保留。",
  "Messages in paired Feishu groups are copied to Raft, and messages in their Raft channels are sent to Feishu.":
      "已配对飞书群里的消息会复制到 Raft，对应 Raft 频道里的消息也会发到飞书群。",
  "Messages stop syncing between Feishu and every paired channel, and the app's credentials are deleted from Raft. Messages already synced stay in their channels.":
      "飞书和所有已配对频道之间的消息会停止同步，应用凭据会从 Raft 删除。已经同步的消息留在频道里。",
  "Messages stop syncing between this channel and its Feishu group. Messages already synced stay in the channel.":
      "这个频道和飞书群之间的消息会停止同步，已经同步的消息会留在频道里。",
  "Messages will sync both ways between the Feishu groups and the Raft channels. Feishu messages held since pairing, up to 30 days, will also be added.":
      "启用后，飞书群和 Raft 频道的消息会双向同步。配对以来暂存的飞书消息（最多 30 天）也会同步进频道。",
  "No deliveries that need attention so far. Load more to keep looking.":
      "目前读到的部分里还没有需要处理的投递。点「加载更多」继续找。",
  "No groups to pair. Add the bot to a group in Feishu first.":
      "没有可配对的群。请先在飞书里把机器人拉进群。",
  "Not sent, awaiting authorization ({count})": "尚未发出，等待授权（{count}）",
  "Only a server owner or admin can change the Feishu connection.":
      "只有服务器的所有者或管理员能修改飞书连接。",
  "Organization": "企业",
  "Pair": "配对",
  "Pair channels": "配对频道",
  "Paired channels": "已配对的频道",
  "Pairs to enable": "要启用的配对",
  "Paused by an owner or admin.": "由所有者或管理员暂停。",
  "Raft doesn't store messages from groups that aren't paired, your contacts, avatars or files.":
      "Raft 不保存未配对群的消息，也不保存通讯录、头像和文件。",
  "Raft for Feishu": "Raft for 飞书",
  "Raft keeps the Feishu names and IDs it reads from paired groups' member lists, including people who haven't posted.":
      "Raft 会保存从已配对群成员名单读到的飞书名字和 ID，包括没发过言的人。",
  "Raft sends these automatically once they can be sent.": "能发送时，Raft 会自动发出。",
  "Raft stopped trying to send these messages.": "Raft 已停止发送这些消息。",
  "Raft won't send it to Feishu and moves on to the channel's next messages. A copy that already reached Feishu stays there.":
      "Raft 不会再把它发到飞书，会继续发送这个频道后面的消息。已经送到飞书的副本会保留。",
  "Reading groups from Feishu…": "正在读取飞书群…",
  "Replace credentials": "替换凭据",
  "Replacing…": "正在替换…",
  "Send again": "重新发送",
  "Send this message in {channel} to Feishu again?":
      "把 {channel} 的这条消息再发一次到飞书？",
  "Sent, outcome unknown ({count})": "已发出，结果未知（{count}）",
  "Set": "已设置",
  "Set · Updated {date}": "已设置 · {date}更新",
  "Set. Leave empty to keep it": "已设置，留空表示不改",
  "Skip this message in {channel}?": "跳过 {channel} 的这条消息？",
  "Some files didn't reach Feishu": "部分文件没有发到飞书",
  "Some values aren't valid. Check each field and try again.":
      "有的值不符合要求，请检查每一项后重试。",
  "Sync stuck": "同步卡住",
  "Syncing": "同步中",
  "That didn't work. Try again in a moment.": "操作没有成功，请稍后再试。",
  "The App Secret, Encrypt Key and Verification Token are stored encrypted, never shown again, and deleted when you disconnect.":
      "App Secret、Encrypt Key 和 Verification Token 加密保存，保存后不再显示，断开连接时删除。",
  "The Feishu bridge isn't turned on for this server.": "这个服务器还没有开通飞书接入。",
  "The Feishu connection changed while you were editing it. Refresh and try again.":
      "你编辑时飞书连接发生了变化，请刷新后重试。",
  "The Feishu connection is unavailable right now. Try again in a moment.":
      "飞书接入暂时不可用，请稍后再试。",
  "The Feishu connection just changed. Check it before you disconnect.":
      "飞书连接刚刚变了，请先看一下现在的连接，再决定要不要断开。",
  "The Raft channel is archived: can't enable. Unarchive it or unpair.":
      "Raft 频道已归档，无法启用。取消归档或取消配对。",
  "The app is missing a permission. Add the permissions from step 1, publish a version, and try again.":
      "应用缺少权限。请按第 1 步添加权限、发布版本后重试。",
  "The app's bot isn't on. Turn on the bot in the Feishu developer console, publish a version, and try again.":
      "应用的机器人能力没有开启。请在飞书开放平台开启机器人、发布版本后重试。",
  "The bot isn't in this group": "机器人不在群里",
  "The bot isn't in this group. Add it back in Feishu, then select Resume.":
      "机器人不在这个群里。请在飞书里把它拉回群，再点「恢复」。",
  "The bot was removed from the group. Add it back in Feishu; if syncing doesn't resume, ask a server owner or admin.":
      "机器人被移出了群。请在飞书里把它拉回群；如果没有自动恢复，请联系服务器所有者或管理员。",
  "The bot was removed from the group. Add it back in Feishu; if syncing doesn't resume, select Resume.":
      "机器人被移出了群。请在飞书里把它拉回群；如果没有自动恢复，点「恢复」。",
  "The group became an external group. Resume once it's internal again.":
      "这个群变成了外部群。转回内部群后再恢复。",
  "The group was disbanded. Pair this channel with another group, or unpair it.":
      "群已解散。请给这个频道配对另一个群，或者取消配对。",
  "This Feishu app is already used by another Raft server. Create a new Feishu app for this server.":
      "这个飞书应用已经被另一个 Raft 服务器用过，请为这个服务器新建一个飞书应用。",
  "This Feishu group can't be paired. Add the bot to it, and make sure it's a group inside your organization.":
      "这个飞书群不能配对。请把机器人拉进群，并确认它是企业内部群。",
  "This Feishu group is already paired with another Raft channel. Unpair it there first, or choose another group.":
      "这个飞书群已经和另一个 Raft 频道配对了。请先在那边取消配对，或者换一个群。",
  "This Raft channel can't be paired. Choose a public or private channel you can open.":
      "这个 Raft 频道不能配对。请选择一个你能打开的公开或私有频道。",
  "This Raft channel is already paired with another chat. Unpair it first, or choose another channel.":
      "这个 Raft 频道已经和别的聊天配对了。请先取消那个配对，或者换一个频道。",
  "This delivery changed. Check the list and choose again.":
      "这条投递的状态变了，请看最新列表后重新选择。",
  "This is longer than 256 bytes. Copy it again from the Feishu developer console.":
      "超过了 256 字节，请从飞书开放平台重新复制。",
  "This pair changed. Check it and try again.": "这个配对已经变了，请确认后重试。",
  "This pair just changed. Check it before you unpair.":
      "这个配对刚刚变了，请先看一下现在的状态，再决定要不要取消配对。",
  "This server is already connected to a Feishu app. Refresh to see it.":
      "这个服务器已经连接了飞书应用，请刷新页面查看。",
  "This server isn't connected to Feishu anymore. Refresh to see the current state.":
      "这个服务器已经不再连接飞书，请刷新页面查看当前状态。",
  "This server isn't connected to Feishu yet. A server owner or admin can connect it.":
      "这个服务器还没有连接飞书，服务器的所有者或管理员可以连接。",
  "Too many requests. Try again in {minutes, plural, one {# minute} other {# minutes}}.":
      "请求太频繁，请 {minutes} 分钟后再试。",
  "Too many requests. Wait a few minutes, then try again.": "请求太频繁，请过几分钟再试。",
  "Under Encryption strategy, generate an Encrypt Key and a Verification Token.":
      "在「加密策略」里生成 Encrypt Key 和 Verification Token。",
  "Under Events and callbacks, choose to send events to the developer's server, then subscribe to these events:":
      "在「事件与回调」里选择「将事件发送至开发者服务器」，再订阅下面这些事件：",
  "Unnamed group": "未命名的群",
  "Unpair": "取消配对",
  "Unpair {channel}?": "取消 {channel} 的配对？",
  "Verification Token": "Verification Token",
  "Waiting for Feishu to confirm": "等待飞书确认",
  "Waiting for Feishu to verify the callback URL…": "等待飞书验证回调地址…",
  "What Raft stores": "Raft 会存哪些数据",
  "Will send again": "将重新发送",
  "Will skip": "将跳过",
  "You can no longer manage this Feishu connection.": "你已经不能管理这个飞书连接了。",
  "You can pair more channels or enable sync once Feishu verifies the callback URL.":
      "飞书验证回调地址后，才能配对新的频道或启用同步。",
  "You no longer have access to this server's Feishu connection.":
      "你已经无法查看这个服务器的飞书连接。",
  "a Raft channel": "一个 Raft 频道",
  "im:message:readonly lets Raft download the images and files in messages the bot receives, and receive recall events. Raft does not use it to read chat history.":
      "im:message:readonly 用于下载机器人收到的消息中的图片和文件，以及接收消息撤回事件；Raft 不会用它读取聊天记录。",
  "{channel} ↔ {group}": "{channel} ↔ {group}",
  "{count, plural, one {# file} other {# files}} from the last 7 days couldn't be sent to Feishu after repeated tries. Their messages were sent without them; open them in Raft.":
      "最近 7 天有 {count} 个文件多次重试后仍未发到飞书。对应消息已发出，但没有这些文件，请在 Raft 查看。",
};
