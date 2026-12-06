// Worker v1: an agent's Workers in its Activity tab's Workers view (Web 1.45
// components/agent/agentWorkers.ts; server routes/agents.ts
// `GET /agents/:id/workers`, `/workers/recent?days=7`,
// `/workers/:launchId/timeline`, `POST /workers/:worker/stop`; shared
// workersSnapshot.ts, workerEvents.ts). Only with the server's `worker_v1`
// flag on; the host mounts none of this with it off.
//
// The live rows are read when the pane opens, when the Workers view is
// opened, when the app is shown again, on a reconnect, and on the
// `agent:workers:changed` nudge unless its digest is the one already held;
// while the view is open with rows, every 30 s. Stale: the server's word, or
// rows older than 60 s here should the reads stop answering. Stale rows
// offer no Stop.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

/// shared workersSnapshot.ts `WORKERS_SNAPSHOT_STALE_MS`.
const workersSnapshotStaleMs = 30000;

/// Web `WORKERS_PANEL_REREAD_MS`: the open view's reread while it shows rows.
const workersPanelRereadMs = 30000;

/// Web `FRESHNESS_TICK_MS`: how often the open view judges its rows' age.
const workersFreshnessTickMs = 5000;

/// Web `AFTER_STOP_READ_MS`: the read after a Stop, or after a live row went
/// (its fresh snapshot, or its `ended`, can reach the server later).
const workersAfterStopReadMs = 3000;

String? _string(Object? value) => value is String ? value : null;

/// #22: one conversation a Worker holds, full or post-only.
@immutable
class WorkerHolding {
  const WorkerHolding({required this.full, required this.object});
  final bool full;
  final String object;

  static WorkerHolding? parse(Object? data) {
    if (data is! Map) return null;
    final mode = data['mode'], object = data['object'];
    if (object is! String || (mode != 'full' && mode != 'post')) return null;
    return WorkerHolding(full: mode == 'full', object: object);
  }
}

/// One live row of `GET /agents/:id/workers` (shared `WorkersReadRow`).
@immutable
class WorkersReadRow {
  const WorkersReadRow({
    required this.worker,
    required this.since,
    required this.state,
    this.object,
    this.model,
    this.progressText,
    this.progressAt,
    this.launchId,
    this.lastEventAt,
    this.doing,
    this.tool,
    this.queued,
    this.oldestWaitingAt,
    this.conversations,
    this.stalled = false,
    this.inToolForMs,
    this.waitingFrom,
  });

  final String worker, since;

  /// `starting` or `running`.
  final String state;
  final String? object, model, progressText, progressAt, launchId;
  final String? lastEventAt, doing, tool, oldestWaitingAt, waitingFrom;
  final int? queued, inToolForMs;
  final List<WorkerHolding>? conversations;
  final bool stalled;

  /// The row, or null for one without a name, start or state.
  static WorkersReadRow? parse(Object? data) {
    if (data is! Map) return null;
    final worker = data['worker'], since = data['since'], state = data['state'];
    if (worker is! String || since is! String || state is! String) return null;
    final progress = data['progress'];
    final conversations = data['conversations'];
    final queued = data['queued'], inTool = data['inToolForMs'];
    return WorkersReadRow(
      worker: worker,
      since: since,
      state: state,
      object: _string(data['object']),
      model: _string(data['model']),
      progressText: progress is Map ? _string(progress['text']) : null,
      progressAt: progress is Map ? _string(progress['at']) : null,
      launchId: _string(data['launchId']),
      lastEventAt: _string(data['lastEventAt']),
      doing: _string(data['doing']),
      tool: _string(data['tool']),
      queued: queued is num ? queued.toInt() : null,
      oldestWaitingAt: _string(data['oldestWaitingAt']),
      conversations: conversations is List
          ? [for (final c in conversations) ?WorkerHolding.parse(c)]
          : null,
      stalled: data['stalled'] == true,
      inToolForMs: inTool is num ? inTool.toInt() : null,
      waitingFrom: _string(data['waitingFrom']),
    );
  }

  /// Web `workerRowFullObjects`: the conversations it holds in full (today's
  /// rows: their one `object`; #22, one that holds nothing: none).
  List<String> get fullObjects => conversations != null
      ? [
          for (final c in conversations!)
            if (c.full) c.object,
        ]
      : [?object];

  /// Where it may only post (#22).
  List<String> get postObjects => [
    for (final c in conversations ?? const <WorkerHolding>[])
      if (!c.full) c.object,
  ];

  /// What moves its open timeline on (Web `useWorkersPanelTimeline`
  /// `refreshKey` of a live row).
  String get timelineKey => [
    state,
    lastEventAt,
    doing,
    tool,
    queued,
    progressAt,
    oldestWaitingAt,
  ].map((v) => v ?? '').join('|');
}

/// `GET /agents/:id/workers`: `known` with its rows, or null for `unknown`
/// (no snapshot of the Computer within 15 minutes) and any other answer.
@immutable
class WorkersRead {
  const WorkersRead({
    required this.ageMs,
    required this.stale,
    required this.digest,
    required this.workers,
  });
  final int ageMs;
  final bool stale;
  final String digest;
  final List<WorkersReadRow> workers;

  static WorkersRead? parse(Object? data) {
    if (data is! Map || data['status'] != 'known') return null;
    final age = data['ageMs'], rows = data['workers'];
    return WorkersRead(
      ageMs: age is num && age > 0 ? age.toInt() : 0,
      stale: data['stale'] == true,
      digest: _string(data['digest']) ?? '',
      workers: [
        if (rows is List)
          for (final row in rows) ?WorkersReadRow.parse(row),
      ],
    );
  }
}

/// Web `AgentWorkersView.status`.
enum AgentWorkersStatus { loading, unknown, known }

/// Web `useAgentWorkers`: one agent's live Worker rows while its Activity tab
/// is open.
class AgentWorkers extends ChangeNotifier {
  AgentWorkers({required this.w, required this.agentId, int Function()? now})
    : now = now ?? (() => DateTime.now().millisecondsSinceEpoch) {
    _tickMs = this.now();
    _events = w.client.events.listen(receive);
    _lifecycle = AppLifecycleListener(onShow: () => unawaited(refresh()));
    unawaited(refresh());
  }

  final WorkspaceController w;
  final String agentId;

  /// The app's clock (ms since the epoch).
  final int Function() now;

  static const nudgeName = 'agent:workers:changed';

  StreamSubscription<RaftEvent>? _events;
  AppLifecycleListener? _lifecycle;
  RaftForegroundPeriodic? _reread, _tick;
  Timer? _afterStop;
  bool _disposed = false, _panelOpen = false;
  int _readSeq = 0;
  String? _lastDigest;

  WorkersRead? _answer;
  bool _answered = false;
  int? _receivedAtMs;
  int _readAtMs = 0, _tickMs = 0;
  Set<String> _stopped = const {};

  /// `loading` until the first answer; `unknown`: no snapshot (an offline or
  /// older Computer, or none yet), or a read that failed.
  AgentWorkersStatus get status => !_answered
      ? AgentWorkersStatus.loading
      : _answer == null
      ? AgentWorkersStatus.unknown
      : AgentWorkersStatus.known;

  /// The rows, less those stopped here since the read.
  List<WorkersReadRow> get workers => [
    for (final row in _answer?.workers ?? const <WorkersReadRow>[])
      if (!_stopped.contains(row.worker)) row,
  ];

  /// When this app took the latest read (the server's `inToolForMs` is as of
  /// then).
  int get readAtMs => _readAtMs;

  /// When the server received the rows' snapshot, on this app's clock.
  int? get receivedAtMs => _receivedAtMs;

  /// Now, as of the latest read or freshness tick (for ages).
  int get nowMs => _tickMs > _readAtMs ? _tickMs : _readAtMs;

  /// The server said so at the latest read, or the rows are older than a
  /// snapshot can be between two reads.
  bool get stale {
    final answer = _answer;
    if (answer == null) return false;
    final received = _receivedAtMs;
    return answer.stale ||
        (received != null &&
            nowMs - received > workersSnapshotStaleMs + workersPanelRereadMs);
  }

  /// The Workers view is the one shown: it is read again while it shows
  /// rows, and its ages move on.
  set panelOpen(bool open) {
    if (_panelOpen == open || _disposed) return;
    _panelOpen = open;
    // Its ages did not move while another view was shown (Web ticks while
    // the pane is open): judge them now, not at the next tick.
    if (open) _tickMs = now();
    _syncTimers();
  }

  /// Read now (the Workers view was opened: its rows may have aged).
  Future<void> refresh() async {
    if (_disposed) return;
    final seq = ++_readSeq;
    final server = w.server?.id, generation = w.client.generation;
    final startedAt = now();
    WorkersRead? answer;
    try {
      answer = WorkersRead.parse(await w.query('/agents/$agentId/workers'));
    } catch (_) {
      // 404 (`worker_v1_off`, the agent gone) and any failure: unknown.
      answer = null;
    }
    if (_disposed ||
        seq != _readSeq ||
        server != w.server?.id ||
        generation != w.client.generation) {
      return;
    }
    _lastDigest = answer?.digest;
    _answer = answer;
    _answered = true;
    _receivedAtMs = answer == null ? null : startedAt - answer.ageMs;
    _readAtMs = now();
    _stopped = const {};
    _syncTimers();
    notifyListeners();
  }

  /// A Stop went through: its row goes at once, and the rows are read again
  /// shortly.
  void markStopped(String worker) {
    if (_disposed) return;
    _stopped = {..._stopped, worker};
    _afterStop?.cancel();
    _afterStop = Timer(
      const Duration(milliseconds: workersAfterStopReadMs),
      () {
        _afterStop = null;
        unawaited(refresh());
      },
    );
    notifyListeners();
  }

  /// One realtime frame: the nudge for this agent's changed rows, or a
  /// reconnect (a nudge is not replayed).
  void receive(RaftEvent event) {
    if (_disposed) return;
    if (event.name == 'connected') {
      unawaited(refresh());
      return;
    }
    if (event.name != nudgeName) return;
    final data = event.payload;
    if (data is! Map) return;
    final id = data['agentId'], digest = data['digest'];
    if (id is! String || digest is! String || data['receivedAt'] is! String) {
      return;
    }
    if (id != agentId || digest == _lastDigest) return;
    unawaited(refresh());
  }

  void _syncTimers() {
    final showsRows = _answer?.workers.isNotEmpty ?? false;
    if (_panelOpen && showsRows) {
      _reread ??= RaftForegroundPeriodic(
        const Duration(milliseconds: workersPanelRereadMs),
        () => unawaited(refresh()),
      );
    } else {
      _reread?.dispose();
      _reread = null;
    }
    // Ages are shown only in the open view.
    if (_panelOpen) {
      _tick ??= RaftForegroundPeriodic(
        const Duration(milliseconds: workersFreshnessTickMs),
        () {
          _tickMs = now();
          notifyListeners();
        },
      );
    } else {
      _tick?.dispose();
      _tick = null;
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _readSeq++;
    unawaited(_events?.cancel());
    _events = null;
    _lifecycle?.dispose();
    _lifecycle = null;
    _reread?.dispose();
    _reread = null;
    _tick?.dispose();
    _tick = null;
    _afterStop?.cancel();
    _afterStop = null;
    super.dispose();
  }
}

/// One Worker launch of the last 7 days (`GET /agents/:id/workers/recent`).
@immutable
class RecentWorker {
  const RecentWorker({
    required this.launchId,
    required this.worker,
    required this.startedAt,
    this.object,
    this.endedAt,
    this.reason,
    this.handedBack,
    this.stoppedBy,
    this.waitingOn,
  });
  final String launchId, worker, startedAt;
  final String? object, endedAt, reason, stoppedBy, waitingOn;
  final int? handedBack;

  static RecentWorker? parse(Object? data) {
    if (data is! Map) return null;
    final launchId = data['launchId'], worker = data['worker'];
    final startedAt = data['startedAt'];
    if (launchId is! String || worker is! String || startedAt is! String) {
      return null;
    }
    final handedBack = data['handedBack'];
    return RecentWorker(
      launchId: launchId,
      worker: worker,
      startedAt: startedAt,
      object: _string(data['object']),
      endedAt: _string(data['endedAt']),
      reason: _string(data['reason']),
      handedBack: handedBack is num ? handedBack.toInt() : null,
      stoppedBy: _string(data['stoppedBy']),
      waitingOn: _string(data['waitingOn']),
    );
  }
}

/// Web `useRecentWorkers`: the launches of the last 7 days, read when the
/// Workers view opens and again whenever its live rows change ([liveKey]);
/// once more shortly after a live row went. Null until the first answer; a
/// failed read is an empty list.
class RecentWorkersReader extends ChangeNotifier {
  RecentWorkersReader({required this.w, required this.agentId});
  final WorkspaceController w;
  final String agentId;

  List<RecentWorker>? _workers;
  List<RecentWorker>? get workers => _workers;

  List<String>? _launches;
  Timer? _afterEnd;
  int _seq = 0;
  bool _disposed = false;

  /// The live rows' launches (`launchId`, else the Worker's name), joined: a
  /// change reads again.
  void liveChanged(List<String> launches) {
    if (_disposed) return;
    final previous = _launches;
    if (previous != null && previous.join(',') == launches.join(',')) return;
    _launches = launches;
    unawaited(_read());
    if (previous != null && previous.any((l) => !launches.contains(l))) {
      _afterEnd?.cancel();
      _afterEnd = Timer(
        const Duration(milliseconds: workersAfterStopReadMs),
        () {
          _afterEnd = null;
          unawaited(_read());
        },
      );
    }
  }

  Future<void> _read() async {
    final seq = ++_seq;
    final server = w.server?.id, generation = w.client.generation;
    List<RecentWorker> rows;
    try {
      final data = await w.query(
        '/agents/$agentId/workers/recent',
        query: {'days': '7'},
      );
      final list = data is Map ? data['workers'] : null;
      rows = [
        if (list is List)
          for (final row in list) ?RecentWorker.parse(row),
      ];
    } catch (_) {
      rows = const [];
    }
    if (_disposed ||
        seq != _seq ||
        server != w.server?.id ||
        generation != w.client.generation) {
      return;
    }
    _workers = rows;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _afterEnd?.cancel();
    _afterEnd = null;
    super.dispose();
  }
}

/// One event of a launch's timeline (`WorkerTimelineResponse.events`).
@immutable
class WorkerTimelineEvent {
  const WorkerTimelineEvent({
    required this.seq,
    required this.kind,
    required this.data,
    required this.occurredAt,
  });
  final int seq;
  final String kind, occurredAt;
  final Map<String, dynamic> data;

  static WorkerTimelineEvent? parse(Object? value) {
    if (value is! Map) return null;
    final seq = value['seq'], kind = value['kind'], at = value['occurredAt'];
    if (seq is! num || kind is! String || at is! String) return null;
    final data = value['data'];
    return WorkerTimelineEvent(
      seq: seq.toInt(),
      kind: kind,
      data: data is Map ? Map<String, dynamic>.from(data) : const {},
      occurredAt: at,
    );
  }
}

/// Web `WorkerTimelineState`.
enum WorkerTimelineStatus { loading, unavailable, loaded }

/// Web `useWorkerTimeline`: one launch's timeline, read when it is opened and
/// again whenever its refresh key changes; the events shown stay until the
/// new ones come. 404 (gone, or not the viewer's to read) is unavailable.
class WorkerTimelineReader extends ChangeNotifier {
  WorkerTimelineReader({
    required this.w,
    required this.agentId,
    required this.launchId,
  });
  final WorkspaceController w;
  final String agentId, launchId;

  WorkerTimelineStatus status = WorkerTimelineStatus.loading;
  List<WorkerTimelineEvent> events = const [];
  String? _key;
  int _seq = 0;
  bool _disposed = false;

  /// Reads for [key] unless it is the one already read or being read.
  void load(String key) {
    if (_disposed || key == _key) return;
    _key = key;
    unawaited(_read());
  }

  Future<void> _read() async {
    final seq = ++_seq;
    final server = w.server?.id, generation = w.client.generation;
    bool current() =>
        !_disposed &&
        seq == _seq &&
        server == w.server?.id &&
        generation == w.client.generation;
    try {
      final data = await w.query(
        '/agents/$agentId/workers/${Uri.encodeComponent(launchId)}/timeline',
      );
      if (!current()) return;
      final list = data is Map ? data['events'] : null;
      events = [
        if (list is List)
          for (final e in list) ?WorkerTimelineEvent.parse(e),
      ];
      status = WorkerTimelineStatus.loaded;
    } catch (_) {
      if (!current()) return;
      if (status == WorkerTimelineStatus.loaded) return;
      status = WorkerTimelineStatus.unavailable;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// shared `WorkerStopOutcome`: `notFound` also for one that had already ended
/// (a Stop is idempotent).
enum WorkerStopOutcome { stopped, notFound }

/// Web `stopWorker`.
Future<WorkerStopOutcome> stopWorker(
  WorkspaceController w,
  String agentId,
  String worker,
) async {
  final data = await w.command(
    'POST',
    '/agents/$agentId/workers/${Uri.encodeComponent(worker)}/stop',
  );
  return data is Map && data['outcome'] == 'stopped'
      ? WorkerStopOutcome.stopped
      : WorkerStopOutcome.notFound;
}

/// Web `REFUSAL_MESSAGE_IDS`: a 409 the server explains; retrying will not
/// help. Offline reuses the stop-turn copy.
const _workerStopRefusals = {
  'computer_offline': "This agent's Computer is offline.",
  'workers_snapshot_stale': "Nothing was stopped: this agent's Computer hasn't reported its Workers for a while. Check that the Computer is online, then try again.",
  'computer_upgrade_required':
      "Upgrade this agent's Computer to stop a Worker.",
};

/// Why the server refused a Stop, as its words (English source), or null.
String? workerStopRefusal(Object error) => switch (error) {
  RaftApiException(:final code?) => _workerStopRefusals[code],
  _ => null,
};

/// Who asked for a Stop and where: the account and the server (a Stop and
/// its Retry are not about the channel on screen).
String _stopAuthority(WorkspaceController w) =>
    '${w.client.generation}|${w.client.user?.id}|${w.server?.id}';

/// What a Stop says, in the app's language, and the toast host that says it,
/// taken while its control is on screen: the outcome and its Retry outlive the
/// row (a Worker that ended, the timeline opened), as Web's app-wide
/// `showToast` does.
@immutable
class WorkerStopToasts {
  /// [objects] are the conversations it holds in full, [objectList] the same
  /// as the locale lists them.
  WorkerStopToasts.of(
    BuildContext context, {
    required String worker,
    required List<String> objects,
    required String objectList,
    required String parentHandle,
  }) : host = RaftToastHost.maybeOf(context),
       stopped = objects.isEmpty
           ? raftFormat(context, 'Stopped {worker}.', {'worker': worker})
           : objects.length == 1
           ? raftFormat(
               context,
               'Stopped {worker}. {object} is back with @{parent}.',
               {
                 'worker': worker,
                 'object': objects.single,
                 'parent': parentHandle,
               },
             )
           : raftFormat(
               context,
               'Stopped {worker}. {objects} are back with @{parent}.',
               {
                 'worker': worker,
                 'objects': objectList,
                 'parent': parentHandle,
               },
             ),
       ended = raftFormat(context, '{worker} had already ended.', {
         'worker': worker,
       }),
       failed = raftFormat(context, "Couldn't stop {worker}.", {
         'worker': worker,
       }),
       retry = raftText(context, 'Retry'),
       refused = {
         for (final words in _workerStopRefusals.values)
           words: raftText(context, words),
       };

  final RaftToastController? host;
  final String stopped, ended, failed, retry;

  /// Each refusal's English source, in the app's language.
  final Map<String, String> refused;
}

/// Web `stopWorkerWithFeedback`: stop one Worker (after the confirmation) and
/// say what happened in one short toast; Retry on a plain failure. [onStopped]
/// once it no longer runs, from the first try or a Retry. True when it is.
/// Nothing is said, and Retry does nothing, once the account or server
/// changed.
Future<bool> stopWorkerWithFeedback(
  WorkspaceController w,
  WorkerStopToasts toasts, {
  required String agentId,
  required String worker,
  ValueChanged<String>? onStopped,
}) async {
  final authority = _stopAuthority(w);
  final host = toasts.host;
  try {
    final outcome = await stopWorker(w, agentId, worker);
    // The Retry of a failed Stop gets here too: the row goes either way.
    onStopped?.call(worker);
    if (authority != _stopAuthority(w)) return true;
    if (outcome == WorkerStopOutcome.stopped) {
      host?.show(toasts.stopped, tone: RaftToastRecipeTone.success);
    } else {
      host?.show(toasts.ended, tone: RaftToastRecipeTone.info);
    }
    return true;
  } catch (error) {
    if (authority != _stopAuthority(w)) return false;
    final refusal = workerStopRefusal(error);
    if (refusal != null) {
      host?.show(
        toasts.refused[refusal] ?? refusal,
        tone: RaftToastRecipeTone.error,
      );
      return false;
    }
    host?.show(
      toasts.failed,
      tone: RaftToastRecipeTone.error,
      actionLabel: toasts.retry,
      onAction: () {
        if (authority != _stopAuthority(w)) return;
        unawaited(
          stopWorkerWithFeedback(
            w,
            toasts,
            agentId: agentId,
            worker: worker,
            onStopped: onStopped,
          ),
        );
      },
    );
    return false;
  }
}
