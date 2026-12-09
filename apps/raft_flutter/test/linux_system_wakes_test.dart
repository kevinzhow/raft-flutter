import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/linux_system_wakes.dart';

const _login = 'org.freedesktop.login1';
const _manager = 'org.freedesktop.login1.Manager';
final _path = DBusObjectPath('/org/freedesktop/login1');

Future<Set<String>> _waitForBusNames(
  DBusClient observer,
  bool Function(Set<String>) ready,
) async {
  final timer = Stopwatch()..start();
  while (timer.elapsed < const Duration(seconds: 3)) {
    final names = (await observer.listNames()).toSet();
    if (ready(names)) return names;
    await Future<void>.delayed(const Duration(milliseconds: 15));
  }
  fail('The private D-Bus did not reach the expected connection state.');
}

void main() {
  final skip = Platform.isLinux ? false : 'Linux system-wake adapter';

  test(
    'cancelling a wake subscription releases an idle private bus client',
    () async {
      final temp = await Directory.systemTemp.createTemp('raft-wake-bus-');
      addTearDown(() => temp.delete(recursive: true));
      final broker = DBusServer();
      addTearDown(broker.close);
      final address = await broker.listenAddress(DBusAddress.unix(dir: temp));
      final observer = DBusClient(address);
      final logind = DBusClient(address);
      addTearDown(observer.close);
      addTearDown(logind.close);
      await logind.requestName(_login);
      final before = (await observer.listNames()).toSet();
      final firstWake = Completer<void>();

      final listener = linuxSystemWakes(createClient: () => DBusClient(address))
          .listen((_) {
            if (!firstWake.isCompleted) firstWake.complete();
          });
      Future<void> wake() => logind.emitSignal(
        path: _path,
        interface: _manager,
        name: 'PrepareForSleep',
        values: [const DBusBoolean(false)],
      );
      Future<void>? cancelled;
      try {
        await _waitForBusNames(
          observer,
          (names) => names.difference(before).length == 1,
        );
        final timer = Stopwatch()..start();
        while (!firstWake.isCompleted &&
            timer.elapsed < const Duration(seconds: 2)) {
          await wake();
          await Future<void>.delayed(const Duration(milliseconds: 15));
        }
        expect(firstWake.isCompleted, isTrue);
        cancelled = listener.cancel();
        await cancelled.timeout(const Duration(seconds: 2));
        await _waitForBusNames(
          observer,
          (names) => names.difference(before).isEmpty,
        );
      } finally {
        // The old adapter needs an event to leave its async generator.
        await wake();
        await (cancelled ?? listener.cancel()).timeout(
          const Duration(seconds: 2),
        );
      }
    },
    skip: skip,
  );

  for (final malformed in [false, true]) {
    test(
      'system bus startup failure is quiet (malformed: $malformed)',
      () async {
        final temp = await Directory.systemTemp.createTemp('raft-wake-bus-');
        addTearDown(() => temp.delete(recursive: true));
        final errors = <Object>[];
        final ended = Completer<bool>();
        Timer? deadline;
        runZonedGuarded(() {
          final listener =
              linuxSystemWakes(
                createClient: () => DBusClient(
                  DBusAddress(
                    malformed
                        ? 'unix:invalid=1'
                        : 'unix:path=${temp.path}/missing',
                  ),
                ),
              ).listen(
                (_) => errors.add(StateError('Unexpected wake event')),
                onDone: () {
                  deadline?.cancel();
                  if (!ended.isCompleted) ended.complete(true);
                },
                onError: (Object error) => errors.add(error),
              );
          deadline = Timer(const Duration(seconds: 2), () {
            if (!ended.isCompleted) ended.complete(false);
            unawaited(listener.cancel());
          });
        }, (error, _) => errors.add(error));
        expect(await ended.future, isTrue);
        expect(errors, isEmpty);
      },
      skip: skip,
    );
  }
}
