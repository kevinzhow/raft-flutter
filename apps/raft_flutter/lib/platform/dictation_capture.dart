import 'dart:async';

import 'package:flutter/foundation.dart';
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
  final _recorder = AudioRecorder();
  StreamSubscription<RecordState>? _states;
  StreamSubscription<Uint8List>? _audio;
  StreamController<Uint8List>? _output;
  bool _stopping = false;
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
    _audio = stream.listen(
      output.add,
      onError: output.addError,
      onDone: () {
        unawaited(output.close());
      },
    );
    _states = _recorder.onStateChanged().listen((state) {
      if (!_stopping && state == RecordState.pause) {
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
    await _recorder.stop();
    await _states?.cancel();
    _states = null;
  }

  @override
  Future<void> cancel() async {
    _stopping = true;
    await _audio?.cancel();
    _audio = null;
    await _states?.cancel();
    _states = null;
    await _recorder.cancel();
    unawaited(_output?.close());
    _output = null;
  }

  @override
  Future<void> dispose() async {
    await _audio?.cancel();
    await _states?.cancel();
    await _recorder.dispose();
  }
}
