import 'dart:async';
import 'dart:typed_data';

enum RaftCapturePermission { unknown, granted, denied }

final class RaftCaptureDevice {
  const RaftCaptureDevice(this.id, this.label);
  final String id, label;
}

/// PCM16LE mono, 16kHz. Subscription cancellation discards; flush drains.
abstract interface class RaftDictationCapture {
  Future<bool> isAvailable();
  Future<bool> requestPermission();
  Future<Stream<Uint8List>> capture();
  Future<void> flush();
  Future<void> dispose();
}

abstract interface class RaftCaptureBackend {
  Future<bool> hasPermission({required bool request});
  Future<List<RaftCaptureDevice>> devices();
  Future<Stream<Uint8List>> start(String? deviceId);
  Future<void> stop();
  Future<void> cancel();
  Future<void> dispose();
}

/// Normalizes arbitrary backend chunk boundaries without losing odd bytes.
final class RaftBufferedCapture implements RaftDictationCapture {
  RaftBufferedCapture(this.backend);
  final RaftCaptureBackend backend;
  RaftCapturePermission permission = RaftCapturePermission.unknown;
  StreamController<Uint8List>? _frames;
  StreamSubscription<Uint8List>? _subscription;
  Completer<void>? _done;
  int? _odd;
  bool _starting = false, _stopping = false, _disposed = false;
  Future<List<RaftCaptureDevice>> devices() => backend.devices();
  @override
  Future<bool> isAvailable() async {
    try {
      return (await devices()).isNotEmpty;
    } catch (_) {
      return false;
    } // Missing runtime tools/devices do not expose an unusable action.
  }

  @override
  Future<bool> requestPermission() async {
    final allowed = await backend.hasPermission(request: true);
    permission = allowed
        ? RaftCapturePermission.granted
        : RaftCapturePermission.denied;
    return allowed;
  }

  @override
  Future<Stream<Uint8List>> capture({String? deviceId}) async {
    if (_disposed || _starting || _frames != null)
      throw StateError('Microphone already active');
    _starting = true;
    try {
      if (deviceId != null && !(await devices()).any((d) => d.id == deviceId)) {
        throw StateError('Selected microphone is unavailable');
      }
      final source = await backend.start(deviceId);
      if (_disposed) {
        await backend.cancel();
        throw StateError("Microphone disposed while starting");
      }
      _odd = null;
      _stopping = false;
      _done = Completer<void>();
      final frames = StreamController<Uint8List>(
        onCancel: () async {
          if (!_stopping) {
            _stopping = true;
            await _subscription?.cancel();
            await backend.cancel();
            _frames = null;
            _odd = null;
          }
        },
      );
      _frames = frames;
      _subscription = source.listen(
        (chunk) {
          final bytes = _odd == null
              ? chunk
              : Uint8List.fromList([_odd!, ...chunk]);
          final end = bytes.length - bytes.length % 2;
          _odd = end < bytes.length ? bytes.last : null;
          for (var offset = 0; offset < end; offset += 3200) {
            final limit = offset + 3200 < end ? offset + 3200 : end;
            frames.add(Uint8List.fromList(bytes.sublist(offset, limit)));
          }
        },
        onError: frames.addError,
        onDone: () {
          if (_odd != null)
            frames.addError(const FormatException('Incomplete PCM sample'));
          if (!_stopping) frames.addError(StateError('Microphone interrupted'));
          _subscription = null;
          _frames = null;
          unawaited(frames.close());
          _done?.complete();
        },
      );
      return frames.stream;
    } finally {
      _starting = false;
    }
  }

  @override
  Future<void> flush() async {
    if (_frames == null || _stopping) return;
    _stopping = true;
    await backend.stop();
    await _done?.future;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _stopping = true;
    await _subscription?.cancel();
    _subscription = null;
    if (_frames != null) {
      await backend.cancel();
      unawaited(_frames!.close());
      _frames = null;
    }
    await backend.dispose();
  }
}
