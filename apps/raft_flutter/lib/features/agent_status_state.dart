import '../data/runtime_error.dart' show isRuntimeErrorCode;
import 'computer_readiness_copy.dart' show readinessLimitWaitCodes;
import 'agent_metadata_catalog.dart' show sourceAgentActivities;
import 'agent_metadata_projection.dart';

enum AgentBlockedState {
  computerTooOld,
  computerAccessRevoked,
  computerOffline,
}

AgentBlockedState? agentBlockedStateOf(Object? blockedReason) =>
    switch (blockedReason) {
      'computer_access_revoked' => AgentBlockedState.computerAccessRevoked,
      'computer_version_unsupported' ||
      'computer_version_unknown' => AgentBlockedState.computerTooOld,
      _ => null,
    };

const _ownOfflineDetailKinds = {
  'wake_crash_loop_blocked',
  'terminal_failure_paused',
};

bool agentHeldByOfflineComputer({
  required String status,
  required String? activity,
  required String? detailKind,
  required bool machineOffline,
}) {
  if (!machineOffline || status == 'stopped') return false;
  if (activity == 'error') return false;
  return !(detailKind != null && _ownOfflineDetailKinds.contains(detailKind));
}

const credentialHoldReasons = {'user_reauth', 'user_model_access', 'billing'};

String? credentialInvalidReasonOf({
  required String activity,
  required String activityDetail,
  required String? activityDetailKind,
  Object? credentialHold,
  Object? lastRuntimeError,
}) {
  if (activity == 'online' &&
      activityDetailKind == 'idle' &&
      credentialHold is Map) {
    final reason = credentialHold['reason'];
    if (reason is String && credentialHoldReasons.contains(reason)) {
      return reason;
    }
  }
  if (activity != 'error' || lastRuntimeError is! Map) return null;
  if (lastRuntimeError['message'] != activityDetail) return null;
  final action = lastRuntimeError['requiredAction'];
  if (action is String && action.isNotEmpty) {
    return credentialHoldReasons.contains(action) ? action : null;
  }
  return switch (lastRuntimeError['errorClass']) {
    'AuthError' => 'user_reauth',
    'BillingError' => 'billing',
    _ => null,
  };
}

const _manualStartDetailKinds = {
  'runtime_unavailable',
  'wake_crash_loop_blocked',
  'terminal_failure_paused',
};

const _restartCannotFixSpawnFailures = {
  'session_needs_reset',
  'session_runtime_mismatch',
};

bool agentNeedsManualRestart({
  required String activity,
  required String? activityDetailKind,
  String? credentialReason,
  String? spawnFailureReason,
  bool spawnFailurePaused = false,
  String? runtimeErrorClass,
  bool isExternal = false,
  AgentBlockedState? blocked,
  bool likelyOnline = false,
}) {
  if (isExternal || blocked != null || likelyOnline) return false;
  if (credentialReason != null) return true;
  if (activity == 'error') return runtimeErrorClass != 'RateLimitError';
  if (!_manualStartDetailKinds.contains(activityDetailKind)) return false;
  if (spawnFailureReason == null) return true;
  return spawnFailurePaused &&
      !_restartCannotFixSpawnFailures.contains(spawnFailureReason);
}

AgentActivityDescriptor credentialInvalidDescriptor(
  String reason, {
  required String runtimeName,
  required String? model,
  required String Function(String model) modelLabel,
}) {
  AgentActivityDescriptor key(String s, [Map<String, Object?> v = const {}]) =>
      (source: s, values: v, raw: false);
  switch (reason) {
    case 'user_reauth':
      return key('Sign-in needed for {runtime}', {'runtime': runtimeName});
    case 'user_model_access':
      final trimmed = model?.trim() ?? '';
      return trimmed.isNotEmpty
          ? key("Plan doesn't include {model}", {'model': modelLabel(trimmed)})
          : key("Plan doesn't include this model");
    default:
      return key('Provider balance exhausted');
  }
}

bool readinessHolds(Object? readiness) =>
    readiness is Map &&
    (readiness['state'] == 'blocked' || readiness['state'] == 'waiting');

({AgentChipTone tone, AgentChipLight light}) readinessLight(Map readiness) {
  final primary = readiness['primary'];
  final code = primary is Map ? primary['code'] : null;
  if (code == 'computer_offline') {
    return (tone: AgentChipTone.muted, light: AgentChipLight.offline);
  }
  if (readiness['state'] == 'blocked' ||
      (code is String && readinessLimitWaitCodes.contains(code))) {
    return (tone: AgentChipTone.warning, light: AgentChipLight.error);
  }
  return (tone: AgentChipTone.busy, light: AgentChipLight.busy);
}

enum AgentChipTone { success, busy, warning, muted, information }

enum AgentChipLight { online, busy, error, offline, external }

class AgentStatusChip {
  const AgentStatusChip({
    required this.text,
    required this.tone,
    required this.light,
    this.blocked,
    this.credentialReason,
    this.showRetry = false,
    this.showChangeModel = false,
    this.detail,
    this.likelyOnline = false,
    this.tooltip,
    this.readiness,
    this.showReadinessDetail = false,
  });

  final Map? readiness;
  final bool showReadinessDetail;

  final AgentActivityDescriptor text;
  final AgentActivityDescriptor? tooltip;
  final AgentChipTone tone;
  final AgentChipLight light;
  final AgentBlockedState? blocked;

  final String? credentialReason;

  final bool showRetry, showChangeModel;

  final AgentActivityDescriptor? detail;
  final bool likelyOnline;

  bool get wraps => blocked == AgentBlockedState.computerAccessRevoked;

  bool get opensComputer =>
      blocked == AgentBlockedState.computerOffline ||
      blocked == AgentBlockedState.computerTooOld;
}

AgentChipTone _toneOf(String activity) => switch (activity) {
  'online' => AgentChipTone.success,
  'thinking' || 'working' => AgentChipTone.busy,
  'error' => AgentChipTone.warning,
  _ => AgentChipTone.muted,
};

AgentChipLight _lightOf(String activity) => switch (activity) {
  'online' => AgentChipLight.online,
  'thinking' || 'working' => AgentChipLight.busy,
  'error' => AgentChipLight.error,
  _ => AgentChipLight.offline,
};

bool agentHasActivityState(Map row, {Map? live}) {
  bool known(Map? m) =>
      m != null &&
      (sourceAgentActivities.contains(m['activityKind']) ||
          sourceAgentActivities.contains(m['activity']));
  return known(live) || known(row);
}

String? agentActivityErrorCode(Map row, {Map? live, String? activity}) {
  final state =
      live != null &&
          (live.containsKey('activityErrorCode') ||
              live.containsKey('errorCode'))
      ? live
      : row;
  final code = state['activityErrorCode'] ?? state['errorCode'];
  if (activity != null && activity != 'error') return null;
  return isRuntimeErrorCode(code) ? code as String : null;
}

AgentActivityDescriptor? _carrierDetail(Map row, String? detailKind) {
  AgentActivityDescriptor key(String s, Map<String, Object?> v) =>
      (source: s, values: v, raw: false);
  String text(Object? v, String fallback) =>
      v == null || '$v'.isEmpty ? fallback : '$v';
  if (detailKind == 'delivery_unconsumed') {
    final c = row['deliveryConsumption'];
    if (c is! Map) return null;
    return key(
      '{count} deliveries written since the runtime last responded (episode {episode}, last via {path})',
      {
        'count': c['unconsumedDeliveries'],
        'episode': c['episode'],
        'path': text(c['lastDeliveryPath'], 'unknown'),
      },
    );
  }
  if (detailKind == 'wake_crash_loop_blocked') {
    final c = row['wakeCrashLoop'];
    if (c is! Map) return null;
    final signal = c['lastSignal'];
    return key(
      '{count} early exits in a row (episode {episode}, last: {exitKind}{signal}); Raft stopped waking this agent until someone starts it',
      {
        'count': c['earlyExitCount'],
        'episode': c['episode'],
        'exitKind': text(c['lastExitKind'], 'unknown'),
        'signal': signal is String && signal.isNotEmpty ? ' $signal' : '',
      },
    );
  }
  return null;
}

class AgentStatusInput {
  const AgentStatusInput({
    required this.row,
    required this.activity,
    required this.detailKind,
    required this.detail,
    required this.hasActivityState,
    required this.machineOffline,
    required this.showDetail,
    required this.canRestart,
    required this.canOpenModelSettings,
    required this.runtimeName,
    required this.modelLabel,
    this.errorCode,
    this.spawnFailure,
    this.spawnFailureText,
    this.readiness,
  });

  final Map? readiness;
  final Map row;
  final String activity, detailKind, detail;
  final bool hasActivityState, machineOffline, showDetail;

  final bool canRestart;

  final bool canOpenModelSettings;
  final String runtimeName;
  final String Function(String model) modelLabel;
  final String? errorCode;
  final Map<String, dynamic>? spawnFailure;
  final String? spawnFailureText;
}

AgentStatusChip resolveAgentStatusChip(AgentStatusInput i) {
  AgentActivityDescriptor key(String s) =>
      (source: s, values: const {}, raw: false);
  final status = i.row['status'] is String ? i.row['status'] as String : '';
  final blocked =
      agentBlockedStateOf(i.row['blockedReason']) ??
      (agentHeldByOfflineComputer(
            status: status,
            activity: i.hasActivityState ? i.activity : null,
            detailKind: i.hasActivityState ? i.detailKind : null,
            machineOffline: i.machineOffline,
          )
          ? AgentBlockedState.computerOffline
          : null);
  if (blocked != null) {
    final offline = blocked == AgentBlockedState.computerOffline;
    return AgentStatusChip(
      text: key(switch (blocked) {
        AgentBlockedState.computerTooOld => 'Computer update required',
        AgentBlockedState.computerAccessRevoked => 'Computer access revoked: move the agent to another computer (re-attaching adds a new one)',
        AgentBlockedState.computerOffline => 'Computer offline',
      }),
      tone: offline ? AgentChipTone.muted : AgentChipTone.warning,
      light: offline ? AgentChipLight.offline : AgentChipLight.error,
      blocked: blocked,
    );
  }
  final readiness = i.readiness;
  if (readiness != null && readinessHolds(readiness)) {
    final light = readinessLight(readiness);
    final primary = readiness['primary'];
    return AgentStatusChip(
      text: (source: '', values: const {}, raw: true),
      tone: light.tone,
      light: light.light,
      readiness: readiness,
      showReadinessDetail: i.showDetail,
      showRetry:
          i.canRestart &&
          primary is Map &&
          primary['code'] == 'verification_required',
    );
  }
  final likelyOnline = !i.hasActivityState && status == 'active';
  if (likelyOnline) {
    return AgentStatusChip(
      text: key('Likely online'),
      tone: AgentChipTone.success,
      light: AgentChipLight.online,
      likelyOnline: true,
    );
  }
  final typed = i.row['lastRuntimeError'];
  final credentialReason = credentialInvalidReasonOf(
    activity: i.activity,
    activityDetail: i.detail,
    activityDetailKind: i.detailKind,
    credentialHold: i.row['credentialHold'],
    lastRuntimeError: typed,
  );
  final chipActivity = credentialReason != null ? 'error' : i.activity;
  final text = credentialReason != null
      ? (i.showDetail
            ? credentialInvalidDescriptor(
                credentialReason,
                runtimeName: i.runtimeName,
                model: i.row['model'] as String?,
                modelLabel: i.modelLabel,
              )
            : agentActivityDescriptor('error', '', null))
      : i.showDetail
      ? agentActivityDescriptor(
          i.activity,
          i.spawnFailureText ?? i.detail,
          i.detailKind,
          i.errorCode,
        )
      : agentActivityDescriptor(i.activity, '', null, i.errorCode);
  final spawn = i.spawnFailure;
  final spawnReason = spawn?['reason'] is String
      ? spawn!['reason'] as String
      : null;
  final showRetry =
      i.canRestart &&
      agentNeedsManualRestart(
        activity: i.activity,
        activityDetailKind: i.detailKind,
        credentialReason: credentialReason,
        spawnFailureReason: spawnReason,
        spawnFailurePaused: spawn?['autoRestartPaused'] == true,
        runtimeErrorClass: typed is Map ? typed['errorClass'] as String? : null,
      );
  final showChangeModel =
      i.showDetail &&
      i.canOpenModelSettings &&
      (spawnReason == 'model_unsupported' ||
          spawnReason == 'session_needs_reset');
  return AgentStatusChip(
    text: text,
    tone: _toneOf(chipActivity),
    light: _lightOf(chipActivity),
    credentialReason: credentialReason,
    showRetry: showRetry,
    showChangeModel: showChangeModel,
    detail: i.showDetail ? _carrierDetail(i.row, i.detailKind) : null,
  );
}

bool externalSetupNeedsSignIn(String? setupState) =>
    setupState == 'waiting_for_login' ||
    setupState == 'login_token_expired' ||
    setupState == 'disconnected';

AgentStatusChip resolveExternalStatusChip({
  required bool online,
  required bool showDetail,
  required String? setupState,
  required bool hasStatus,
  required String? lastSeenRelative,
  required String name,
}) {
  AgentActivityDescriptor key(String s, [Map<String, Object?> v = const {}]) =>
      (source: s, values: v, raw: false);
  final needsSetup = externalSetupNeedsSignIn(setupState);
  var text = key('External');
  AgentActivityDescriptor? tooltip;
  if (showDetail && needsSetup) {
    text = key('Set up');
    tooltip = key('Finish setting up {name}', {'name': name});
  } else if (online) {
    text = key('External · Online');
  } else if (lastSeenRelative != null) {
    text = key('External · Last active {time}', {'time': lastSeenRelative});
  } else if (showDetail &&
      (setupState == 'credential_minted' || setupState == 'connected')) {
    text = key('External · No Raft activity yet');
  } else if (showDetail && hasStatus) {
    text = key('External · Not configured');
  }
  return AgentStatusChip(
    text: text,
    tooltip: tooltip,
    tone: online
        ? AgentChipTone.success
        : needsSetup
        ? AgentChipTone.warning
        : AgentChipTone.information,
    light: online
        ? AgentChipLight.online
        : needsSetup
        ? AgentChipLight.error
        : AgentChipLight.external,
  );
}
