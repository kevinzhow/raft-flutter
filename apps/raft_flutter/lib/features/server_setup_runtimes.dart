// The runtime rules of the setup gate's computer step (Web v1.45
// ServerSetupComputerRuntimeStep getServerSetupRuntimeCatalog,
// utils/runtimeCapabilityHint.ts, machine/useRuntimeRescan.ts): which rows
// the step lists, what each lacks in Raft, and Check again's wait for the
// Computer's answer. Product rules only; raft_ui draws the step.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/workspace_controller.dart';

/// One runtime of the bundled catalog (shared runtimeCatalog.ts RUNTIMES):
/// its name and abbreviation, and its Raft capabilities on its default host
/// (RUNTIME_RAFT_CAPABILITIES), the fallback when the server's row reports
/// none.
typedef SetupRuntimeInfo = ({
  String id,
  String displayName,
  String abbreviation,
  bool midTurnSteering,
  bool subagents,
  bool compactionReported,
});

/// shared runtimeCatalog.ts RUNTIMES, in catalog order (tag v1.45.0).
const setupRuntimeCatalog = <SetupRuntimeInfo>[
  (
    id: 'claude',
    displayName: 'Claude Code',
    abbreviation: 'CC',
    midTurnSteering: true,
    subagents: true,
    compactionReported: true,
  ),
  (
    id: 'codex',
    displayName: 'Codex CLI',
    abbreviation: 'CX',
    midTurnSteering: true,
    subagents: true,
    compactionReported: true,
  ),
  (
    id: 'grok',
    displayName: 'Grok Build',
    abbreviation: 'GK',
    midTurnSteering: true,
    subagents: false,
    compactionReported: false,
  ),
  (
    id: 'builtin',
    displayName: 'Built-in Pi',
    abbreviation: 'BP',
    midTurnSteering: true,
    subagents: false,
    compactionReported: true,
  ),
  (
    id: 'antigravity',
    displayName: 'Antigravity CLI',
    abbreviation: 'AG',
    midTurnSteering: true,
    subagents: false,
    compactionReported: false,
  ),
  (
    id: 'kimi-sdk',
    displayName: 'Kimi Code',
    abbreviation: 'KC',
    midTurnSteering: true,
    subagents: true,
    compactionReported: true,
  ),
  (
    id: 'kimi',
    displayName: 'Kimi CLI',
    abbreviation: 'KL',
    midTurnSteering: true,
    subagents: false,
    compactionReported: true,
  ),
  (
    id: 'copilot',
    displayName: 'Copilot CLI',
    abbreviation: 'CP',
    midTurnSteering: false,
    subagents: false,
    compactionReported: false,
  ),
  (
    id: 'cursor',
    displayName: 'Cursor',
    abbreviation: 'CU',
    midTurnSteering: false,
    subagents: false,
    compactionReported: true,
  ),
  (
    id: 'gemini',
    displayName: 'Gemini CLI',
    abbreviation: 'GM',
    midTurnSteering: false,
    subagents: false,
    compactionReported: false,
  ),
  (
    id: 'opencode',
    displayName: 'OpenCode',
    abbreviation: 'OC',
    midTurnSteering: false,
    subagents: false,
    compactionReported: false,
  ),
  (
    id: 'pi',
    displayName: 'Pi',
    abbreviation: 'PI',
    midTurnSteering: true,
    subagents: false,
    compactionReported: true,
  ),
  (
    id: 'pi-sdk',
    displayName: 'Pi (Legacy SDK)',
    abbreviation: 'PS',
    midTurnSteering: true,
    subagents: false,
    compactionReported: true,
  ),
  (
    id: 'qwen',
    displayName: 'Qwen Code',
    abbreviation: 'QW',
    midTurnSteering: false,
    subagents: true,
    compactionReported: false,
  ),
  (
    id: 'qoder',
    displayName: 'Qoder',
    abbreviation: 'QD',
    midTurnSteering: true,
    subagents: true,
    compactionReported: false,
  ),
  (
    id: 'dsh',
    displayName: 'DeepSeek Harness',
    abbreviation: 'DS',
    midTurnSteering: true,
    subagents: true,
    compactionReported: true,
  ),
];

/// RECOMMENDED_RUNTIME_IDS.
const recommendedRuntimeIds = ['claude', 'codex'];

SetupRuntimeInfo? setupRuntimeInfo(String id) =>
    setupRuntimeCatalog.where((r) => r.id == id).firstOrNull;

/// runtimeCapabilityHint.ts HINTS: one whole sentence per combination of
/// missing capabilities (steering, sub-agents, compaction reported).
const _capabilityHints = <String, String>{
  'subagents': "May take longer on complex tasks in Raft, because it can't split work into parallel tasks.",
  'compaction': 'May use more tokens in Raft than recommended runtimes for the same work.',
  'subagents+compaction': "May take longer and may use more tokens in Raft than recommended runtimes, because it can't split work into parallel tasks.",
  'steering+compaction': "May use more tokens in Raft, and can't take new instructions until it finishes the current task.",
  'steering+subagents': "May be harder to correct in Raft: it can't take new instructions mid-task or split work into parallel tasks.",
  'steering+subagents+compaction': "May be harder to correct and may use more tokens in Raft: it can't take new instructions mid-task or work in parallel.",
};

/// The capabilities Raft reads for [id]: the server's row when it carries
/// any (`option.raftCapabilities`), else the bundled default. Null when Raft
/// does not know the runtime.
({bool steering, bool subagents, bool compaction})? _capabilities(
  String id,
  Object? reported,
) {
  if (reported is Map) {
    return (
      steering: reported['midTurnSteering'] == true,
      subagents: reported['subagents'] == true,
      compaction: reported['compactionReported'] == true,
    );
  }
  final info = setupRuntimeInfo(id);
  return info == null
      ? null
      : (
          steering: info.midTurnSteering,
          subagents: info.subagents,
          compaction: info.compactionReported,
        );
}

/// runtimeCapabilityHintId: the English hint for what [id] lacks, or null
/// when it lacks nothing (or Raft does not know it).
String? runtimeCapabilityHint(String id, Object? reported) {
  final c = _capabilities(id, reported);
  if (c == null) return null;
  final missing = [
    if (!c.steering) 'steering',
    if (!c.subagents) 'subagents',
    if (!c.compaction) 'compaction',
  ].join('+');
  return _capabilityHints[missing];
}

/// isLimitedRuntime (runtimeCapabilityHint.ts:58-63): it can't take new
/// messages while working. Only an explicit `midTurnSteering: false` in a
/// reported record counts; a runtime Raft doesn't know is not limited.
bool isLimitedRuntime(String id, Object? reported) => reported is Map
    ? reported['midTurnSteering'] == false
    : setupRuntimeInfo(id)?.midTurnSteering == false;

/// isMachineReportedCapabilities: a Computer explicitly reported them.
bool isMachineReportedCapabilities(Object? reported) =>
    reported is Map && reported['source'] == 'machine';

/// runtimePickerGuidance (runtimeCapabilityHint.ts:86-104): Recommended for
/// Claude Code and Codex, Limited for any other runtime without mid-turn
/// steering (each a badge after the name, in the list), and [hint], the
/// English capability hint (the field's description once it is chosen): for
/// any other runtime missing a capability, or for a recommended one only
/// when a Computer reported what it misses. A runtime this server lists as
/// [deprecated] keeps its deprecated label alone.
({bool recommended, bool limited, String? hint}) runtimePickerGuidance(
  String id, {
  required bool deprecated,
  Object? reported,
}) {
  if (deprecated) return (recommended: false, limited: false, hint: null);
  final hint = runtimeCapabilityHint(id, reported);
  if (recommendedRuntimeIds.contains(id)) {
    return (
      recommended: true,
      limited: false,
      hint: isMachineReportedCapabilities(reported) ? hint : null,
    );
  }
  return (
    recommended: false,
    limited: isLimitedRuntime(id, reported),
    hint: hint,
  );
}

/// One row of the step: the server's setup option, named by the catalog.
typedef SetupRuntimeEntry = ({
  SetupRuntimeInfo info,
  Map<String, dynamic> option,
  bool detected,
  bool recommended,
  bool limited,
  String? capabilityHint,
});

/// namedRuntimeRows: the server's rows the catalog can name, in catalog
/// order.
List<SetupRuntimeEntry> namedSetupRuntimes(
  Iterable<Map<String, dynamic>> options,
) {
  final byId = {for (final o in options) '${o['runtimeId']}': o};
  return [
    for (final info in setupRuntimeCatalog)
      if (byId[info.id] case final option?) _entry(info, option),
  ];
}

SetupRuntimeEntry _entry(SetupRuntimeInfo info, Map<String, dynamic> option) {
  final guidance = runtimePickerGuidance(
    info.id,
    deprecated: option['admissionReason'] == 'deprecated',
    reported: option['raftCapabilities'],
  );
  return (
    info: info,
    option: option,
    detected: option['capabilityStatus'] == 'available',
    recommended: recommendedRuntimeIds.contains(info.id),
    capabilityHint: guidance.hint,
    limited: guidance.limited,
  );
}

/// useRuntimeRescan.ts runtimeDetectionAnswerKey + the runtime list: what the
/// Computer last reported, by content (a refetch hands over equal copies).
String runtimeDetectionAnswerKey(Map? machine) {
  final detection = machine?['runtimeDetection'];
  final runtimes = machine?['runtimes'];
  final key = detection is Map
      ? '${detection['status']}@${detection['updatedAtMs'] ?? ''}'
      : 'none';
  return '$key|${runtimes is List ? runtimes.join(',') : ''}';
}

/// useRuntimeRescan.ts RESCAN_NO_RESULT_MS.
const rescanNoResult = Duration(seconds: 10);

enum RuntimeRecheckStatus { idle, running, failed }

/// useRuntimeRescan: Check again is `running` from the press until the
/// Computer answers (its answer key changes), `failed` at once when the
/// request is refused, or when no answer came within [rescanNoResult]. A
/// different answer since the press ends either (derived, not stored).
class RuntimeRecheck {
  RuntimeRecheck({required this.onChange});
  final VoidCallback onChange;

  String? _pressedKey;
  RuntimeRecheckStatus _status = RuntimeRecheckStatus.idle;
  bool _forbidden = false;
  int _attempt = 0;
  Timer? _timer;
  bool _disposed = false;

  RuntimeRecheckStatus statusFor(String answerKey) =>
      _pressedKey == answerKey ? _status : RuntimeRecheckStatus.idle;

  /// The last press was refused (403).
  bool forbiddenFor(String answerKey) =>
      statusFor(answerKey) == RuntimeRecheckStatus.failed && _forbidden;

  /// [request] throws when the request did not go through; [forbidden]
  /// reads whether that failure was a refusal.
  void start(
    String answerKey,
    Future<void> Function() request, {
    required bool Function(Object error) forbidden,
  }) {
    final mine = ++_attempt;
    _timer?.cancel();
    _timer = null;
    void set(RuntimeRecheckStatus status, {bool refused = false}) {
      if (_disposed || mine != _attempt) return;
      _pressedKey = answerKey;
      _status = status;
      _forbidden = refused;
      onChange();
    }

    set(RuntimeRecheckStatus.running);
    request().then(
      (_) {
        if (_disposed || mine != _attempt) return;
        _timer = Timer(rescanNoResult, () {
          _timer = null;
          set(RuntimeRecheckStatus.failed);
        });
      },
      onError: (Object error) =>
          set(RuntimeRecheckStatus.failed, refused: forbidden(error)),
    );
  }

  /// Forgets the last press: another server or Computer is shown, and a
  /// late answer to the old request no longer applies.
  void reset() {
    _attempt++;
    _timer?.cancel();
    _timer = null;
    _pressedKey = null;
    _status = RuntimeRecheckStatus.idle;
    _forbidden = false;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}

/// Waits for the Computer's answer after `POST .../runtimes/rescan`.
///
/// The route only acknowledges the request; the Computer later pushes
/// `machine:capabilities` with its new runtime list. Web `useRuntimeRescan`:
/// wait until the detection answer key changes, or [rescanNoResult] on an
/// older Computer that reports no detection; while a detection is `pending`
/// the wait is not bounded by that timer. [fallbackMachine] is the opening
/// snapshot for a Computer the entity directory has not loaded. [isCurrent]
/// ends the wait when the dialog moved to another Computer or closed; the
/// returned cancel callback does the same immediately.
({Future<void> answer, void Function() cancel}) waitForRuntimeRescanAnswer(
  WorkspaceController w, {
  required String machineId,
  required Map<String, dynamic>? fallbackMachine,
  required String before,
  required bool Function() isCurrent,
}) {
  final done = Completer<void>();
  Timer? timer;
  bool cleaned = false;

  late void Function() check;

  Map<String, dynamic>? latest() =>
      w.entityDirectory.computer(machineId) ?? fallbackMachine;

  void cleanup() {
    if (cleaned) return;
    cleaned = true;
    timer?.cancel();
    timer = null;
    w.removeListener(check);
    w.entityDirectory.removeListener(check);
  }

  void complete() {
    cleanup();
    if (!done.isCompleted) done.complete();
  }

  check = () {
    if (done.isCompleted) return;
    if (!isCurrent()) {
      complete();
      return;
    }
    final machine = latest();
    final detection = machine?['runtimeDetection'];
    final pending = detection is Map && detection['status'] == 'pending';
    if (pending) {
      // A newer Computer says "detecting": the real answer is still coming.
      timer?.cancel();
      timer = null;
      return;
    }
    if (runtimeDetectionAnswerKey(machine) != before) {
      complete();
      return;
    }
    timer ??= Timer(rescanNoResult, () {
      if (!done.isCompleted) complete();
    });
  };

  w.addListener(check);
  w.entityDirectory.addListener(check);
  check();
  return (answer: done.future, cancel: complete);
}
