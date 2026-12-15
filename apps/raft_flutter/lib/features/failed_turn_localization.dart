import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'icu_message.dart';

String failedTurnText(
  BuildContext context,
  String source,
  Map<String, Object> values,
) {
  final text = switch (source) {
    'something went wrong' => raftTextKeyed(
      context,
      'something went wrong',
      'message.failedTurn.reason.runtime',
    ),
    '{count}d' => raftTextKeyed(
      context,
      '{count}d',
      'message.failedTurn.duration.days',
    ),
    _ => raftText(context, source),
  };
  return expandIcuMessage(
    text,
    values,
    oneForm: Localizations.localeOf(context).languageCode != 'zh',
    locale: Localizations.localeOf(context).toLanguageTag(),
  );
}
