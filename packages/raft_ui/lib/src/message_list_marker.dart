import 'package:flutter/material.dart';

import 'panel_layout.dart' show raftTextMetricsCache;

abstract final class MessageListMarkerPrimitive {
  static const outsidePadding = 7.0;
  static Rect disc({
    required double indent,
    required double ascent,
    required double baseline,
  }) {
    final integerAscent = ascent.round();
    final twoThirds = integerAscent * 2 ~/ 3;
    final diameter = ((twoThirds + 1) ~/ 2).toDouble();
    return Rect.fromLTWH(
      indent - ascent * 2 / 3 - outsidePadding,
      baseline - integerAscent + (3 * (integerAscent - twoThirds) ~/ 2),
      diameter,
      diameter,
    );
  }
}

class RaftMarkdownListMarker extends StatelessWidget {
  const RaftMarkdownListMarker({
    super.key,
    required this.style,
    required this.indent,
    this.orderedIndex,
  });
  final TextStyle style;
  final double indent;
  final int? orderedIndex;

  @override
  Widget build(BuildContext context) {
    if (orderedIndex != null) {
      return Text(
        '${orderedIndex! + 1}.\u00A0',
        style: style,
        textAlign: TextAlign.right,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
      );
    }
    final metrics = _markerMetrics(
      style,
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
    );
    final rect = MessageListMarkerPrimitive.disc(
      indent: indent,
      ascent: metrics.unscaledAscent,
      baseline: metrics.baseline,
    );
    return Semantics(
      label: '•',
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _DiscPainter(
            rect,
            style.color ??
                DefaultTextStyle.of(context).style.color ??
                Colors.black,
          ),
          child: Opacity(opacity: 0, child: Text('•', style: style)),
        ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.rect, this.color);
  final Rect rect;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawOval(rect, Paint()..color = color);
  @override
  bool shouldRepaint(_DiscPainter oldDelegate) =>
      oldDelegate.rect != rect || oldDelegate.color != color;
}

final _markerMetricsCache =
    raftTextMetricsCache<(TextStyle, TextDirection, TextScaler), LineMetrics>();
LineMetrics _markerMetrics(
  TextStyle style,
  TextDirection direction,
  TextScaler scaler,
) => _markerMetricsCache.putIfAbsent((style, direction, scaler), () {
  final painter = TextPainter(
    text: TextSpan(text: 'M', style: style),
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final metrics = painter.computeLineMetrics().single;
  painter.dispose();
  return metrics;
});
