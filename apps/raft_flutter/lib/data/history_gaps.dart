import 'package:flutter/foundation.dart';

import 'message_history.dart';

class HistoryGap {
  const HistoryGap(this.newerId, this.before, {this.older});
  final String newerId;
  final BigInt before;
  final BigInt? older;
}

abstract class HistoryGapQueries extends ChangeNotifier {
  int get retirement;
  Object revision(MessageHistoryScope scope);
  Future<List<HistoryGap>> readSaved(MessageHistoryScope scope);
  Future<List<HistoryGap>> read(
    MessageHistoryScope scope,
    List<(String, BigInt)> visible,
  );
}
