// Web v1.71.2 shared/src/taskStatusNotice.ts and
// components/task/taskStatusNotice.ts: a task status line ("✅ Cody moved #7
// "…" to Done") carried as the system message's actionMetadata
// ({kind: task-status, version: 1, taskNumber, actor, status, title,
// backlogReason?}) is worded in the reader's language; a row whose metadata
// this client cannot read keeps its English content.
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

/// The facts of a readable status line (shared `TaskStatusNoticeMetadata`).
typedef TaskStatusNotice = ({
  int taskNumber,
  String actorName,
  String status,
  String title,
  String? backlogReason,
});

const _statuses = {
  'backlog',
  'todo',
  'in_progress',
  'in_review',
  'done',
  'closed',
};

/// `TASK_STATUS_LINE_EMOJI` + the fallback glyph of a status without one.
const taskStatusNoticeGlyphs = <String, String>{
  'todo': '📝',
  'in_progress': '🔄',
  'in_review': '👀',
  'done': '✅',
  'closed': '🚫',
};

final _lowerUuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);
final _lineBreak = RegExp(r'[\r\n\u0085\u2028\u2029]');

/// `boundedText`: non-empty text, one line, at most [max] code points.
bool _boundedText(Object? value, int max) =>
    value is String &&
    value.trim().isNotEmpty &&
    !_lineBreak.hasMatch(value) &&
    value.runes.length <= max;

/// shared `readTaskStatusNotice`: the structure from a message's
/// `actionMetadata`, or null for anything else, another version, a status
/// this client does not know, or a field it cannot read.
TaskStatusNotice? readTaskStatusNotice(RaftMessage message) {
  final meta = message.json['actionMetadata'];
  if (meta is! Map) return null;
  if (meta['kind'] != 'task-status' || meta['version'] != 1) return null;
  final number = meta['taskNumber'];
  if (number is! int || number < 1) return null;
  final status = meta['status'];
  if (status is! String || !_statuses.contains(status)) return null;
  final actor = meta['actor'];
  if (actor is! Map) return null;
  final kind = actor['kind'], id = actor['id'], serverId = actor['serverId'];
  if ((kind != 'user' && kind != 'agent') ||
      id is! String ||
      !_lowerUuid.hasMatch(id) ||
      (serverId != null &&
          (serverId is! String || !_lowerUuid.hasMatch(serverId))) ||
      !_boundedText(actor['fallback'], 500)) {
    return null;
  }
  final title = meta['title'];
  if (!_boundedText(title, 500)) return null;
  final reason = meta['backlogReason'];
  if (reason != null && (status != 'backlog' || !_boundedText(reason, 500))) {
    return null;
  }
  return (
    taskNumber: number,
    actorName: actor['fallback'] as String,
    status: status,
    title: title as String,
    backlogReason: reason as String?,
  );
}

/// The line in the reader's language, as Web `taskStatusNoticeLine`: a move
/// to Backlog has no glyph and no title; its reason when there is one.
String taskStatusNoticeLine(BuildContext context, TaskStatusNotice notice) {
  final values = {
    'name': notice.actorName,
    'number': '${notice.taskNumber}',
    'title': notice.title,
    'status': raftText(context, raftTaskStatusLabel(notice.status)),
  };
  if (notice.status == 'backlog') {
    final reason = notice.backlogReason;
    return reason == null
        ? raftFormat(context, '{name} moved #{number} to {status}', values)
        : raftFormat(context, '{name} moved #{number} to {status}: {reason}', {
            ...values,
            'reason': reason,
          });
  }
  final line = raftFormat(
    context,
    '{name} moved #{number} "{title}" to {status}',
    values,
  );
  final glyph = taskStatusNoticeGlyphs[notice.status] ?? '📝';
  return '$glyph $line';
}

/// The localized line when [message] carries a readable status notice, else
/// null (the row keeps its recorded English content).
String? localizedTaskStatusNotice(BuildContext context, RaftMessage message) {
  final notice = readTaskStatusNotice(message);
  return notice == null ? null : taskStatusNoticeLine(context, notice);
}
