import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/billing_plans.dart';

/// Web SeatsBreakdown: what a server's seats are made of, in two columns:
/// "4 people | 4 seats", "15 agents | 1.5 seats (1 per 10 agents)". Plan &
/// billing's seat meter and the upgrade offers say it this way. No agents
/// row when there are none, or when agents take no seat ([ProPricing]).
class SeatsBreakdown extends StatelessWidget {
  const SeatsBreakdown({
    super.key,
    required this.humans,
    required this.agents,
    required this.pricing,
  });

  final num humans, agents;
  final ProPricing pricing;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
    final count = NumberFormat.decimalPattern(locale);
    final seatNumber = NumberFormat('#,##0.#', locale);
    String fmt(String s, Map<String, Object?> v) => raftFormat(context, s, v);
    String seats(num value, String one, String other) =>
        fmt(value == 1 ? one : other, {'seats': seatNumber.format(value)});
    final agentSeats = pricing.agentSeats(agents);
    // A person takes a whole seat, like an agent its tenth (agentSeats).
    final people = humans.isFinite ? math.max(0, humans.ceil()) : 0;
    return RaftDescriptionList(
      entries: [
        RaftDescriptionEntry(
          people == 1
              ? raftText(context, '1 person')
              : fmt('{count} people', {'count': count.format(people)}),
          seats(people, '{seats} seat', '{seats} seats'),
        ),
        if (agents > 0 && pricing.agentsTakeSeats)
          RaftDescriptionEntry(
            agents == 1
                ? raftText(context, '1 agent')
                : fmt('{count} agents', {'count': count.format(agents)}),
            fmt(
              agentSeats == 1
                  ? '{seats} seat (1 per {block} agents)'
                  : '{seats} seats (1 per {block} agents)',
              {
                'seats': seatNumber.format(agentSeats),
                'block': RaftBillingPlans.proAgentSeatBlockSize,
              },
            ),
          ),
      ],
    );
  }
}
