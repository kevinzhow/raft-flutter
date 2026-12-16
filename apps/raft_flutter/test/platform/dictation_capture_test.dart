import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/platform/dictation_capture.dart';
import 'package:record/record.dart';

class _Backend extends RecordPlatform {
  StreamController<Uint8List> pcm = StreamController<Uint8List>();
  bool failStop = false;
  int cancelCalls = 0;
  Completer<void>? cancelGate;
  final states = StreamController<RecordState>.broadcast();
  RecordConfig? config;
  bool cancelled = false;
  @override
  Future<void> create(String id) async {}
  @override
  Stream<RecordState> onStateChanged(String id) => states.stream;
  @override
  Future<Stream<Uint8List>> startStream(String id, RecordConfig config) async {
    this.config = config;
    return pcm.stream;
  }

  @override
  Future<String?> stop(String id) async {
    if (failStop) throw StateError("stop failed");
    Timer.run(() {
      pcm.add(Uint8List.fromList([2, 0]));
      unawaited(pcm.close());
    });
    return null;
  }

  @override
  Future<void> cancel(String id) async {
    cancelCalls++;
    await cancelGate?.future;
    cancelled = true;
    unawaited(pcm.close());
  }

  @override
  Future<bool> isRecording(String id) async => false;
  @override
  Future<void> dispose(String id) async => states.close();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final failedStop in [false, true]) {
    test(
      'R1 ${failedStop ? "failed stop" : "EOF"} detaches old state listener',
      () async {
        final previous = RecordPlatform.instance;
        final platform = _Backend();
        RecordPlatform.instance = platform;
        addTearDown(() {
          RecordPlatform.instance = previous;
        });
        final backend = RecordCaptureBackend();
        final first = (await backend.start(null)).listen((_) {});
        if (failedStop) {
          platform.failStop = true;
          await expectLater(backend.stop(), throwsStateError);
        }
        await platform.pcm.close();
        await Future<void>.delayed(Duration.zero);
        platform.pcm = StreamController<Uint8List>();
        final errors = <Object>[];
        final next = (await backend.start(null))
            .listen((_) {}, onError: errors.add);
        platform.states.add(RecordState.pause);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(errors, hasLength(1));
        await next.cancel();
        await first.cancel();
        await backend.dispose();
      },
    );
  }
  test('R1 pause and downstream cancel share one platform cancel', () async {
    final previous = RecordPlatform.instance;
    final platform = _Backend()..cancelGate = Completer<void>();
    RecordPlatform.instance = platform;
    addTearDown(() {
      RecordPlatform.instance = previous;
    });
    final backend = RecordCaptureBackend();
    final sub = (await backend.start(null)).listen(
      (_) {},
      onError: (_) {
        unawaited(backend.cancel());
      },
    );
    platform.states.add(RecordState.pause);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    platform.cancelGate!.complete();
    await backend.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(platform.cancelCalls, 1);
    await sub.cancel();
    await backend.dispose();
  });

  test('R1 delayed cancel cannot close a subsequent recording', () async {
    final previous = RecordPlatform.instance;
    final platform = _Backend()..cancelGate = Completer<void>();
    RecordPlatform.instance = platform;
    addTearDown(() {
      RecordPlatform.instance = previous;
    });
    final backend = RecordCaptureBackend();
    final first = (await backend.start(null)).listen((_) {});
    final cancel = backend.cancel();
    final duplicate = backend.cancel();
    expect(identical(cancel, duplicate), isTrue);
    await Future<void>.delayed(Duration.zero);
    platform.cancelGate!.complete();
    await cancel;
    platform.pcm = StreamController<Uint8List>();
    final bytes = <int>[];
    final next = (await backend.start(null)).listen(bytes.addAll);
    platform.pcm.add(Uint8List.fromList([7, 0]));
    await Future<void>.delayed(Duration.zero);
    expect(bytes, [7, 0]);
    expect(platform.cancelCalls, 1);
    await first.cancel();
    await next.cancel();
    await backend.dispose();
  });
  test('entry supports all five native platforms', () {
    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(dictationCaptureSupported, isTrue);
    }
    debugDefaultTargetPlatformOverride = null;
  });
  test('record adapter config and delayed stop tail reach the port', () async {
    final previous = RecordPlatform.instance;
    final backend = _Backend();
    RecordPlatform.instance = backend;
    addTearDown(() {
      RecordPlatform.instance = previous;
    });
    final port = RaftBufferedCapture(RecordCaptureBackend());
    final frames = <int>[];
    final done = Completer<void>();
    (await port.capture()).listen(frames.addAll, onDone: done.complete);
    backend.pcm.add(Uint8List.fromList([1, 0]));
    await port.flush();
    await done.future;
    expect(frames, [1, 0, 2, 0]);
    expect(backend.config!.encoder, AudioEncoder.pcm16bits);
    expect(backend.config!.sampleRate, 16000);
    expect(backend.config!.numChannels, 1);
    expect(backend.config!.audioRouteChange, AudioRouteChangeMode.pause);
    await port.dispose();
  });
  test('route pause reports an error and cancels microphone', () async {
    final previous = RecordPlatform.instance;
    final backend = _Backend();
    RecordPlatform.instance = backend;
    addTearDown(() {
      RecordPlatform.instance = previous;
    });
    final port = RaftBufferedCapture(RecordCaptureBackend());
    final errors = <Object>[];
    final done = Completer<void>();
    (await port.capture()).listen(
      (_) {},
      onError: errors.add,
      onDone: done.complete,
    );
    await Future<void>.delayed(Duration.zero);
    backend.states.add(RecordState.pause);
    await done.future;
    expect(errors, isNotEmpty);
    expect(backend.cancelled, isTrue);
    await port.dispose();
  });

  // Martin's #981 gate: a composer mounted where no record plugin is registered
  // (every ordinary widget test, a desktop build without the plugin) threw an
  // uncaught MissingPluginException from AudioRecorder's constructor.
  test(
    'no plugin: unavailable, nothing uncaught, dispose does not throw',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        final capture = RaftBufferedCapture(RecordCaptureBackend());
        expect(await capture.isAvailable(), isFalse);
        await capture.dispose();
        final unused = RecordCaptureBackend();
        await unused.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }, (error, _) => uncaught.add(error));
      expect(uncaught, isEmpty);
    },
  );
}
