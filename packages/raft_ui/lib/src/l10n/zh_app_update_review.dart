// Reviewing an installed app's update (Web 1.45 apps.updateReview.*,
// appPermissionUpdate.actionEndpointChangedAgain), zh-cn as Web writes it.
const Map<String, String> zhCatalogAppUpdateReview = <String, String>{
  "Update waiting for approval.": "更新待批准。",
  // AppUpdatePending: the banner names the kinds of change in one sentence.
  "{app} {changes}. Until you approve, none of this takes effect and agents keep using the current version.":
      "{app} {changes}。批准前，这些都不生效，Agent 继续用当前版本。",
  "{app} has an update. Until you approve, agents keep using the current version.":
      "{app} 有一项更新。批准前，Agent 继续用当前版本。",
  "{count, plural, one {asks for one more sign-in permission} other {asks for # more sign-in permissions}}":
      "{count, plural, =1 {要多一项登录权限} other {要多 # 项登录权限}}",
  "reads more server data": "要多读一些服务器数据",
  "changed its text for agents": "改了给 Agent 的文字",
  "changed where its card buttons send presses": "换了卡片按钮的接收地址",
  "Sign-in and agent permissions": "登录和与 Agent 互动的权限",
  "Server data it reads on its own": "不用有人登录，它自己读取的服务器数据",
  "Newly requested": "新增",
  "Dropped": "移除",
  "{count} more unchanged": "另有 {count} 项不变",
  "Text for agents · word by word": "给 Agent 的文字 · 逐字对比",
  "Agents get the approved text the next time they start.":
      "批准后，每个 Agent 下次启动时用上新文字。",
  "{count} / {max}": "{count} / {max}",
  "Card buttons": "卡片上的按钮",
  "When a member presses a button on a card, Raft sends the press, and who pressed it, to an address of {app}’s. This update changes that address.":
      "成员点卡片上的按钮时，Raft 把这次操作和点的人是谁发到 {app} 的一个地址。这次更新换了这个地址。",
  "New address": "新地址",
  "Copy action endpoint": "复制操作端点",
  "Removed permissions take effect now, without approval. Until you approve, agents keep using the current version.":
      "去掉的权限直接生效，不用批准。批准前，Agent 继续用当前版本。",
  "Until you approve, agents keep using the current version.":
      "批准前，Agent 继续用当前版本。",
  "This app changed its card button address just now. Check the new address, then approve again.":
      "此应用刚刚又改了卡片按钮的地址。请先确认新地址，再批准。",
  // The review itself (Web AppUpdateReviewDialog).
  "Review update": "查看",
  "Review {app}’s update": "查看 {app} 的更新",
  "By {developer}": "由 {developer} 开发",
};
