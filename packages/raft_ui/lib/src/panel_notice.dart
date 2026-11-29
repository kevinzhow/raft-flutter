import 'dart:math' as math;

import 'package:flutter/rendering.dart'
    show
        BoxConstraints,
        BoxHitTestEntry,
        BoxHitTestResult,
        BoxParentData,
        RenderShiftedBox;
import 'package:flutter/widgets.dart';

import 'recipe_surface.dart';
import 'recipes/panel_notice.g.dart';
import 'recipes/recipe_runtime.dart' show RaftRecipeStates;
import 'theme.dart';
import 'viewport_breakpoints.dart';

export 'recipes/panel_notice.g.dart' show RaftPanelNoticeRecipeStatus;

/// raft-ui `PanelNotice`: the strip directly under a panel header that says
/// something in this panel failed. It runs the full width of the panel, with no
/// radius and no hairline; its fill is the soft tint of [status], and a `line-seam`
/// closes it below.
///
/// [content] is one message of at most two lines (`PanelNoticeContent`:
/// semibold callout in the style it is handed). [actions] sit on the right,
/// centred on the first line (`PanelNoticeActions`): a small icon button or a
/// text button, and they never make the strip taller. [leading] is whatever
/// leads the copy.
///
/// The frozen Elegant and Brutal looks have no PanelNotice recipe; there the
/// strip is the soft tint with a `line-muted` rule and 20 x 8 padding the
/// panels always drew.
class RaftPanelNotice extends StatelessWidget {
  const RaftPanelNotice({
    super.key,
    required this.content,
    this.status = RaftPanelNoticeRecipeStatus.warning,
    this.leading,
    this.actions = const [],
  });

  final RaftPanelNoticeRecipeStatus status;
  final Widget? leading;

  /// Builds the message in [style], the text style of the strip's content.
  final Widget Function(BuildContext context, TextStyle style) content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final recipe = RaftPanelNoticeRecipe.resolve(
      status: status,
      states: RaftRecipeStates({
        if (t.dark) RaftRecipeStates.dark,
      }, raftBreakpointWidth(context)),
      tokens: tokens,
    );
    final style = recipe.root.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    // The first line grows with the text size, and the actions are centred on it.
    final lineHeight = MediaQuery.textScalerOf(context)
        .scale((style.fontSize ?? 14) * (style.height ?? 20 / 14));
    final gap = recipe.root.columnGap ?? 10;
    return Semantics(
      liveRegion: true,
      container: true,
      child: RaftRecipeBox(
        style: recipe.root,
        tokens: tokens,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leading != null) ...[leading!, SizedBox(width: gap)],
              Expanded(child: content(context, style)),
              if (actions.isNotEmpty) ...[
                SizedBox(width: gap),
                // `margin-block: -6px`: the actions are centred on the first
                // line and overflow it, so one 32px button adds no height.
                // Two that cannot fit beside the message take a second line of
                // their own instead, and then the strip does grow: the message
                // keeps [_minContentExtent] either way, so nothing is cut off
                // at a phone's width.
                _PanelNoticeActions(
                  lineHeight: lineHeight,
                  maxWidth: math.max(
                    0,
                    constraints.maxWidth - gap - _minContentExtent,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: recipe.actions.columnGap ?? 12,
                    runSpacing: recipe.actions.rowGap ?? 8,
                    children: actions,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// How much of the line the message keeps before the actions start wrapping:
/// roughly two short words, so the actions never squeeze it out of view.
const _minContentExtent = 96.0;

/// `margin-block: -6px` on `PanelNoticeActions`, as CSS means it: the actions
/// overhang the line by [_overhang] at the top and the bottom, so one 32px
/// button on a 20px line adds no height, and actions that wrap to a second run
/// do make the strip taller rather than painting over the text under it.
const _overhang = 6.0;

class _PanelNoticeActions extends SingleChildRenderObjectWidget {
  const _PanelNoticeActions({
    required this.lineHeight,
    required this.maxWidth,
    required Widget super.child,
  });

  final double lineHeight, maxWidth;

  @override
  _RenderPanelNoticeActions createRenderObject(BuildContext context) =>
      _RenderPanelNoticeActions(lineHeight: lineHeight, maxWidth: maxWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPanelNoticeActions renderObject,
  ) {
    renderObject
      ..lineHeight = lineHeight
      ..maxWidth = maxWidth;
  }
}

class _RenderPanelNoticeActions extends RenderShiftedBox {
  _RenderPanelNoticeActions({
    required double lineHeight,
    required double maxWidth,
  }) : _lineHeight = lineHeight,
       _maxWidth = maxWidth,
       super(null);

  double _lineHeight, _maxWidth;

  double get lineHeight => _lineHeight;
  set lineHeight(double value) {
    if (value == _lineHeight) return;
    _lineHeight = value;
    markNeedsLayout();
  }

  double get maxWidth => _maxWidth;
  set maxWidth(double value) {
    if (value == _maxWidth) return;
    _maxWidth = value;
    markNeedsLayout();
  }

  /// The actions overhang the reported box by [_overhang] at the top and the
  /// bottom, so a press on the painted button must land even though it is
  /// outside this box. Without this, the top and bottom six pixels of every
  /// action look pressable and are not.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size(0, _lineHeight));
      return;
    }
    child.layout(
      BoxConstraints(maxWidth: math.max(0, _maxWidth)),
      parentUsesSize: true,
    );
    final height = math.max(_lineHeight, child.size.height - _overhang * 2);
    size = constraints.constrain(Size(child.size.width, height));
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      (size.height - child.size.height) / 2,
    );
  }
}
