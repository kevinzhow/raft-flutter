const notificationCopy = <String, String>{
  'push.preview.hidden.title': 'Raft',
  'push.preview.hidden.message': 'You have a new message',
  'push.preview.hidden.mention': 'You were mentioned',
  'push.preview.sender_only.message': '{0} sent a message',
  'push.preview.sender_only.mention': '{0} mentioned you',
  'push.preview.sender_only.task': '{0}: task update',
  'push.preview.sender_only.agent': '{0} needs your attention',
  'push.preview.sender_only.reminder': '{0}: reminder',
  'push.preview.sender_only.notice': '{0}: new notice',
  'push.preview.hidden.task': 'You have a task update',
  'push.preview.hidden.agent': 'An agent needs your attention',
  'push.preview.hidden.reminder': 'A reminder is due',
  'push.preview.hidden.notice': 'You have a new notice',
  'push.title.dm': 'DM',
  'push.title.thread': 'Thread',
  'push.title.thread_in_dm': 'Thread in DM',
  'push.title.thread_in_channel': 'Thread in #{0}',
  'push.title.task': 'Task',
  'push.title.task_in_dm': 'Task in DM',
  'push.title.task_in_channel': 'Task in #{0}',
  'push.title.task_assigned': 'Assigned to you',
  'push.title.agent_action_required': '{0} needs your attention',
  'push.title.reminder': 'Reminder',
  'push.title.agent_migration_review': 'Confirm moving {0} to the cloud',
  'push.title.test': 'Raft test notification',
  'push.subtitle.dm': 'DM',
  'push.subtitle.dm_server': 'DM · {0}',
  'push.body.attachment': 'Sent an attachment',
  'push.body.attachments': 'Sent {0} attachments',
  'push.body.no_text': '(no text)',
  'push.body.sender_attachment': '{0}: Sent an attachment',
  'push.body.sender_attachments': '{0}: Sent {1} attachments',
  'push.body.sender_no_text': '{0}: (no text)',
  'push.body.agent_migration_review': '{0} is paused until you confirm. Review which files come over before the window closes.',
  'push.body.test': 'If you can read this, notifications reach this device.',
};

typedef NotificationText = ({String title, String? subtitle, String body});

final _ph = RegExp(r'\{(\d+)\}');

String? localizeNotificationKey(
  String key,
  List<String> args,
  String Function(String english) translate,
) {
  final t = notificationCopy[key];
  if (t == null) return null;
  final m = translate(t);
  if (_ph.allMatches(m).any((x) => int.parse(x[1]!) >= args.length)) {
    return null;
  }
  final s = m.replaceAllMapped(_ph, (x) => args[int.parse(x[1]!)]);
  return s.trim().isEmpty ? null : s;
}

String _bound(String v, int max) {
  final s = v.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s.length <= max ? s : '${s.substring(0, max - 1)}…';
}

NotificationText localizeNotificationText(
  NotificationText text,
  Object? localization,
  String Function(String english) translate,
) {
  if (localization is! Map) return text;
  String part(String v, String n, int max) {
    final k = localization['${n}Key'], a = localization['${n}Args'];
    if (k is! String || k.isEmpty) return v;
    final r = localizeNotificationKey(k, [
      if (a is List) ...a.whereType<String>(),
    ], translate);
    return r == null ? v : _bound(r, max);
  }

  return (
    title: part(text.title, 'title', 160),
    subtitle: text.subtitle == null
        ? null
        : part(text.subtitle!, 'subtitle', 160),
    body: part(text.body, 'body', 512),
  );
}

String joinNotificationTitle(String title, String? subtitle) =>
    subtitle == null || subtitle.isEmpty ? title : '$title · $subtitle';
