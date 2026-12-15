import 'package:raft_client/raft_client.dart';

import 'failed_turn_messages.dart';

typedef FailedTurnFormat = String Function(
  String source,
  Map<String, Object> values,
);

enum FailedTurnAction { retry, signIn, changeModel, openSettings, resetSession }

typedef FormattedFailedTurn = ({
  String sentence,
  String? othersHint,
  FailedTurnAction? action,
  String? actionLabel,
  String? retryAriaLabel,
  bool showViewLogs,
});

String failedTurnHintSeparator(String sentence) =>
    RegExp(r'[。！？]$').hasMatch(sentence.trimRight()) ? '' : ' ';
String _message(
  FailedTurnFormat format,
  String key, [
  Map<String, Object> values = const {},
]) => format(failedTurnMessages[key]!, values);

String formatFailedTurnResetDuration(
  FailedTurnFormat format,
  DateTime reset,
  DateTime now,
) {
  final ms = reset.difference(now).inMilliseconds.clamp(0, 1 << 62);
  final (key, count) = ms >= Duration.millisecondsPerDay
      ? ('days', (ms / Duration.millisecondsPerDay).round())
      : ms >= Duration.millisecondsPerHour
      ? ('hours', (ms / Duration.millisecondsPerHour).round())
      : ('minutes', (ms / Duration.millisecondsPerMinute).ceil());
  return _message(
    format,
    count <= 1 && key == 'minutes' ? 'duration.soon' : 'duration.$key',
    {'count': count},
  );
}

FormattedFailedTurn formatFailedTurnNotice(
  FailedTurnFormat format,
  FailedTurnNotice notice,
  String agent,
  DateTime now, {
  bool retrying = false,
  bool autoResume = false,
  String Function(DateTime)? formatClock,
}) {
  String msg(String key, [Map<String, Object> values = const {}]) =>
      _message(format, key, values);
  final type = notice.failureClass;
  final collapsed = type == FailedTurnClass.managerActionRequired;
  final provider = notice.providerName?.trim() ?? '';
  final runtime = notice.runtimeName?.trim() ?? '';
  final reset = notice.resetsAt;
  final resumes = autoResume && notice.quotaAutoResumeEligible && reset != null;
  final futureReset = reset != null && reset.isAfter(now);
  String named(String key, String field, String value) =>
      msg('reason.$key${value.isEmpty ? 'Fallback' : ''}', {field: value});
  final reason = switch (type) {
    FailedTurnClass.providerConnection => named(
      'connection',
      'provider',
      provider,
    ),
    FailedTurnClass.providerStream ||
    FailedTurnClass.providerServer => named('provider', 'provider', provider),
    FailedTurnClass.timeout => named('timeout', 'provider', provider),
    FailedTurnClass.rateLimit => named('rateLimit', 'provider', provider),
    FailedTurnClass.quotaExhausted =>
      resumes
          ? futureReset
                ? msg('reason.quotaAutoResumeAt', {
                    'time':
                        formatClock?.call(reset) ??
                        '${reset.hour.toString().padLeft(2, '0')}:${reset.minute.toString().padLeft(2, '0')}',
                  })
                : msg('reason.quotaAutoResumeSoon')
          : futureReset
          ? msg('reason.quotaWithReset', {
              'duration': formatFailedTurnResetDuration(format, reset, now),
            })
          : msg('reason.quota'),
    FailedTurnClass.auth =>
      notice.authKind == FailedTurnAuthKind.apiKey
          ? msg('reason.authApiKey')
          : named('auth', 'runtime', runtime),
    FailedTurnClass.billing => named('billing', 'provider', provider),
    FailedTurnClass.modelConfig => msg('reason.modelConfig'),
    FailedTurnClass.inputTooLarge => msg('reason.inputTooLarge'),
    FailedTurnClass.messageTooLarge => msg('reason.messageTooLarge'),
    FailedTurnClass.runtime ||
    FailedTurnClass.managerActionRequired => msg('reason.runtime'),
  };
  final sentence = msg(
    '${collapsed ? 'outsider' : ''}${collapsed
        ? notice.partialOutput
              ? 'StoppedBeforeFinishing'
              : 'CouldntReply'
        : notice.partialOutput
        ? 'stoppedBeforeFinishing'
        : 'couldntReply'}',
    {'agent': agent, 'reason': reason},
  );
  final retryable = switch (type) {
    FailedTurnClass.providerConnection ||
    FailedTurnClass.providerStream ||
    FailedTurnClass.providerServer ||
    FailedTurnClass.timeout ||
    FailedTurnClass.rateLimit ||
    FailedTurnClass.runtime => true,
    _ => false,
  };
  final action = collapsed
      ? null
      : notice.canRetry
      ? FailedTurnAction.retry
      : retryable || !notice.canManage
      ? null
      : switch (type) {
          FailedTurnClass.auth =>
            notice.authKind == FailedTurnAuthKind.apiKey
                ? FailedTurnAction.openSettings
                : FailedTurnAction.signIn,
          FailedTurnClass.quotaExhausted ||
          FailedTurnClass.modelConfig => FailedTurnAction.changeModel,
          FailedTurnClass.billing => FailedTurnAction.openSettings,
          FailedTurnClass.inputTooLarge => FailedTurnAction.resetSession,
          _ => null,
        };
  final hint = collapsed || notice.canRetry
      ? null
      : retryable
      ? 'canRetry'
      : notice.canManage
      ? null
      : switch (type) {
          FailedTurnClass.quotaExhausted =>
            futureReset || resumes ? null : 'canChangeModel',
          FailedTurnClass.auth =>
            notice.authKind == FailedTurnAuthKind.apiKey
                ? 'canFix'
                : 'canSignIn',
          FailedTurnClass.billing => 'canFix',
          FailedTurnClass.modelConfig => 'canChangeModel',
          FailedTurnClass.inputTooLarge => 'canReset',
          _ => null,
        };
  final manager = notice.managerDisplayName?.trim() ?? '';
  return (
    sentence: sentence,
    othersHint: hint == null
        ? null
        : msg('others.$hint${manager.isEmpty ? 'Anon' : ''}', {
            'manager': manager,
          }),
    action: action,
    actionLabel: action == null
        ? null
        : msg(
            'action.${action == FailedTurnAction.retry && retrying ? 'retrying' : action.name}',
          ),
    retryAriaLabel: action == FailedTurnAction.retry
        ? msg('action.retryAriaLabel', {'agent': agent})
        : null,
    showViewLogs:
        action == FailedTurnAction.retry &&
        notice.canManage &&
        type == FailedTurnClass.runtime,
  );
}
