import 'package:flutter/foundation.dart';

import 'attachment_limit_decision.dart';

@immutable
class LimitNoticeRequest {
  const LimitNoticeRequest({
    required this.serverId,
    required this.gate,
    this.upload,
  });

  final String? serverId;

  final String gate;

  final UploadLimitContext? upload;
}

class LimitNoticeQueue extends ChangeNotifier {
  static final _of = Expando<LimitNoticeQueue>('limitNotices');

  static LimitNoticeQueue of(Object owner) => _of[owner] ??= LimitNoticeQueue();

  static void release(Object owner) => _of[owner]?.dispose();

  final _pending = <LimitNoticeRequest>[];

  bool get isEmpty => _pending.isEmpty;

  void add(LimitNoticeRequest request) {
    _pending.add(request);
    notifyListeners();
  }

  LimitNoticeRequest? take() => _pending.isEmpty ? null : _pending.removeAt(0);

  void clear() {
    if (_pending.isEmpty) return;
    _pending.clear();
    notifyListeners();
  }
}
