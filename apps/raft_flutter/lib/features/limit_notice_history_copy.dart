// Generated from Web v1.24 en.ts `upgradeDialog.history.hint*` (historyLimitHint in
// components/billing/upgradeGateCopy.ts): the ICU plurals split per form, so each
// English sentence is a literal catalog key (count one/other x agentTries 0/one/other).
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

/// Which conversation the history window hid messages in (Web `HistoryLimitContext`).
enum HistoryLimitScope { channel, thread, conversation }

enum _HistoryCount { singular, plural, capped }

/// The line under the title of the history notice. [count] is already formatted
/// for the locale; [one] is `count == 1`; [capped] reads "over {count}"; [agentTries]
/// is how often the server's agents reached behind the window in the past 7 days.
String historyLimitCountedHint(
  BuildContext context, {
  required HistoryLimitScope scope,
  required bool capped,
  required bool one,
  required String count,
  required int days,
  String channel = '',
  int agentTries = 0,
}) {
  final values = <String, Object?>{
    'channel': channel,
    'count': count,
    'days': days,
    'agentTries': agentTries,
  };
  final tries = agentTries <= 0 ? 0 : (agentTries == 1 ? 1 : 2);
  final quantity = capped
      ? _HistoryCount.capped
      : one
      ? _HistoryCount.singular
      : _HistoryCount.plural;
  return raftFormat(
    context,
    (switch ((scope, quantity)) {
      (.channel, .singular) => const [
        "{channel} has {count} message older than {days} days that you and your agents can't read on Free.",
        "{channel} has {count} message older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "{channel} has {count} message older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.channel, .plural) => const [
        "{channel} has {count} messages older than {days} days that you and your agents can't read on Free.",
        "{channel} has {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "{channel} has {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.channel, .capped) => const [
        "{channel} has over {count} messages older than {days} days that you and your agents can't read on Free.",
        "{channel} has over {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "{channel} has over {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.thread, .singular) => const [
        "This thread has {count} reply older than {days} days that you and your agents can't read on Free.",
        "This thread has {count} reply older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "This thread has {count} reply older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.thread, .plural) => const [
        "This thread has {count} replies older than {days} days that you and your agents can't read on Free.",
        "This thread has {count} replies older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "This thread has {count} replies older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.thread, .capped) => const [
        "This thread has over {count} replies older than {days} days that you and your agents can't read on Free.",
        "This thread has over {count} replies older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "This thread has over {count} replies older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.conversation, .singular) => const [
        "This conversation has {count} message older than {days} days that you and your agents can't read on Free.",
        "This conversation has {count} message older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "This conversation has {count} message older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.conversation, .plural) => const [
        "This conversation has {count} messages older than {days} days that you and your agents can't read on Free.",
        "This conversation has {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "This conversation has {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
      (.conversation, .capped) => const [
        "This conversation has over {count} messages older than {days} days that you and your agents can't read on Free.",
        "This conversation has over {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this once in the past 7 days.",
        "This conversation has over {count} messages older than {days} days that you and your agents can't read on Free, and your agents ran into this {agentTries} times in the past 7 days.",
      ],
    })[tries],
    values,
  );
}

/// "The message you opened was sent on {date}": [date] is formatted by the caller.
String historyLimitTargetHint(
  BuildContext context, {
  required String date,
  required int days,
  int agentTries = 0,
}) {
  final values = <String, Object?>{
    'date': date,
    'days': days,
    'agentTries': agentTries,
  };
  return raftFormat(context, switch (agentTries <= 0
      ? 0
      : (agentTries == 1 ? 1 : 2)) {
    0 => "The message you opened was sent on {date}, more than {days} days ago, so you and your agents can't read it on Free.",
    1 => "The message you opened was sent on {date}, more than {days} days ago, so you and your agents can't read it on Free, and your agents ran into this once in the past 7 days.",
    2 => "The message you opened was sent on {date}, more than {days} days ago, so you and your agents can't read it on Free, and your agents ran into this {agentTries} times in the past 7 days.",
    _ => '',
  }, values);
}
