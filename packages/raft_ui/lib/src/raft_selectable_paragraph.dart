import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Wraps a [Text] inside a [SelectionArea] so its selection highlight paints
/// with uniform line height ([ui.BoxHeightStyle.max]) and bridges across
/// non-selectable inline layout spacers without altering copied plain text or
/// unselected styling.
///
/// Flutter's [RenderParagraph] hardcodes [ui.BoxHeightStyle.tight] for
/// selection painting and splits selectable fragments at every
/// [PlaceholderSpan]. This wrapper suppresses only the wrapped [Text]'s own
/// tight selection paint (leaving nested [WidgetSpan] children untouched) and
/// paints continuous, uniform-height selection rectangles behind the
/// paragraph's glyphs and above any ancestor [RaftUnderlines] backgrounds.
class RaftSelectableParagraph extends StatelessWidget {
  const RaftSelectableParagraph({super.key, required this.text});

  final Text text;

  @override
  Widget build(BuildContext context) {
    if (SelectionContainer.maybeOf(context) == null) return text;
    final selectionColor =
        text.selectionColor ??
        DefaultSelectionStyle.of(context).selectionColor ??
        DefaultSelectionStyle.defaultColor;
    final transparentText = text.textSpan != null
        ? Text.rich(
            text.textSpan!,
            key: text.key,
            style: text.style,
            strutStyle: text.strutStyle,
            textAlign: text.textAlign,
            textDirection: text.textDirection,
            locale: text.locale,
            softWrap: text.softWrap,
            overflow: text.overflow,
            textScaler: text.textScaler,
            maxLines: text.maxLines,
            semanticsLabel: text.semanticsLabel,
            semanticsIdentifier: text.semanticsIdentifier,
            textWidthBasis: text.textWidthBasis,
            textHeightBehavior: text.textHeightBehavior,
            selectionColor: Colors.transparent,
          )
        : Text(
            text.data!,
            key: text.key,
            style: text.style,
            strutStyle: text.strutStyle,
            textAlign: text.textAlign,
            textDirection: text.textDirection,
            locale: text.locale,
            softWrap: text.softWrap,
            overflow: text.overflow,
            textScaler: text.textScaler,
            maxLines: text.maxLines,
            semanticsLabel: text.semanticsLabel,
            semanticsIdentifier: text.semanticsIdentifier,
            textWidthBasis: text.textWidthBasis,
            textHeightBehavior: text.textHeightBehavior,
            selectionColor: Colors.transparent,
          );
    return _ContinuousSelectionPaint(
      selectionColor: selectionColor,
      child: transparentText,
    );
  }
}

class _ContinuousSelectionPaint extends SingleChildRenderObjectWidget {
  const _ContinuousSelectionPaint({
    required this.selectionColor,
    required super.child,
  });

  final Color selectionColor;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderContinuousSelectionPaint(selectionColor);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderContinuousSelectionPaint renderObject,
  ) {
    renderObject.selectionColor = selectionColor;
  }
}

class _RenderContinuousSelectionPaint extends RenderProxyBox {
  _RenderContinuousSelectionPaint(this._selectionColor);

  Color _selectionColor;

  set selectionColor(Color value) {
    if (value == _selectionColor) return;
    _selectionColor = value;
    markNeedsPaint();
  }

  RenderParagraph? _findParagraph(RenderObject? node) {
    var current = node;
    while (current != null) {
      if (current is RenderParagraph) return current;
      if (current is RenderObjectWithChildMixin<RenderBox>) {
        current = current.child;
        continue;
      }
      return null;
    }
    return null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final paragraph = _findParagraph(child);
    if (paragraph != null && paragraph.hasSize && _selectionColor.a > 0) {
      _paintSelection(context, offset, paragraph);
    }
    super.paint(context, offset);
  }

  void _paintSelection(
    PaintingContext context,
    Offset offset,
    RenderParagraph paragraph,
  ) {
    final registrar = paragraph.registrar;
    if (registrar is! MultiSelectableSelectionContainerDelegate) return;
    if (!registrar.value.hasSelection) return;

    final rawRanges = <(int start, int end)>[];
    final foreignSelectables = <Selectable>[];
    for (final selectable in registrar.selectables) {
      if (!paragraph.selectableBelongsToParagraph(selectable)) {
        foreignSelectables.add(selectable);
        continue;
      }
      final range = selectable.getSelection();
      if (range == null || range.startOffset == range.endOffset) continue;
      final start = math.min(range.startOffset, range.endOffset);
      final end = math.max(range.startOffset, range.endOffset);
      rawRanges.add((start, end));
    }
    if (rawRanges.isEmpty) return;

    rawRanges.sort((a, b) => a.$1.compareTo(b.$1));

    final merged = <(int start, int end)>[];
    String? plainText;
    List<Rect>? foreignRects;
    for (final (start, end) in rawRanges) {
      if (merged.isNotEmpty) {
        final (prevStart, prevEnd) = merged.last;
        plainText ??= paragraph.text.toPlainText(includeSemanticsLabels: false);
        if (_onlyPlaceholders(plainText, prevEnd, start)) {
          var blockedByForeign = false;
          if (foreignSelectables.isNotEmpty && prevEnd < start) {
            foreignRects ??= _foreignBoundsInParagraph(
              paragraph,
              foreignSelectables,
            );
            blockedByForeign = _overlapsAnyForeign(
              paragraph,
              prevEnd,
              start,
              foreignRects,
            );
          }
          if (!blockedByForeign) {
            merged[merged.length - 1] = (prevStart, math.max(prevEnd, end));
            continue;
          }
        }
      }
      merged.add((start, end));
    }

    final boxes = <Rect>[];
    for (final (start, end) in merged) {
      for (final box in paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
        boxHeightStyle: ui.BoxHeightStyle.max,
      )) {
        final rect = box.toRect();
        if (rect.width > 0) boxes.add(rect);
      }
    }
    if (boxes.isEmpty) return;

    final rects = _coalesceLineRects(boxes);
    if (rects.isEmpty) return;

    final origin =
        paragraph.localToGlobal(Offset.zero, ancestor: this) + offset;
    final clip = paragraph.overflow != TextOverflow.visible;
    if (clip) {
      context.canvas.save();
      context.canvas.clipRect(origin & paragraph.size);
    }
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = _selectionColor;
    for (final rect in rects) {
      context.canvas.drawRect(rect.shift(origin), paint);
    }
    if (clip) context.canvas.restore();
  }

  static List<Rect> _foreignBoundsInParagraph(
    RenderParagraph paragraph,
    List<Selectable> foreignSelectables,
  ) {
    final out = <Rect>[];
    for (final selectable in foreignSelectables) {
      final transform = selectable.getTransformTo(paragraph);
      for (final box in selectable.boundingBoxes) {
        if (box.isEmpty) continue;
        out.add(MatrixUtils.transformRect(transform, box));
      }
    }
    return out;
  }

  static bool _overlapsAnyForeign(
    RenderParagraph paragraph,
    int start,
    int end,
    List<Rect> foreignRects,
  ) {
    if (foreignRects.isEmpty) return false;
    final gapBoxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
      boxHeightStyle: ui.BoxHeightStyle.max,
    );
    for (final gapBox in gapBoxes) {
      final rect = gapBox.toRect();
      if (rect.width <= 0) continue;
      for (final foreign in foreignRects) {
        if (rect.overlaps(foreign)) return true;
      }
    }
    return false;
  }

  static bool _onlyPlaceholders(String plainText, int start, int end) {
    if (start > end || start < 0 || end > plainText.length) return false;
    for (var i = start; i < end; i++) {
      if (plainText.codeUnitAt(i) != PlaceholderSpan.placeholderCodeUnit) {
        return false;
      }
    }
    return true;
  }

  static List<Rect> _coalesceLineRects(List<Rect> boxes) {
    final lines = <List<Rect>>[];
    final zeroHeight = <Rect>[];
    for (final box in boxes) {
      if (box.height <= 0) {
        zeroHeight.add(box);
        continue;
      }
      List<Rect>? target;
      for (final line in lines) {
        final ref = line.first;
        final overlap =
            math.min(ref.bottom, box.bottom) - math.max(ref.top, box.top);
        final minHeight = math.min(ref.height, box.height);
        if (minHeight > 0 && overlap > minHeight * 0.5) {
          target = line;
          break;
        }
      }
      if (target != null) {
        target.add(box);
      } else {
        lines.add([box]);
      }
    }
    for (final box in zeroHeight) {
      for (final line in lines) {
        final ref = line.first;
        if (box.top >= ref.top - 1 && box.top <= ref.bottom + 1) {
          line.add(box);
          break;
        }
      }
    }

    final out = <Rect>[];
    for (final line in lines) {
      var lineTop = line.first.top;
      var lineBottom = line.first.bottom;
      for (var i = 1; i < line.length; i++) {
        if (line[i].height <= 0) continue;
        if (line[i].top < lineTop) lineTop = line[i].top;
        if (line[i].bottom > lineBottom) lineBottom = line[i].bottom;
      }
      line.sort((a, b) => a.left.compareTo(b.left));
      var segLeft = line.first.left;
      var segRight = line.first.right;
      for (var i = 1; i < line.length; i++) {
        final next = line[i];
        if (next.left <= segRight + 0.5) {
          if (next.right > segRight) segRight = next.right;
        } else {
          out.add(Rect.fromLTRB(segLeft, lineTop, segRight, lineBottom));
          segLeft = next.left;
          segRight = next.right;
        }
      }
      out.add(Rect.fromLTRB(segLeft, lineTop, segRight, lineBottom));
    }
    return out;
  }
}
