// What every offer of Pro quotes (Web ProOffer.tsx and useServerProPricing):
// the price under the server's own pricing, what Pro adds over Free, and for
// whoever buys it, the seats the server already uses. The onboarding Pro step
// and the limit notice both show it; buying it happens on the Web.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/billing_info.dart';
import '../data/billing_plans.dart';
import '../data/workspace_controller.dart';
import 'seats_breakdown.dart';

/// The offer's facts: the server's [pricing] (null until it says: no price
/// is quoted from a guess) and its billing summary when this person may read
/// it.
typedef ProOfferFacts = ({ProPricing? pricing, BillingInfo? billing});

/// Web `PRO_HIGHLIGHTS` keys, and which one a paywall marks
/// (UpgradeDialog `GATE_HIGHLIGHT`).
enum ProHighlightKey { history, files, joint, migration }

/// One read of [ProOfferFacts] for the server current when it was made (Web
/// useServerProPricing): the billing summary, else (members can't read
/// billing) GET /billing/pricing, asked once more 1.5 s after a failure. A
/// 404 there is an older server without the route, so seat_v1. Every request
/// is addressed to that server, and the read gives up (null) once [cancel]
/// was called or the account or server moved on, so a closed notice or a
/// left step never sends the retry and never quotes another server's price.
class ProOfferRead {
  ProOfferRead(this.w)
    : _server = w.server?.id,
      _generation = w.client.generation;
  final WorkspaceController w;
  final String? _server;
  final int _generation;
  bool _cancelled = false;
  Timer? _retry;
  Completer<void>? _wait;

  bool get _current =>
      !_cancelled &&
      w.client.generation == _generation &&
      w.server?.id == _server;

  void cancel() {
    _cancelled = true;
    _retry?.cancel();
    _retry = null;
    final wait = _wait;
    if (wait != null && !wait.isCompleted) wait.complete();
  }

  Future<ProOfferFacts?> load() async {
    final server = _server;
    if (server == null) return (pricing: null, billing: null);
    try {
      final value = await w.client.getForServer(
        server,
        '/billing/subscription',
      );
      if (!_current) return null;
      if (value is Map) {
        final billing = BillingInfo.fromJson(Map<String, dynamic>.from(value));
        return (pricing: billing.pricing, billing: billing);
      }
    } catch (_) {
      // A member, or no answer: the pricing route below.
    }
    for (var tries = 2; tries > 0; tries--) {
      if (!_current) return null;
      try {
        final value = await w.client.getForServer(server, '/billing/pricing');
        if (!_current) return null;
        return (
          pricing: value is Map ? ProPricing.parse(value['pricing']) : null,
          billing: null,
        );
      } on RaftApiException catch (e) {
        if (!_current) return null;
        if (e.status == 404) return (pricing: ProPricing.seatV1, billing: null);
      } catch (_) {
        if (!_current) return null;
      }
      if (tries > 1) {
        final wait = _wait = Completer<void>();
        _retry = Timer(const Duration(milliseconds: 1500), wait.complete);
        await wait.future;
        _retry = null;
      }
    }
    return _current ? (pricing: null, billing: null) : null;
  }
}

/// Web `HIGHLIGHT_VALUES`.
const _highlightValues = {
  'historyDays': RaftBillingPlans.freeMessageHistoryDays,
  'freeMonthlyFileLimit': '100 MB',
  'freeSingleFileLimit': '50 MB',
  'proSingleFileLimit': '200 MB',
};

List<RaftProHighlight> proHighlights(
  BuildContext context, {
  ProHighlightKey? first,
}) {
  String fmt(String s) => raftFormat(context, s, _highlightValues);
  return [
    RaftProHighlight(
      fmt('Unlimited message history'),
      fmt('Free: Last {historyDays} days'),
      hit: first == ProHighlightKey.history,
    ),
    RaftProHighlight(
      fmt('No monthly file limit, {proSingleFileLimit} per file'),
      fmt(
        'Free: {freeMonthlyFileLimit} a month, {freeSingleFileLimit} per file',
      ),
      hit: first == ProHighlightKey.files,
    ),
    RaftProHighlight(
      fmt('Unlimited external channels'),
      fmt('Free: 1 external channel'),
      hit: first == ProHighlightKey.joint,
    ),
    RaftProHighlight(
      fmt('Move agents between computers'),
      fmt('Free: Not included'),
      hit: first == ProHighlightKey.migration,
    ),
  ];
}

/// Web `layout.onboarding.proAmount` with `monthlySeatUsd(annual)`: "$8.80"
/// (the currency where the display language puts it, "US$ 8.80" in some).
String? proSeatPrice(BuildContext context, ProPricing? pricing) =>
    pricing == null
    ? null
    : raftFormat(context, '\${amount}', {
        'amount': pricing.annualMonthlyUsd.toStringAsFixed(2),
      });

/// The seat row of Web ProCheckoutChoices: the fewest seats Pro can be bought
/// with here and why (the seats the server already uses, broken down as Plan
/// & billing shows them; else Pro's floor and what a seat covers).
class ProOfferSeats extends StatelessWidget {
  const ProOfferSeats({
    super.key,
    required this.pricing,
    required this.billing,
  });
  final ProPricing pricing;
  final BillingInfo billing;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final muted = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    String fmt(String s, [Map<String, Object?> v = const {}]) =>
        raftFormat(context, s, v);
    final used = billing.universalSeats;
    final inUse = used.isFinite ? math.max(0, used.ceil()) : 0;
    final minimum = math.max(pricing.minCheckoutSeats, inUse);
    final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
    return Column(
      key: const ValueKey('pro-offer-seats'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          raftText(context, 'Seats'),
          style: t.scale(
            RaftTypeScale.subhead,
            weight: FontWeight.w700,
            color: t.ui.foreground,
          ),
        ),
        if (inUse == minimum) ...[
          Text(
            used == minimum
                ? fmt(
                    minimum == 1
                        ? 'In use on this server: 1 seat.'
                        : 'In use on this server: {used} seats.',
                    {'used': minimum},
                  )
                : fmt(
                    'In use on this server: {used} seats, rounded up to {min}.',
                    {
                      'used': NumberFormat('#,##0.#', locale).format(used),
                      'min': minimum,
                    },
                  ),
            style: muted,
          ),
          const SizedBox(height: RaftSpace.x2),
          SeatsBreakdown(
            humans: billing.humans ?? 0,
            agents: billing.agents ?? 0,
            pricing: pricing,
          ),
        ] else ...[
          Text(
            fmt(
              minimum == 1
                  ? 'Pro starts at 1 seat.'
                  : 'Pro starts at {min} seats.',
              {'min': minimum},
            ),
            style: muted,
          ),
          Text(
            pricing.agentsTakeSeats
                ? fmt('A seat covers 1 person or {agentBlock} agents.', {
                    'agentBlock': RaftBillingPlans.proAgentSeatBlockSize,
                  })
                : fmt("A seat covers 1 person. Agents don't take seats."),
            style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundHint),
          ),
        ],
      ],
    );
  }
}

/// The offer from [facts] (null while they load): the price sticker with
/// the highlights ([first] marked) and, for whoever can buy it, the seats.
class ProOfferView extends StatelessWidget {
  const ProOfferView({super.key, required this.facts, this.first});
  final ProOfferFacts? facts;
  final ProHighlightKey? first;

  @override
  Widget build(BuildContext context) {
    final billing = facts?.billing;
    final pricing = facts?.pricing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        RaftProOfferPanel(
          price: proSeatPrice(context, pricing),
          highlights: proHighlights(context, first: first),
        ),
        if (pricing != null && billing != null && billing.canManageBilling) ...[
          const SizedBox(height: RaftSpace.x4),
          ProOfferSeats(pricing: pricing, billing: billing),
        ],
      ],
    );
  }
}
