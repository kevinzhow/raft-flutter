import 'dart:async';

class ReadWriteQueue {
  ReadWriteQueue({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const suppressionTtl = Duration(seconds: 30);

  final DateTime Function() _now;

  final Map<String, PendingRead> _pending = {};
  final Map<String, Future<void>> _inFlight = {};
  final Map<String, _Suppression> _suppressed = {};
  final Set<String> _manualUnread = {};
  final Map<String, PendingUnreadReceipt> _receipts = {};
  int _epoch = 0;

  PendingRead? pending(String id) => _pending[id];

  Iterable<String> get pendingIds => _pending.keys.toList();

  void remember(String id, PendingRead read) {
    if (read.seq <= BigInt.zero) return;
    rememberSuppression(id, read.seq);
    final current = _pending[id];
    if (current != null && current.seq > read.seq) return;
    _pending[id] = read;
  }

  void forgetPending(String id, {BigInt? upTo}) {
    final current = _pending[id];
    if (current == null) return;
    if (upTo != null && current.seq > upTo) return;
    _pending.remove(id);
  }

  Future<void>? inFlight(String id) => _inFlight[id];

  Iterable<Future<void>> get inFlightAll => _inFlight.values.toList();

  Future<void> flush(String id, Future<bool> Function(PendingRead) send) {
    final existing = _inFlight[id];
    if (existing != null) return existing;
    if (_pending[id] == null) return Future.value();
    final epoch = _epoch;
    late final Future<void> run;
    run = () async {
      try {
        while (true) {
          final entry = _pending[id];
          if (entry == null) return;
          final ok = await Future.sync(() => send(entry));
          if (epoch != _epoch || !identical(_inFlight[id], run)) return;
          if (!ok) return;
          forgetPending(id, upTo: entry.seq);
          final next = _pending[id];
          if (next == null || next.seq <= entry.seq) return;
        }
      } finally {
        if (epoch == _epoch && identical(_inFlight[id], run)) {
          _inFlight.remove(id);
        }
      }
    }();
    if (epoch == _epoch) _inFlight[id] = run;
    return run;
  }

  Future<void> flushAll(Future<bool> Function(String, PendingRead) send) =>
      Future.wait([
        for (final id in pendingIds) flush(id, (read) => send(id, read)),
      ]);

  void rememberSuppression(String id, BigInt seq) {
    if (seq <= BigInt.zero) return;
    final current = _suppressed[id];
    final expires = _now().add(suppressionTtl);
    _suppressed[id] = _Suppression(
      current != null && current.seq > seq ? current.seq : seq,
      current != null && current.expires.isAfter(expires)
          ? current.expires
          : expires,
    );
  }

  void forgetSuppression(String id) => _suppressed.remove(id);

  void forgetSuppressionIfNewer(String id, BigInt? seq) {
    if (seq == null) return;
    final current = _suppressed[id];
    if (current != null && seq > current.seq) _suppressed.remove(id);
  }

  bool isSuppressed(String id) {
    final current = _suppressed[id];
    if (current == null) return false;
    if (!current.expires.isAfter(_now())) {
      _suppressed.remove(id);
      return false;
    }
    return true;
  }

  void rememberManualUnread(String id) => _manualUnread.add(id);
  void forgetManualUnread(String id) => _manualUnread.remove(id);

  bool consumeManualUnread(String id) => _manualUnread.remove(id);

  bool skipsInitialAutoRead(String id) => _manualUnread.contains(id);

  bool opening(String? left, String next) {
    if (left != null && left != next) _manualUnread.remove(left);
    return _manualUnread.remove(next);
  }

  PendingUnreadReceipt? receipt(String id) => _receipts[id];
  Iterable<MapEntry<String, PendingUnreadReceipt>> get receipts =>
      _receipts.entries.toList();
  void holdReceipt(String id, PendingUnreadReceipt receipt) =>
      _receipts[id] = receipt;
  void dropReceipt(String id) => _receipts.remove(id);

  void reset() {
    _epoch++;
    _pending.clear();
    _inFlight.clear();
    _suppressed.clear();
    _manualUnread.clear();
    _receipts.clear();
  }
}

class PendingRead {
  const PendingRead({
    required this.seq,
    required this.wireSeq,
    required this.origin,
    required this.principal,
    required this.serverId,
    required this.generation,
    required this.window,
  });

  final BigInt seq;
  final Object? wireSeq;
  final String? origin, principal, serverId;
  final int generation, window;
}

class PendingUnreadReceipt {
  const PendingUnreadReceipt({
    required this.version,
    required this.unreadCount,
    required this.maxReadSeq,
  });

  final int version, unreadCount;
  final BigInt maxReadSeq;

  PendingUnreadReceipt withCount(int count) => PendingUnreadReceipt(
    version: version,
    unreadCount: count,
    maxReadSeq: maxReadSeq,
  );
}

class _Suppression {
  const _Suppression(this.seq, this.expires);
  final BigInt seq;
  final DateTime expires;
}
