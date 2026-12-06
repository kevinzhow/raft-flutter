// Chinese (zh) strings, see the catalog header in ../localization.dart.
// English source text is the key. Part of `raftChinese` (merged by the generated zh_index.g.dart).
//
// Raft Web v1.45 domain 7 (W45-07-10): a revoked Computer's page. Chinese taken from
// packages/web/src/i18n/messages/zh-cn.ts.
const Map<String, String> zhCatalogW45D07d = {
  // A revoked Computer (W45-07-10): ComputerRevokedNotice, computerRevocationCopy (`machine.revoked.*`).
  "{name} left the server, so this Computer's key was revoked.":
      "{name} 退出了服务器，这台 Computer 的密钥随之撤销。",
  "The person who attached it left the server, so this Computer's key was revoked.":
      "这台 Computer 的授权人退出了服务器，它的密钥随之撤销。",
  "{by} removed {name} from the server, so this Computer's key was revoked.":
      "{by} 把 {name} 移出了服务器，这台 Computer 的密钥随之撤销。",
  "{name} was removed from the server, so this Computer's key was revoked.":
      "{name} 被移出了服务器，这台 Computer 的密钥随之撤销。",
  "The person who attached it was removed from the server, so this Computer's key was revoked.":
      "这台 Computer 的授权人被移出了服务器，它的密钥随之撤销。",
  "{name} deleted their account, so this Computer's key was revoked.":
      "{name} 删除了自己的账号，这台 Computer 的密钥随之撤销。",
  "An account linked to this Computer was deleted, so its key was revoked.":
      "与这台 Computer 关联的一个账号已被删除，它的密钥随之撤销。",
  "{by} revoked this Computer's key.": "{by} 撤销了这台 Computer 的密钥。",
  "Someone revoked this Computer's key.": "有人撤销了这台 Computer 的密钥。",
  "This Computer's key was revoked with the link emailed when it was attached.":
      "有人用加入时邮件里的链接撤销了这台 Computer 的密钥。",
  "This Computer was disconnected from the server on its own machine, which revoked its key.":
      "这台 Computer 在它自己的机器上断开了与服务器的连接，密钥随之撤销。",
  "The sign-in that attached this Computer was signed out (for example, by a password change or its revoke link), which revoked its key.":
      "加入这台 Computer 的登录已被退出（例如改了密码，或用了它的撤销链接），它的密钥随之撤销。",
  "The sign-in that approved this Computer was signed out for security, which revoked its key.":
      "批准这台 Computer 加入的登录因安全原因被退出，它的密钥随之撤销。",
  "This Computer's key was revoked when the server's setup was reset.":
      "服务器的设置被重置时，这台 Computer 的密钥随之撤销。",
  "This Computer's key was revoked.": "这台 Computer 的密钥已被撤销。",
  "Disconnected on {date}": "已于 {date} 断开",
  "Bring it back": "恢复方法",
  "Reattach it: on that machine, run this command and approve the sign-in with an owner or admin account. It comes back as the same Computer with its agents, and the person who approves becomes its Attached by.": "重新加入：在那台机器上运行这条命令，并用所有者或管理员的账号批准登录。它会以同一台 Computer 回来，Agent 也都还在；批准的人会成为它的授权人。",
  "Or move its agents to another computer, from each agent's page.":
      "或者在每个 Agent 的页面上，把它的 Agent 迁到另一台 Computer。",
  "Key revoked": "密钥已撤销",
  "{count, plural, one {# agent on it is offline.} other {# agents on it are offline.}}":
      "{count, plural, other {上面的 # 个 Agent 已离线。}}",
  // ComputerRevokedNotice setup command copy label (`machine.detail.copyCommandLabel`).
  "Copy {label} command": "复制 {label} 命令",
};
