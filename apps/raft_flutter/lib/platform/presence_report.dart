import 'dart:async';

import 'package:raft_client/raft_client.dart';

const presenceActivityEvent = 'presence:activity';
const activeInputWindow = Duration(minutes: 3);
const presenceHeartbeat = Duration(seconds: 60);
const presenceInputReportStep = Duration(seconds: 30);

abstract interface class PresenceTimers {
  Object start(Duration after, void Function() callback);
  void cancel(Object handle);
}

class _RealTimers implements PresenceTimers {
  const _RealTimers();
  @override
  Object start(Duration after, void Function() callback) =>
      Timer(after.isNegative ? Duration.zero : after, callback);
  @override
  void cancel(Object handle) => (handle as Timer).cancel();
}

class PresenceReporter {
  PresenceReporter({
    required this.mobile,
    PresenceTimers? timers,
    DateTime Function()? now,
  }) : timers = timers ?? const _RealTimers(),
       now = now ?? DateTime.now;

  final bool mobile;
  final PresenceTimers timers;
  final DateTime Function() now;
  RaftClient? _client;
  StreamSubscription<RaftEvent>? _ev;
  bool _att = false, _ack = false, _dead = false;
  DateTime? _last, _repIn, _sentAt;
  String? _rep;
  Object? _hb, _cr;
  Map<String, Object?>? lastSent;

  Object? _stop(Object? h) {
    if (h != null) timers.cancel(h);
    return null;
  }

  void bind(RaftClient? client) {
    if (identical(client, _client)) return;
    unawaited(_ev?.cancel());
    _hb = _stop(_hb);
    _rep = null;
    _sentAt = null;
    _client = client;
    _ev = client?.events.listen((e) {
      if (e.name == 'connected' || e.name == 'disconnected') {
        _rep = null;
        _eval();
      }
    });
    if (client?.connected == true) _eval();
  }

  void setAttended(bool attended) {
    if (attended && !_att && !mobile) _last = now();
    _att = attended;
    _eval();
  }

  void input() {
    if (mobile) return;
    _last = now();
    _eval();
  }

  void setAckAlerts(bool value) {
    if (value == _ack) return;
    _ack = value;
    _eval();
  }

  Duration? get _idle {
    if (mobile) return _att ? Duration.zero : null;
    if (_last == null) return null;
    final d = now().difference(_last!);
    return d.isNegative ? Duration.zero : d;
  }

  bool get active =>
      mobile ? _att : (_idle ?? activeInputWindow) < activeInputWindow;

  String get _key => '$active:$_ack';

  void _send() {
    _hb = _stop(_hb);
    final c = _client;
    if (_dead || c == null) return;
    final a = active, d = _idle;
    final p = mobile
        ? <String, Object?>{'active': a, 'idleSeconds': a ? 0 : null}
        : <String, Object?>{
            'active': a,
            'idleSeconds': d == null ? null : (d.inMilliseconds / 1000).ceil(),
            'locked': false,
            'attended': _att,
            if (_ack) 'ackAlerts': true,
          };
    if (!c.emitSocketEvent(presenceActivityEvent, p)) {
      _rep = null;
      _sentAt = null;
      return;
    }
    lastSent = p;
    _rep = _key;
    _repIn = _last;
    _sentAt = now();
    if (mobile && !a) return;
    _hb = timers.start(presenceHeartbeat, () {
      _hb = null;
      _send();
    });
  }

  void _eval() {
    if (_dead) return;
    if (_client?.connected != true) {
      _cr = _stop(_cr);
      _hb = _stop(_hb);
      _rep = null;
      _sentAt = null;
      return;
    }
    final last = _last;
    if (!active || mobile) {
      _cr = _stop(_cr);
    } else if (_cr == null && last != null) {
      _cr = timers.start(last.add(activeInputWindow).difference(now()), () {
        _cr = null;
        _eval();
      });
    }
    final ri = _repIn, sa = _sentAt;
    if (_rep != _key ||
        (!mobile &&
            last != null &&
            ri != null &&
            last.difference(ri) >= presenceInputReportStep) ||
        (sa != null && now().difference(sa) >= presenceHeartbeat)) {
      _send();
    }
  }

  void dispose() {
    _dead = true;
    _hb = _stop(_hb);
    _cr = _stop(_cr);
    unawaited(_ev?.cancel());
    _client = null;
  }
}
