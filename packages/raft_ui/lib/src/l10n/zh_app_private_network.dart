const Map<String, String> zhCatalogAppPrivateNetwork = {
  "Private network access": "私有网络访问",
  "Lets agents reach this App at a private address, such as one on Tailscale. It works only on self-hosted Computers whose Owner is an owner or admin of this server. Set the Owner on the Computer's page.": "让 Agent 通过私有地址访问这个应用，例如 Tailscale 上的地址。仅适用于所有者是本服务器所有者或管理员的自托管 Computer。可在 Computer 的页面上设置它的所有者。",
  "Not in force": "未生效",
  "Only an App used only on this server can have private network access. This one is shared or published.":
      "只有仅在本服务器使用的应用才能获得私有网络访问。这个应用已共享或已发布。",
  "This App is turned off. Turn it on to allow a private address.":
      "这个应用已关闭。开启后才能允许私有地址。",
  "This App has no https agent manifest URL, so there is no address to allow.":
      "这个应用没有 https 的 Agent manifest URL，没有可允许的地址。",
  "App address": "应用地址",
  "Address ranges": "地址范围",
  "Allowed by {name} on {date}.": "由 {name} 于 {date}允许。",
  "Allowed on {date}.": "{date}允许。",
  "Allow private address": "允许私有地址",
  "Allow new address": "允许新地址",
  "This App is turned off, so agents don't get this access. Remove it if you no longer need it.":
      "这个应用已关闭，Agent 不会获得这项访问。如果不再需要，请移除。",
  "This App is shared or published now, so agents don't get this access. Remove it if you no longer need it.":
      "这个应用现已共享或发布，Agent 不会获得这项访问。如果不再需要，请移除。",
  "This App has no https agent manifest URL now, so agents don't get this access. Remove it if you no longer need it.":
      "这个应用现在没有 https 的 Agent manifest URL，Agent 不会获得这项访问。如果不再需要，请移除。",
  "This App's manifest moved to {origin}, so agents don't get this access. Allow the new address, or remove this one.":
      "这个应用的 manifest 已移到 {origin}，Agent 不会获得这项访问。请允许新地址，或移除这一项。",
  "Allow a private address?": "允许私有地址？",
  "The App's manifest moved since you opened this. Check the new address before you allow it.":
      "打开此窗口后，应用的 manifest 已移动。允许前请先核对新地址。",
  "Private address ranges": "私有地址范围",
  "One per line, inside private-use space, such as 100.64.0.0/10 for Tailscale. Up to {max}.":
      "每行一个，须在私有地址空间内，例如 Tailscale 用的 100.64.0.0/10。最多 {max} 个。",
  "Agents on this server's self-hosted Computers will be able to reach {origin} at any address in these ranges, if the Computer's Owner is an owner or admin of this server. Cloud agents won't.": "在本服务器的自托管 Computer 上，只要 Computer 的所有者是本服务器的所有者或管理员，其上的 Agent 就能通过这些范围内的任意地址访问 {origin}。云端 Agent 不会获得此访问。",
  "Enter at least one address range.": "请至少填写一个地址范围。",
  "Enter at most {max} address ranges.": "最多填写 {max} 个地址范围。",
  "{value} is not an address range. Write it as address/prefix, such as 100.64.0.0/10.":
      "{value} 不是地址范围。请写成「地址/前缀」的形式，例如 100.64.0.0/10。",
  "These ranges weren't accepted. Check them and try again.":
      "这些范围未被接受。请检查后重试。",
  "Remove private network access?": "移除私有网络访问？",
  "Agents on this server's self-hosted Computers will no longer reach {app} at a private address.":
      "本服务器自托管 Computer 上的 Agent 将不再能通过私有地址访问 {app}。",
  "Agents on this Computer can reach these Apps at private addresses, because its Owner is an owner or admin of this server.":
      "这台 Computer 的所有者是本服务器的所有者或管理员，因此其上的 Agent 可以通过私有地址访问这些应用。",
  "Agents on this Computer can't reach these Apps at private addresses. That needs an Owner, set on this page, who is an owner or admin of this server.":
      "这台 Computer 上的 Agent 不能通过私有地址访问这些应用。需要它的所有者（在本页设置）是本服务器的所有者或管理员。",
  "Address ranges: {ranges}": "地址范围：{ranges}",
};
