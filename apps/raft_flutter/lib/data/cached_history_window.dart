import 'dart:collection';

import 'message_history.dart';

class CachedHistoryWindow extends MapView<String, dynamic> {
  CachedHistoryWindow(
    super.map, {
    required this.scope,
    required this.positionAbsent,
    required this.positionsUnchanged,
    required this.current,
  });

  final MessageHistoryScope scope;
  final bool positionAbsent;
  final bool Function() positionsUnchanged, current;

  bool provesNoPosition(MessageHistoryScope receiver) =>
      positionAbsent &&
      (
            scope.origin,
            scope.principal,
            scope.server,
            scope.channel,
            scope.parentChannel,
            scope.authority,
          ) ==
          (
            receiver.origin,
            receiver.principal,
            receiver.server,
            receiver.channel,
            receiver.parentChannel,
            receiver.authority,
          ) &&
      positionsUnchanged() &&
      current();
}
