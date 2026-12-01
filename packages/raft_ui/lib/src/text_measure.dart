import 'package:flutter/widgets.dart';

double raftTextWidth(
  InlineSpan span, {
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
  int? maxLines,
}) {
  final painter = TextPainter(
    text: span,
    textDirection: textDirection,
    textScaler: textScaler,
    maxLines: maxLines,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
