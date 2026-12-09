import 'dart:io' show Platform;

import 'package:dbus/dbus.dart';

/// Wakes from logind, including on a desktop that keeps its window focused
/// throughout sleep. A missing system bus leaves normal focus recovery in use.
Stream<void> linuxSystemWakes() async* {
  if (!Platform.isLinux) return;
  final client = DBusClient.system();
  try {
    final sleep = DBusSignalStream(
      client,
      sender: 'org.freedesktop.login1',
      interface: 'org.freedesktop.login1.Manager',
      name: 'PrepareForSleep',
      path: DBusObjectPath('/org/freedesktop/login1'),
    );
    await for (final signal in sleep) {
      if (signal.values.length == 1 &&
          signal.values.single == const DBusBoolean(false)) {
        yield null;
      }
    }
  } finally {
    await client.close();
  }
}
