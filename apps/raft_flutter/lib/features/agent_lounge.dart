import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/device_preferences.dart';
import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'agent_metadata_projection.dart' show agentRowName;
import 'private_route_guard.dart' show workspaceAuthority;

class AgentLoungeFlag extends ChangeNotifier {
  AgentLoungeFlag._(this.w) {
    w.addListener(_changed);
    _events = w.client.events.listen((event) {
      if (_evaluating &&
          (event.name == 'server:updated' || event.name == 'connected')) {
        _changed(reevaluate: true);
      }
    });
    w.services.disposeWithSession(dispose);
    _changed();
  }

  static final _owners = Expando<AgentLoungeFlag>();

  static AgentLoungeFlag of(WorkspaceController w) =>
      _owners[w] ??= AgentLoungeFlag._(w);

  static const key = RaftFeatureFlags.agentLounge;

  final WorkspaceController w;
  StreamSubscription<RaftEvent>? _events;
  String? _scope;
  int _request = 0;
  bool _ended = false;
  bool _enabled = false;
  bool _evaluating = false;

  void evaluate() {
    if (_evaluating || _ended) return;
    _evaluating = true;
    _scope = null;
    _changed();
  }

  bool get flagEnabled => _enabled;

  bool get enabled => _enabled && w.server?.string('role') != 'guest';

  String get _authority => jsonEncode([
    w.client.origin,
    w.client.generation,
    w.client.user?.id,
    w.server?.id,
  ]);

  List<Object?> get _memoryScope => [
    w.client.origin,
    w.client.user?.id,
    w.server?.id,
    w.server?.string('role'),
  ];

  bool _remembered() => w.server != null && w.client.user != null
      ? FeatureFlagMemory.read(_memoryScope, key) ?? false
      : false;

  void _changed({bool reevaluate = false}) {
    if (_ended || w.services.isDisposed()) {
      _retire();
      return;
    }
    final next = _authority;
    final same = _scope == next;
    if (same && !reevaluate) return;
    _scope = next;
    final ticket = ++_request;
    if (!same) {
      final remembered = _remembered();
      if (remembered != _enabled) {
        _enabled = remembered;
        notifyListeners();
      }
    }
    final server = w.server;
    if (_evaluating && server != null && w.client.user != null) {
      unawaited(_load(next, ticket, server.id));
    }
  }

  Future<void> _load(String authority, int ticket, String server) async {
    try {
      final value = await w.client.post(
        '/feature-flags/evaluate',
        data: featureFlagEvaluateBody(keys: const [key], serverId: server),
      );
      if (_ended || authority != _authority || ticket != _request) return;
      final rows = value is Map ? value['evaluations'] : null;
      if (rows is! List) return;
      final matches = rows
          .whereType<Map>()
          .where((row) => row['key'] == key)
          .toList(growable: false);
      if (matches.length != 1) return;
      final enabled = matches.single['enabled'];
      if (enabled is bool) _accept(enabled);
    } catch (error) {
      if (!_ended &&
          authority == _authority &&
          ticket == _request &&
          error is RaftApiException &&
          [401, 403].contains(error.status)) {
        _accept(false);
      }
    }
  }

  void _accept(bool enabled) {
    FeatureFlagMemory.write(_memoryScope, {key: enabled});
    if (enabled == _enabled) return;
    _enabled = enabled;
    notifyListeners();
    if (!w.services.isDisposed()) w.notifyListeners();
  }

  void _retire() {
    if (_ended) return;
    _ended = true;
    ++_request;
    w.removeListener(_changed);
    unawaited(_events?.cancel());
    _events = null;
  }

  @override
  void dispose() {
    _retire();
    super.dispose();
  }
}

bool agentOffersLounge(Map<String, dynamic> agent) =>
    agent['deletedAt'] == null && agent['assistantOwnerUserId'] == null;

bool canOpenAgentLounge(WorkspaceController w, Map<String, dynamic> agent) =>
    AgentLoungeFlag.of(w).enabled && agentOffersLounge(agent);

bool isLoungeChannel(RaftChannel? channel) => channel?.loungeAgentId != null;

String _agentNameFromLoungeChannel(String channelName) =>
    channelName.replaceFirst(RegExp(r'-lounge$'), '');

String loungeAgentName(WorkspaceController w, RaftChannel channel) {
  final agent = w.services.entityDirectory.agent(channel.loungeAgentId ?? '');
  if (agent != null) return agentRowName(agent);
  return _agentNameFromLoungeChannel(channel.name);
}

String loungeTitle(
  BuildContext context,
  WorkspaceController w,
  RaftChannel channel,
) => raftFormat(context, "{name}'s Lounge", {
  'name': loungeAgentName(w, channel),
});

RaftChannel? loungeRowFromOpenAnswer(Object? answer, String agentId) {
  if (answer is! Map || answer['channel'] is! Map) return null;
  final row = Map<String, dynamic>.from(answer['channel'] as Map);
  if (row['id'] is! String || (row['id'] as String).isEmpty) return null;
  final joined = answer['joined'], canPost = answer['canPost'];
  return RaftChannel({
    ...row,
    'loungeAgentId': row['loungeAgentId'] ?? agentId,
    'joined': ?(joined is bool ? joined : null),
    'canPost': ?(canPost is bool ? canPost : null),
  });
}

final _opening = Expando<Map<String, Future<bool>>>();

Future<bool> openAgentLounge(
  BuildContext context,
  WorkspaceController w,
  String agentId,
) {
  final held = (_opening[w] ??= {});
  final pending = held[agentId];
  if (pending != null) return pending;
  final request = (() async {
    final scope = workspaceAuthority(w);
    final RaftChannel row;
    try {
      final row0 = loungeRowFromOpenAnswer(
        await w.client.post('/agents/$agentId/lounge'),
        agentId,
      );
      if (row0 == null) throw const RaftApiException('No Lounge in the answer');
      row = row0;
    } catch (_) {
      if (context.mounted && scope == workspaceAuthority(w)) {
        showRaftToast(context, "Couldn't open the Lounge. Try again.");
      }
      return false;
    }
    if (scope != workspaceAuthority(w)) return false;
    w.putSharedChannelRow(row);
    w.client.joinChannel(row.id);
    w.closeProfile();
    w.closeThread();
    await w.jumpToMessage(row.id, null);
    return true;
  })();
  held[agentId] = request;
  return request.whenComplete(() => held.remove(agentId));
}
