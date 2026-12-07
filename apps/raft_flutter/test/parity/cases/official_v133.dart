import '../parity_harness.dart';

const _casesByArea = <String, List<String>>{
  'screens.guest.': [
    'screens.guest.phone.saved',
    'screens.guest.phone.saved.empty',
    'screens.guest.phone.server-tab',
    'screens.guest.rail.channel',
    'screens.guest.rail.channel.dark',
    'screens.guest.rail.saved',
    'screens.guest.rail.saved.dark',
    'screens.guest.saved.empty',
  ],
  'components.channel.conversion-strip.': [
    'components.channel.conversion-strip.complete',
    'components.channel.conversion-strip.failed',
    'components.channel.conversion-strip.long-name-zh',
    'components.channel.conversion-strip.phone',
    'components.channel.conversion-strip.phone-360',
    'components.channel.conversion-strip.running',
    'components.channel.conversion-strip.running.dark',
  ],
  'components.agent.voice-call.': [
    'components.agent.voice-call.over-composer',
    'components.agent.voice-call.phone',
    'components.agent.voice-call.states',
  ],
  'components.file-viewer.': ['components.file-viewer.header'],
  'components.members.agent-now-card.': [
    'components.members.agent-now-card.recent-rows-narrow',
  ],
};

final Map<String, ParityUncovered> v133OfficialUncovered = {
  for (final cases in _casesByArea.values)
    for (final caseId in cases)
      caseId: const ParityUncovered(
        ParityGap.harnessTodo,
        'Registered by Web v1.33.1. Bind the official fixture when its Flutter surface is aligned.',
      ),
  'screens.agent-migration-log.chart': const ParityUncovered(
    ParityGap.referenceOnly,
    'Web v1.33.1 registers the React fixture without an image comparison.',
  ),
  'screens.agent-migration-log.table': const ParityUncovered(
    ParityGap.referenceOnly,
    'Web v1.33.1 registers the React fixture without an image comparison.',
  ),
};
