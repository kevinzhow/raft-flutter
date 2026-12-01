import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

enum RaftFontMetrics {
  spaceGrotesk(0.984, 0.292),
  spaceMono(1.120, 0.361);

  const RaftFontMetrics(this.ascent, this.descent);
  final double ascent, descent;
}

double raftBlinkBaseline(
  RaftFontMetrics font,
  double fontSize,
  double lineHeight,
) {
  var ascent = (font.ascent * fontSize).roundToDouble();
  var descent = (font.descent * fontSize).roundToDouble();
  if (descent < font.descent * fontSize && ascent > 1) {
    descent += 1;
    ascent -= 1;
  }
  return (lineHeight - (ascent + descent)) / 2 + ascent;
}

double raftFlutterBaseline(
  RaftFontMetrics font,
  double fontSize,
  double lineHeight,
) =>
    (lineHeight - (font.ascent + font.descent) * fontSize) / 2 +
    font.ascent * fontSize;

double raftBaselineShift(
  RaftFontMetrics font,
  double fontSize,
  double lineHeight,
) =>
    raftBlinkBaseline(font, fontSize, lineHeight) -
    raftFlutterBaseline(font, fontSize, lineHeight);

class RaftBaselineShift extends SingleChildRenderObjectWidget {
  const RaftBaselineShift({super.key, required this.dy, super.child});
  final double dy;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBaselineShift(dy);

  @override
  void updateRenderObject(BuildContext context, _RenderBaselineShift object) {
    object.dy = dy;
  }
}

class _RenderBaselineShift extends RenderProxyBox {
  _RenderBaselineShift(this._dy);
  double _dy;
  set dy(double value) {
    if (_dy == value) return;
    _dy = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child != null) context.paintChild(child, offset + Offset(0, _dy));
  }
}
