import 'dart:async';
import 'dart:io' show Platform;

import 'package:dbus/dbus.dart';

/// Wakes from logind, including on a desktop that keeps its window focused
/// throughout sleep. A missing system bus leaves normal focus recovery in use.
Stream<void> linuxSystemWakes({DBusClient Function()? createClient}) {
  if (!Platform.isLinux) return const Stream<void>.empty();
  final wakes = StreamController<void>();
  DBusClient? client;
  StreamSubscription<DBusSignal>? signals;
  Future<void>? closing;
  var stopped = false;

  Future<void> closeClient() async {
    try {
      await client?.close();
    } catch (_) {
      // Socket closure is best-effort if the optional bus disappeared.
    }
  }

  Future<void> disconnect() async {
    try {
      await signals?.cancel();
    } catch (_) {
      // A disconnected bus may already have dropped the rule.
    }
    await closeClient();
  }

  Future<void> stop() {
    stopped = true;
    return closing ??= disconnect();
  }

  void finish() {
    if (stopped) return;
    unawaited(stop().then((_) => wakes.close()));
  }

  Future<void> start() async {
    try {
      final bus = client = createClient?.call() ?? DBusClient.system();
      await bus.ping().timeout(const Duration(seconds: 2));
      if (stopped) return;
      signals =
          DBusSignalStream(
            bus,
            sender: 'org.freedesktop.login1',
            interface: 'org.freedesktop.login1.Manager',
            name: 'PrepareForSleep',
            path: DBusObjectPath('/org/freedesktop/login1'),
          ).listen(
            (signal) {
              if (!stopped &&
                  signal.values.length == 1 &&
                  signal.values.single == const DBusBoolean(false)) {
                wakes.add(null);
              }
            },
            onError: (Object _) => finish(),
            onDone: finish,
          );
    } catch (_) {
      finish();
    } finally {
      // Cancellation may have closed the client before its socket was open.
      if (stopped && signals == null) {
        await closeClient();
      }
    }
  }

  wakes.onListen = () {
    // dbus starts match registration and removal asynchronously inside its
    // stream hooks. Their failures are local to this optional wake connection.
    runZonedGuarded(() => unawaited(start()), (_, _) => finish());
  };
  wakes.onCancel = stop;
  return wakes.stream;
}
