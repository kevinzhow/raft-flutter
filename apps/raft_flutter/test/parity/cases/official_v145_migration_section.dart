// Web v1.45.0's official cases for the agent profile's Migration section: the
// failed card as it first shows, with the × that closes it, and the section
// once someone closed it (fixture
// packages/web/visual-testing/AgentMigrationSectionCases.tsx). Both say "React
// only, no baseline or parity gate" in their sharedCases.json notes, the same
// words that already mark screens.agent-migration-log.* here, so there is no
// Flutter image to compare and no similarity to report. Flutter's side of the
// behaviour is agent_last_migration.dart; its proof is widget tests, not a
// capture.
import '../parity_harness.dart';

final Map<String, ParityUncovered> v145MigrationSectionUncovered = {
  for (final id in [
    'components.agent-migration-section.failed-dismissible',
    'components.agent-migration-section.dismissed',
  ])
    // The dark ids end in `-dark`, not `.dark`, as upstream wrote them.
    for (final variant in [id, '$id-dark'])
      variant: const ParityUncovered(
        ParityGap.referenceOnly,
        'Web v1.45.0 registers the React fixture without a baseline or parity '
        'gate.',
      ),
};
