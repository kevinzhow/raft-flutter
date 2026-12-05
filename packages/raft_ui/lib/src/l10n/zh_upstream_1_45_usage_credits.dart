// An account's extra usage credits, which keep it running after a window is
// used up (Codex; runtimeUsageCredits.ts, RuntimeUsageWindowList,
// RuntimeUsageSurface). English key -> Web zh-cn wording, verbatim
// (packages/web/src/i18n/messages/zh-cn.ts, tag v1.45.0). The zh plural has
// only an `other` arm.
const Map<String, String> zhCatalogUpstream145UsageCredits = {
  // machine.runtimeUsage.windowUsedUpOnCredits
  "Used up · using credits · resets {reset}": "已用完 · 正在使用 credits · {reset}重置",
  // machine.runtimeUsage.windowUsedUpOnCreditsResetUnavailable
  "Used up · using credits": "已用完 · 正在使用 credits",
  // machine.runtimeUsage.credits.balance
  "{count, plural, one {# credit} other {# credits}}":
      "{count, plural, other {# credits}}",
  // machine.runtimeUsage.credits.balanceText
  "{balance} credits": "{balance} credits",
  // machine.runtimeUsage.credits.available
  "Credits available": "有可用 credits",
  // machine.runtimeUsage.credits.unlimited
  "Unlimited credits": "credits 不限",
  // machine.runtimeUsage.credits.none
  "No credits left": "credits 已用完",
  // machine.rack.onCredits
  "On credits": "使用 credits 中",
  // machine.detail.bulkModel.usageCredits
  "{plan} · Using credits": "{plan} · 正在使用 credits",
};
