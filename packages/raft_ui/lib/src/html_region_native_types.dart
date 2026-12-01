import 'dart:typed_data';

import 'package:flutter/widgets.dart';

abstract interface class RaftHtmlNativeRegionController {
  Stream<RaftHtmlNativeRegionInput> get nativeRegionInputs;
  void updateNativeRegionOverlay(RaftHtmlNativeRegionOverlay frame);
}

enum RaftHtmlNativeRegionPhase { down, move, up, cancel, scroll }

@immutable
class RaftHtmlNativeRegionInput {
  const RaftHtmlNativeRegionInput({
    required this.generation,
    required this.sequence,
    required this.phase,
    required this.position,
    required this.viewport,
    this.delta = Offset.zero,
  });
  final int generation, sequence;
  final RaftHtmlNativeRegionPhase phase;
  final Offset position, delta;
  final Size viewport;
}

@immutable
class RaftHtmlNativeRegionMarker {
  const RaftHtmlNativeRegionMarker({
    required this.rect,
    required this.fill,
    required this.border,
    required this.strokeWidth,
    required this.radius,
    required this.dashed,
    required this.borderSegments,
    required this.progress,
  });
  final Rect rect;
  final Color fill, border;
  final double strokeWidth, radius, progress;
  final bool dashed;
  final List<Rect> borderSegments;
}

@immutable
class RaftHtmlNativeRegionHint {
  const RaftHtmlNativeRegionHint({
    required this.png,
    required this.logicalSize,
    required this.logicalOffset,
  });
  static const maximumBytes = 1024 * 1024;
  static const maximumPixels = 4 * 1024 * 1024;
  final Uint8List png;
  final Size logicalSize;
  final Offset logicalOffset;
}

@immutable
class RaftHtmlNativeRegionOverlay {
  const RaftHtmlNativeRegionOverlay({
    required this.generation,
    required this.sequence,
    required this.viewport,
    required this.captureEnabled,
    this.markers = const [],
    this.hint,
  });
  final int generation, sequence;
  final Size viewport;
  final bool captureEnabled;
  final List<RaftHtmlNativeRegionMarker> markers;
  final RaftHtmlNativeRegionHint? hint;
}
