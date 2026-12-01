import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'recipes/recipe_runtime.dart' show RaftSlotStyle;

class RaftBannerActionSlot extends StatelessWidget {
  const RaftBannerActionSlot({
    super.key,
    required this.style,
    required this.children,
    this.inline = false,
  });

  final RaftSlotStyle style;
  final List<Widget> children;
  final bool inline;

  @override
  Widget build(BuildContext context) => Padding(
    padding: inline ? style.margin.copyWith(top: 0, bottom: 0) : style.margin,
    child: Wrap(
      alignment: WrapAlignment.end,
      spacing: style.columnGap ?? 0,
      runSpacing: style.rowGap ?? 0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    ),
  );
}

class RaftBannerBody extends MultiChildRenderObjectWidget {
  const RaftBannerBody({
    super.key,
    required this.besideAllowed,
    required this.gap,
    required this.belowGap,
    required super.children,
  });

  final bool besideAllowed;
  final double gap, belowGap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBannerBody(
    besideAllowed: besideAllowed,
    gap: gap,
    belowGap: belowGap,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderBannerBody render) {
    render
      ..besideAllowed = besideAllowed
      ..gap = gap
      ..belowGap = belowGap;
  }
}

class _BodyParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderBannerBody extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BodyParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BodyParentData> {
  _RenderBannerBody({
    required bool besideAllowed,
    required double gap,
    required double belowGap,
  }) : _besideAllowed = besideAllowed,
       _gap = gap,
       _belowGap = belowGap;

  bool _besideAllowed;
  double _gap, _belowGap;
  set besideAllowed(bool v) {
    if (v == _besideAllowed) return;
    _besideAllowed = v;
    markNeedsLayout();
  }

  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  set belowGap(double v) {
    if (v == _belowGap) return;
    _belowGap = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BodyParentData) {
      child.parentData = _BodyParentData();
    }
  }

  RenderBox get _text => firstChild!;
  RenderBox get _action => lastChild!;

  @override
  double computeMinIntrinsicWidth(double height) =>
      _text.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _text.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _text.getMinIntrinsicHeight(width) +
      _belowGap +
      _action.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() {
    size = _layout(constraints, dry: false);
  }

  bool _isBeside(double width, Size actionSize) =>
      _besideAllowed &&
      width.isFinite &&
      _text.getMaxIntrinsicWidth(double.infinity) +
              _gap +
              actionSize.width +
              1 <=
          width;

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final width = constraints.maxWidth;
    final loose = BoxConstraints(maxWidth: width);
    final natural = _action.getDryLayout(loose);
    if (_isBeside(width, natural)) {
      final textWidth = width - _gap - natural.width;
      final textBox = BoxConstraints.tightFor(width: textWidth);
      if (dry) {
        return constraints.constrain(
          Size(width, _text.getDryLayout(textBox).height),
        );
      }
      _text.layout(textBox, parentUsesSize: true);
      _action.layout(loose, parentUsesSize: true);
      _at(_text, Offset.zero);
      _at(
        _action,
        Offset(
          width - _action.size.width,
          (_text.size.height - _action.size.height) / 2,
        ),
      );
      return constraints.constrain(Size(width, _text.size.height));
    }
    final textBox = BoxConstraints(
      minWidth: width.isFinite ? width : 0,
      maxWidth: width,
    );
    final below = BoxConstraints(
      minWidth: width.isFinite ? width : 0,
      maxWidth: width,
    );
    if (dry) {
      final text = _text.getDryLayout(textBox);
      return constraints.constrain(
        Size(
          width.isFinite ? width : text.width,
          text.height + _belowGap + _action.getDryLayout(below).height,
        ),
      );
    }
    _text.layout(textBox, parentUsesSize: true);
    _action.layout(below, parentUsesSize: true);
    _at(_text, Offset.zero);
    _at(_action, Offset(0, _text.size.height + _belowGap));
    return constraints.constrain(
      Size(
        width.isFinite ? width : math.max(_text.size.width, _action.size.width),
        _text.size.height + _belowGap + _action.size.height,
      ),
    );
  }

  void _at(RenderBox child, Offset offset) =>
      (child.parentData! as _BodyParentData).offset = offset;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _text.getDistanceToActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hitTestChildren(result, position: position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return super.hitTest(result, position: position);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

class RaftOverhang extends SingleChildRenderObjectWidget {
  const RaftOverhang({
    super.key,
    required this.width,
    required this.height,
    required super.child,
  });

  final double width, height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOverhang(width, height);

  @override
  void updateRenderObject(BuildContext context, _RenderOverhang render) {
    render
      ..width = width
      ..height = height;
  }
}

class _RenderOverhang extends RenderShiftedBox {
  _RenderOverhang(this._width, this._height) : super(null);
  double _width, _height;
  set width(double v) {
    if (v == _width) return;
    _width = v;
    markNeedsLayout();
  }

  set height(double v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(_width, _height));

  @override
  void performLayout() {
    size = constraints.constrain(Size(_width, _height));
    final child = this.child;
    if (child == null) return;
    child.layout(const BoxConstraints(), parentUsesSize: true);
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      (size.height - child.size.height) / 2,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hitTestChildren(result, position: position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}
