import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SystemGestureExclusion {
  SystemGestureExclusion({MethodChannel? channel, bool? supported})
    : _channel = channel ?? const MethodChannel('app.raft/gesture-exclusion'),
      supported = supported ?? (!kIsWeb && Platform.isAndroid);

  static SystemGestureExclusion instance = SystemGestureExclusion();

  static const double maxHeight = 200;

  final MethodChannel _channel;
  final bool supported;

  List<Rect> current = const [];

  static Rect clip(Rect area) => Rect.fromLTWH(
    area.left,
    area.top,
    area.width,
    math.min(area.height, maxHeight),
  );

  Future<void> set(List<Rect> rects, {required double devicePixelRatio}) async {
    if (listEquals(rects, current)) return;
    current = List.of(rects);
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('set', {
        'ratio': devicePixelRatio,
        'rects': [
          for (final r in rects) [r.left, r.top, r.right, r.bottom],
        ],
      });
    } on PlatformException {
      // Ignore platform channel rejection.
    } on MissingPluginException {
      // Ignore when native channel is unavailable.
    }
  }

  Future<void> clear() async {
    if (current.isEmpty) return;
    current = const [];
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('clear');
    } on PlatformException {
      // Ignore platform channel rejection.
    } on MissingPluginException {
      // Ignore when native channel is unavailable.
    }
  }
}
