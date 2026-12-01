import 'dart:async';
import 'dart:convert';

import 'package:raft_client/raft_client.dart';

import '../data/notification_settings_api.dart';
import 'content_target.dart';
import 'native_notifications.dart';
import 'notification_localization.dart';

class DesktopNotification {
  const DesktopNotification({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.serverId,
    required this.serverName,
    required this.target,
    required this.createdAt,
    required this.testId,
    required this.silent,
  });
  final String id, title, body, serverId, serverName;
  final String? subtitle, testId;
  final ContentTarget? target;
  final DateTime createdAt;
  final bool silent;

  static const _kinds = {
    'dm',
    'channel',
    'thread',
    'mention',
    'task',
    'agent',
    'reminder',
  };
  static const _events = {
    'message',
    'task_status',
    'task_assigned',
    'agent_action_required',
    'reminder_fired',
    'system_notice',
    'test',
  };

  static DesktopNotification? parse(
    Object? value, {
    String Function(String english)? translate,
  }) {
    if (value is! Map || value['v'] != 1) return null;
    String? s(String k) => value[k] is String ? value[k] as String : null;
    final id = s('id'), ti = s('title'), bo = s('body');
    final sid = s('serverId'), sn = s('serverName');
    final at = DateTime.tryParse(s('createdAt') ?? '');
    if (id == null ||
        id.isEmpty ||
        ti == null ||
        ti.trim().isEmpty ||
        bo == null ||
        sid == null ||
        sid.isEmpty ||
        sn == null ||
        s('groupKey') == null ||
        s('url') == null ||
        at == null ||
        !_kinds.contains(value['kind']) ||
        !_events.contains(value['event']) ||
        value['mentioned'] is! bool ||
        value['route'] is! Map) {
      return null;
    }
    final t = localizeNotificationText(
      (title: ti, subtitle: s('subtitle'), body: bo),
      value['localization'],
      translate ?? (e) => e,
    );
    final tid = s('testId');
    return DesktopNotification(
      id: id,
      title: t.title,
      subtitle: t.subtitle,
      body: t.body,
      serverId: sid,
      serverName: sn,
      target: tid != null ? null : _target(value),
      createdAt: at,
      testId: tid,
      silent: value['silent'] == true,
    );
  }
}

ContentTarget? _target(Map v) {
  final r = v['route'] as Map, s = r['serverId'], m = r['messageId'];
  if (s is! String) return null;
  final msg = m is String ? m : null;
  return switch (r) {
    {'type': final String k && ('channel' || 'dm'), 'channelId': final String c}
        when c.isNotEmpty =>
      ContentTarget(serverId: s, channelId: c, messageId: msg, kind: k),
    {
      'type': 'thread',
      'parentChannelId': final String c,
      'parentMessageId': final String p,
    } =>
      ContentTarget(
        serverId: s,
        channelId: c,
        messageId: msg ?? p,
        parentMessageId: p,
        threadId: v['threadId'] is String ? v['threadId'] as String : null,
        kind: 'thread',
      ),
    _ => null,
  };
}

enum DesktopDelivery { posted, held, dropped }

class DesktopServerNotifications {
  DesktopServerNotifications({
    required this.notifications,
    DateTime Function()? clock,
    Future<void> Function(RaftClient client, String testId, bool shown)?
    ackTest,
  }) : clock = clock ?? DateTime.now,
       _ack =
           ackTest ??
           ((c, id, ok) => NotificationSettingsApi(c).ackTest(id, ok));

  final NativeNotificationService notifications;
  final DateTime Function() clock;
  final Future<void> Function(RaftClient, String, bool) _ack;
  static const staleAfter = Duration(minutes: 2);
  static final _unconfirmed = <String>{};
  static bool isUnconfirmedTest(String testId) => _unconfirmed.contains(testId);

  final _recent = <String>{};
  RaftClient? _client;
  StreamSubscription<RaftEvent>? _ev;
  bool Function(String) _member = (_) => false;

  void bind(RaftClient? client, {bool Function(String serverId)? isMemberOf}) {
    _member = isMemberOf ?? (_) => false;
    if (identical(client, _client)) return;
    unawaited(_ev?.cancel());
    _client = client;
    _ev = client?.events.listen(_onEvent);
  }

  bool _claim(String id) {
    if (!_recent.add(id)) return false;
    if (_recent.length > 500) _recent.remove(_recent.first);
    return true;
  }

  Future<void> _onEvent(RaftEvent event) async {
    final c = _client;
    if (event.name != 'notification:desktop' || c == null) return;
    if (await deliver(c, event.payload) != DesktopDelivery.dropped) {
      event.ack?.call({'received': true, 'socketId': c.socketId});
    }
  }

  Future<DesktopDelivery> deliver(RaftClient client, Object? payload) async {
    final n = DesktopNotification.parse(
      payload,
      translate: notifications.localize,
    );
    if (n == null) return DesktopDelivery.dropped;
    if (n.testId == null && clock().difference(n.createdAt) > staleAfter) {
      return DesktopDelivery.dropped;
    }
    if (!_member(n.serverId)) {
      if (n.testId != null) await _ack(client, n.testId!, false);
      return DesktopDelivery.dropped;
    }
    if (n.testId case final tid?) {
      if (!_claim(n.id)) return DesktopDelivery.held;
      final ok = await notifications.test(
        title: n.title,
        body: n.subtitle == null ? n.body : '${n.subtitle}\n${n.body}',
      );
      await _ack(client, tid, ok);
      return ok ? DesktopDelivery.posted : DesktopDelivery.dropped;
    }
    if (notifications.deliveryAllowed?.call() == false || !_claim(n.id)) {
      return DesktopDelivery.held;
    }
    final p = client.user?.id;
    if (p == null || !notifications.enabled) return DesktopDelivery.dropped;
    await notifications.show(
      title: n.subtitle == null ? n.title : '${n.title} · ${n.subtitle}',
      body: n.body,
      payload: jsonEncode({
        'origin': client.origin,
        'principal': p,
        'serverId': n.serverId,
        'uri':
            n.target?.nativeUri(n.serverId).toString() ??
            'raft://v1/servers/${n.serverId}',
      }),
      quiet: n.silent,
    );
    return notifications.error == null
        ? DesktopDelivery.posted
        : DesktopDelivery.dropped;
  }

  static void noteUnconfirmed(String testId) {
    _unconfirmed.add(testId);
    if (_unconfirmed.length > 50) _unconfirmed.remove(_unconfirmed.first);
  }

  void dispose() {
    unawaited(_ev?.cancel());
    _ev = null;
    _client = null;
  }
}
