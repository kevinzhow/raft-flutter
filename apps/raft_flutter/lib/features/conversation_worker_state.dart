// Worker v1 (Web 1.45 components/message/conversationWorkerState.ts; server
// routes/conversationWorkerState.ts, shared workerEvents.ts): who handles a
// conversation through a Worker now, one entry per agent. Read with
// `GET /conversations/worker-state` when a line shows the conversation and on
// a reconnect; then kept by `conversation:worker:state`, pushed to the
// channel's room only when a state changes. The line counts the time itself.
// Only with the server's `worker_v1` flag on: off, nothing is read or kept.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

/// `worker_v1`, evaluated once per server and remembered on the device (Web
/// `useServerFeatureFlag(WORKER_V1_FEATURE_FLAG_KEY)`: loading or unknown is
/// off). Server-scoped, default off.
class WorkerV1Flag extends ServerRolloutFlags {
  WorkerV1Flag._(super.w) : super(includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<WorkerV1Flag>();

  /// The flag of [w]'s presentation (created, and evaluated, on first use).
  static WorkerV1Flag of(WorkspaceController w) =>
      _owners[w] ??= WorkerV1Flag._(w);

  static const key = RaftFeatureFlags.workerV1;

  @override
  List<String> get rolloutKeys => const [key];

  bool get enabled => rolloutValue(key) ?? false;
}

/// The conversation a line is for: a thread (its channel and root message)
/// or a task conversation (its conversation channel and task).
typedef WorkerConversationTarget = ({
  String channelId,
  String? parentMessageId,
  String? taskId,
});

String workerConversationKey(WorkerConversationTarget target) =>
    '${target.channelId}:${target.parentMessageId ?? ''}:${target.taskId ?? ''}';

/// The conversation's line target in the thread view open on [w] (Web
/// AuthenticatedThreadPanel `workerConversation`): a task conversation by its
/// conversation channel and task, a thread by its parent channel and root.
WorkerConversationTarget? workerConversationOf(WorkspaceController w) {
  final identity = w.threadIdentity;
  final taskId = identity?.taskId;
  if (taskId != null) {
    final channel = w.threadChannelId;
    return channel == null
        ? null
        : (channelId: channel, parentMessageId: null, taskId: taskId);
  }
  final parent = w.presentedThreadParent;
  if (parent == null || parent.channelId.isEmpty) return null;
  return (
    channelId: parent.channelId,
    parentMessageId: parent.id,
    taskId: null,
  );
}

const _kinds = {'handling', 'stalled', 'waiting', 'handed_back', 'none'};

/// One agent's Worker state in one conversation (shared
/// `ConversationWorkerState`). Times are the server's clock.
@immutable
class ConversationWorkerState {
  const ConversationWorkerState({
    required this.channelId,
    required this.agentId,
    required this.kind,
    required this.sinceAt,
    this.parentMessageId,
    this.taskId,
    this.worker,
    this.waitingSinceAt,
    this.waitingFrom,
    this.doing,
    this.tool,
    this.quietSinceAt,
  });

  final String channelId, agentId;

  /// `handling`, `stalled`, `waiting`, `handed_back` or `none`.
  final String kind;
  final String sinceAt;
  final String? parentMessageId, taskId, worker, waitingSinceAt, waitingFrom;
  final String? doing, tool, quietSinceAt;

  /// The push's payload, or null for anything that is not one.
  static ConversationWorkerState? parse(Object? data) {
    if (data is! Map) return null;
    final channelId = data['channelId'], agentId = data['agentId'];
    final sinceAt = data['sinceAt'], kind = data['state'];
    if (channelId is! String || agentId is! String || sinceAt is! String) {
      return null;
    }
    if (kind is! String || !_kinds.contains(kind)) return null;
    const optional = [
      'parentMessageId',
      'taskId',
      'worker',
      'waitingSinceAt',
      'waitingFrom',
      'quietSinceAt',
      'doing',
      'tool',
    ];
    if (optional.any((k) => data[k] != null && data[k] is! String)) {
      return null;
    }
    return ConversationWorkerState(
      channelId: channelId,
      agentId: agentId,
      kind: kind,
      sinceAt: sinceAt,
      parentMessageId: data['parentMessageId'] as String?,
      taskId: data['taskId'] as String?,
      worker: data['worker'] as String?,
      waitingSinceAt: data['waitingSinceAt'] as String?,
      waitingFrom: data['waitingFrom'] as String?,
      doing: data['doing'] as String?,
      tool: data['tool'] as String?,
      quietSinceAt: data['quietSinceAt'] as String?,
    );
  }

  /// The conversation it belongs to (a task conversation by its task alone).
  String get conversationKey =>
      '$channelId:${taskId != null ? '' : (parentMessageId ?? '')}:${taskId ?? ''}';
}

/// One agent's state as this app holds it.
@immutable
class HeldConversationWorkerState {
  const HeldConversationWorkerState({
    required this.state,
    required this.stateSeenAtMs,
    required this.doingSeenAtMs,
    required this.receivedAtMs,
  });
  final ConversationWorkerState state;

  /// When this app first saw the agent in this state kind.
  final int stateSeenAtMs;

  /// When this app first saw its current `doing` / `tool`.
  final int doingSeenAtMs;

  /// When this app took it (a read or a push).
  final int receivedAtMs;

  HeldConversationWorkerState next(ConversationWorkerState state, int nowMs) =>
      HeldConversationWorkerState(
        state: state,
        stateSeenAtMs: this.state.kind == state.kind ? stateSeenAtMs : nowMs,
        doingSeenAtMs:
            this.state.doing == state.doing && this.state.tool == state.tool
            ? doingSeenAtMs
            : nowMs,
        receivedAtMs: nowMs,
      );

  static HeldConversationWorkerState first(
    ConversationWorkerState state,
    int nowMs,
  ) => HeldConversationWorkerState(
    state: state,
    stateSeenAtMs: nowMs,
    doingSeenAtMs: nowMs,
    receivedAtMs: nowMs,
  );
}

/// The Worker states of the conversations lines show, for one workspace.
/// Reads and listens only while a line is mounted; the last line to go
/// forgets its conversation (a reopened one waits for its own read).
class ConversationWorkerStates extends ChangeNotifier {
  ConversationWorkerStates._(this.w) {
    _flag = WorkerV1Flag.of(w)..addListener(_flagChanged);
    _flagOn = _flag.enabled;
    w.services.disposeWithSession(dispose);
  }

  static final _owners = Expando<ConversationWorkerStates>();

  static ConversationWorkerStates of(WorkspaceController w) =>
      _owners[w] ??= ConversationWorkerStates._(w);

  static const eventName = 'conversation:worker:state';

  final WorkspaceController w;
  late final WorkerV1Flag _flag;
  late bool _flagOn;
  bool _disposed = false;

  /// The app's clock (ms since the epoch).
  int Function() now = () => DateTime.now().millisecondsSinceEpoch;

  final _held = <String, Map<String, HeldConversationWorkerState>>{};
  final _pushedAt = <String, Map<String, int>>{};
  final _mounted = <String, (WorkerConversationTarget, int)>{};
  StreamSubscription<RaftEvent>? _events;

  /// The server the held states are from: another one's are never shown,
  /// even when the flag stays on across the switch.
  String? _server;

  bool get enabled => _flag.enabled;

  /// Whether the store listens to the client's events (only while a line is
  /// mounted and the flag is on).
  @visibleForTesting
  bool get listening => _events != null;

  void _serverCheck() {
    final server = w.server?.id;
    if (server == _server) return;
    _server = server;
    _held.clear();
    _pushedAt.clear();
  }

  void _listen() {
    if (_disposed || !enabled || _mounted.isEmpty) return;
    _events ??= w.client.events.listen(receive);
  }

  void _stopListening() {
    unawaited(_events?.cancel());
    _events = null;
  }

  /// The agents' states in [target], by agent id; empty with the flag off.
  List<HeldConversationWorkerState> statesOf(WorkerConversationTarget target) {
    if (!enabled) return const [];
    _serverCheck();
    final held = _held[workerConversationKey(target)];
    if (held == null || held.isEmpty) return const [];
    return [...held.values]
      ..sort((a, b) => a.state.agentId.compareTo(b.state.agentId));
  }

  /// A line starts showing [target]: the first one reads it.
  void mount(WorkerConversationTarget target) {
    final key = workerConversationKey(target);
    final count = (_mounted[key]?.$2 ?? 0) + 1;
    _mounted[key] = (target, count);
    _serverCheck();
    _listen();
    if (count == 1) unawaited(_read(target));
  }

  /// A line stops showing [target]: the last one forgets it.
  void unmount(WorkerConversationTarget target) {
    final key = workerConversationKey(target);
    final count = (_mounted[key]?.$2 ?? 1) - 1;
    if (count > 0) {
      _mounted[key] = (target, count);
      return;
    }
    _mounted.remove(key);
    _pushedAt.remove(key);
    if (_held.remove(key) != null) _notify();
    if (_mounted.isEmpty) _stopListening();
  }

  Future<void> _read(WorkerConversationTarget target) async {
    if (!enabled || _disposed) return;
    final key = workerConversationKey(target);
    final server = w.server?.id, generation = w.client.generation;
    final requestStart = now();
    List<ConversationWorkerState> states;
    try {
      final value = await w.client.get(
        '/conversations/worker-state',
        query: {
          'channelId': target.channelId,
          if (target.taskId != null)
            'taskId': target.taskId
          else if (target.parentMessageId != null)
            'parentMessageId': target.parentMessageId,
        },
      );
      final rows = value is Map ? value['states'] : null;
      states = [
        if (rows is List)
          for (final row in rows) ?ConversationWorkerState.parse(row),
      ];
    } catch (_) {
      // A failed read shows nothing (the line is never a guess); 404 is the
      // flag off or a conversation the viewer cannot read.
      states = const [];
    }
    if (_disposed ||
        !_mounted.containsKey(key) ||
        server != w.server?.id ||
        generation != w.client.generation ||
        !enabled) {
      return;
    }
    _serverCheck();
    _replace(key, states, requestStart);
  }

  void _replace(
    String key,
    List<ConversationWorkerState> states,
    int requestStart,
  ) {
    final previous = _held[key] ?? const {};
    final pushed = _pushedAt[key] ?? const {};
    bool newer(String agentId) => (pushed[agentId] ?? -1) >= requestStart;
    final at = now();
    final next = <String, HeldConversationWorkerState>{
      for (final state in states)
        if (state.kind != 'none' && !newer(state.agentId))
          state.agentId:
              previous[state.agentId]?.next(state, at) ??
              HeldConversationWorkerState.first(state, at),
      for (final entry in previous.entries)
        if (newer(entry.key)) entry.key: entry.value,
    };
    _held[key] = next;
    _notify();
  }

  /// One realtime frame (the client's events while a line is mounted).
  void receive(RaftEvent event) {
    if (_disposed) return;
    if (event.name == 'connected') {
      for (final (target, _) in [..._mounted.values]) {
        unawaited(_read(target));
      }
      return;
    }
    if (event.name != eventName || !enabled) return;
    final state = ConversationWorkerState.parse(event.payload);
    if (state == null) return;
    _serverCheck();
    final key = state.conversationKey;
    if (!_mounted.containsKey(key)) return;
    final at = now();
    final held = {...?_held[key]};
    if (state.kind == 'none') {
      held.remove(state.agentId);
    } else {
      held[state.agentId] =
          held[state.agentId]?.next(state, at) ??
          HeldConversationWorkerState.first(state, at);
    }
    _held[key] = held;
    (_pushedAt[key] ??= {})[state.agentId] = at;
    _notify();
  }

  void _flagChanged() {
    final on = _flag.enabled;
    if (on == _flagOn) return;
    _flagOn = on;
    if (on) {
      _listen();
      for (final (target, _) in [..._mounted.values]) {
        unawaited(_read(target));
      }
    } else {
      _stopListening();
      _held.clear();
      _pushedAt.clear();
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _flag.removeListener(_flagChanged);
    _stopListening();
    super.dispose();
  }
}
