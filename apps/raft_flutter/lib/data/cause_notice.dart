class CauseNotice {
  CauseNotice({this._scope});

  final Object? Function()? _scope;
  String? _message;
  Object? _raisedIn;
  bool Function()? _holds;

  String? get message {
    final text = _message;
    if (text == null) return null;
    final scope = _scope;
    if ((scope != null && scope() != _raisedIn) ||
        (_holds != null && !_holds!())) {
      _message = null;
      _holds = null;
      return null;
    }
    return text;
  }

  bool get isActive => message != null;

  void raise(String? message, {bool Function()? whileTrue}) {
    if (message == null || message.isEmpty) {
      clear();
      return;
    }
    _message = message;
    _raisedIn = _scope?.call();
    _holds = whileTrue;
  }

  void clear() {
    _message = null;
    _holds = null;
  }
}

class CauseNotices<K extends Object> {
  final Map<K, CauseNotice> _byKey = {};

  String? messageFor(K key) {
    final notice = _byKey[key];
    final text = notice?.message;
    if (notice != null && text == null) _byKey.remove(key);
    return text;
  }

  bool raise(K key, String? message, {bool Function()? whileTrue}) {
    final before = messageFor(key);
    if (message == null || message.isEmpty) {
      _byKey.remove(key);
      return before != null;
    }
    (_byKey[key] = CauseNotice()).raise(message, whileTrue: whileTrue);
    return before != message;
  }

  bool clear(K key) => _byKey.remove(key)?.message != null;

  void clearAll() => _byKey.clear();
}
