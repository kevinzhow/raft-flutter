import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/failed_turn_copy.dart';

String english(String s, Map<String, Object> v) {
  for (final e in v.entries) {
    s = s.replaceAll('{${e.key}}', '${e.value}');
  }
  return s;
}

FailedTurnNotice notice(
  FailedTurnClass type, {
  bool retry = false,
  bool manager = false,
  String? name,
  bool partial = false,
  FailedTurnAuthKind? auth,
  DateTime? reset,
  String id = 'a1',
}) => FailedTurnNotice(
  turnId: 't$id',
  agentId: id,
  serverId: 's1',
  channelId: 'c1',
  parentMessageId: null,
  failureClass: type,
  resetsAt: reset,
  partialOutput: partial,
  canRetry: retry,
  canManage: manager,
  managerDisplayName: name,
  providerName: 'Provider',
  runtimeName: 'Runtime',
  authKind: auth,
  createdAt: DateTime(2026, 12, 16),
);
void main() {
  const reasons = {
    FailedTurnClass.providerConnection: "couldn't reach Provider",
    FailedTurnClass.providerStream: 'Provider had a problem',
    FailedTurnClass.providerServer: 'Provider had a problem',
    FailedTurnClass.timeout: "Provider didn't answer in time",
    FailedTurnClass.rateLimit: 'Provider is limiting requests',
    FailedTurnClass.quotaExhausted: 'its usage is used up',
    FailedTurnClass.auth: "it's signed out of Runtime",
    FailedTurnClass.billing: 'its Provider account has a billing problem',
    FailedTurnClass.modelConfig: "its model isn't available",
    FailedTurnClass.inputTooLarge: 'the conversation is too long for its model',
    FailedTurnClass.messageTooLarge: 'the message is too large for its model',
    FailedTurnClass.runtime: 'something went wrong',
  };
  const retryable = {
    FailedTurnClass.providerConnection,
    FailedTurnClass.providerStream,
    FailedTurnClass.providerServer,
    FailedTurnClass.timeout,
    FailedTurnClass.rateLimit,
    FailedTurnClass.runtime,
  };
  const fixes = {
    FailedTurnClass.auth: FailedTurnAction.signIn,
    FailedTurnClass.billing: FailedTurnAction.openSettings,
    FailedTurnClass.quotaExhausted: FailedTurnAction.changeModel,
    FailedTurnClass.modelConfig: FailedTurnAction.changeModel,
    FailedTurnClass.inputTooLarge: FailedTurnAction.resetSession,
  };
  const hints = {
    FailedTurnClass.auth: 'sign it in',
    FailedTurnClass.billing: 'fix it',
    FailedTurnClass.quotaExhausted: 'change its model',
    FailedTurnClass.modelConfig: 'change its model',
    FailedTurnClass.inputTooLarge: 'reset it',
  };
  for (final type in FailedTurnClass.values) {
    for (final viewer in ['retry', 'manager', 'member', 'named']) {
      test('${type.name} / $viewer / partial output variants', () {
        for (final partial in [false, true]) {
          final n = notice(
            type,
            retry: viewer == 'retry',
            manager: viewer == 'manager',
            name: viewer == 'named' ? 'Cindy' : null,
            partial: partial,
          );
          final f = formatFailedTurnNotice(
            english,
            n,
            'Niko',
            DateTime(2026, 12, 16),
          );
          final stopped = partial
              ? 'stopped before finishing'
              : "couldn't reply";
          if (type == FailedTurnClass.managerActionRequired) {
            expect(f.sentence, 'Niko $stopped. Its manager can fix it.');
            expect(f.action, isNull);
            expect(f.othersHint, isNull);
            continue;
          }
          expect(f.sentence, 'Niko $stopped: ${reasons[type]}.');
          final action = viewer == 'retry'
              ? FailedTurnAction.retry
              : retryable.contains(type)
              ? null
              : viewer == 'manager'
              ? fixes[type]
              : null;
          expect(f.action, action);
          final hint = retryable.contains(type)
              ? 'retry it'
              : viewer == 'manager'
              ? null
              : hints[type];
          expect(
            f.othersHint,
            viewer == 'retry' || hint == null
                ? null
                : '${viewer == 'named' ? 'Cindy' : 'Its manager'} can $hint.',
          );
          expect(
            f.showViewLogs,
            viewer == 'retry' && n.canManage && type == FailedTurnClass.runtime,
          );
        }
      });
    }
  }
  test('API key directs manager to settings', () {
    final f = formatFailedTurnNotice(
      english,
      notice(
        FailedTurnClass.auth,
        manager: true,
        auth: FailedTurnAuthKind.apiKey,
      ),
      'Niko',
      DateTime(2026),
    );
    expect(f.action, FailedTurnAction.openSettings);
    expect(f.sentence, "Niko couldn't reply: its API key was rejected.");
  });
  test('pending retry label and manager logs', () {
    final f = formatFailedTurnNotice(
      english,
      notice(FailedTurnClass.runtime, retry: true, manager: true),
      'Niko',
      DateTime(2026),
      retrying: true,
    );
    expect(f.actionLabel, 'Retrying…');
    expect(f.retryAriaLabel, "Retry Niko's reply");
    expect(f.showViewLogs, isTrue);
  });
  test('duration rounds Web units', () {
    final now = DateTime(2026);
    for (final pair in [(30, '1m'), (61, '2m'), (5400, '2h'), (129600, '2d')]) {
      expect(
        formatFailedTurnResetDuration(
          english,
          now.add(Duration(seconds: pair.$1)),
          now,
        ),
        pair.$2,
      );
    }
  });
  test('Chinese hint separator follows full width punctuation', () {
    expect(failedTurnHintSeparator('失败。  '), '');
    expect(failedTurnHintSeparator('Failed.'), ' ');
  });
  test('future quota hides member hint, auto resume uses clock', () {
    final now = DateTime(2026, 12, 16);
    final n = notice(
      FailedTurnClass.quotaExhausted,
      reset: now.add(const Duration(hours: 3)),
    );
    final f = formatFailedTurnNotice(english, n, 'Niko', now);
    expect(
      f.sentence,
      "Niko couldn't reply: its usage is used up · back in 3h.",
    );
    expect(f.othersHint, isNull);
    expect(
      formatFailedTurnNotice(
        english,
        n,
        'Niko',
        now,
        autoResume: true,
        formatClock: (_) => '15:00',
      ).sentence,
      "Niko couldn't reply: its usage is used up · continues automatically at 15:00.",
    );
  });
}
