import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../previews.dart';

// Web AgentActivityLog (v1.24.0): the Activity tab's Subagents view, its list
// of running and ended subagents and one subagent's detail head; Web 1.45's
// Workers view (worker_v1): the agent's Workers first, their marks, Stop, the
// recently ended launches and one launch's timeline.

Widget _chip(
  String label,
  RaftSubagentChipTone tone,
  RaftSubagentChipLight light,
) => RaftSubagentStateChip(label: label, tone: tone, light: light);

@RaftPreviews('Subagents list', size: Size(420, 520))
Widget subagentsListPreview() => RaftSubagentsList(
  running: [
    RaftSubagentRowData(
      id: 'run',
      title: 'Write the tests',
      time: '9:42 AM',
      facts: 'worker · 3 steps · now: Running command',
      chip: _chip(
        'Working',
        RaftSubagentChipTone.busy,
        RaftSubagentChipLight.busy,
      ),
    ),
  ],
  ended: [
    RaftSubagentRowData(
      id: 'done',
      title: 'Audit the parser',
      time: '9:12 AM',
      facts: 'explorer · 1 step · took 41s',
      chip: _chip(
        'Done',
        RaftSubagentChipTone.success,
        RaftSubagentChipLight.done,
      ),
    ),
    RaftSubagentRowData(
      id: 'limit',
      title: 'Refactor the importer and keep every call site compiling',
      time: '9:02 AM',
      facts: '12 steps · took 6m 3s',
      chip: _chip(
        'Limit reached',
        RaftSubagentChipTone.warning,
        RaftSubagentChipLight.error,
      ),
    ),
    RaftSubagentRowData(
      id: 'stopped',
      title: 'Subagent',
      time: '8:50 AM',
      facts: '2 steps · took 8s',
      chip: _chip(
        'Stopped',
        RaftSubagentChipTone.muted,
        RaftSubagentChipLight.offline,
      ),
    ),
  ],
  runningLabel: 'Running',
  endedLabel: 'Ended',
  footer: "Lists the subagents in this agent's recent activity.",
  onOpen: (_) {},
);

@RaftPreviews('Subagent detail', size: Size(420, 360))
Widget subagentDetailPreview() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    RaftSubagentDetailHead(
      title: 'Write the tests',
      chip: _chip(
        'Working',
        RaftSubagentChipTone.busy,
        RaftSubagentChipLight.busy,
      ),
      backLabel: 'Back to subagents',
      onBack: () {},
      stopLabel: 'Stop subagent',
      onStop: () {},
    ),
    const RaftSubagentFacts(
      entries: [
        RaftDescriptionEntry('Type', 'worker'),
        RaftDescriptionEntry('Started', '9:42:07 AM'),
        RaftDescriptionEntry('Duration', 'running for 2m 5s · 3 steps'),
      ],
    ),
  ],
);

@RaftPreviews('Workers list', size: Size(420, 640))
Widget workersListPreview() => RaftSubagentsList(
  leading: [
    const RaftSubagentGroupHeading(label: 'Workers', count: 3, busy: true),
    RaftListRowGroup(
      children: [
        RaftWorkerRow(
          title: 'w1',
          facts: '#eng:#7 · claude-opus-5-5 · 12m 0s',
          mark: 'No activity for 12m',
          markWarning: true,
          onOpen: () {},
          trailing: RaftButton(
            label: 'Stop',
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            onPressed: () {},
          ),
        ),
        RaftWorkerRow(
          title: 'w2',
          facts: '#eng:ab12cd34 · 3m 4s · progress just now: Wrote the parser',
          mark: 'In Bash for 12m',
          onOpen: () {},
          trailing: RaftButton(
            label: 'Stop',
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            onPressed: () {},
          ),
        ),
        RaftWorkerRow(
          title: 'w3',
          facts: 'holds no conversation · starting',
          trailing: RaftButton(
            label: 'Stop',
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            disabled: true,
            focusableWhenDisabled: true,
            tooltip: "This agent's Computer is offline.",
            onPressed: () {},
          ),
        ),
      ],
    ),
    const RaftSubagentGroupHeading(
      label: 'Recently ended',
      count: 1,
      busy: false,
    ),
    RaftListRowGroup(
      children: [
        RaftWorkerRow(
          title: 'w4',
          facts: '#eng:#6 · finished · ran 25m · 1 handed back',
          meta: '2h',
          metaTooltip: '2 hours ago',
          chevron: true,
          onOpen: () {},
        ),
      ],
    ),
    const RaftSubagentsCaption(
      'Workers that ended in the last 7 days.',
      placement: RaftSubagentsCaptionPlacement.underGroup,
    ),
  ],
  running: const [],
  ended: const [],
  runningLabel: 'Running',
  endedLabel: 'Ended',
  footer: null,
  onOpen: (_) {},
);

@RaftPreviews('Worker timeline', size: Size(420, 520))
Widget workerTimelinePreview() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    RaftSubagentDetailHead(
      title: 'w1 · #eng:#7',
      mono: true,
      chip: _chip(
        'Working',
        RaftSubagentChipTone.busy,
        RaftSubagentChipLight.busy,
      ),
      backLabel: 'Back to subagents',
      onBack: () {},
      trailing: RaftButton(
        label: 'Stop',
        tone: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.md,
        onPressed: () {},
      ),
    ),
    // Like AgentWorkerTimelineDetail: the head stays, the facts and the
    // timeline scroll under it.
    const Expanded(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RaftSubagentFacts(
              entries: [
                RaftDescriptionEntry('Handled conversation', '#eng:#7'),
                RaftDescriptionEntry('Model', 'claude-opus-5-5'),
                RaftDescriptionEntry('Time', '25m · 2 turns'),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: RaftTimelineSm(
                entries: [
                  RaftTimelineEntry(
                    status: null,
                    title: 'Handed out by @alpha',
                    meta: '9:12:07 AM',
                  ),
                  RaftTimelineEntry(
                    status: null,
                    variant: RaftTimelineVariant.success,
                    title: 'Turn 1 · 1m 5s · 3 tool calls',
                    meta: '9:14:12 AM',
                  ),
                  RaftTimelineEntry(
                    status: null,
                    variant: RaftTimelineVariant.warning,
                    title: 'No activity for 12m',
                    meta: '9:30:00 AM',
                  ),
                  RaftTimelineEntry(
                    status: null,
                    variant: RaftTimelineVariant.information,
                    title: 'Turn 2 · running',
                    meta: '9:31:40 AM',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ],
);

@RaftPreviews('Follow newest log', size: Size(420, 360))
Widget followNewestLogPreview() => SizedBox(
  height: 320,
  child: RaftFollowNewestList(
    rowKeys: [for (var i = 0; i < 24; i++) 'row-$i'],
    semanticLabel: 'Activity',
    newStepsLabel: (count) => '$count new steps',
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    itemBuilder: (context, i) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text('Step ${i + 1}'),
    ),
  ),
);
