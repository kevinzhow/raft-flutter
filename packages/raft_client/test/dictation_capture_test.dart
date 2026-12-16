import 'dart:async';
import 'dart:typed_data';

import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

class Fake implements RaftCaptureBackend {
  final frames = StreamController<Uint8List>();
  bool allowed = false, cancelled = false;
  @override
  Future<bool> hasPermission({required bool request}) async => allowed;
  @override
  Future<List<RaftCaptureDevice>> devices() async => [
    const RaftCaptureDevice('mic', 'Mic'),
  ];
  @override
  Future<Stream<Uint8List>> start(String? deviceId) async => frames.stream;
  @override
  Future<void> stop() async {
    frames.add(Uint8List.fromList([4]));
    unawaited(frames.close());
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
    unawaited(frames.close());
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('permission unknown, odd carry and graceful tail', () async {
    final backend = Fake();
    final port = RaftBufferedCapture(backend);
    expect(port.permission, RaftCapturePermission.unknown);
    expect(await port.isAvailable(), isTrue);
    expect(port.permission, RaftCapturePermission.unknown);
    expect(await port.requestPermission(), isFalse);
    backend.allowed = true;
    expect(await port.requestPermission(), isTrue);
    final frames = <Uint8List>[];
    final done = Completer<void>();
    (await port.capture()).listen(frames.add, onDone: done.complete);
    backend.frames.add(Uint8List.fromList([1]));
    backend.frames.add(Uint8List.fromList([2, 3]));
    await port.flush();
    await done.future;
    expect(frames.expand((x) => x), [1, 2, 3, 4]);
    await port.dispose();
  });
  test('cancel discards tail and releases backend', () async {
    final backend = Fake();
    final port = RaftBufferedCapture(backend);
    final frames = <Uint8List>[];
    final sub = (await port.capture()).listen(frames.add);
    await sub.cancel();
    expect(backend.cancelled, isTrue);
    expect(frames, isEmpty);
    await port.dispose();
  });
  test('missing preferred input fails explicitly', () async {
    final port = RaftBufferedCapture(Fake());
    await expectLater(port.capture(deviceId: 'gone'), throwsStateError);
    await port.dispose();
  });
  test('unexpected EOF and stream error report interruption', () async {
    final backend = Fake();
    final port = RaftBufferedCapture(backend);
    final errors = <Object>[];
    final done = Completer<void>();
    (await port.capture()).listen(
      (_) {},
      onError: errors.add,
      onDone: done.complete,
    );
    backend.frames.addError(StateError('permission revoked or device lost'));
    await backend.frames.close();
    await done.future;
    expect(errors, hasLength(2));
    await port.dispose();
  });
  test('large chunks remain even and at most 100ms', () async {
    final backend = Fake();
    final port = RaftBufferedCapture(backend);
    final frames = <Uint8List>[];
    final done = Completer<void>();
    (await port.capture()).listen(frames.add, onDone: done.complete);
    backend.frames.add(Uint8List(6401));
    await port.flush();
    await done.future;
    expect(frames.map((f) => f.length), [3200, 3200, 2]);
    await port.dispose();
  });
}
