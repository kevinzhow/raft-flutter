import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/platform/dictation_capture.dart';
import 'package:record/record.dart';

class _Backend extends RecordPlatform {
  final pcm = StreamController<Uint8List>();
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
    Timer.run(() {
      pcm.add(Uint8List.fromList([2, 0]));
      unawaited(pcm.close());
    });
    return null;
  }

  @override
  Future<void> cancel(String id) async {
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
}
