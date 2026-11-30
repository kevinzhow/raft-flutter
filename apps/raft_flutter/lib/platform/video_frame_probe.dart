import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'video_frame_probe_mpv.dart';

@immutable
class VideoFrameInfo {
  const VideoFrameInfo({
    required this.width,
    required this.height,
    this.rotation = 0,
    this.duration = Duration.zero,
    this.jpeg,
  });
  final int width, height, rotation;
  final Duration duration;
  final Uint8List? jpeg;
  bool get valid => width > 0 && height > 0;
}

@immutable
class VideoShape {
  const VideoShape({
    required this.width,
    required this.height,
    this.rotation = 0,
    this.duration = Duration.zero,
  });

  factory VideoShape.of(VideoFrameInfo info) => VideoShape(
    width: info.width,
    height: info.height,
    rotation: info.rotation,
    duration: info.duration,
  );

  final int width, height, rotation;
  final Duration duration;
  double get aspect => width / height;
  bool get valid => width > 0 && height > 0;

  Uint8List toBytes() => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'w': width,
        'h': height,
        'r': rotation,
        'd': duration.inMilliseconds,
      }),
    ),
  );

  static VideoShape? fromBytes(Uint8List bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map) return null;
      final w = json['w'], h = json['h'];
      if (w is! int || h is! int || w <= 0 || h <= 0) return null;
      final r = json['r'], d = json['d'];
      return VideoShape(
        width: w,
        height: h,
        rotation: r is int ? r : 0,
        // ds-allow: the length of the video, not a motion duration
        duration: Duration(milliseconds: d is int && d > 0 ? d : 0),
      );
    } on Object {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is VideoShape &&
      width == other.width &&
      height == other.height &&
      rotation == other.rotation &&
      duration == other.duration;
  @override
  int get hashCode => Object.hash(width, height, rotation, duration);
}

enum VideoFrameFailure { expired, cancelled, failed }

class VideoFrameException implements Exception {
  const VideoFrameException(this.kind, [this.message]);
  final VideoFrameFailure kind;
  final String? message;
  @override
  String toString() =>
      'VideoFrameException($kind${message == null ? '' : ': $message'})';
}

abstract interface class VideoFrameProbe {
  Future<VideoFrameInfo> probe({
    required String id,
    required Uri url,
    Map<String, String> headers = const {},
    int maxEdge = 640,
    Duration timeout = const Duration(seconds: 20),
    int maxBytes = 16 * 1024 * 1024,
  });

  Future<void> cancel(String id);

  static VideoFrameProbe? get platform {
    if (debugOverride != null) return debugOverride!();
    if (kIsWeb) return null;
    return _platform ??= switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => const ChannelVideoFrameProbe(),
      TargetPlatform.windows || TargetPlatform.linux => MpvVideoFrameProbe(),
      TargetPlatform.fuchsia => null,
    };
  }

  static VideoFrameProbe? _platform;
  @visibleForTesting
  static VideoFrameProbe? Function()? debugOverride;
}

class ChannelVideoFrameProbe implements VideoFrameProbe {
  const ChannelVideoFrameProbe();
  static const channel = MethodChannel('app.raft/video-frame');

  @override
  Future<VideoFrameInfo> probe({
    required String id,
    required Uri url,
    Map<String, String> headers = const {},
    int maxEdge = 640,
    Duration timeout = const Duration(seconds: 20),
    int maxBytes = 16 * 1024 * 1024,
  }) async {
    try {
      final res = await channel.invokeMapMethod<String, Object?>('probe', {
        'id': id,
        'url': url.toString(),
        'headers': headers,
        'maxEdge': maxEdge,
        'timeoutMs': timeout.inMilliseconds,
        'maxBytes': maxBytes,
      });
      final w = (res?['width'] as num?)?.toInt() ?? 0;
      final h = (res?['height'] as num?)?.toInt() ?? 0;
      if (res == null || w <= 0 || h <= 0) {
        throw const VideoFrameException(VideoFrameFailure.failed, 'no size');
      }
      return VideoFrameInfo(
        width: w,
        height: h,
        rotation: (res['rotation'] as num?)?.toInt() ?? 0,
        // ds-allow: the length of the video, not a motion duration
        duration: Duration(
          milliseconds: (res['durationMs'] as num?)?.toInt() ?? 0,
        ),
        jpeg: res['jpeg'] as Uint8List?,
      );
    } on PlatformException catch (error) {
      throw VideoFrameException(switch (error.code) {
        'expired' => VideoFrameFailure.expired,
        'cancelled' => VideoFrameFailure.cancelled,
        _ => VideoFrameFailure.failed,
      }, error.code);
    } on MissingPluginException {
      throw const VideoFrameException(VideoFrameFailure.failed, 'unsupported');
    }
  }

  @override
  Future<void> cancel(String id) async {
    try {
      await channel.invokeMethod<void>('cancel', {'id': id});
    } on PlatformException {
      // Best effort.
    } on MissingPluginException {
      // Best effort.
    }
  }
}
