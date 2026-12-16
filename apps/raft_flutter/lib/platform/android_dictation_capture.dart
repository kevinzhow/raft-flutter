import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart';

/// The Android microphone used by one composer. Audio stays in memory as
/// mono PCM16LE at 16 kHz, in at most 100 ms per frame.
final class AndroidDictationCapture implements RaftDictationCapture {
  static const _channel = MethodChannel('app.raft/dictation-capture');

  static bool get supportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  _AndroidDictationRecording? _recording;
  bool _starting = false;

  /// Checks for a compatible microphone without opening it or asking access.
  @override
  Future<bool> isAvailable() => _check('available');

  /// Call from a user action before starting dictation. This opens no recorder.
  @override
  Future<bool> requestPermission() => _check('requestPermission');

  Future<bool> _check(String method) async {
    if (!supportedPlatform) return false;
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Starts and transfers ownership of the microphone to the stream listener.
  /// Cancel the subscription to release it without emitting trailing samples.
  @override
  Future<Stream<Uint8List>> capture() async {
    if (!supportedPlatform || _starting || _recording != null) {
      throw StateError('The Android microphone cannot be opened.');
    }
    _starting = true;
    try {
      final id = await _channel.invokeMethod<String>('start');
      if (id == null) throw StateError('Android returned no recording handle.');
      final recording = _AndroidDictationRecording(id, _channel, () {
        _recording = null;
      });
      _recording = recording;
      return recording.stream;
    } finally {
      _starting = false;
    }
  }

  @override
  Future<void> dispose() async => await _recording?._cancel();

  /// Releases the microphone after delivering a pending frame and its tail.
  @override
  Future<void> flush() async => await _recording?.flush();
}

final class _AndroidDictationRecording {
  _AndroidDictationRecording(this._id, this._channel, this._onClosed);

  final String _id;
  final MethodChannel _channel;
  final void Function() _onClosed;
  late final _frames = StreamController<Uint8List>(
    sync: true,
    onListen: _startReads,
    onResume: _startReads,
    onCancel: _cancel,
  );
  Future<void>? _reading, _stopping;
  bool _cancelled = false;

  Stream<Uint8List> get stream => _frames.stream;

  void _startReads() {
    if (_reading == null && _stopping == null) _reading = _readFrames();
  }

  Future<void> _readFrames() async {
    try {
      // One frame can arrive while the listener is paused. Do not start the
      // next platform read until the existing frame has been consumed.
      while (!_frames.isPaused && _stopping == null) {
        final bytes = await _channel.invokeMethod<Uint8List>('read', _id);
        if (!_cancelled) _add(bytes);
      }
    } catch (error, stack) {
      if (!_cancelled) {
        _frames.addError(error, stack);
        unawaited(_cancel());
      }
    } finally {
      _reading = null;
    }
  }

  void _add(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return;
    if (bytes.length.isOdd || bytes.length > 3200) {
      throw const FormatException(
        'Android returned an invalid dictation frame.',
      );
    }
    _frames.add(bytes);
  }

  Future<void> flush() => _stopping ??= _stop(emitTail: true);

  Future<void> _cancel() {
    _cancelled = true;
    return _stopping ??= _stop(emitTail: false);
  }

  Future<void> _stop({required bool emitTail}) async {
    try {
      if (emitTail) {
        final tail = await _channel.invokeMethod<Uint8List>('flush', _id);
        await _reading;
        if (!_cancelled) _add(tail);
      } else {
        await _channel.invokeMethod<void>('cancel', _id);
      }
    } catch (error, stack) {
      if (!_cancelled) _frames.addError(error, stack);
    } finally {
      await _reading;
      _onClosed();
      unawaited(_frames.close());
    }
  }
}
