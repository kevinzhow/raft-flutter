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
  "{monthly} per person a month, or {annual} a month billed yearly. Agents don't take seats; this server needs {seats} seats today, one per person.":
      '每人每月 {monthly}，按年付相当于每月 {annual}。Agent 不占席位；这个服务器现在需要 {seats} 个席位，每人 1 个。',
};
