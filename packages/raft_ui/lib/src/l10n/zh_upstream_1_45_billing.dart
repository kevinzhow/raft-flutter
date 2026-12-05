// Web v1.45 Pro pricing (SeatsBreakdown, PlanSectionContent,
// billingControls). English key -> Web zh-cn wording, verbatim
// (packages/web/src/i18n/messages/zh-cn.ts, tag v1.45.0).
const Map<String, String> zhCatalogUpstream145Billing = {
  // planBilling.usage.peopleCount
  '1 person': '1 位成员',
  '{count} people': '{count} 位成员',
  // planBilling.usage.seatsValue
  '{seats} seat': '{seats} 个席位',
  '{seats} seats': '{seats} 个席位',
  // planBilling.usage.agentSeatsValue
  '{seats} seat (1 per {block} agents)': '{seats} 个席位（每 {block} 个 1 席）',
  '{seats} seats (1 per {block} agents)': '{seats} 个席位（每 {block} 个 1 席）',
  // billing.proSeatsPurchased.person
  "1 seat purchased. Each person uses 1 seat; agents don't use seats.":
      '已购买 1 个席位。每个人占用 1 个席位，Agent 不占用席位。',
  "{count} seats purchased. Each person uses 1 seat; agents don't use seats.":
      '已购买 {count} 个席位。每个人占用 1 个席位，Agent 不占用席位。',
  // planBilling.upgrade.description.person
  "{monthly} per person a month, or {annual} a month billed yearly. Agents don't take seats; this server needs 1 seat today, one per person.":
      '每人每月 {monthly}，按年付相当于每月 {annual}。Agent 不占席位；这个服务器现在需要 1 个席位，每人 1 个。',
  "{monthly} per person a month, or {annual} a month billed yearly. Agents don't take seats; this server needs {seats} seats today, one per person.": '每人每月 {monthly}，按年付相当于每月 {annual}。Agent 不占席位；这个服务器现在需要 {seats} 个席位，每人 1 个。',
  // layout.onboarding.proAmount
  '\${amount}': '\${amount}',
  // layout.onboarding.proPerSeatPerMonth, proBilledYearly
  'per seat / month': '每席位 / 月',
  'billed yearly': '按年付费',
  // PRO_HIGHLIGHTS
  'Free: Last {historyDays} days': '免费版：最近 {historyDays} 天',
  'No monthly file limit, {proSingleFileLimit} per file':
      '不限每月上传量，单个文件 {proSingleFileLimit}',
  'Free: {freeMonthlyFileLimit} a month, {freeSingleFileLimit} per file':
      '免费版：每月 {freeMonthlyFileLimit}，单个文件 {freeSingleFileLimit}',
  'Unlimited external channels': '不限数量的外部频道',
  'Free: 1 external channel': '免费版：1 个外部频道',
  'Move agents between computers': '在计算机之间迁移 Agent',
  'Free: Not included': '免费版：不包含',
  // upgradeDialog.seatMinimum.inUse, inUseRounded
  'In use on this server: 1 seat.': '这个服务器已占用 1 个席位。',
  'In use on this server: {used} seats.': '这个服务器已占用 {used} 个席位。',
  'In use on this server: {used} seats, rounded up to {min}.':
      '这个服务器已占用 {used} 个席位，向上取整为 {min} 个。',
  // layout.onboarding.proSeatsHint, proSeatNote, proSeatNote.person
  'Pro starts at 1 seat.': 'Pro 至少 1 个席位。',
  'Pro starts at {min} seats.': 'Pro 至少 {min} 个席位。',
  'A seat covers 1 person or {agentBlock} agents.':
      '1 个席位可用于 1 位成员或 {agentBlock} 个 Agent。',
  "A seat covers 1 person. Agents don't take seats.":
      '1 个席位对应 1 位成员，Agent 不占席位。',
  // upgradeDialog.uploadQuota.hintUsedUp, hintFile, hintFiles with agentTries
  "{server} has used this month's {monthly} of uploads, and your agents ran into this once in the past 7 days; it resets on {date}. Pro has no monthly limit.": '{server} 本月 {monthly} 的上传额度已用完，过去 7 天你的 Agent 已经有 1 次因此没传上去，{date} 重置。升级到 Pro，没有每月上限。',
  "{server} has used this month's {monthly} of uploads, and your agents ran into this {agentTries} times in the past 7 days; it resets on {date}. Pro has no monthly limit.": '{server} 本月 {monthly} 的上传额度已用完，过去 7 天你的 Agent 已经有 {agentTries} 次因此没传上去，{date} 重置。升级到 Pro，没有每月上限。',
  "{file} is {size}, and {server} has {remaining} left of this month's {monthly} of uploads; it resets on {date}. Your agents ran into this limit once in the past 7 days. Pro has no monthly limit.": '{file} 有 {size}，但 {server} 本月 {monthly} 的上传额度只剩 {remaining}，{date} 重置。过去 7 天你的 Agent 已经有 1 次因为额度没传上去。升级到 Pro，没有每月上限。',
  "{file} is {size}, and {server} has {remaining} left of this month's {monthly} of uploads; it resets on {date}. Your agents ran into this limit {agentTries} times in the past 7 days. Pro has no monthly limit.": '{file} 有 {size}，但 {server} 本月 {monthly} 的上传额度只剩 {remaining}，{date} 重置。过去 7 天你的 Agent 已经有 {agentTries} 次因为额度没传上去。升级到 Pro，没有每月上限。',
  "{server} has {remaining} left of this month's {monthly} of uploads, not enough for these {count} files; it resets on {date}. Your agents ran into this limit once in the past 7 days. Pro has no monthly limit.": '{server} 本月 {monthly} 的上传额度只剩 {remaining}，放不下这 {count} 个文件，{date} 重置。过去 7 天你的 Agent 已经有 1 次因为额度没传上去。升级到 Pro，没有每月上限。',
  "{server} has {remaining} left of this month's {monthly} of uploads, not enough for these {count} files; it resets on {date}. Your agents ran into this limit {agentTries} times in the past 7 days. Pro has no monthly limit.": '{server} 本月 {monthly} 的上传额度只剩 {remaining}，放不下这 {count} 个文件，{date} 重置。过去 7 天你的 Agent 已经有 {agentTries} 次因为额度没传上去。升级到 Pro，没有每月上限。',
};
