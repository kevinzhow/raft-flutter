import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

class Backend extends RecordPlatform {
  final frames = StreamController<Uint8List>();
  @override
  Future<void> create(String id) async {}
  @override
  Stream<RecordState> onStateChanged(String id) => const Stream.empty();
  @override
  Future<Stream<Uint8List>> startStream(String id, RecordConfig config) async =>
      frames.stream;
  @override
  Future<String?> stop(String id) async {
    Timer.run(() {
      frames.add(Uint8List.fromList([3, 4]));
      unawaited(frames.close());
    });
    return null;
  }

  @override
  Future<void> dispose(String id) async {}
  @override
  Future<bool> isRecording(String id) async => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'paused public listener receives tail queued after stop reply',
    () async {
      final backend = Backend();
      final previous = RecordPlatform.instance;
      RecordPlatform.instance = backend;
      final recorder = AudioRecorder();
      final stream = await recorder.startStream(
        const RecordConfig(encoder: AudioEncoder.pcm16bits),
      );
      final bytes = <int>[];
      final done = Completer<void>();
      final sub = stream.listen(bytes.addAll, onDone: done.complete)..pause();
      backend.frames.add(Uint8List.fromList([1, 2]));
      final stop = recorder.stop();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      sub.resume();
      await stop;
      await done.future;
      expect(bytes, [1, 2, 3, 4]);
      await recorder.dispose();
      RecordPlatform.instance = previous;
    },
  );
}
