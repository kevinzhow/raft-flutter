import 'raft/segmented_control.dart'
    show RaftSegmentedControl, RaftSegmentedOption;

import 'package:flutter/material.dart';

import 'localization.dart';
import 'task.dart';

class RaftTaskFilterControl extends StatelessWidget {
  const RaftTaskFilterControl({
    super.key,
    required this.value,
    required this.counts,
    required this.onChanged,
  });

  final String value;

  final Map<String, int> counts;
  final ValueChanged<String>? onChanged;

  static const tabs = [
    'all',
    'todo',
    'in_progress',
    'in_review',
    'done',
    'closed',
  ];

  @override
  Widget build(BuildContext context) => RaftSegmentedControl<String>(
    label: raftText(context, 'Filter tasks'),
    value: value,
    onChanged: onChanged,
    items: [
      for (final tab in tabs)
        RaftSegmentedOption(
          value: tab,
          label: tab == 'all' ? 'All' : raftTaskStatusLabel(tab),
          count: (counts[tab] ?? 0) > 0 ? '${counts[tab]}' : null,
        ),
    ],
  );
}
