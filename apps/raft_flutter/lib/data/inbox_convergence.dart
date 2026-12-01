import 'dart:async';

import 'package:raft_sync/raft_sync.dart' show canonicalUint64;

import 'resource_row_reconcile.dart';

class InboxWant {
  InboxWant({required this.channelId, this.messageId, this.seq});

  final String channelId;
  String? messageId;
  BigInt? seq;
  int attempts = 0;
  final timers = <Timer>[];
  bool get exhausted => attempts >= InboxConvergence.delays.length;

  bool satisfiedBy(Iterable<Map> rows) {
    for (final row in rows) {
      if (activityScopeId(row) != channelId) continue;
      if (messageId == null && seq == null) return true;
      final last = row['kind'] == 'thread'
          ? row['latestActivityMessageId']
          : row['lastMessageId'];
      if (messageId != null && last == messageId) return true;
      final frontier = activityFrontier(row);
      if (seq != null && frontier != null && frontier >= seq!) return true;
    }
    return false;
  }
}

class InboxConvergence {
  InboxConvergence({
    required this.retry,
    DateTime Function()? now,
    this.budget = 30,
    this.budgetWindow = const Duration(seconds: 30),
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  final void Function() retry;

  static const delays = [
    Duration(milliseconds: 700),
    Duration(milliseconds: 1500),
    Duration(seconds: 3),
  ];

  static const quietFor = Duration(seconds: 60);

  final int budget;
  final Duration budgetWindow;
  final _wants = <String, InboxWant>{};
  final _waiters = <InboxWant, List<(Completer<bool>, Timer)>>{};
  final _spent = <DateTime>[];
  final _failures = <String, int>{};
  final _quietUntil = <String, DateTime>{};
  Timer? _flush;
  bool _disposed = false;

  Iterable<InboxWant> get pending => _wants.values.where((w) => !w.exhausted);
  bool get hasPending => pending.isNotEmpty;

  static BigInt? seqOf(Object? value) => switch (value) {
    int v when v >= 0 => BigInt.from(v),
    String v => canonicalUint64(v),
    _ => null,
  };

  InboxWant? expect(String channelId, {String? messageId, Object? seq}) {
    if (_disposed) return null;
    final quiet = _quietUntil[channelId];
    if (quiet != null) {
      if (_now().isBefore(quiet)) return null;
      _quietUntil.remove(channelId);
      _failures.remove(channelId);
    }
    final incoming = seqOf(seq);
    var want = _wants[channelId];
    if (want != null && want.exhausted) {
      final failed = (_failures[channelId] ?? 0) + 1;
      _failures[channelId] = failed;
      if (failed >= 2) {
        _wants.remove(channelId);
        _quietUntil[channelId] = _now().add(quietFor);
        return null;
      }
    }
    if (want == null || want.exhausted) {
      if (_wants.length > 64) _wants.removeWhere((_, w) => w.exhausted);
      want = _wants[channelId] = InboxWant(
        channelId: channelId,
        messageId: messageId,
        seq: incoming,
      );
      for (var i = 0; i < delays.length; i++) {
        final started = want;
        started.timers.add(Timer(delays[i], () => _due(started)));
      }
    } else if (messageId != null && messageId == want.messageId) {
      want.seq ??= incoming;
    } else if (incoming != null && want.seq != null) {
      if (incoming > want.seq!) {
        want
          ..seq = incoming
          ..messageId = messageId;
      }
    } else if (messageId != null || incoming != null) {
      want
        ..seq = incoming
        ..messageId = messageId;
    }
    return want;
  }

  Future<bool> whenReached(InboxWant want, Duration timeout) {
    final completer = Completer<bool>();
    late final (Completer<bool>, Timer) entry;
    // ignore: raft_lints/avoid_unreleased_resource -- Cancelled in observe() and reset().
    final timer = Timer(timeout, () {
      _waiters[want]?.remove(entry);
      if (!completer.isCompleted) completer.complete(false);
    });
    entry = (completer, timer);
    (_waiters[want] ??= []).add(entry);
    return completer.future;
  }

  void observe(Iterable<Map> rows) {
    if (_disposed || _wants.isEmpty) return;
    final done = [
      for (final want in _wants.values)
        if (want.satisfiedBy(rows)) want,
    ];
    for (final want in done) {
      _wants.remove(want.channelId);
      _failures.remove(want.channelId);
      for (final timer in want.timers) {
        timer.cancel();
      }
      for (final (completer, timer)
          in _waiters.remove(want) ?? const <(Completer<bool>, Timer)>[]) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete(true);
      }
    }
  }

  void _due(InboxWant want) {
    if (_disposed || !identical(_wants[want.channelId], want)) return;
    want.attempts++;
    if (_flush != null) return;
    _flush = Timer(const Duration(milliseconds: 20), () {
      _flush = null;
      if (_disposed) return;
      final now = _now();
      _spent.removeWhere((at) => now.difference(at) >= budgetWindow);
      if (_spent.length >= budget) {
        for (final want in _wants.values) {
          want.attempts = delays.length;
          for (final timer in want.timers) {
            timer.cancel();
          }
        }
        return;
      }
      _spent.add(now);
      retry();
    });
  }

  void reset() {
    _flush?.cancel();
    _flush = null;
    for (final want in _wants.values) {
      for (final timer in want.timers) {
        timer.cancel();
      }
    }
    _wants.clear();
    for (final list in _waiters.values) {
      for (final (completer, timer) in list) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete(false);
      }
    }
    _waiters.clear();
    _failures.clear();
    _quietUntil.clear();
  }

  void dispose() {
    _disposed = true;
    reset();
  }
}
