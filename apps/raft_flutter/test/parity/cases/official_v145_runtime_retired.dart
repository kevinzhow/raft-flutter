// Web v1.45.0's official cases for an agent whose runtime was retired
// (fixture packages/web/visual-testing/RuntimeRetiredCases.tsx, ids below in
// packages/visual-testing/shared/sharedCases.json). Their providerMatrix holds
// `react` alone, so the official run has no Android image to pair them with;
// without an entry here each id counts as not covered carrying no reason at
// all. What Flutter has: agent_status_state.dart resolves the retired chip and
// agent_status_chip_view.dart draws it with the notice and its one action, so
// the two profile cases wait only on a fixture binding. The member-list line
// and the DM composer banner have no Flutter code to capture.
import '../parity_harness.dart';

const _bound = <String>[
  // The profile status chip: "{runtime} is no longer supported" on the error
  // light, the notice under it and Change runtime.
  'components.members.agent-runtime-retired.profile-status',
  // The same chip when the Computer is too old for the replacement runtime, so
  // the notice leads with the update and the action is Open computer.
  'components.members.agent-runtime-retired.update-computer',
];

const _unbuilt = <String, String>{
  // members_page.dart draws the secondary line from agentRowAmbientDisplay,
  // which reads activity and presence only: no blocked reason reaches it, so
  // the row never shows the retired line or its Change runtime label.
  'components.members.agent-runtime-retired.member-row':
      'The member row has no retired secondary line: agentRowAmbientDisplay '
      'reports activity and presence only, never a blocked reason.',
  // chat_view.dart has no banner above the composer for a blocked agent in any
  // state, retired or not.
  'components.channel.agent-runtime-retired.dm-notice':
      'The DM composer has no notice for a blocked agent, so there is nothing '
      'to capture for a retired runtime.',
};

final Map<String, ParityUncovered> v145RuntimeRetiredUncovered = {
  for (final id in _bound)
    for (final variant in [id, '$id.dark'])
      variant: const ParityUncovered(
        ParityGap.harnessTodo,
        'Flutter draws this chip and notice (agent_status_chip_view.dart); the '
        'official fixture is not bound yet.',
      ),
  for (final entry in _unbuilt.entries)
    for (final variant in [entry.key, '${entry.key}.dark'])
      variant: ParityUncovered(ParityGap.noFlutterSurface, entry.value),
};
