// The official Computers page cases for the needs-attention summary (fixture
// packages/web/visual-testing/ComputersRackCases.tsx, ATTENTION_FLEET and
// SINGLE_ATTENTION_FLEET). Their sharedCases.json notes say "React only, no
// baseline or parity gate", so there is no Flutter image to compare. Flutter
// draws the same lines: computers_rack_view.dart builds them from the machine
// list's `attention` (RaftRackAttentionSummary), and computers_rack_view_test
// drives the one-Computer line for an admin and for a member, and the waiting
// line. A capture would also need the whole desktop shell over a port
// of the fleet that Web composes with composeReadinessAttention.
import '../parity_harness.dart';

final Map<String, ParityUncovered> computersRackAttentionUncovered = {
  for (final id in const [
    'screens.computers.rack.needs-attention',
    'screens.computers.rack.needs-attention.dark',
    'screens.computers.rack.needs-attention.single',
    'screens.computers.rack.needs-attention.member',
  ])
    id: const ParityUncovered(
      ParityGap.referenceOnly,
      'Web registers the React fixture without a baseline or parity gate. '
      'Flutter draws the summary (computers_rack_view.dart, '
      'RaftRackAttentionSummary), tested in computers_rack_view_test.dart.',
    ),
};
