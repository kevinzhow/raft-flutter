// Web 1.45 features/computer/useMachineProcJobs.ts, MachineAgentProcJobs.tsx,
// procJobsCopy.ts and MachineAgentList.tsx (stopProcJob): each agent's
// `raft proc` jobs on the Computer page (docs/contracts/proc-jobs.md), read
// while the Computer is online every 30 s and when the app comes back, with
// Stop for a viewer who controls the Computer.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import 'computer_detail_view.dart' show computerFileSize;
import 'management_support.dart' show pageIdentity;
import 'tasks_page/task_card_facts.dart' show shortRelativeTime;

/// How often the page reads the jobs again while it is shown.
const procJobsPollInterval = Duration(seconds: 30);

/// How long after a confirmed Stop the page reads the jobs again.
const procJobsAfterStop = Duration(seconds: 3);

/// One job of the snapshot (shared ProcJobsSnapshotJob).
class ProcJob {
  const ProcJob({
    required this.agentId,
    required this.name,
    required this.running,
    required this.startedAt,
    this.exitedAt,
    this.exitCode,
    this.exitSignal,
    this.exitReason,
    this.stoppedBy,
    this.memoryMaxBytes,
    this.rssBytes,
  });

  final String agentId, name;
  final bool running;
  final DateTime startedAt;
  final DateTime? exitedAt;
  final int? exitCode, memoryMaxBytes, rssBytes;
  final String? exitSignal, exitReason, stoppedBy;

  /// The job as one entry of the answer's `jobs`; null when it is not one.
  static ProcJob? parse(Object? raw) {
    if (raw is! Map) return null;
    final agentId = raw['agentId'], name = raw['name'], state = raw['state'];
    final startedAt = DateTime.tryParse('${raw['startedAt'] ?? ''}');
    if (agentId is! String ||
        name is! String ||
        (state != 'running' && state != 'exited') ||
        startedAt == null) {
      return null;
    }
    int? integer(Object? v) => v is num ? v.toInt() : null;
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return ProcJob(
      agentId: agentId,
      name: name,
      running: state == 'running',
      startedAt: startedAt,
      exitedAt: DateTime.tryParse('${raw['exitedAt'] ?? ''}'),
      exitCode: integer(raw['exitCode']),
      exitSignal: text(raw['exitSignal']),
      exitReason: text(raw['exitReason']),
      stoppedBy: text(raw['stoppedBy']),
      memoryMaxBytes: integer(raw['memoryMaxBytes']),
      rssBytes: integer(raw['rssBytes']),
    );
  }

  /// One run of one job: its agent, name and start.
  String get key => '$agentId\u0000$name\u0000${startedAt.toIso8601String()}';

  /// A Stop the Computer confirmed, shown before a report says so.
  ProcJob stoppedAt(DateTime at) => ProcJob(
    agentId: agentId,
    name: name,
    running: false,
    startedAt: startedAt,
    exitedAt: at,
    exitReason: 'owner_stop',
    memoryMaxBytes: memoryMaxBytes,
  );
}

/// How a Stop ended, as the page says it.
enum ProcJobStopEnd { stopped, alreadyEnded, failed, upgradeRequired }

/// utils/canManageMachine.ts canControlComputer: who may send this Computer a
/// command (and so stop its jobs).
bool canControlComputer(WorkspaceController w, Map m) {
  final me = w.client.user?.id;
  final creator = m['creator'];
  return w.can('controlComputers') ||
      m['computerAttachedByCurrentUser'] == true ||
      (me != null && creator is Map && creator['id'] == me) ||
      (m['isComputer'] == true && m['controlledByCurrentUser'] == true);
}

/// useMachineProcJobs: the jobs of the agents on one Computer, read while it
/// is online. Null jobs: not read, or no report from the Computer (never "no
/// jobs"). It owns the open Stop confirmation: Stop acts only on the Computer
/// it opened for, and the confirmation closes once the page shows another
/// one, the Computer goes offline, the page identity changes, the viewer may
/// no longer stop jobs there, or the page goes away.
class ComputerProcJobs extends ChangeNotifier {
  ComputerProcJobs(this.w) {
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
  }

  final WorkspaceController w;
  late final AppLifecycleListener _lifecycle;
  RaftForegroundPeriodic? _poll;
  Timer? _afterStop;
  String? _scope, _serverId, _machineId;
  bool _online = false, _canStop = false;
  RaftDialogRoute<bool>? _dialog;
  int _read = 0;
  List<ProcJob>? _jobs;

  /// Stops confirmed here, by [ProcJob.key], with when.
  final _stopped = <String, DateTime>{};
  Map<String, List<ProcJob>> _byAgent = const {};

  String get _current => '${pageIdentity(w)}|$_serverId|$_machineId|$_online';

  /// The scope a Stop may act in now; null once disposed, while offline or
  /// not allowed, or when the page identity changed since [watch] pinned it.
  String? get _live =>
      _scope != null && _online && _canStop && _scope == _current
      ? _scope
      : null;

  /// Follows the page's Computer: a new one (or online again) reads at once;
  /// an open Stop for another one (or one no longer allowed) closes.
  void watch({
    required String serverId,
    required String machineId,
    required bool online,
    required bool canStop,
  }) {
    _canStop = canStop;
    if (!canStop) closeDialog();
    final server = serverId.isEmpty ? null : serverId;
    final scope = '${pageIdentity(w)}|$server|$machineId|$online';
    if (scope == _scope) return;
    closeDialog();
    final sameMachine = machineId == _machineId && server == _serverId;
    _scope = scope;
    _serverId = server;
    _machineId = machineId;
    _online = online;
    _poll?.dispose();
    _poll = null;
    if (!sameMachine) {
      _afterStop?.cancel();
      _stopped.clear();
    }
    if (online && server != null) {
      _poll = RaftForegroundPeriodic(
        procJobsPollInterval,
        () => unawaited(refresh()),
      );
    }
    unawaited(refresh());
  }

  /// The agent's jobs, running first then newest; empty when it has none.
  List<ProcJob> jobsOf(String agentId) => _byAgent[agentId] ?? const [];

  Future<void> refresh() async {
    final read = ++_read, scope = _current, serverId = _serverId;
    final machineId = _machineId;
    if (serverId == null || machineId == null || !_online) {
      // Nothing shown yet: no change to announce (also while the page is
      // still being set up).
      if (_jobs != null) _apply(null);
      return;
    }
    List<ProcJob>? jobs;
    try {
      final answer = await w.query(
        '/servers/$serverId/machines/$machineId/proc-jobs',
      );
      if (answer is Map && answer['status'] == 'known') {
        jobs = [
          for (final raw in (answer['jobs'] as List? ?? const []))
            ?ProcJob.parse(raw),
        ];
      }
    } catch (_) {
      // Not read: the jobs disappear until the next read.
    }
    if (read != _read || scope != _current || _scope == null) return;
    _apply(jobs);
  }

  void _apply(List<ProcJob>? jobs) {
    _jobs = jobs;
    _regroup();
  }

  void _regroup() {
    final grouped = <String, List<ProcJob>>{};
    for (var job in _jobs ?? const <ProcJob>[]) {
      final at = job.running ? _stopped[job.key] : null;
      if (at != null) job = job.stoppedAt(at);
      (grouped[job.agentId] ??= []).add(job);
    }
    for (final list in grouped.values) {
      list.sort(
        (a, b) => a.running == b.running
            ? b.startedAt.compareTo(a.startedAt)
            : a.running
            ? -1
            : 1,
      );
    }
    _byAgent = grouped;
    notifyListeners();
  }

  /// Asks to stop [job] of the Computer shown now (Web MachineAgentProcJobs'
  /// confirmation). How it ended, or null when it closed without stopping
  /// or the page no longer shows that Computer.
  Future<ProcJobStopEnd?> confirmStop(
    BuildContext context,
    ProcJob job, {
    required String agentName,
  }) async {
    final scope = _live;
    if (scope == null) return null;
    ProcJobStopEnd? end;
    closeDialog();
    final route = _dialog = procJobStopDialogRoute(
      context,
      name: job.name,
      agentName: agentName,
      onStop: () async => end = await _stop(scope, job),
    );
    final bool? confirmed;
    try {
      confirmed = await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      if (identical(_dialog, route)) _dialog = null;
    }
    return confirmed == true && scope == _live ? end : null;
  }

  /// POST …/proc-jobs/stop for [job], then reads again. Only after the
  /// person confirmed, and only while [scope] is still the one shown (null:
  /// nothing sent).
  Future<ProcJobStopEnd?> _stop(String scope, ProcJob job) async {
    final serverId = _serverId, machineId = _machineId;
    if (scope != _live || serverId == null || machineId == null) return null;
    ProcJobStopEnd end;
    try {
      final answer = await w.command(
        'POST',
        '/servers/$serverId/machines/$machineId/proc-jobs/stop',
        data: {'agentId': job.agentId, 'name': job.name},
      );
      final outcome = answer is Map ? answer['outcome'] : null;
      end = switch (outcome) {
        'stopped' => ProcJobStopEnd.stopped,
        'already_exited' || 'not_found' => ProcJobStopEnd.alreadyEnded,
        _ => ProcJobStopEnd.failed,
      };
    } catch (error) {
      final code = error is RaftApiException ? error.details['code'] : null;
      end = code == 'computer_upgrade_required'
          ? ProcJobStopEnd.upgradeRequired
          : ProcJobStopEnd.failed;
    }
    if (scope != _live) return end;
    if (end == ProcJobStopEnd.stopped) _markStopped(job);
    await refresh();
    return end;
  }

  void _markStopped(ProcJob job) {
    _stopped[job.key] = sourceTimeNow();
    _regroup();
    _afterStop?.cancel();
    _afterStop = Timer(procJobsAfterStop, () {
      _afterStop = null;
      unawaited(refresh());
    });
  }

  /// Removes this page's own Stop confirmation (never whichever route is now
  /// on top), after the frame: the Navigator may be building. The page calls
  /// it when another page covers it.
  void closeDialog() {
    final route = _dialog;
    _dialog = null;
    if (route?.isActive != true) return;
    // Every caller is in a frame or schedules one (the page rebuilds).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route!.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void dispose() {
    _scope = null;
    closeDialog();
    _read++;
    _poll?.dispose();
    _afterStop?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }
}

// ------------------------------------------------------------ procJobsCopy

/// formatProcJobUptime: "45s", "12m", "3h 5m", "2d 4h".
String procJobUptime(BuildContext context, Duration ran) {
  final seconds = ran.isNegative ? 0 : ran.inSeconds;
  if (seconds < 60) {
    return raftFormat(context, '{seconds}s', {'seconds': seconds});
  }
  final minutes = seconds ~/ 60;
  if (minutes < 60) {
    return raftFormat(context, '{minutes}m', {'minutes': minutes});
  }
  final hours = minutes ~/ 60;
  if (hours < 48) {
    return raftFormat(context, '{hours}h {minutes}m', {
      'hours': hours,
      'minutes': minutes % 60,
    });
  }
  return raftFormat(context, '{days}d {hours}h', {
    'days': hours ~/ 24,
    'hours': hours % 24,
  });
}

/// shared PROC_STOPPED_BY_PATTERN.
final _handle = RegExp(r'^[\p{L}\p{N}_.-]{1,64}$', unicode: true);

/// formatProcJobExit: who stopped it, its cap, its code or signal.
String procJobExit(BuildContext context, ProcJob job) {
  if (job.exitReason == 'owner_stop') {
    final by = job.stoppedBy;
    return by != null && _handle.hasMatch(by)
        ? raftFormat(context, 'Stopped by @{handle}', {'handle': by})
        : raftText(context, 'Stopped by a person');
  }
  if (job.exitReason == 'memory_limit') {
    return raftText(context, 'Stopped at its memory cap');
  }
  if (job.exitCode case final code?) {
    return raftFormat(context, 'Exited with code {code}', {'code': code});
  }
  if (job.exitSignal case final signal?) {
    return raftFormat(context, 'Exited ({signal})', {'signal': signal});
  }
  return raftText(context, 'Exited');
}

/// formatProcJobState: "Running 3h 5m", or "Stopped by @tygg · 5m ago".
String procJobState(BuildContext context, ProcJob job, DateTime now) {
  if (job.running) {
    return raftFormat(context, 'Running {duration}', {
      'duration': procJobUptime(context, now.difference(job.startedAt)),
    });
  }
  final reason = procJobExit(context, job);
  final ago = shortRelativeTime(
    job.exitedAt?.toIso8601String(),
    now,
    zh: Localizations.maybeLocaleOf(context)?.languageCode == 'zh',
  );
  return ago == null
      ? reason
      : raftFormat(context, '{reason} · {ago}', {'reason': reason, 'ago': ago});
}

/// formatProcJobMemory: "300.0 MB of 4.0 GB", "4.0 GB cap", or null.
String? procJobMemory(BuildContext context, ProcJob job) {
  final cap = job.memoryMaxBytes;
  final capText = cap != null && cap > 0 ? computerFileSize(cap) : null;
  final used = job.running && job.rssBytes != null
      ? computerFileSize(job.rssBytes!)
      : null;
  if (used != null && capText != null) {
    return raftFormat(context, '{used} of {cap}', {
      'used': used,
      'cap': capText,
    });
  }
  if (used != null) return used;
  if (capText != null) {
    return raftFormat(context, '{cap} cap', {'cap': capText});
  }
  return null;
}

// ------------------------------------------------------------------ view

/// The "Jobs" row attached under an agent's row: null when the agent has no
/// jobs (an unknown answer shows nothing, never "no jobs").
RaftListRow? procJobsRow({
  required ComputerProcJobs jobs,
  required String agentId,
  required String agentName,
  required bool canStop,
}) {
  final list = jobs.jobsOf(agentId);
  if (list.isEmpty) return null;
  return RaftListRow(
    key: ValueKey('machine-agent-proc-jobs-$agentId'),
    interactive: false,
    attached: true,
    children: [
      RaftListRowBody(
        children: [
          ComputerAgentProcJobs(
            jobs: jobs,
            list: list,
            agentName: agentName,
            canStop: canStop,
          ),
        ],
      ),
    ],
  );
}

/// The Stop confirmation (Web MachineAgentProcJobs' size-sm Dialog, a
/// warning confirm): [onStop] runs only from its confirm, with the dialog
/// open and busy; the route completes with true once it ran. The dialog is
/// built here, from the caller's context while it is mounted: the route may
/// rebuild after the caller is gone, until its owner removes it.
RaftDialogRoute<bool> procJobStopDialogRoute(
  BuildContext context, {
  required String name,
  required String agentName,
  required Future<void> Function() onStop,
}) {
  final dialog = RaftConfirmDialog(
    surfaceKey: const ValueKey('proc-job-stop-dialog'),
    confirmKey: const ValueKey('proc-job-stop-confirm'),
    size: RaftDialogSize.sm,
    title: raftFormat(context, 'Stop {name}?', {'name': name}),
    message: raftFormat(
      context,
      '{agent} started this job. It gets 10 seconds to exit before it is killed, and it is not restarted. {agent} is told you stopped it.',
      {'agent': agentName},
    ),
    confirmLabel: 'Stop job',
    cancelLabel: 'Cancel',
    confirmVariant: RaftButtonRecipeVariant.warning,
    onConfirm: onStop,
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  // showRaftDialog's route.
  return RaftDialogRoute<bool>(
    builder: (_) => dialog,
    motionDuration: Duration.zero,
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: navigator.context,
    ),
  );
}

/// MachineAgentProcJobs: the agent's jobs, each with its state, memory and
/// Stop while it runs (for a viewer who may), after a confirmation.
class ComputerAgentProcJobs extends StatelessWidget {
  const ComputerAgentProcJobs({
    super.key,
    required this.jobs,
    required this.list,
    required this.agentName,
    required this.canStop,
  });

  final ComputerProcJobs jobs;
  final List<ProcJob> list;
  final String agentName;
  final bool canStop;

  Future<void> _confirmStop(BuildContext context, ProcJob job) async {
    final end = await jobs.confirmStop(context, job, agentName: agentName);
    if (end == null || !context.mounted) return;
    switch (end) {
      case ProcJobStopEnd.stopped:
        return;
      case ProcJobStopEnd.alreadyEnded:
        showRaftToast(
          context,
          raftFormat(context, '{name} had already ended.', {'name': job.name}),
          tone: RaftToastRecipeTone.info,
        );
      case ProcJobStopEnd.upgradeRequired:
        showRaftToast(
          context,
          'Update this Computer to stop its jobs from here.',
          tone: RaftToastRecipeTone.warning,
        );
      case ProcJobStopEnd.failed:
        showRaftToast(
          context,
          raftFormat(context, 'Couldn’t stop {name}. Try again.', {
            'name': job.name,
          }),
          tone: RaftToastRecipeTone.warning,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final now = sourceTimeNow();
    final caption = t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted);
    return Padding(
      // `pl-12`: under the agent's name, past its avatar.
      padding: const EdgeInsetsDirectional.only(
        start: RaftSpace.x6 + RaftSpace.x6,
      ),
      child: Semantics(
        container: true,
        label: raftText(context, 'Jobs'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(raftText(context, 'Jobs'), style: caption),
            const SizedBox(height: RaftSpace.x1),
            for (final job in list)
              Padding(
                key: ValueKey('proc-job-${job.name}'),
                padding: const EdgeInsets.only(bottom: RaftSpace.x1),
                child: _line(context, t, job, now, caption),
              ),
          ],
        ),
      ),
    );
  }

  Widget _line(
    BuildContext context,
    RaftTokens t,
    ProcJob job,
    DateTime now,
    TextStyle caption,
  ) {
    final memory = procJobMemory(context, job);
    final mono = t.scale(RaftTypeScale.monoMeta, color: t.ui.foreground);
    Widget one(String text, TextStyle style) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: style,
    );
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: RaftSpace.x2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              one(job.name, mono),
              one(procJobState(context, job, now), caption),
              if (memory != null)
                one(memory, mono.copyWith(color: t.ui.foregroundHint)),
            ],
          ),
        ),
        if (canStop && job.running) ...[
          const SizedBox(width: RaftSpace.x2),
          RaftButton(
            key: ValueKey('proc-job-stop-${job.name}'),
            label: 'Stop',
            uiVariant: RaftButtonVariant.ghost,
            uiSize: RaftButtonSize.md,
            semanticLabel: raftFormat(context, 'Stop {name}', {
              'name': job.name,
            }),
            onPressed: () => unawaited(_confirmStop(context, job)),
          ),
        ],
      ],
    );
  }
}
