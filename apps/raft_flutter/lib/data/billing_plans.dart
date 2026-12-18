import 'dart:math' as math;

import 'package:intl/intl.dart';

/// Plan constants from `@botiverse/raft-shared` (raft-source 26f77ef).
abstract final class RaftBillingPlans {
  static const proAgentSeatBlockSize = 10;
  static const freeMonthlyFileUploadLimitBytes = 100 * 1024 * 1024;
  static const freeSingleFileUploadLimitBytes = 50 * 1024 * 1024;
  static const proSingleFileUploadLimitBytes = 200 * 1024 * 1024;
  static const freeMessageHistoryDays = 30;
  static const freeLimitedMaxAgents = -1;
  static const downgradeGracePeriodDays = 7;
  static final trialStart = DateTime.utc(2026, 4, 18);
  static final trialEnd = DateTime.utc(2026, 6, 23, 12);
  static const comparePlansUrl = 'https://raft.build/pricing';

  /// `isTrialActive(now)`.
  static bool trialActive(DateTime now) =>
      !now.isBefore(trialStart) && now.isBefore(trialEnd);

  /// `formatGlobalTrialCutoffDate`: the last instant of the trial in UTC-12.
  static String trialCutoffDate(String locale) => DateFormat.yMMMd(locale)
      .format(trialEnd.subtract(const Duration(milliseconds: 1, hours: 12)));

  /// `getEffectiveLimits(plan)` for the free-plan limits DowngradeWarningCard
  /// compares against (`-1` = unlimited; the trial lifts every limit).
  static ({int agents, int machines, int channels}) freeLimits(DateTime now) =>
      (agents: -1, machines: -1, channels: -1);
}

/// Shared `ProPricing` with its `PRO_PRICING_RULES` row (task
/// #proj-commercial:#35): `seat_v1` is a seat per person plus a tenth of a
/// seat per agent, $10 a seat; `person_v2` is a seat per person only, $20 a
/// person, and agents take no seat. Only the server resolves it: clients read
/// it from the billing summary, or GET /billing/pricing for members.
enum ProPricing {
  seatV1(
    agentSeatTenths: 1,
    monthlyUsd: 10,
    annualMonthlyUsd: 8.8,
    annualDiscountPercent: 12,
    minCheckoutSeats: 2,
  ),
  personV2(
    agentSeatTenths: 0,
    monthlyUsd: 20,
    annualMonthlyUsd: 17.6,
    annualDiscountPercent: 12,
    minCheckoutSeats: 1,
  );

  const ProPricing({
    required this.agentSeatTenths,
    required this.monthlyUsd,
    required this.annualMonthlyUsd,
    required this.annualDiscountPercent,
    required this.minCheckoutSeats,
  });

  /// Tenths of a seat one agent takes: 1 or 0. A person always takes 10.
  final int agentSeatTenths;
  final num monthlyUsd;

  /// The annual price per seat, per month.
  final num annualMonthlyUsd;
  final int annualDiscountPercent;

  /// Fewest seats a new subscription buys on the web.
  final int minCheckoutSeats;

  /// `isProPricing`: the wire value, or null for anything else.
  static ProPricing? parse(Object? wire) => switch (wire) {
    'seat_v1' => seatV1,
    'person_v2' => personV2,
    _ => null,
  };

  /// `agentsTakeSeats`.
  bool get agentsTakeSeats => agentSeatTenths > 0;

  /// `seatsFromTenths(seatTenths(0, agents, pricing))`, in tenths so 0.1 x
  /// agents never drifts in floating point.
  num agentSeats(num agents) =>
      (agents.isFinite ? math.max(0, agents.ceil()) : 0) *
      agentSeatTenths /
      RaftBillingPlans.proAgentSeatBlockSize;
}
