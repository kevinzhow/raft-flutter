import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/user_error.dart';
import 'resource_cards.dart' show resourceRelativeTime;

typedef AgentOwner = ({String id, String name})?;

class OthersAgent {
  const OthersAgent({
    required this.id,
    required this.name,
    required this.owner,
    this.ownerNotifiedAt,
    this.ownerNextNotifyAt,
    this.personalAssistant = false,
  });

  final String id, name;
  final AgentOwner owner;

  final String? ownerNotifiedAt;

  final String? ownerNextNotifyAt;

  final bool personalAssistant;

  static OthersAgent? fromJson(Object? entry) {
    if (entry is! Map || entry['id'] is! String) return null;
    final id = entry['id'] as String;
    final owner = entry['owner'];
    return OthersAgent(
      id: id,
      name: entry['name'] is String ? entry['name'] as String : id,
      owner: owner is Map && owner['id'] is String
          ? (
              id: owner['id'] as String,
              name:
                  owner['name'] is String &&
                      (owner['name'] as String).isNotEmpty
                  ? owner['name'] as String
                  : owner['id'] as String,
            )
          : null,
      ownerNotifiedAt: _timeOf(entry['ownerNotifiedAt']),
      ownerNextNotifyAt: _timeOf(entry['ownerNextNotifyAt']),
      personalAssistant: entry['personalAssistant'] == true,
    );
  }
}

String? _timeOf(Object? value) =>
    value is String && value.isNotEmpty && DateTime.tryParse(value) != null
    ? value
    : null;

const _skipReasons = {
  'rate_limited',
  'not_on_your_computer',
  'no_owner',
  'not_delivered',
};

typedef NotifyAgentOwnersResult = ({
  List<({String agentId, String notifiedAt})> notified,
  List<({String agentId, String reason, String? nextAllowedAt})> skipped,
});

const notifyAgentIdsMax = 200;

NotifyAgentOwnersResult _resultOf(Object? data) {
  final map = data is Map ? data : const {};
  return (
    notified: [
      if (map['notified'] is List)
        for (final e in (map['notified'] as List).whereType<Map>())
          if (e['agentId'] is String && _timeOf(e['notifiedAt']) != null)
            (
              agentId: e['agentId'] as String,
              notifiedAt: _timeOf(e['notifiedAt'])!,
            ),
    ],
    skipped: [
      if (map['skipped'] is List)
        for (final e in (map['skipped'] as List).whereType<Map>())
          if (e['agentId'] is String && _skipReasons.contains(e['reason']))
            (
              agentId: e['agentId'] as String,
              reason: e['reason'] as String,
              nextAllowedAt: _timeOf(e['nextAllowedAt']),
            ),
    ],
  );
}

Future<NotifyAgentOwnersResult> postNotifyAgentOwners(
  Future<dynamic> Function(String method, String path, {dynamic data}) command,
  String path,
  List<String> agentIds,
) async {
  final ids = {
    for (final id in agentIds)
      if (id.isNotEmpty) id,
  }.toList();
  final notified = <({String agentId, String notifiedAt})>[];
  final skipped = <({String agentId, String reason, String? nextAllowedAt})>[];
  for (var start = 0; start < ids.length; start += notifyAgentIdsMax) {
    final end = start + notifyAgentIdsMax;
    final batch = _resultOf(
      await command(
        'POST',
        path,
        data: {
          'agentIds': ids.sublist(start, end > ids.length ? ids.length : end),
        },
      ),
    );
    notified.addAll(batch.notified);
    skipped.addAll(batch.skipped);
  }
  return (notified: notified, skipped: skipped);
}

class AgentOwnerNotifier implements Listenable {
  AgentOwnerNotifier({required this.send, this.now = DateTime.now});

  final Future<NotifyAgentOwnersResult> Function(List<String> agentIds) send;
  final DateTime Function() now;

  final notifiedAt = <String, String>{};

  final nextAllowedAt = <String, String?>{};

  final ownerless = <String>{};

  final busy = <String>{};

  final failed = <String>{};

  final undelivered = <String>{};
  bool _disposed = false;
  final _listeners = <VoidCallback>{};

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);
  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final listener in _listeners.toList()) {
      if (_listeners.contains(listener)) listener();
    }
  }

  AgentOwner ownerNow(OthersAgent agent) =>
      ownerless.contains(agent.id) ? null : agent.owner;

  ({bool limited, String? at}) nextReminder(OthersAgent agent) {
    final time = now();
    if (nextAllowedAt.containsKey(agent.id)) {
      final at = nextAllowedAt[agent.id];
      if (at == null || DateTime.parse(at).isAfter(time)) {
        return (limited: true, at: at);
      }
    }
    final fromList = agent.ownerNextNotifyAt;
    if (fromList != null && DateTime.parse(fromList).isAfter(time)) {
      return (limited: true, at: fromList);
    }
    return (limited: false, at: null);
  }

  void notify(List<String> agentIds) {
    if (agentIds.isEmpty || _disposed) return;
    busy.addAll(agentIds);
    failed.removeAll(agentIds);
    undelivered.removeAll(agentIds);
    notifyListeners();
    unawaited(_run(agentIds));
  }

  Future<void> _run(List<String> agentIds) async {
    try {
      final result = await send(agentIds);
      if (_disposed) return;
      for (final e in result.notified) {
        notifiedAt[e.agentId] = e.notifiedAt;
        nextAllowedAt.remove(e.agentId);
      }
      for (final e in result.skipped) {
        switch (e.reason) {
          case 'rate_limited':
            nextAllowedAt[e.agentId] = e.nextAllowedAt;
          case 'no_owner':
            ownerless.add(e.agentId);
          case 'not_delivered':
            undelivered.add(e.agentId);
        }
      }
      busy.removeAll(agentIds);
    } catch (error) {
      if (_disposed) return;
      logUserError(error, where: 'notify agent owners');
      busy.removeAll(agentIds);
      failed.addAll(agentIds);
    }
    notifyListeners();
  }

  void dispose() {
    _disposed = true;
    _listeners.clear();
  }
}

String _later(String? a, String? b) {
  if (a == null) return b ?? '';
  if (b == null) return a;
  return DateTime.parse(a).isAfter(DateTime.parse(b)) ? a : b;
}

class AgentOwnerNotifyActions extends StatelessWidget {
  const AgentOwnerNotifyActions({
    super.key,
    required this.agent,
    required this.notifier,
    required this.testIdPrefix,
  });
  final OthersAgent agent;
  final AgentOwnerNotifier notifier;
  final String testIdPrefix;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: notifier,
    builder: (context, _) {
      final owner = notifier.ownerNow(agent);
      final notified = _later(
        agent.ownerNotifiedAt,
        notifier.notifiedAt[agent.id],
      );
      final (:limited, at: nextAt) = notifier.nextReminder(agent);
      final chinese = Localizations.localeOf(context).languageCode == 'zh';
      String relative(String iso) =>
          resourceRelativeTime(iso, chinese: chinese);
      final failed = notifier.failed.contains(agent.id);
      final undelivered = notifier.undelivered.contains(agent.id);
      return RaftAgentOwnerNotifyActions(
        agentId: agent.id,
        testIdPrefix: testIdPrefix,
        buttonLabel: raftText(
          context,
          notified.isNotEmpty && owner != null
              ? 'Remind again'
              : 'Notify owner to move it',
        ),
        busyLabel: raftText(context, 'Notifying…'),
        busy: notifier.busy.contains(agent.id),
        enabled: owner != null && !limited,
        notifiedLine: owner != null && notified.isNotEmpty
            ? raftFormat(context, 'Notified · {time}', {
                'time': relative(notified),
              })
            : null,
        reminderLine: owner != null && limited
            ? nextAt != null
                  ? raftFormat(context, 'You can remind again {time}', {
                      'time': relative(nextAt),
                    })
                  : raftText(context, 'You can remind once every 24 hours')
            : null,
        errorLine: failed || undelivered
            ? raftText(
                context,
                undelivered
                    ? "The reminder wasn't sent. Try again."
                    : "Couldn't notify the owner. Try again.",
              )
            : null,
        contactLine: raftText(
          context,
          agent.personalAssistant
              ? owner != null
                    ? "It's a personal assistant: only its owner can move it. A server admin can only stop it."
                    : "It's a personal assistant whose owner has left: a server admin can delete it."
              : owner != null
              ? "If the owner never does, contact this server's owner or an admin: they can delete it, or on Pro, move it to another computer."
              : "There's no owner to notify. Contact this server's owner or an admin: they can delete it, or on Pro, move it to another computer.",
        ),
        onNotify: () => notifier.notify([agent.id]),
      );
    },
  );
}
