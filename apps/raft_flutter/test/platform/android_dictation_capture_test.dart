import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/android_dictation_capture.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const channel = MethodChannel('app.raft/dictation-capture');

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'capability checks never prompt and permission never opens capture',
    () async {
      final capture = AndroidDictationCapture();
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return call.method == 'available';
      });

      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(await capture.isAvailable(), isFalse);
      expect(await capture.requestPermission(), isFalse);
      expect(calls, isEmpty);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(await capture.isAvailable(), isTrue);
      expect(calls, ['available']);
      expect(await capture.requestPermission(), isFalse);
      expect(calls, ['available', 'requestPermission']);
    },
  );

  test(
    'flush emits the pending frame and final samples before returning',
    () async {
      final capture = AndroidDictationCapture();
      final waiting = Completer<void>();
      final incoming = Completer<Uint8List>();
      final first = Uint8List.fromList([0x34, 0x12, 0x00, 0x80]);
      final tail = Uint8List.fromList([0xff, 0xff]);
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'start':
            return 'recording';
          case 'read':
            waiting.complete();
            return incoming.future;
          case 'flush':
            return tail;
          default:
            throw StateError('Unexpected method ${call.method}');
        }
      });

      final frames = <Uint8List>[];
      final closed = Completer<void>();
      final subscription = (await capture.capture()).listen(
        frames.add,
        onDone: closed.complete,
      );
      addTearDown(subscription.cancel);
      await waiting.future;
      final flushed = capture.flush();
      incoming.complete(first);
      await flushed;

      expect(frames, [first, tail]);
      await closed.future;
      await capture.flush();
      expect(calls.map((call) => call.method), ['start', 'read', 'flush']);
      expect(calls.skip(1).map((call) => call.arguments), [
        'recording',
        'recording',
      ]);
    },
  );

  test(
    'cancelling a subscription discards late PCM and permits retry',
    () async {
      final capture = AndroidDictationCapture();
      final waiting = Completer<void>();
      final incoming = Completer<Uint8List>();
      final calls = <MethodCall>[];
      var starts = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'start':
            return 'recording-${++starts}';
          case 'read':
            waiting.complete();
            return incoming.future;
          case 'cancel':
            return null;
          case 'flush':
            return Uint8List(0);
          default:
            throw StateError('Unexpected method ${call.method}');
        }
      });

      final frames = <Uint8List>[];
      final input = await capture.capture();
      final subscription = input.listen(frames.add);
      addTearDown(subscription.cancel);
      await waiting.future;
      final cancelled = subscription.cancel();
      incoming.complete(Uint8List.fromList([0x01, 0x00]));
      await cancelled;

      expect(frames, isEmpty);
      await capture.capture();
      await capture.flush();
      expect(calls.map((call) => call.method), [
        'start',
        'read',
        'cancel',
        'start',
        'flush',
      ]);
      expect(calls.map((call) => call.arguments), [
        null,
        'recording-1',
        'recording-1',
        null,
        'recording-2',
      ]);
    },
  );

  test(
    'foreground loss reaches the listener and closes its recording once',
    () async {
      final capture = AndroidDictationCapture();
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'start' => 'recording',
          'read' => throw PlatformException(code: 'capture_inactive'),
          'cancel' => null,
          _ => throw StateError('Unexpected method ${call.method}'),
        };
      });

      final closed = Completer<void>();
      final errors = <Object>[];
      final subscription = (await capture.capture()).listen(
        (_) => fail('No microphone PCM should be delivered'),
        onError: errors.add,
        onDone: closed.complete,
      );
      addTearDown(subscription.cancel);
      await closed.future;

      expect(errors, [
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'capture_inactive',
        ),
      ]);
      expect(calls, ['start', 'read', 'cancel']);
    },
  );
}
