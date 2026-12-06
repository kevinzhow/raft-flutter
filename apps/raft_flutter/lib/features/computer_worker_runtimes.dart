// Web 1.45 features/computer/MachineWorkerRuntimesSection.tsx,
// store/machineWorkerRuntimes.ts and workerRuntimeRows.ts: the Computer
// page's "Runtimes for Workers" (Worker v1 step 2), shown while the server
// has `worker_v1` on and sends the list. One switch per runtime saves at once
// (PUT …/worker-runtimes); who may change them is the server's own answer.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import '../data/user_error.dart';
import 'agent_runtime_labels.dart' show runtimeDisplayNameOf;
import 'computer_owner.dart' show computerOwnerActions;
import 'immediate_save.dart';
import 'management_support.dart'
    show cachedServerFlag, pageIdentity, rememberServerFlag;

/// shared featureFlags.ts WORKER_V1_FEATURE_FLAG_KEY.
const workerV1Flag = 'worker_v1';

/// One `POST /feature-flags/evaluate` for [workerV1Flag]; null when it could
/// not be asked (the flag stays off, as an unevaluated Web flag does).
Future<bool?> evaluateWorkerV1(WorkspaceController w) async {
  final server = w.server?.id;
  if (server == null) return null;
  final identity = pageIdentity(w);
  try {
    final result = await w.command(
      'POST',
      '/feature-flags/evaluate',
      data: featureFlagEvaluateBody(
        keys: const [workerV1Flag],
        serverId: server,
      ),
    );
    final on =
        result is Map &&
        (result['evaluations'] as List? ?? const []).whereType<Map>().any(
          (f) => f['key'] == workerV1Flag && f['enabled'] == true,
        );
    rememberServerFlag(w, workerV1Flag, on, identity);
    return on;
  } catch (_) {
    return null;
  }
}

/// workerRuntimeRows: the runtimes the Computer reports, then any turned on
/// that it no longer reports, in that order.
List<String> workerRuntimeRows(Map machine) {
  final reported = [for (final r in machine['runtimes'] as List? ?? []) '$r'];
  final turnedOn = [
    for (final r in machine['workerRuntimesTurnedOn'] as List? ?? []) '$r',
  ];
  return {...reported, ...turnedOn}.toList();
}

/// setMachineWorkerRuntimes: turn on exactly [runtimes] for Workers on the
/// Computer, shown at once and put back as it was when the server refuses
/// (the error is rethrown for the row to say), then the Computer as the
/// server answers it.
Future<void> setComputerWorkerRuntimes(
  WorkspaceController w,
  String machineId,
  List<String> runtimes,
) async {
  final serverId = w.server?.id;
  if (serverId == null) throw const RaftApiException('No server selected');
  final directory = w.services.entityDirectory;
  final apply = directory.computerPatchReceiver();
  final previous = _turnedOn(w, machineId);
  apply(machineId, {'workerRuntimesTurnedOn': runtimes});
  try {
    final answer = await w.command(
      'PUT',
      '/servers/$serverId/machines/$machineId/worker-runtimes',
      data: {'runtimes': runtimes},
    );
    final machine = answer is Map ? answer['machine'] : null;
    if (machine is Map) apply(machineId, Map<String, dynamic>.from(machine));
  } catch (_) {
    apply(machineId, {'workerRuntimesTurnedOn': previous});
    rethrow;
  }
}

/// The list the directory holds now (another row's change included).
List<String>? _turnedOn(WorkspaceController w, String machineId) {
  for (final m in w.services.entityDirectory.rows(
    WorkspaceEntityKind.computers,
  )) {
    if (m['id'] == machineId) {
      final list = m['workerRuntimesTurnedOn'];
      return list is List ? [for (final r in list) '$r'] : null;
    }
  }
  return null;
}

/// MachineWorkerRuntimesSection: nothing unless `worker_v1` is on for this
/// server and the server sends the list. The flag is asked only once the
/// Computer carries the list (a server that sends none shows nothing either
/// way), and again when the list arrives later.
class ComputerWorkerRuntimesSection extends StatefulWidget {
  const ComputerWorkerRuntimesSection({
    super.key,
    required this.controller,
    required this.machine,
  });

  final WorkspaceController controller;
  final Map<String, dynamic> machine;

  @override
  State<ComputerWorkerRuntimesSection> createState() =>
      _ComputerWorkerRuntimesSectionState();
}

class _ComputerWorkerRuntimesSectionState
    extends State<ComputerWorkerRuntimesSection> {
  WorkspaceController get w => widget.controller;
  Map<String, dynamic> get m => widget.machine;
  late bool workersOn;
  late String scope;

  /// The scope [evaluateWorkerV1] was asked in (null: not yet).
  String? asked;
  final saves = <String, ImmediateSave<bool>>{};

  /// Make it mine is in flight for the Computer shown now.
  bool claiming = false;

  /// Bumped when the page shows another Computer or session: a claim that
  /// ends after that no longer touches [claiming].
  int subject = 0;

  @override
  void initState() {
    super.initState();
    _evaluate();
  }

  @override
  void didUpdateWidget(ComputerWorkerRuntimesSection old) {
    super.didUpdateWidget(old);
    final controller = !identical(old.controller, widget.controller);
    if (controller ||
        pageIdentity(w) != scope ||
        old.machine['id'] != m['id']) {
      for (final save in saves.values) {
        save.reset();
      }
      subject++;
      claiming = false;
    }
    if (controller || pageIdentity(w) != scope) {
      _evaluate();
    } else if (asked != scope) {
      // Another Computer of the same server and session keeps the answer
      // (Web evaluates a server's flags once per tab).
      _ask();
    }
  }

  void _evaluate() {
    scope = pageIdentity(w);
    asked = null;
    workersOn = cachedServerFlag(w, workerV1Flag) ?? false;
    _ask();
  }

  void _ask() {
    if (m['workerRuntimesTurnedOn'] is! List) return;
    final question = asked = scope;
    unawaited(
      evaluateWorkerV1(w).then((on) {
        if (!mounted || on == null || question != scope) return;
        if (question != pageIdentity(w) || on == workersOn) return;
        setState(() => workersOn = on);
      }),
    );
  }

  ImmediateSave<bool> _save(String runtime) =>
      saves[runtime] ??= ImmediateSave<bool>(() {
        if (mounted) setState(() {});
      });

  void _toggle(String runtime, bool next) {
    final machineId = '${m['id']}';
    final current = _turnedOn(w, machineId) ?? const [];
    final runtimes = next
        ? {...current, runtime}.toList()
        : [
            for (final r in current)
              if (r != runtime) r,
          ];
    final name = runtimeDisplayNameOf(runtime);
    final failed = raftFormat(
      context,
      'Couldn’t change {runtime} for Workers. Try again.',
      {'runtime': name},
    );
    unawaited(
      _save(runtime).run(
        next,
        () => setComputerWorkerRuntimes(w, machineId, runtimes),
        (error) => userErrorText(
          error,
          fallback: failed,
          where: 'computer worker runtimes',
        ),
      ),
    );
  }

  Future<void> _claim(Future<void> Function() makeMine) async {
    if (claiming) return;
    final ticket = subject;
    setState(() => claiming = true);
    try {
      await makeMine();
    } finally {
      if (mounted && ticket == subject) setState(() => claiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final turnedOn = m['workerRuntimesTurnedOn'];
    if (!workersOn || turnedOn is! List) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final rows = workerRuntimeRows(m);
    final canChange = m['canChangeWorkerRuntimes'] == true;
    final owner = m['owner'];
    final name = owner is Map && m['ownerUserId'] != null
        ? owner['name']
        : null;
    // Web `!ownerName`: an empty name reads as no Owner.
    final ownerName = name is String && name.isNotEmpty ? name : null;
    final publicComputer =
        m['workerRuntimesChangeBy'] != 'owner_or_admin' || ownerName == null;
    final makeMine = computerOwnerActions(context, w, m).makeMine;
    return DecoratedBox(
      key: const ValueKey('computer-worker-runtimes'),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: computerPanelRule(t))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x5,
          vertical: RaftSpace.x4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // FormSection's title and description: drawn with the described
            // section header, as app_authorizations.dart does (FormSection's
            // own family is unresolved in the design system).
            RaftDescribedSectionHeader(
              label: raftText(context, 'Runtimes for Workers'),
              description: raftText(
                context,
                'Workers can always use their agent’s own runtime. Turn on another runtime to let Workers of agents on this Computer use it too: they run on this Computer’s sign-in and quota for it.',
              ),
            ),
            const SizedBox(height: RaftSpace.x3),
            LayoutBuilder(
              builder: (context, box) => RaftListRowGroup(
                children: [
                  if (rows.isEmpty)
                    const RaftListRow(
                      key: ValueKey('computer-worker-runtimes-none'),
                      variant: RaftListRowVariant.plain,
                      interactive: false,
                      children: [
                        RaftListRowBody(
                          children: [
                            RaftListRowDescription(
                              'This Computer reports no runtimes yet.',
                              wrap: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  for (final runtime in rows)
                    _row(runtime, turnedOn.contains(runtime), canChange),
                  _changeByRow(
                    publicComputer
                        ? 'This Computer is Public: any member of this server can change this.'
                        : raftFormat(
                            context,
                            '@{name}, this Computer’s owner, or a server owner or admin can change this.',
                            {'name': ownerName},
                          ),
                    publicComputer ? makeMine : null,
                    box.maxWidth,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The row that names who can change them, with Make it mine beside it;
  /// when the button's label would leave the line too little room (large
  /// text on a phone) the button goes under it.
  RaftListRow _changeByRow(
    String changeBy,
    Future<void> Function()? makeMine,
    double width,
  ) {
    final button = makeMine == null
        ? null
        : RaftButton(
            key: const ValueKey('computer-worker-runtimes-make-mine'),
            label: 'Make it mine',
            uiVariant: RaftButtonVariant.standard,
            uiSize: RaftButtonSize.md,
            loading: claiming,
            onPressed: claiming ? null : () => unawaited(_claim(makeMine)),
          );
    final label = _labelWidth(
      raftText(context, 'Make it mine'),
      RaftTokens.of(context).scale(RaftTypeScale.callout),
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
    );
    // The label (its weight aside) plus the button's padding, the gap and at
    // least ~90 for the line.
    final below = label + RaftSpace.x6 * 6 > width;
    return RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        RaftListRowBody(
          children: [
            RaftListRowDescription(
              changeBy,
              key: const ValueKey('computer-worker-runtimes-change-by'),
              wrap: true,
            ),
            if (below && button != null)
              Align(alignment: AlignmentDirectional.centerStart, child: button),
          ],
        ),
        if (!below && button != null) button,
      ],
    );
  }

  RaftListRow _row(String runtime, bool checked, bool canChange) {
    final save = _save(runtime);
    final name = runtimeDisplayNameOf(runtime);
    return RaftListRow(
      key: ValueKey('worker-runtime-row-$runtime'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        RaftListRowBody(
          children: [
            RaftListRowTitle(name, localize: false),
            if (save.state.failure case final failure?)
              RaftSaveStatus(
                failure,
                key: ValueKey('worker-runtime-status-$runtime'),
              ),
          ],
        ),
        RaftSwitch(
          key: ValueKey('worker-runtime-switch-$runtime'),
          value: checked,
          enabled: canChange && !save.state.saving,
          semanticLabel: name,
          onChanged: (next) => _toggle(runtime, next),
        ),
      ],
    );
  }
}

/// Make it mine's label width, measured once per text, style and scale.
final _labelWidths =
    raftTextMetricsCache<
      (String, TextStyle, TextDirection, TextScaler),
      double
    >();

double _labelWidth(
  String text,
  TextStyle style,
  TextDirection direction,
  TextScaler scaler,
) => _labelWidths.putIfAbsent((text, style, direction, scaler), () {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
});
