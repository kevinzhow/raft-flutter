import '../parity_harness.dart';

const _casesByArea = <String, List<String>>{
  'screens.apps.': [
    'screens.apps.discover.admin',
    'screens.apps.discover.admin.dark',
    'screens.apps.discover.admin.narrow',
    'screens.apps.discover.detail',
    'screens.apps.discover.detail.narrow',
    'screens.apps.discover.install-confirm',
    'screens.apps.discover.install-confirm.narrow',
    'screens.apps.discover.member-no-discover',
    'screens.apps.discover.member-no-discover.narrow',
    'screens.apps.discover.service-detail',
    'screens.apps.discover.service-detail.dark',
    'screens.apps.discover.service-detail.narrow',
    'screens.apps.yours.admin',
    'screens.apps.yours.admin.dark',
    'screens.apps.yours.admin.narrow',
    'screens.apps.yours.admin.narrow.dark',
    'screens.apps.yours.member',
    'screens.apps.yours.member.dark',
    'screens.apps.yours.member.narrow',
    'screens.apps.yours.member.narrow.dark',
    'screens.apps.yours.no-match',
    'screens.apps.yours.no-match.dark',
    'screens.apps.yours.no-match.narrow',
    'screens.apps.yours.no-match.narrow.dark',
  ],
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
  'components.runtime-form.create.': [
    'components.runtime-form.create.builtin',
    'components.runtime-form.create.claude',
    'components.runtime-form.create.codex',
    'components.runtime-form.create.grok',
    'components.runtime-form.create.kimi-sdk',
    'components.runtime-form.create.pi',
  ],
  'screens.wide.': [
    'screens.wide.activity-task',
    'screens.wide.channel',
    'screens.wide.channel-thread',
    'screens.wide.settings',
    'screens.wide.tasks-task',
  ],
  'components.apps.app-card.': [
    'components.apps.app-card.narrow',
    'components.apps.app-card.narrow.dark',
    'components.apps.app-card.states',
    'components.apps.app-card.states.dark',
  ],
  'components.agent.runtime-picker.': [
    'components.agent.runtime-picker.hints',
    'components.agent.runtime-picker.hints-end',
    'components.agent.runtime-picker.hints-selected',
  ],
  'components.agent.voice-call.': [
    'components.agent.voice-call.over-composer',
    'components.agent.voice-call.phone',
    'components.agent.voice-call.states',
  ],
  'components.runtime-form.kitchen-sink.': [
    'components.runtime-form.kitchen-sink.choices',
    'components.runtime-form.kitchen-sink.inputs',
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
