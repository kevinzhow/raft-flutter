// Chinese (zh) strings, see the catalog header in ../localization.dart.
// English source text is the key. Part of `raftChinese` (merged by the generated zh_index.g.dart).
//
// Data & privacy: data export (Web v1.45.0 `dataExport.*`,
// `serverDataExport.*` and `settings.twoStep.stepUpDataExportDescription` in
// packages/web/src/i18n/messages/zh-cn.ts, lines 6260-6325).
const Map<String, String> zhCatalogDataExport = <String, String>{
  // The person's own export (settings/account/DataExportSection.tsx).
  "Data & privacy": "数据与隐私",
  "Export my data": "导出我的数据",
  "Your account and the messages you sent. We'll email you when it's ready, and you can download it for 7 days.":
      "你的账号资料和你发过的消息。准备好后会发邮件通知你，7 天内可以下载。",
  "Export": "导出",
  "You can export your data once every 7 days. You can ask again on {date}.":
      "每 7 天可以导出一次数据。{date}起可以再次申请。",
  // The dialog that asks for one (dataExport/DataExportRequestDialog.tsx).
  "Not included: other people's files and app data such as tasks and Artifacts. Other people's messages only when you include them, in the servers whose owner allows it. For anything else, write to us.":
      "不包含别人的文件和各应用的数据（例如任务和 Artifact）。别人的消息只在你选择包含、且服务器所有者允许时才会导出。需要其他数据请联系我们。",
  "Servers to export": "要导出的服务器",
  "All my servers": "我所在的所有服务器",
  "Only the servers I choose": "只导出我选的服务器",
  "Choose at least one server.": "请至少选择一个服务器。",
  "Include the files I uploaded": "包含我上传的文件",
  "Include other people's messages where allowed": "在允许的服务器里包含别人的消息",
  "Request export": "申请导出",
  "Exporting your data needs a fresh second step. It lasts 10 minutes.":
      "导出数据需要重新验证一次，10 分钟内有效。",
  // What a refused request says.
  "You're no longer a member of one of the servers you chose. Choose your servers again.":
      "你已经不是所选的某个服务器的成员了，请重新选择服务器。",
  "You signed in on this device less than a day ago. To keep your data safe, export from a device you've been signed in on for at least a day, or try again tomorrow.":
      "你在这台设备上登录还不到一天。为了保护你的数据，请在已登录满一天的设备上导出，或者明天再试。",
  "Sign in again on the web or in the Raft app to export your data.":
      "请在网页或 Raft 应用里重新登录后再导出数据。",
  "An export is already being prepared. Wait for it to finish, or delete it.":
      "已经有一个导出正在准备。请等它完成，或者先删除它。",
  "You exported your data in the last 7 days. You can ask again on {date}.":
      "你在过去 7 天内已经导出过数据。{date}起可以再次申请。",
  "Couldn't request the export. Try again.": "没能申请导出，请重试。",
  // One export's row (dataExport/DataExportRow.tsx).
  "Export of {date}": "{date}的导出",
  "Preparing. We'll email you when it's ready.": "正在准备，好了会发邮件通知你。",
  "Ready · {size} · Deleted on {date}": "已就绪 · {size} · {date}删除",
  "Couldn't be prepared. It doesn't count toward the 7 days: you can ask again.":
      "没能准备好。这次不计入 7 天的限制，可以重新申请。",
  "Expired: the archive was deleted.": "已过期，导出包已删除。",
  "Part {n}": "第 {n} 部分",
  "Couldn't download it. Try again.": "下载失败，请重试。",
  "You signed in on this device less than a day ago. To keep your data safe, download from a device you've been signed in on for at least a day, or try again tomorrow.":
      "你在这台设备上登录还不到一天。为了保护你的数据，请在已登录满一天的设备上下载，或者明天再试。",
  "Delete this export?": "删除这个导出？",
  "The archive is deleted now, and can't be downloaded again.":
      "导出包会立即删除，之后无法再下载。",
  "Couldn't delete it. Try again.": "删除失败，请重试。",
  // The server's export (settings/administration/ServerDataPrivacySection.tsx).
  "Allow members to export this server's context": "允许成员导出本服务器的上下文",
  "When on, members' own exports can include other people's messages in the conversations they can see here. Members can always export their own messages.":
      "开启后，成员导出自己的数据时，可以带上他们在这里看得到的会话中别人的消息。成员自己的消息始终可以导出。",
  "Export server data": "导出服务器数据",
  "The messages in this server's public channels. On the Free plan, the last 30 days. We'll email you when it's ready, and you can download it for 7 days.":
      "本服务器公开频道里的消息。免费版只含最近 30 天。准备好后会发邮件通知你，7 天内可以下载。",
  "This server is closed. Its export holds its full history.":
      "本服务器已关闭，导出内容为它的全部历史。",
  "A server can be exported once every 24 hours. You can ask again on {date}.":
      "每个服务器每 24 小时可以导出一次。{date}起可以再次申请。",
  "The messages in public channels, with their threads and task conversations, and who wrote them (names only), as JSON files in a zip. The other owners are told.":
      "公开频道里的消息（含消息列和任务讨论区）和发消息的人（只含名字），以 JSON 文件打包成 zip。其他所有者也会收到通知。",
  "Not included: private channels, direct messages, channels shared with other servers, and app data such as tasks and Artifacts.":
      "不包含私有频道、私信、与其他服务器共享的频道，以及各应用的数据（例如任务和 Artifact）。",
  "Include the files": "包含文件",
  "Without them, the archive lists each file's name and size. With them, it gets bigger and may come in several parts.":
      "不勾选时，导出包只列出每个文件的名称和大小；勾选后导出包会更大，可能分成多个部分。",
  // What a server export would hold now. The count is Web's own ICU plural
  // message (`serverDataExport.summary`), expanded by `icuText`; zh has one
  // arm, as its catalog writes it.
  "Counting what the export will hold…": "正在统计导出内容…",
  "{channels, plural, one {# public channel} other {# public channels}}, {messages} messages and {files} files ({size}).":
      "{channels} 个公开频道，{messages} 条消息，{files} 个文件（{size}）。",
  "Messages from {date} on: the Free plan keeps the last 30 days.":
      "{date}起的消息：免费版只保留最近 30 天。",
  "All of its history.": "全部历史。",
  "Couldn't count what the export will hold. You can still ask for it.":
      "没能统计导出内容，仍然可以申请导出。",
  "Couldn't be prepared. It doesn't count toward the 24 hours: you can ask again.":
      "没能准备好。这次不计入 24 小时的限制，可以重新申请。",
  "This server was exported in the last 24 hours. You can ask again on {date}.":
      "本服务器在过去 24 小时内已经导出过。{date}起可以再次申请。",
  "Only the server's owners can export its data.": "只有服务器的所有者可以导出它的数据。",
  "This server's data can no longer be exported.": "本服务器的数据已经不能再导出。",
  // Delete server, while this owner may still export it
  // (settings.dangerZone.deleteExportHint).
  "Want a copy? Export the server's data before you delete it, in Settings › Administration › Data & privacy.":
      "需要留一份副本？请在删除前，到「设置 › 管理 › 数据与隐私」导出服务器数据。",
};
