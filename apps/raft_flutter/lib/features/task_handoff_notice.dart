// Source: packages/web/src/components/task/{taskHandoffNotice.ts,TaskHandoffCard.tsx}.
// A task handed to someone with a reason is an assignment line whose
// `actionMetadata` is `{kind: task-assignment, actor, assignee, reason}`; the
// conversation draws it as a card (the line's text stays the record).
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/actor_directory.dart';
import 'conversation_worker_state.dart' show WorkerV1Flag;
import 'message_reference_directory.dart';
import 'sender_avatar_projection.dart';
import 'task_status_notice.dart';
import 'worker_ended_record.dart';

typedef HandoffParty = ({
  String type,
  String id,
  String? name,
  String? displayName,
});

typedef HandoffNotice = ({
  int taskNumber,
  HandoffParty actor,
  HandoffParty? assignee,
  String? reason,
});

HandoffParty? _party(Object? value) {
  if (value is! Map) return null;
  final type = value['type'], id = value['id'];
  if ((type != 'user' && type != 'agent') || id is! String || id.isEmpty) {
    return null;
  }
  String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
  return (
    type: type as String,
    id: id,
    name: text(value['name']),
    displayName: text(value['displayName']),
  );
}

bool sameParty(HandoffParty? a, HandoffParty b) =>
    a != null && a.type == b.type && a.id == b.id;

/// shared readTaskAssignmentNotice: null for any other message.
HandoffNotice? readTaskAssignmentNotice(RaftMessage message) {
  if (message.string('messageType') != 'system') return null;
  final meta = message.json['actionMetadata'];
  if (meta is! Map || meta['kind'] != 'task-assignment') return null;
  final number = meta['taskNumber'];
  final actor = _party(meta['actor']);
  if (number is! num || actor == null) return null;
  final assignee = meta['assignee'] == null ? null : _party(meta['assignee']);
  if (meta['assignee'] != null && assignee == null) return null;
  final reason = meta['reason'];
  return (
    taskNumber: number.toInt(),
    actor: actor,
    assignee: assignee,
    reason: reason is String && reason.trim().isNotEmpty ? reason : null,
  );
}

/// shared isTaskHandoffWithReason: to someone other than the actor, saying why.
HandoffNotice? readTaskHandoffNotice(RaftMessage message) {
  final notice = readTaskAssignmentNotice(message);
  final to = notice?.assignee;
  if (notice == null ||
      notice.reason == null ||
      to == null ||
      sameParty(to, notice.actor)) {
    return null;
  }
  return notice;
}

/// The first later assignment line that gives the task back to whoever
/// handed it off (they took it, or someone assigned it to them), as who made
/// that change and when. A hand-off another one replaced before it came back
/// stays open. [rows] are in timeline order.
({HandoffParty by, DateTime? at})? taskHandoffReturn(
  RaftMessage handoff,
  Iterable<RaftMessage> rows,
) {
  final notice = readTaskHandoffNotice(handoff);
  if (notice == null) return null;
  var seen = false;
  for (final row in rows) {
    if (!seen) {
      seen = row.id == handoff.id;
      continue;
    }
    final later = readTaskAssignmentNotice(row);
    if (later == null) continue;
    if (sameParty(later.assignee, notice.actor)) {
      return (by: later.actor, at: row.createdAt);
    }
  }
  return null;
}

/// A system line in the timeline: the hand-off card when it is a hand-off
/// with a reason, else the one-line notice. [key] is the row's message key.
Widget systemTile(
  BuildContext context,
  RaftMessage message,
  Iterable<RaftMessage> rows,
  MessageReferenceDirectory directory,
  String Function(DateTime) clock,
  String key,
) {
  final w = directory.w;
  // Web useTaskPartyIdentity: in a joint conversation a party from the other
  // server is on neither of this server's lists; its face and name come from
  // the actors table, so the card follows it as it fills. Web MessageItem
  // reads the conversation as `parentChannelId || message.channelId`: a reply
  // belongs to its thread's source channel, whatever the main pane shows (a
  // joint thread opened from Activity, Search or Saved).
  final source = message.channelId == w.threadChannelId
      ? w.messageDomain.threadSourceChannel
      : message.channelId == w.channel?.id
      ? w.channel
      : w.channelById(message.channelId);
  final joint = source?.type == 'joint';
  if (!joint || readTaskHandoffNotice(message) == null) {
    return _systemTile(context, message, rows, directory, clock, key, null);
  }
  final actors = ActorDirectory.of(w.client);
  return ListenableBuilder(
    key: ValueKey('message-$key'),
    listenable: actors,
    builder: (context, _) =>
        _systemTile(context, message, rows, directory, clock, null, actors),
  );
}

/// [key] null: the row's key is on the widget around it.
Widget _systemTile(
  BuildContext context,
  RaftMessage message,
  Iterable<RaftMessage> rows,
  MessageReferenceDirectory directory,
  String Function(DateTime) clock,
  String? key,
  ActorDirectory? actors,
) =>
    _workerEndedRecord(directory, message, clock, key) ??
    _handoffCard(context, message, rows, directory, clock, key, actors) ??
    RaftSystemMessage(
      key: key == null ? null : ValueKey('message-$key'),
      content: localizedTaskStatusNotice(context, message) ?? message.content,
      timestamp: message.createdAt == null ? '' : clock(message.createdAt!),
    );

/// Worker v1: with `worker_v1` on, a Worker's ended record is its own event
/// row; off, the plain system line.
Widget? _workerEndedRecord(
  MessageReferenceDirectory directory,
  RaftMessage message,
  String Function(DateTime) clock,
  String? key,
) {
  if (!isWorkerEndedRecord(message)) return null;
  final flag = WorkerV1Flag.of(directory.w);
  final time = message.createdAt == null ? '' : clock(message.createdAt!);
  return ListenableBuilder(
    key: key == null ? null : ValueKey('message-$key'),
    listenable: flag,
    builder: (context, _) => flag.enabled
        ? WorkerEndedRecordRow(time: time, content: message.content)
        : RaftSystemMessage(content: message.content, timestamp: time),
  );
}

Widget? _handoffCard(
  BuildContext context,
  RaftMessage message,
  Iterable<RaftMessage> rows,
  MessageReferenceDirectory directory,
  String Function(DateTime) clock,
  String? key,
  ActorDirectory? actors,
) {
  final origin = directory.w.client.origin;
  final notice = readTaskHandoffNotice(message);
  if (notice == null) return null;
  final to = notice.assignee!;
  ({String name, SenderAvatarProjection source}) identity(HandoffParty p) {
    final agent = p.type == 'agent';
    final rows = agent ? directory.agents : directory.members;
    final row = rows
        .where((r) => (agent ? r['id'] : r['userId'] ?? r['id']) == p.id)
        .firstOrNull;
    final kind = agent ? 'agent' : 'human';
    final actor = row == null ? actors?.row(kind, p.id) : null;
    if (row == null && actor == null) {
      actors?.request([(kind: kind, id: p.id)]);
    }
    // The first name that says something: an empty display name is none.
    final name =
        [
          row?['displayName'],
          row?['name'],
          actor?.displayName,
          actor?.name,
          p.displayName,
          p.name,
        ].whereType<String>().where((n) => n.isNotEmpty).firstOrNull ??
        '';
    return (
      name: name,
      source: projectSenderAvatar(
        origin: origin,
        senderId: p.id,
        senderType: p.type,
        agents: directory.agents,
        members: directory.members,
        carriedAvatarUrl: actor?.avatarUrl,
      ),
    );
  }

  String handle(HandoffParty p, String name) =>
      p.name != null ? '@${p.name}' : name;
  Widget avatar(
    HandoffParty p,
    ({String name, SenderAvatarProjection source}) i,
  ) {
    final agent = p.type == 'agent';
    final kind = agent ? RaftAvatarKind.agent : RaftAvatarKind.human;
    return RaftAvatar(
      name: i.name,
      kind: kind,
      mountedContext: RaftMountedAvatarContext.creatorLink,
      content: RaftAvatarContent(
        name: i.name,
        kind: agent ? RaftAvatarContentKind.agent : RaftAvatarContentKind.human,
        uploadedUrl: i.source.uploadedUrl,
        pixelKey: i.source.pixelKey,
      ),
    );
  }

  final from = identity(notice.actor), target = identity(to);
  final fromHandle = handle(notice.actor, from.name);
  final toHandle = handle(to, target.name);
  final back = taskHandoffReturn(message, rows);
  String? returnedLabel;
  if (back != null) {
    final time = back.at == null ? '' : clock(back.at!);
    final byOther = !sameParty(back.by, notice.actor);
    returnedLabel = byOther
        ? raftFormat(context, '{by} handed it back to {name} · {time}', {
            'by': identity(back.by).name,
            'name': from.name,
            'time': time,
          })
        : raftFormat(context, '{name} took it back · {time}', {
            'name': from.name,
            'time': time,
          });
  }
  return Padding(
    key: key == null ? null : ValueKey('message-$key'),
    padding: const RaftTimelineCompositionRecipe().messageInsetFor(
      MediaQuery.sizeOf(context).width,
    ),
    child: RaftTaskHandoffCard(
      from: fromHandle,
      to: toHandle,
      fromAvatar: avatar(notice.actor, from),
      toAvatar: avatar(to, target),
      reason: notice.reason!,
      time: message.createdAt == null ? '' : clock(message.createdAt!),
      returnedLabel: returnedLabel,
      semanticLabel: raftFormat(
        context,
        '{from} handed #{taskNumber} to {to}',
        {'from': fromHandle, 'to': toHandle, 'taskNumber': notice.taskNumber},
      ),
    ),
  );
}
