import 'dart:async';

import 'package:flutter/foundation.dart';

import 'video_frame_probe.dart';

class VideoFrameScheduler {
  VideoFrameScheduler({this.limit = 2});
  static final VideoFrameScheduler shared = VideoFrameScheduler();

  final int limit;
  final _queue = <VideoFrameJob<Object?>>[];
  int _running = 0;
  int get running => _running;
  int get queued => _queue.length;
  @visibleForTesting
  int peak = 0;

  VideoFrameJob<T> submit<T>(
    Future<T> Function(VideoFrameJob<T> job) run, {
    bool Function()? wanted,
  }) {
    final job = VideoFrameJob<T>._(this, run, wanted);
    _queue.add(job as VideoFrameJob<Object?>);
    _pump();
    return job;
  }

  void _pump() {
    while (_running < limit && _queue.isNotEmpty) {
      final job = _queue.removeLast();
      if (job._cancelled) continue;
      if (job._wanted != null && !job._wanted()) {
        job._cancel();
        continue;
      }
      if (++_running > peak) peak = _running;
      job._start().whenComplete(() {
        _running--;
        _pump();
      });
    }
  }
}

class VideoFrameJob<T> {
  VideoFrameJob._(this._owner, this._run, this._wanted) {
    _result.future.ignore();
  }
  final VideoFrameScheduler _owner;
  final Future<T> Function(VideoFrameJob<T> job) _run;
  final bool Function()? _wanted;
  final _result = Completer<T>();
  final _onCancel = <VoidCallback>[];
  bool _cancelled = false, _started = false;

  Future<T> get result => _result.future;
  bool get cancelled => _cancelled;
  bool get started => _started;
  void onCancel(VoidCallback callback) => _onCancel.add(callback);

  Future<void> _start() async {
    _started = true;
    try {
      final value = await _run(this);
      if (!_result.isCompleted) _result.complete(value);
    } on Object catch (error, trace) {
      if (!_result.isCompleted) _result.completeError(error, trace);
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancel();
    _owner._queue.remove(this);
    if (!_started) return;
    for (final cb in _onCancel) {
      try {
        cb();
      } on Object {
        // Best effort.
      }
    }
  }

  void _cancel() {
    _cancelled = true;
    if (!_result.isCompleted) {
      _result.completeError(
        const VideoFrameException(VideoFrameFailure.cancelled),
      );
    }
  }
}
