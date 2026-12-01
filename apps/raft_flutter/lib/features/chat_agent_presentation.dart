import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';
import 'agent_metadata_projection.dart' show agentActivityText;
import 'message_reference_directory.dart';
import 'private_route_guard.dart';

const liveAgentGraceMs = 5000;
const liveAgentSignalExpiryMs = 90000;

class LiveAgentWork {
  const LiveAgentWork(
    this.agentId,
    this.activity,
    this.text,
    this.createdAt, {
    int? startedAt,
    this.idleAt,
  }) : startedAt = startedAt ?? createdAt;
  final String agentId, activity, text;
  final int createdAt, startedAt;
  final int? idleAt;

  bool listedAt(int now) => idleAt == null
      ? now - createdAt < liveAgentSignalExpiryMs
      : now - idleAt! < liveAgentGraceMs &&
            now - createdAt < liveAgentSignalExpiryMs;

  int get expiresAt => idleAt == null
      ? createdAt + liveAgentSignalExpiryMs
      : (idleAt! + liveAgentGraceMs).clamp(
          0,
          createdAt + liveAgentSignalExpiryMs,
        );

  LiveAgentWork idle(int at) => LiveAgentWork(
    agentId,
    activity,
    text,
    createdAt,
    startedAt: startedAt,
    idleAt: at,
  );
}

class ChatAgentPresentation extends ChangeNotifier {
  ChatAgentPresentation(this.w, this.directory, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now {
    directory.addListener(changed);
    w.addListener(changed);
    events = w.client.events.listen(event);
    _shown[w] = this;
    changed();
  }

  static final _shown = Expando<ChatAgentPresentation>('live agent activity');

  static ChatAgentPresentation? shownFor(WorkspaceController w) => _shown[w];
  final WorkspaceController w;
  final MessageReferenceDirectory directory;
  final DateTime Function() clock;
  StreamSubscription<RaftEvent>? events;
  Timer? expiry;
  String? scope;
  bool ended = false;

  List<LiveAgentWork> items = [];
  final sequences = <String, BigInt>{};
  String _publishedSignature = '';
  final _rowTexts = <String, ValueNotifier<String?>>{};

  int get _now => clock().millisecondsSinceEpoch;

  List<LiveAgentWork> get working {
    final now = _now;
    return [
      for (final item in items)
        if (item.listedAt(now) && agent(item.agentId) != null) item,
    ];
  }

  String get _signature => [
    for (final item in working)
      '${item.agentId}\u0000${item.text}\u0000${item.activity}',
  ].join('\u0001');

  void _publish() {
    _publishedSignature = _signature;
    for (final entry in _rowTexts.entries) {
      entry.value.value = _rowText(entry.key);
    }
    notifyListeners();
  }

  String? _rowText(String agentId) {
    final row = agent(agentId);
    if (row == null ||
        row['external'] == true ||
        row['runtime'] == 'external') {
      return null;
    }
    return working.where((i) => i.agentId == agentId).firstOrNull?.text;
  }

  ValueListenable<String?> rowText(String agentId) =>
      _rowTexts.putIfAbsent(agentId, () => ValueNotifier(_rowText(agentId)));

  Map<String, dynamic>? agent(String id) =>
      directory.agents.where((a) => a['id'] == id).firstOrNull;
  String? modelLabel(String id) {
    if (directory.scope != directoryAuthority(w) || !w.can('viewAgents')) {
      return null;
    }
    final value = agent(id)?['model'];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  Object? checked;

  void changed() {
    if (ended) return;
    final next = directoryAuthority(w);
    var dirty = false;
    if (scope != next) {
      scope = next;
      items = [];
      sequences.clear();
      expiry?.cancel();
      dirty = true;
    }
    final facts = (next, directory.scope, directory.revision);
    if (facts != checked) {
      checked = facts;
      dirty = true;
    }
    final kept = items
        .where(
          (i) =>
              directory.scope == directoryAuthority(w) &&
              agent(i.agentId) != null,
        )
        .toList();
    if (kept.length != items.length) dirty = true;
    items = kept;
    if (dirty) _publish();
  }

  void event(RaftEvent event) {
    if (ended ||
        event.name != 'agent:activity' ||
        event.payload is! Map ||
        scope != directoryAuthority(w) ||
        directory.scope != directoryAuthority(w) ||
        !w.can('viewAgents')) {
      return;
    }
    final data = event.payload as Map, id = data['agentId'];
    if (id is! String ||
        agent(id) == null ||
        (data['serverId'] != null && data['serverId'] != w.server?.id)) {
      return;
    }
    final seq = BigInt.tryParse('${data['serverSeq'] ?? ''}');
    if (seq != null && sequences[id] != null && seq <= sequences[id]!) return;
    if (seq != null) sequences[id] = seq;
    final activity = data['activityKind'] ?? data['activity'];
    final now = _now;
    final timestamp =
        data['timestamp'] is num && (data['timestamp'] as num).isFinite
        ? (data['timestamp'] as num).toInt()
        : now;
    if (timestamp > now + 300000) return;
    final index = items.indexWhere((i) => i.agentId == id);
    if (activity == 'working' || activity == 'thinking') {
      if (now - timestamp >= liveAgentSignalExpiryMs) return;
      final detail = '${data['detail'] ?? ''}'
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final kind = data['detailKind'];
      final text = agentActivityText(
        activity as String,
        detail,
        kind is String ? kind : null,
      );
      final shortText = text.length <= 140
          ? text
          : '${text.substring(0, 139).trimRight()}…';
      final refreshOnly =
          data['isHeartbeat'] == true || data['isRefreshOnly'] == true;
      if (index >= 0) {
        final old = items[index];
        items[index] = LiveAgentWork(
          id,
          activity,
          shortText,
          timestamp > old.createdAt ? timestamp : old.createdAt,
          startedAt: old.startedAt,
        );
      } else if (!refreshOnly) {
        items = [...items, LiveAgentWork(id, activity, shortText, timestamp)];
        if (items.length > 20) items = items.sublist(items.length - 20);
      }
    } else if (index >= 0) {
      if (activity == 'online') {
        if (items[index].idleAt == null) items[index] = items[index].idle(now);
      } else {
        items.removeAt(index);
      }
    }
    _schedule();
    if (_signature != _publishedSignature) _publish();
  }

  void _schedule() {
    expiry?.cancel();
    if (ended || items.isEmpty) return;
    final now = _now;
    final next = items.map((i) => i.expiresAt).reduce((a, b) => a < b ? a : b);
    expiry = Timer(
      Duration(milliseconds: (next + 50 - now).clamp(1, 90050)),
      prune,
    );
  }

  void prune() {
    final now = _now;
    items = items.where((i) => i.listedAt(now)).toList();
    _schedule();
    if (_signature != _publishedSignature) _publish();
  }

  @override
  void dispose() {
    if (identical(_shown[w], this)) _shown[w] = null;
    ended = true;
    expiry?.cancel();
    events?.cancel();
    w.removeListener(changed);
    directory.removeListener(changed);
    items = [];
    _publishedSignature = '';
    sequences.clear();
    for (final text in _rowTexts.values) {
      text.dispose();
    }
    _rowTexts.clear();
    super.dispose();
  }
}
