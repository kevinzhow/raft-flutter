import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:raft_client/raft_client.dart';

const sessionOwnerName = 'raft.native.session-owner.v1';

const guestSettleTimeout = Duration(seconds: 1);

const ownerProbeTimeout = Duration(milliseconds: 1500);

enum OwnerProbe { none, delegated, busy }

class NativeSessionOwner {
  NativeSessionOwner({this.poll, this.onPreempt, bool? supported})
    : supported = supported ?? Platform.isIOS;
  final bool supported;

  final Future<bool> Function()? poll;

  final Future<void> Function()? onPreempt;
  ReceivePort? _port;
  bool _foreground = false;
  Future<void> _guestSettled = Future<void>.value();
  Future<bool>? _polling;
  Future<void>? _preempting;

  bool get claimed => _port != null && _foreground;

  Future<void> get guestSettled => _guestSettled;

  Future<void> claim() {
    if (!supported) return _guestSettled;
    final currentPort = _port;
    if (currentPort != null &&
        _foreground &&
        IsolateNameServer.lookupPortByName(sessionOwnerName) ==
            currentPort.sendPort) {
      return _guestSettled;
    }
    final oldSendPort = currentPort?.sendPort;
    if (currentPort != null) {
      currentPort.close();
      _port = null;
      _foreground = false;
    }
    final previous = <SendPort>[];
    ReceivePort? port;
    for (var attempt = 0; attempt < 4 && _port == null; attempt++) {
      final existing = IsolateNameServer.lookupPortByName(sessionOwnerName);
      if (existing != null) {
        if (existing != oldSendPort) previous.add(existing);
        IsolateNameServer.removePortNameMapping(sessionOwnerName);
      }
      port = ReceivePort();
      if (IsolateNameServer.registerPortWithName(
        port.sendPort,
        sessionOwnerName,
      )) {
        _port = port;
      } else {
        port.close();
        port = null;
      }
    }
    final mine = _port;
    if (mine == null) return _guestSettled;
    _foreground = true;
    mine.listen(_onForegroundMessage);
    final settled = <Future<void>>[];
    for (final target in previous) {
      final reply = ReceivePort();
      target.send(['preempt', reply.sendPort]);
      settled.add(
        reply.first
            .timeout(guestSettleTimeout, onTimeout: () => null)
            .whenComplete(reply.close)
            .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
    }
    return _guestSettled = settled.isEmpty
        ? Future<void>.value()
        : Future.wait(settled).then<void>((_) {});
  }

  void _onForegroundMessage(dynamic message) {
    if (message is! List || message.length != 2 || message[1] is! SendPort) {
      return;
    }
    final reply = message[1] as SendPort;
    switch (message[0]) {
      case 'ping':
        reply.send('foreground');
      case 'preempt':
        reply.send('settled');
      case 'poll':
        reply.send('accepted');
        if (poll == null) {
          reply.send(false);
          return;
        }
        unawaited(() async {
          try {
            reply.send(
              await (_polling ??= poll!().whenComplete(() => _polling = null)),
            );
          } catch (_) {
            reply.send(false);
          }
        }());
    }
  }

  static Future<(OwnerProbe, bool)> probe({
    Duration timeout = ownerProbeTimeout,
    Duration pollTimeout = const Duration(seconds: 25),
  }) async {
    final existing = IsolateNameServer.lookupPortByName(sessionOwnerName);
    if (existing == null) return (OwnerProbe.none, false);
    final reply = ReceivePort();
    final messages = StreamIterator<dynamic>(reply);
    try {
      existing.send(['poll', reply.sendPort]);
      Object? first;
      if (await messages.moveNext().timeout(timeout, onTimeout: () => false)) {
        first = messages.current;
      }
      if (first == null) {
        if (IsolateNameServer.lookupPortByName(sessionOwnerName) == existing) {
          IsolateNameServer.removePortNameMapping(sessionOwnerName);
        }
        return (OwnerProbe.none, false);
      }
      if (first == 'busy') return (OwnerProbe.busy, false);
      final more = await messages.moveNext().timeout(
        pollTimeout,
        onTimeout: () => false,
      );
      return (OwnerProbe.delegated, more && messages.current == true);
    } catch (_) {
      return (OwnerProbe.delegated, false);
    } finally {
      unawaited(messages.cancel());
      reply.close();
    }
  }

  bool registerGuest() {
    if (!supported || _port != null) return _port != null && !_foreground;
    final port = ReceivePort();
    if (!IsolateNameServer.registerPortWithName(
      port.sendPort,
      sessionOwnerName,
    )) {
      port.close();
      return false;
    }
    _port = port;
    _foreground = false;
    port.listen((message) {
      if (message is! List || message.length != 2 || message[1] is! SendPort) {
        return;
      }
      final reply = message[1] as SendPort;
      switch (message[0]) {
        case 'ping':
          reply.send('guest');
        case 'poll':
          reply.send('busy');
        case 'preempt':
          unawaited(() async {
            try {
              await (_preempting ??= onPreempt?.call() ?? Future<void>.value());
            } catch (_) {}
            reply.send('settled');
          }());
      }
    });
    return true;
  }

  void release() {
    final port = _port;
    if (port == null) return;
    if (IsolateNameServer.lookupPortByName(sessionOwnerName) == port.sendPort) {
      IsolateNameServer.removePortNameMapping(sessionOwnerName);
    }
    port.close();
    _port = null;
    _foreground = false;
  }
}

class GuestSessionStore implements SessionStore {
  GuestSessionStore(this.delegate);
  final SessionStore delegate;
  bool _preempted = false;
  Session? _known;
  bool _haveKnown = false;
  final _writes = <Future<void>>{};
  bool get preempted => _preempted;

  Future<void> preempt() {
    _preempted = true;
    return Future.wait(_writes.toList())
        .then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Future<Session?> read(String origin) async {
    final session = await delegate.read(origin);
    _known = session;
    _haveKnown = true;
    return session;
  }

  @override
  Future<void> write(String origin, Session? session) {
    if (_preempted) return Future<void>.value();
    final write = () async {
      if (_haveKnown) {
        final stored = await delegate.read(origin);
        if (_preempted || !_sameCredentials(stored, _known)) return;
      }
      await delegate.write(origin, session);
      _known = session;
    }();
    _writes.add(write);
    return write.whenComplete(() => _writes.remove(write));
  }

  static bool _sameCredentials(Session? a, Session? b) => a == null || b == null
      ? a == b
      : a.refreshToken == b.refreshToken &&
            a.accessToken == b.accessToken &&
            a.refreshAttemptId == b.refreshAttemptId;
}
