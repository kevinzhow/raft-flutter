import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'failed_turn_copy.dart';
import 'failed_turn_localization.dart';
import '../data/source_time_formatter.dart';

class FailedTurnRow {
  const FailedTurnRow({
    required this.notice,
    required this.agent,
    this.retrying = false,
    this.detail,
  });
  final FailedTurnNotice notice;
  final RaftWorkingAgent agent;
  final bool retrying;
  final String? detail;
}

class FailedTurnLine extends StatefulWidget {
  const FailedTurnLine({
    super.key,
    required this.rows,
    required this.onAction,
    this.autoResume = false,
    this.working,
    this.now,
    this.changes,
    this.readRows,
    this.preferredTimezone,
    this.preferredTimeFormat,
  });
  final List<FailedTurnRow> rows;
  final void Function(FailedTurnRow, FailedTurnAction?) onAction;
  final bool autoResume;
  final Widget? working;
  final DateTime? now;
  final Listenable? changes;
  final List<FailedTurnRow> Function()? readRows;
  final String? preferredTimezone;
  final SourceTimeFormat? preferredTimeFormat;
  @override
  State<FailedTurnLine> createState() => _FailedTurnLineState();
}

class _FailedTurnLineState extends State<FailedTurnLine> {
  bool active = true;
  @override
  void deactivate() {
    active = false;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    active = true;
  }

  late SourceTimeFormatter clock;
  (String, String?, SourceTimeFormat?, bool)? clockKey;
  void syncClock() {
    final key = (
      Localizations.localeOf(context).toLanguageTag(),
      widget.preferredTimezone,
      widget.preferredTimeFormat,
      MediaQuery.alwaysUse24HourFormatOf(context),
    );
    if (clockKey == key) return;
    clockKey = key;
    clock = SourceTimeFormatter(
      locale: key.$1,
      preferredTimezone: key.$2,
      preferredTimeFormat: key.$3,
      systemTimeFormat: key.$4 ? SourceTimeFormat.twentyFourHour : null,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncClock();
  }

  @override
  void didUpdateWidget(FailedTurnLine old) {
    super.didUpdateWidget(old);
    syncClock();
  }

  RaftFailedTurnRow project(FailedTurnRow row) {
    final f = formatFailedTurnNotice(
      (s, v) => failedTurnText(context, s, v),
      row.notice,
      row.agent.name,
      widget.now ?? DateTime.now(),
      retrying: row.retrying,
      autoResume: widget.autoResume,
      formatClock: clock.clock,
    );
    return RaftFailedTurnRow(
      agent: row.agent,
      sentence: f.sentence,
      othersHint: f.othersHint,
      actionLabel: f.actionLabel,
      retryAriaLabel: f.retryAriaLabel,
      detail: row.notice.canManage ? row.detail : null,
      retrying: row.retrying,
      showViewLogs: f.showViewLogs,
      keepOpenOnAction: f.action == FailedTurnAction.retry,
      onAction: () => widget.onAction(row, f.action),
      onViewLogs: () => widget.onAction(row, null),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<RaftFailedTurnRow> rows() => [
      if (active)
        for (final r in widget.readRows?.call() ?? widget.rows) project(r),
    ];
    return RaftFailedTurnLine(
      rows: rows(),
      changes: widget.changes,
      readRows: rows,
      working: widget.working,
      title: failedTurnText(context, "Couldn't reply", const {}),
      multipleLabel: failedTurnText(
        context,
        "{count, plural, one {# agent couldn't reply} other {# agents couldn't reply}}",
        {'count': widget.rows.length},
      ),
      viewLogsLabel: failedTurnText(context, 'View logs', const {}),
    );
  }
}
