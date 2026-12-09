// Chinese (zh) strings, see the catalog header in ../localization.dart.
// English source text is the key. Part of `raftChinese` (merged by the generated zh_index.g.dart).
//
// Raft Web v1.45 domain 7 (W45-07-08 to -10): runtime Install and Upgrade on
// the Computer page, and a revoked Computer's page. Chinese taken from
// packages/web/src/i18n/messages/zh-cn.ts.
const Map<String, String> zhCatalogW45D07d = {
  // Install a runtime that is not on the Computer (W45-07-08): MachineRuntimeChips InstallCard, RuntimeInstallDialog, RuntimeInstallOutcome, runtimeInstallCopy (`machine.runtimeInstall.*`).
  "{runtime}'s installer doesn't run on this Computer's system.":
      "{runtime} 的安装程序无法在这台 Computer 的系统上运行。",
  "{runtime}'s installer needs administrator rights, so it can't run from here.":
      "{runtime} 的安装程序需要管理员权限，因此无法从这里运行。",
  "{runtime} installs through a desktop app, so it can't be installed from here.":
      "{runtime} 需要通过桌面应用安装，因此无法从这里安装。",
  "{runtime}'s installer needs a tool this Computer doesn't have.":
      "{runtime} 的安装程序需要一个这台 Computer 上没有的工具。",
  "Raft can't tell where {runtime}'s installer would put it on this Computer.":
      "Raft 无法确定 {runtime} 的安装程序会把它装到这台 Computer 的哪里。",
  "This Computer's settings keep {runtime}'s installer from running from here.":
      "这台 Computer 的设置使 {runtime} 的安装程序无法从这里运行。",
  "{runtime} can't be installed from here.": "无法从这里安装 {runtime}。",
  "This Computer is too old to install runtimes from here. Update the Computer first.":
      "这台 Computer 版本太旧，无法在这里安装运行时。请先更新这台 Computer。",
  "The Computer didn't answer in time. The install may still finish there; check this page again in a few minutes.":
      "这台 Computer 没有及时响应。安装可能仍会在那里完成；请过几分钟再查看此页面。",
  "Couldn't install {runtime}. Try again.": "无法安装 {runtime}，请重试。",
  "Installed {runtime} {version}.": "已安装 {runtime} {version}。",
  "Installed {runtime}.": "已安装 {runtime}。",
  "{runtime} is already installed on this Computer.":
      "这台 Computer 上已经安装了 {runtime}。",
  "{runtime} is already being installed on this Computer.":
      "这台 Computer 上的 {runtime} 已经在安装中。",
  "Couldn't download {runtime}'s installer, so nothing was installed.":
      "无法下载 {runtime} 的安装程序，所以没有安装任何东西。",
  "The download for {runtime}'s installer wasn't an installer script (for example a web page or a network block), so nothing was run.":
      "为 {runtime} 安装程序下载到的内容不是安装脚本（例如网页或网络拦截页面），所以没有运行任何东西。",
  "{runtime}'s installer was stopped at the {minutes}-minute limit, so it is still not installed.":
      "{runtime} 的安装程序在达到 {minutes} 分钟上限时被停止，所以它仍未安装。",
  "{runtime}'s installer was stopped or couldn't start, so it is still not installed.":
      "{runtime} 的安装程序被停止或无法启动，所以它仍未安装。",
  "{runtime}'s installer stopped with error code {code}, so it is still not installed.":
      "{runtime} 的安装程序以错误代码 {code} 退出，所以它仍未安装。",
  "{runtime}'s installer finished, but {runtime} still isn't on this Computer.":
      "{runtime} 的安装程序已结束，但这台 Computer 上仍然没有 {runtime}。",
  "{runtime}'s installer finished, but the {runtime} on this Computer can't be used.":
      "{runtime} 的安装程序已结束，但这台 Computer 上的 {runtime} 无法使用。",
  "{runtime}'s installer was stopped before it finished (by the {minutes}-minute limit or by the system), so it is still not installed.":
      "{runtime} 的安装程序在完成前被停止（达到 {minutes} 分钟上限或被系统终止），所以它仍未安装。",
  "Installer documentation": "安装程序文档",
  "Install {runtime} yourself": "自行安装 {runtime}",
  "Install {runtime}?": "安装 {runtime}？",
  "{computer} will run {runtime}'s official installer, which downloads the latest version:":
      "{computer} 将运行 {runtime} 的官方安装程序，下载最新版本：",
  "To install it, run these on {computer} yourself:":
      "要安装它，请在 {computer} 上自己运行以下命令：",
  "Installing {runtime} on this Computer. This can take a few minutes.":
      "正在这台 Computer 上安装 {runtime}，可能需要几分钟。",
  "Last lines of the install output:": "安装输出的最后几行：",
  "To install it yourself, run this on {computer}. If it fails there too, its output says why:":
      "要自己安装，请在 {computer} 上运行以下命令。如果在那里也失败，它的输出会说明原因：",
  // Upgrade a runtime's own tool and its update check (W45-07-09): RuntimeVersionLine, runtimeUpgradeOutcomeCopy (`machine.runtimeUpgrade.*`).
  "This Computer is too old to upgrade runtimes from here. Update the Computer first.":
      "这台 Computer 版本太旧，无法在这里升级运行时。请先更新这台 Computer。",
  "The Computer didn't answer in time. The upgrade may still finish there; check the runtime's version on the Computer's page.":
      "这台 Computer 没有及时响应。升级可能仍会在那里完成；请在这台 Computer 的页面上查看运行时的版本。",
  "Couldn't upgrade {runtime}. Try again.": "无法升级 {runtime}，请重试。",
  "Upgraded {runtime} from {from} to {to}.": "已将 {runtime} 从 {from} 升级到 {to}。",
  "Upgraded {runtime}.": "已升级 {runtime}。",
  "{runtime} {version} is already the latest version.":
      "{runtime} {version} 已经是最新版本。",
  "{runtime} is already the latest version.": "{runtime} 已经是最新版本。",
  "The updater ran, but {runtime}'s version did not change. Update it on the Computer.":
      "更新程序已运行，但 {runtime} 的版本没有变化。请在这台 Computer 上更新它。",
  "{runtime}'s updater failed. Update it on the Computer.":
      "{runtime} 的更新程序失败了。请在这台 Computer 上更新它。",
  "{runtime}'s updater needs a terminal. Update it on the Computer.":
      "{runtime} 的更新程序需要终端。请在这台 Computer 上更新它。",
  "This copy of {runtime} can't be upgraded from here. Update it on the Computer.":
      "这份 {runtime} 无法在这里升级。请在这台 Computer 上更新它。",
  "{runtime} is already being upgraded on this Computer.":
      "这台 Computer 上的 {runtime} 已经在升级中。",
  "{installed} → {latest} available": "{installed} → {latest} 可更新",
  "{version} · Latest": "{version} · 已是最新",
  "{version} · Updates are managed outside Raft": "{version} · 更新在 Raft 之外管理",
  "Updates are managed outside Raft": "更新在 Raft 之外管理",
  "{version} · Couldn't check for updates": "{version} · 无法检查更新",
  "Upgrading…": "正在升级…",
  "This runtime's command-line tool is too old to sign in from here.":
      "这个运行时的命令行工具版本太旧，无法在这里登录。",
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
  // DeepSeek Harness status-only credentials note (`machine.runtimeAuth.dsh.credentials`).
  "DeepSeek Harness has no sign-in here. It uses the API key set for it on this Computer: one saved in dsh's own settings (dsh needs its credentials file readable by its owner only, mode 600), or DEEPSEEK_API_KEY in the Computer's environment or an agent's Environment variables. A saved key comes first.": "DeepSeek Harness 不在这里登录。它使用这台 Computer 上为它设置的 API 密钥：保存在 dsh 自己设置里的密钥（dsh 要求它的凭据文件只有所有者可读，权限 600），或这台 Computer 环境里、Agent 的「环境变量」里的 DEEPSEEK_API_KEY。已保存的密钥优先。",
};
