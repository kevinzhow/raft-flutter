import 'dart:async';

enum GapReadOutcome { read, failed, abandoned }

class _Pending {
  _Pending(this.messageId, this.holeFrom, this.epoch);
  final String messageId;
  final BigInt holeFrom;
  final int epoch;
}

class GapRead {
  GapRead._(this.generation, this.channelGeneration, this.startEpoch);
  final int generation, channelGeneration, startEpoch;
  BigInt? rerunSince;
}

class LiveGapFill {
  LiveGapFill({Timer Function(Duration, void Function())? timer})
    : _timer = timer ?? Timer.new;

  static final _owners = Expando<LiveGapFill>('live gap fill');

  static LiveGapFill of(Object owner) => _owners[owner] ??= LiveGapFill();

  static const retryBase = Duration(seconds: 1);
  static const maxRetries = 5;

  final Timer Function(Duration, void Function()) _timer;

  void Function(String channelId)? reader;

  final _pending = <String, List<_Pending>>{};
  final _inFlight = <String, GapRead>{};
  final _timers = <String, Timer>{};
  final _failures = <String, int>{};
  final _channelGeneration = <String, int>{};
  int _epoch = 0;

  int _generation = 0;

  void remember(String channelId, String messageId, BigInt holeFrom) {
    final pending = _pending.putIfAbsent(channelId, () => []);
    if (pending.any((entry) => entry.messageId == messageId)) return;
    pending.add(_Pending(messageId, holeFrom, ++_epoch));
    _schedule(channelId, Duration.zero);
  }

  BigInt? owedSince(String channelId) {
    final pending = _pending[channelId];
    if (pending == null || pending.isEmpty) return null;
    return pending
        .map((entry) => entry.holeFrom)
        .reduce((a, b) => a < b ? a : b);
  }

  bool owes(String channelId) => _pending[channelId]?.isNotEmpty ?? false;

  bool joinInFlight(String channelId, BigInt since) {
    final read = _inFlight[channelId];
    if (read == null) return false;
    final rerun = read.rerunSince;
    read.rerunSince = rerun == null || since < rerun ? since : rerun;
    return true;
  }

  GapRead start(String channelId) => _inFlight[channelId] = GapRead._(
    _generation,
    _channelGeneration[channelId] ?? 0,
    _epoch,
  );

  bool _stale(String channelId, GapRead read) =>
      read.generation != _generation ||
      read.channelGeneration != (_channelGeneration[channelId] ?? 0);

  int settle(String channelId, BigInt since, GapRead read, Set<String> ids) {
    final pending = _pending[channelId];
    if (pending == null || _stale(channelId, read)) return 0;
    pending.removeWhere(
      (entry) =>
          ids.contains(entry.messageId) ||
          entry.epoch <= read.startEpoch && entry.holeFrom >= since,
    );
    if (pending.isEmpty) _pending.remove(channelId);
    return pending.length;
  }

  void finish(
    String channelId,
    GapRead read,
    GapReadOutcome outcome,
    void Function(BigInt since) rerun,
  ) {
    if (identical(_inFlight[channelId], read)) _inFlight.remove(channelId);
    if (_stale(channelId, read)) return;
    if (outcome == GapReadOutcome.read) _failures.remove(channelId);
    final owed = owedSince(channelId);
    final asked = read.rerunSince;
    if (asked != null) {
      rerun(owed == null || asked < owed ? asked : owed);
    } else if (outcome == GapReadOutcome.failed) {
      _retry(channelId);
    } else if (owed != null) {
      _schedule(channelId, Duration.zero);
    }
  }

  void clear([String? channelId]) {
    for (final key in _timers.keys.toList()) {
      if (channelId != null && key != channelId) continue;
      _timers.remove(key)!.cancel();
    }
    if (channelId != null) {
      _failures.remove(channelId);
      _pending.remove(channelId);
      _inFlight.remove(channelId);
      _channelGeneration[channelId] = (_channelGeneration[channelId] ?? 0) + 1;
      return;
    }
    _failures.clear();
    _pending.clear();
    _inFlight.clear();
    _channelGeneration.clear();
    _generation++;
  }

  void _schedule(String channelId, Duration delay) {
    if (_timers.containsKey(channelId)) return;
    _timers[channelId] = _timer(delay, () {
      _timers.remove(channelId);
      if (_inFlight.containsKey(channelId)) return;
      if (owes(channelId)) reader?.call(channelId);
    });
  }

  void _retry(String channelId) {
    if (!owes(channelId)) return;
    final failures = (_failures[channelId] ?? 0) + 1;
    _failures[channelId] = failures;
    if (failures > maxRetries) return;
    _schedule(channelId, retryBase * (1 << (failures - 1)));
  }
}
