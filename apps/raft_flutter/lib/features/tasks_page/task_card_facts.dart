import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../data/source_time_formatter.dart' show sourceTimeNow;
import '../../data/workspace_controller.dart';
import '../message_task_list.dart';
import 'tasks_page_model.dart';

String? shortRelativeTime(String? at, DateTime now, {required bool zh}) {
  final date = at == null || at.isEmpty ? null : DateTime.tryParse(at);
  if (date == null) return null;
  final age = now.difference(date);
  final ms = age.isNegative ? 0 : age.inMilliseconds;
  const minute = 60000, hour = 60 * minute, day = 24 * hour;
  final (unit, step) = ms < hour
      ? ('m', minute)
      : ms < day
      ? ('h', hour)
      : ('d', day);
  final count = (ms / step).round();
  if (!zh) return '$count$unit ago';
  return '$count ${switch (unit) {
    'm' => '分钟前',
    'h' => '小时前',
    _ => '天前',
  }}';
}

final staleDays = staleAfter.inDays;

class TaskActivityTime extends StatelessWidget {
  const TaskActivityTime({super.key, required this.task, this.now});
  final Map<String, dynamic> task;

  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final at = taskActivityAt(task);
    final clock = now ?? sourceTimeNow();
    final locale = Localizations.maybeLocaleOf(context);
    final zh = locale?.languageCode == 'zh';
    final short = shortRelativeTime(at, clock, zh: zh);
    if (short == null) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final stale = isStaleTask(task, clock);
    final full = DateFormat.yMMMd(locale?.toLanguageTag())
        .add_jm()
        .format(DateTime.parse(at).toLocal());
    final style = t
        .scale(
          RaftTypeScale.monoMeta,
          mono: true,
          color: stale ? t.colors['warning-strong'] : t.ui.foregroundHint,
        )
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final label = stale
        ? '$short ${raftFormat(context, 'no update for {days} days', {'days': staleDays})}'
        : short;
    return RaftTooltip(
      message: full,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: RaftCssText(
          short,
          key: ValueKey(
            stale
                ? 'tasks-page-activity-time-stale'
                : 'tasks-page-activity-time',
          ),
          maxLines: 1,
          softWrap: false,
          style: raftCompactTaskRowTextStyle(t, style),
        ),
      ),
    );
  }
}

Widget? taskCardReplies(WorkspaceController w, Map<String, dynamic> task) {
  final row = messageTaskChipRow(w, task);
  if (row.replyCount <= 0 && !row.unread) return null;
  return RaftTaskReplyCount(task: row);
}

class TaskCardFacts extends StatelessWidget {
  const TaskCardFacts({
    super.key,
    required this.controller,
    required this.task,
    this.now,
  });
  final WorkspaceController controller;
  final Map<String, dynamic> task;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final row = messageTaskChipRow(controller, task);
    final assigned = row.assigneeName != null;
    final who = assigned
        ? RaftTaskAssignee(task: row)
        : Text(
            raftTextZh(context, 'Unassigned', '未分配'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.scale(RaftTypeScale.caption, color: t.ui.foregroundHint),
          );
    return LayoutBuilder(
      builder: (context, box) => Row(
        key: const ValueKey('tasks-page-card-facts'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: LayoutBuilder(
              builder: (context, room) => room.maxWidth < 30
                  ? const SizedBox.shrink()
                  : Padding(
                      // ds-allow: Web TaskCardFacts `gap-2`
                      padding: const EdgeInsets.only(right: 8),
                      child: who,
                    ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth),
            child: TaskActivityTime(task: task, now: now),
          ),
        ],
      ),
    );
  }
}
