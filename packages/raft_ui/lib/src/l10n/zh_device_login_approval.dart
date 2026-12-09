// Device login approval copy from Web v1.45.0 and the native result descriptions.
const Map<String, String> zhCatalogDeviceLoginApproval = {
  "Add this computer to a server": "把这台计算机添加到服务器",
  "Add to server": "添加到服务器",
  "Add “{name}” to a server": "把“{name}”添加到服务器",

  "Approve only if you ran this yourself on that machine in the last few minutes. This Computer is then attached by you. Its Claude and Codex sign-ins stay those of whoever signed in there until you switch them to your own.": "只有你本人在几分钟内在那台机器上发起了这次请求，才批准。批准后你会成为这台 Computer 的授权人。它上面的 Claude 和 Codex 登录仍是原来登录的人的，直到你换成自己的。",
  "Approve only if you started this login yourself in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving lets them use your account.":
      "只有你本人在几分钟内发起了这次登录，才批准。如果是别人发给你这个代码或这个页面的链接，或者请你帮忙批准，请拒绝：批准后对方就能使用你的账号。",
  "Approve only if you started this yourself in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving gives them a key to act as the agent you pick.": "只有你本人在几分钟内发起了这次请求，才批准。如果是别人发给你这个代码或这个页面的链接，或者请你帮忙批准，请拒绝：批准后对方会拿到一把密钥，能以你选的 Agent 的身份行事。",
  "Approve only if you started this yourself on that computer in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving adds their computer to the server you pick.": "只有你本人在几分钟内在那台计算机上发起了这次请求，才批准。如果是别人发给你这个代码或这个页面的链接，或者请你帮忙批准，请拒绝：批准后对方的计算机会被添加到你选的服务器。",
  "Approve only if you started this yourself on that computer in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving lets their computer take over an old Raft connection on the server you pick, yours or another member's.": "只有你本人在几分钟内在那台计算机上发起了这次请求，才批准。如果是别人发给你这个代码或这个页面的链接，或者请你帮忙批准，请拒绝：批准后对方的计算机可以接管所选服务器上的一个旧 Raft 连接，可以是你的，也可以是其他成员的。",
  "Can't be determined": "无法确定",
  "Choose an agent first.": "请先选择一个 Agent。",
  "Choose a server first.": "请先选择一个服务器。",
  "Connection origin": "来自",

  "Computer approved": "计算机已批准",

  "Denying…": "正在拒绝…",
  "Device login could not be denied.": "无法拒绝这次设备登录。",
  "Device login denied": "设备登录已拒绝",
  "Enter a different code": "输入其他代码",

  "Give key": "发放密钥",
  "Give this program a key for an agent": "为这个程序发放 Agent 密钥",
  "Give “{name}” a key for an agent": "为“{name}”发放 Agent 密钥",
  "Giving key…": "正在发放密钥…",
  "Hand over {computer} on {server} to you": "把 {server} 上的 {computer} 交给你",
  "Handover approved": "已批准交接",
  "Is this login yours?": "这是你发起的登录吗？",
  "Key approved": "密钥已批准",
  "Move approved": "迁移已批准",
  "Move it over": "迁移过来",
  "Move this computer to Raft Computer": "把这台计算机迁移到 Raft Computer",
  "Move “{name}” to Raft Computer": "把“{name}”迁移到 Raft Computer",
  "Not given": "未提供",
  "Nothing was given access to your account.": "这次请求没有获得你账号的访问权限。",
  "Only the person this Computer is being handed over to can approve this, with their own account. You can still deny it.":
      "只有被指定接手这台 Computer 的人，用自己的账号才能批准。你仍然可以拒绝它。",
  "Program": "程序",
  "Requested by": "请求方",
  "Return to the device or program where you started this request.":
      "返回你发起此请求的设备或程序。",

  "Signed in as {name}": "当前登录身份：{name}",
  "Started at": "发起时间",
  "Take it over": "接手",

  "The computer sends its name and details itself. Whoever started this login can set them to anything.":
      "计算机的名字和信息是它自己报的，发起登录的人可以随便填。",
  "The program sends this name itself. Whoever started this login can set it to anything.":
      "这个名字是程序自己报的，发起登录的人可以随便填。",
  "There's no agent you can give a key to. Keys are for agents that run outside Raft, on a server where you may manage that agent's keys. Ask a server owner or admin, then start this login again. You can still deny it.": "没有你能给密钥的 Agent。密钥只给在 Raft 之外运行的 Agent，而且你需要在它所在的服务器上有管理它密钥的权限。请联系服务器所有者或管理员，然后重新发起这次登录。你仍然可以拒绝它。",
  "This Computer isn't being handed over to you": "这台 Computer 不是要交给你的",
  "This kind of device login isn't supported here. Update the program you started it from, then start the login again.":
      "这里不支持这种设备登录。请更新发起登录的程序，然后重新发起登录。",
  "This login couldn't be checked.": "无法核对这次登录。",
  "This machine also becomes registered to you: you can then delete this Computer, you hold adoption rights on it, its old machine key, if it had one, is retired and stays refused, it appears in your legacy machines list, and you are the person named to ask when someone can't view an agent's context on it.": "这台机器也会登记到你名下：之后你可以删除这台 Computer，拥有它的接入权，它的旧机器密钥（如果有）会被停用并一直拒绝；它会出现在你的旧机器列表里；有人看不了它上面 Agent 的上下文时，会被告知去问你。",
  "Two-step verification is on for this account. Verify it's you before approving a device login.":
      "这个账户开启了两步验证。批准设备登录前，请先确认是你本人。",

  "You can't add computers to any of your servers. Ask a server owner or admin for permission to add computers, then start this login again. You can still deny it.":
      "你在所有服务器上都没有添加计算机的权限。请向服务器所有者或管理员申请添加计算机的权限，然后重新发起这次登录。你仍然可以拒绝它。",
  "You can't add computers to that server. Choose another one.":
      "你不能向这个服务器添加计算机。请选择其他服务器。",
  "You can't give that agent a key. Choose another one.":
      "你不能给这个 Agent 密钥。请选择其他 Agent。",
  "“{name}”": "“{name}”",
};
