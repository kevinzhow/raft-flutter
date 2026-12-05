// Web v1.45 components/onboarding/firstAgentStartFailure.ts: whether the
// server's first agent failed to start, read from the fields every viewer
// already gets on its directory row (the `/agents` row merged with the
// activity patches).
import '../data/runtime_error.dart';
import 'agent_metadata_projection.dart';
import 'agent_status_state.dart';

/// The failure markers that mean "sign in": the error code
/// (`auth_required`), the typed reason (`auth_failed`) and the start
/// failure's reason (`runtime_login_required`).
const _signInMarkers = {
  'auth_required',
  'auth_failed',
  'runtime_login_required',
};

/// The agent is being started (an automatic retry included): no verdict.
const _startingDetailKinds = {'starting', 'runtime_starting'};

/// firstAgentStartFailure: null while she runs or nothing says she failed.
/// A failed start only (the `runtime_unavailable` frame, the crash-loop hold,
/// a stored failed start) or a sign-in failure; any other error of a runtime
/// that did start is the agent page's to show. While a start is in progress
/// the stored failed start still answers, so a retry does not make the notice
/// come and go. [signIn]: the error says the runtime needs a sign-in.
({bool signIn})? firstAgentStartFailure(Map? agent) {
  if (agent == null) return null;
  final error = agent['lastRuntimeError'] is Map
      ? agent['lastRuntimeError'] as Map
      : null;
  final hasActivity = agentHasActivityState(agent);
  final detailKind = hasActivity ? agentRowDetailKind(agent) : null;
  final starting = _startingDetailKinds.contains(detailKind);
  final activity = agentRowActivity(agent).activity;
  final running = hasActivity
      ? activity != 'offline' && activity != 'error' && !starting
      : agent['status'] == 'active';
  if (running) return null;
  final rawCode = hasActivity ? agent['activityErrorCode'] : null;
  final code = isRuntimeErrorCode(rawCode ?? error?['code'])
      ? (rawCode ?? error?['code']) as String
      : null;
  final storedReason = error?['spawnFailureReason'];
  final markers = [
    code,
    error?['code'],
    error?['errorReason'],
    agentRowSpawnFailure(agent)?['reason'],
    storedReason,
  ];
  final message = error?['message'];
  final kind =
      classifyTypedRuntimeError(error) ??
      (message is String && message.isNotEmpty && code == null
          ? classifyRuntimeError(message)
          : null);
  final signIn =
      markers.any((m) => m is String && _signInMarkers.contains(m)) ||
      kind == RuntimeErrorKind.authFailed ||
      kind == RuntimeErrorKind.notLoggedIn;
  final failedStart =
      detailKind == 'runtime_unavailable' ||
      detailKind == 'wake_crash_loop_blocked' ||
      storedReason != null;
  return failedStart || signIn ? (signIn: signIn) : null;
}
