import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart';
import 'package:record/record.dart';

import 'android_dictation_capture.dart';

bool get dictationCaptureSupported =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };

RaftDictationCapture createDictationCapture() =>
    defaultTargetPlatform == TargetPlatform.android
    ? AndroidDictationCapture()
    : RaftBufferedCapture(RecordCaptureBackend());

/// Prompt-free device provider for the later microphone settings card.
Future<List<RaftCaptureDevice>> dictationInputDevices() async {
  final backend = RecordCaptureBackend();
  try {
    return await backend.devices();
  } finally {
    await backend.dispose();
  }
}

final class RecordCaptureBackend implements RaftCaptureBackend {
  // Created on first use, not with the backend: AudioRecorder starts its
  // platform `create` call in its constructor, and when no plugin is
  // registered (widget tests, an unsupported desktop) that future fails with
  // nobody awaiting it yet — an uncaught MissingPluginException. The first
  // call below awaits it right away, so the error reaches that caller.
  AudioRecorder? _created;
  AudioRecorder get _recorder => _created ??= AudioRecorder();
  StreamSubscription<RecordState>? _states;
  StreamSubscription<Uint8List>? _audio;
  StreamController<Uint8List>? _output;
  bool _stopping = false;
  Future<void>? _cancelling;
  @override
  Future<bool> hasPermission({required bool request}) =>
      _recorder.hasPermission(request: request);
  @override
  Future<List<RaftCaptureDevice>> devices() async => [
    for (final d in await _recorder.listInputDevices())
      RaftCaptureDevice(d.id, d.label),
  ];
  @override
  Future<Stream<Uint8List>> start(String? deviceId) async {
    await _cancelling;
    await _states?.cancel();
    _states = null;
    _stopping = false;
    final stream = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        device: deviceId == null
            ? null
            : InputDevice(id: deviceId, label: deviceId),
        audioRouteChange: AudioRouteChangeMode.pause,
      ),
    );
    final output = StreamController<Uint8List>();
    _output = output;
    // ignore: raft_lints/avoid_unreleased_resource -- cancel detaches and cancels the subscription through a local snapshot.
    _audio = stream.listen(
      (data) {
        // Graceful stop must still deliver the recorder's drain tail.
        if (identical(_output, output) && !output.isClosed) output.add(data);
      },
      onError: (Object error, StackTrace stack) {
        if (!_stopping && identical(_output, output) && !output.isClosed) {
          output.addError(error, stack);
        }
      },
      onDone: () {
        if (identical(_output, output)) {
          final states = _states;
          _states = null;
          _audio = null;
          unawaited(states?.cancel());
        }
        unawaited(output.close());
      },
    );
    _states = _recorder.onStateChanged().listen((state) {
      if (!_stopping &&
          identical(_output, output) &&
          !output.isClosed &&
          state == RecordState.pause) {
        output.addError(
          StateError('Microphone route lost or recording interrupted'),
        );
        unawaited(cancel());
      }
    });
    return output.stream;
  }

  @override
  Future<void> stop() async {
    _stopping = true;
    try {
      await _recorder.stop();
    } finally {
      final states = _states;
      _states = null;
      await states?.cancel();
    }
  }

  @override
  Future<void> cancel() {
    if (_cancelling case final pending?) return pending;
    _stopping = true;
    final audio = _audio;
    final states = _states;
    final output = _output;
    _audio = null;
    _states = null;
    _output = null;
    if (audio == null && states == null && output == null) {
      return Future.value();
    }
    final done = Completer<void>();
    _cancelling = done.future;
    unawaited(() async {
      try {
        await audio?.cancel();
        await states?.cancel();
        await _created?.cancel();
        done.complete();
      } catch (error, stack) {
        done.completeError(error, stack);
      } finally {
        unawaited(output?.close());
        _cancelling = null;
      }
    }());
    return done.future;
  }

  @override
  Future<void> dispose() async {
    await cancel();
    try {
      await _created?.dispose();
    } on PlatformException {
      // The recorder never existed on the platform side (no plugin): nothing
      // to release, and a dispose must not throw into an unawaited caller.
    } on MissingPluginException {
      // Same, on platforms that throw it outside PlatformException.
    }
  }
}
