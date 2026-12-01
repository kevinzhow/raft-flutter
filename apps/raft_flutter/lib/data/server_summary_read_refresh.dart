import 'dart:async';

class ServerSummaryReadRefresh {
  ServerSummaryReadRefresh(this._refresh);

  static const delay = Duration(milliseconds: 300);

  final void Function() _refresh;
  Timer? _pending;
  bool _disposed = false;

  void afterRead() {
    if (_disposed || _pending != null) return;
    _pending = Timer(delay, () {
      _pending = null;
      if (!_disposed) _refresh();
    });
  }

  static bool acceptsSingle(Object? payload) =>
      payload is Map &&
      payload['serverId'] is String &&
      (payload['serverId'] as String).isNotEmpty &&
      payload['scopeId'] is String &&
      (payload['scopeId'] as String).isNotEmpty &&
      payload['readStateVersion'] is int;

  void dispose() {
    _disposed = true;
    _pending?.cancel();
    _pending = null;
  }
}
