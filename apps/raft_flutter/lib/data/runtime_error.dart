enum RuntimeErrorKind {
  notLoggedIn,
  notInstalled,
  authFailed,
  toolArgsInvalid,
  rootPrivileges,
  billingExhausted,
}

final _patterns = <(RuntimeErrorKind, RegExp)>[
  (
    RuntimeErrorKind.notLoggedIn,
    RegExp('is not logged in', caseSensitive: false),
  ),
  (
    RuntimeErrorKind.notInstalled,
    RegExp('not installed', caseSensitive: false),
  ),
  (
    RuntimeErrorKind.authFailed,
    RegExp(
      r'(?:auth(?:entication|orization)? (?:failed|error|invalid)|invalid api key|unauthorized)',
      caseSensitive: false,
    ),
  ),
];

RuntimeErrorKind? classifyRuntimeError(String message) {
  for (final (kind, re) in _patterns) {
    if (re.hasMatch(message)) return kind;
  }
  return null;
}

RuntimeErrorKind? classifyTypedRuntimeError(Object? lastRuntimeError) {
  if (lastRuntimeError is! Map) return null;
  final errorClass = lastRuntimeError['errorClass'];
  final reason = lastRuntimeError['errorReason'];
  if (errorClass is! String ||
      errorClass.isEmpty ||
      reason is! String ||
      reason.isEmpty) {
    return null;
  }
  if (reason == 'root_privileges') return RuntimeErrorKind.rootPrivileges;
  if (reason == 'auth_failed' || errorClass == 'AuthError') {
    return RuntimeErrorKind.authFailed;
  }
  if (reason == 'model_tool_args_invalid' ||
      errorClass == 'ToolArgumentParseError') {
    return RuntimeErrorKind.toolArgsInvalid;
  }
  if (reason == 'billing_exhausted' || errorClass == 'BillingError') {
    return RuntimeErrorKind.billingExhausted;
  }
  return null;
}

String runtimeErrorText(RuntimeErrorKind kind) => switch (kind) {
  RuntimeErrorKind.notLoggedIn =>
    'This runtime is not signed in on this computer.',
  RuntimeErrorKind.notInstalled =>
    'This runtime is not installed on this computer.',
  RuntimeErrorKind.authFailed => 'Runtime authentication failed.',
  RuntimeErrorKind.toolArgsInvalid => 'The model produced tool-call arguments in an invalid format, so Codex rejected the tool call — try a different model.',
  RuntimeErrorKind.rootPrivileges => 'Claude Code cannot start with root or sudo privileges while permission checks are disabled. Run Raft Computer as a non-root user, then start the agent again.',
  RuntimeErrorKind.billingExhausted => 'Model service balance too low',
};

const genericRuntimeErrorMessage = 'Agent encountered an error';

const runtimeErrorCodes = {
  'usage_limit',
  'billing',
  'model_unavailable',
  'auth_required',
  'network_timeout',
  'input_too_large',
  'message_too_large',
};

bool isRuntimeErrorCode(Object? value) =>
    value is String && runtimeErrorCodes.contains(value);

typedef RuntimeErrorCodeCopy = ({String title, String member, String manager});

RuntimeErrorCodeCopy? runtimeErrorCodeCopy(Object? code) => switch (code) {
  'usage_limit' => (
    title: 'Usage limit reached',
    member: "The agent's model provider usage limit has been reached. Wait for the limit to reset, or ask the agent's owner to switch it to another model or account.",
    manager: "The model provider's usage limit has been reached. Wait for the limit to reset, or switch the agent to another model or account in its settings.",
  ),
  'billing' => (
    title: 'Provider balance exhausted',
    member: "The agent's model provider billing or credit balance is exhausted. Ask the agent's owner to add credits or switch it to another model or provider.",
    manager: "The model provider's billing or credit balance is exhausted. Add credits with the provider, or switch the agent to another model or provider in its settings.",
  ),
  'model_unavailable' => (
    title: 'Model not available',
    member: "The agent's configured model is not available to its provider account. Ask the agent's owner to choose another model or change the plan.",
    manager: "The agent's model is not available to its provider account. Choose another model in the agent's settings, or change the plan.",
  ),
  'auth_required' => (
    title: 'Sign-in required',
    member: "The agent's runtime is not signed in, or its provider credential was rejected. Ask the agent's owner to sign in again or update the credential.",
    manager: "The agent's runtime is not signed in, or its provider credential was rejected. Sign in again on the agent's computer, or update the credential.",
  ),
  'network_timeout' => (
    title: 'Provider unreachable',
    member: "The agent could not reach its model provider, or the request timed out. Try again later; if it keeps happening, ask the agent's owner to check the computer's network.",
    manager: "The agent could not reach its model provider, or the request timed out. Try again later; if it keeps happening, check the network on the agent's computer.",
  ),
  'input_too_large' => (
    title: 'Input too large',
    member: "The agent's input is larger than its model accepts. Ask the agent's owner to reset the session or reduce the startup context.",
    manager: "The agent's input is larger than its model accepts. Reset the session, or reduce the startup context.",
  ),
  'message_too_large' => (
    title: 'Message too long',
    member: 'A message to the agent was too long for its runtime to take at once, so it was not delivered. Shorten it, or split it into several messages.',
    manager: "A message was too long for this agent's runtime to take at once, so it was not delivered. Shorten it, or split it into several messages, and send again.",
  ),
  _ => null,
};

enum RuntimeLookupDisplay {
  confirmedMissing,
  timeout,
  permissionDenied,
  unconfirmed,
}

const runtimeModelLookupReasons = {
  'not_installed',
  'probe_timeout',
  'permission_denied',
  'probe_failed',
};
const spawnFailureLookupReasons = {
  'not_on_path',
  'lookup_timed_out',
  'lookup_permission_denied',
  'lookup_failed',
};

RuntimeLookupDisplay runtimeLookupDisplayForReason(String? reason) =>
    switch (reason) {
      'not_installed' || 'not_on_path' => RuntimeLookupDisplay.confirmedMissing,
      'probe_timeout' || 'lookup_timed_out' => RuntimeLookupDisplay.timeout,
      'permission_denied' ||
      'lookup_permission_denied' => RuntimeLookupDisplay.permissionDenied,
      _ => RuntimeLookupDisplay.unconfirmed,
    };

String runtimeLookupText(RuntimeLookupDisplay display) => switch (display) {
  RuntimeLookupDisplay.confirmedMissing =>
    '{runtimeName} was not found on this Computer. Install it, then retry.',
  RuntimeLookupDisplay.timeout => "Checking for {runtimeName} on this Computer timed out. Retry, or check this Computer's status.",
  RuntimeLookupDisplay.permissionDenied => 'Could not check for {runtimeName} on this Computer: permission denied. Check permissions on that machine, then retry.',
  RuntimeLookupDisplay.unconfirmed => "Could not confirm whether {runtimeName} is available on this Computer. Retry, or check this Computer's status.",
};

String runtimeLookupBannerText(RuntimeLookupDisplay display) =>
    display == RuntimeLookupDisplay.confirmedMissing
    ? "{runtimeName} is not installed on this Computer. Install it there, move the agent to a Computer that has it, or switch the agent's runtime."
    : runtimeLookupText(display);

String? spawnLookupReason(Object? detailKind, Object? spawnFailure) =>
    detailKind == 'runtime_unavailable' &&
        spawnFailure is Map &&
        spawnFailure['reason'] == 'runtime_not_found' &&
        spawnFailureLookupReasons.contains(spawnFailure['lookupReason'])
    ? spawnFailure['lookupReason'] as String
    : null;

Map<String, dynamic>? spawnFailureCarrier(
  Object? detailKind,
  Object? spawnFailure,
) =>
    detailKind == 'runtime_unavailable' &&
        spawnFailure is Map &&
        spawnFailure['reason'] is String
    ? Map<String, dynamic>.from(spawnFailure)
    : null;

String? spawnFailureDetailText(
  Map<String, dynamic>? spawnFailure,
  String daemonDetail,
  String Function(String source, Map<String, Object?> values) translate, {
  String? Function(int atMs)? retryTime,
}) {
  if (spawnFailure == null) return null;
  final reason = spawnFailure['reason'];
  final model = spawnFailure['model'];
  final at = spawnFailure['pauseRetryAtMs'];
  final time = at is num && retryTime != null ? retryTime(at.toInt()) : null;
  if (reason == 'session_needs_reset') {
    return translate(
      "The context is too large and shrinking it automatically didn't fix it. Reset the session and restart; if one message is itself very large, switch to a model with a larger context or split the content.",
      const {},
    );
  }
  if (reason == 'provider_api_key_invalid') {
    return translate(
      "Couldn't start: there's a problem with the API key. Copy the full key again from your provider's dashboard, save, and retry.",
      const {},
    );
  }
  if (reason == 'model_unsupported') {
    return model is String && model.isNotEmpty
        ? translate(
            'This runtime\'s account or plan doesn\'t include "{model}". Change the model, or sign in with an account that includes it',
            {'model': model},
          )
        : translate(
            "This runtime's account or plan doesn't include this agent's model. Change the model, or sign in with an account that includes it",
            const {},
          );
  }
  if (reason == 'runtime_repeated_failure') {
    return time != null
        ? translate(
            'Kept failing the same way after starting — automatic wakes are paused; Raft tries again by itself at {time}. Restart the agent to try now',
            {'time': time},
          )
        : translate(
            'Kept failing the same way after starting — automatic wakes are paused; Raft tries again by itself later. Restart the agent to try now',
            const {},
          );
  }
  final modelNotFound = reason == 'model_not_found';
  final detail = modelNotFound
      ? translate(
          'Model "{model}" is not available for this runtime — it may have been renamed or removed, or its provider has no API key on this computer. Pick another model or fix the key in the agent settings',
          {'model': model ?? '?'},
        )
      : daemonDetail;
  if (spawnFailure['autoRestartPaused'] != true) {
    return modelNotFound ? detail : null;
  }
  if (reason == 'runtime_not_found') {
    return translate(
      '{detail} — automatic wakes are paused until the runtime is available on this computer, or you move the agent or switch its runtime',
      {'detail': detail},
    );
  }
  if (reason == 'runtime_start_timeout') {
    return time != null
        ? translate(
            '{detail} — automatic wakes are paused; Raft tries again by itself at {time}. Restart the agent or switch its model to resume now',
            {'detail': detail, 'time': time},
          )
        : translate(
            '{detail} — automatic wakes are paused; Raft tries again by itself later. Restart the agent or switch its model to resume now',
            {'detail': detail},
          );
  }
  return translate(
    '{detail} — automatic restarts are paused until you change the model or API key, or restart the agent',
    {'detail': detail},
  );
}

Map<String, dynamic> activityStatusCarriers({
  required Object? activity,
  required String detailKind,
  required Map payload,
}) {
  Map<String, dynamic>? carrier(String key) {
    final value = payload[key];
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  final hold = payload['credentialHold'];
  final reason = hold is Map ? hold['reason'] : null;
  return {
    'credentialHold':
        detailKind == 'idle' &&
            reason is String &&
            const {
              'user_reauth',
              'user_model_access',
              'billing',
            }.contains(reason)
        ? {'reason': reason}
        : null,
    'activityErrorCode':
        activity == 'error' && isRuntimeErrorCode(payload['errorCode'])
        ? payload['errorCode']
        : null,
    'deliveryConsumption': detailKind == 'delivery_unconsumed'
        ? carrier('deliveryConsumption')
        : null,
    'wakeCrashLoop': detailKind == 'wake_crash_loop_blocked'
        ? carrier('wakeCrashLoop')
        : null,
  };
}
