import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';

import 'design_primitives.dart';
import 'list_items.dart';
import 'icons.dart';
import 'quick_reaction_picker.dart';
import 'recipe_surface.dart';
import 'popover_surface.dart';
import 'recipes/context_menu.g.dart';
import 'recipes/token_binding.dart';
import 'theme.dart';

/// One Web `MenuItem` row (packages/web/src/components/ui/MenuItem.tsx) in the
/// MessageItem context menu.
@immutable
class RaftMessageContextMenuItem {
  const RaftMessageContextMenuItem({
    required this.label,
    required this.icon,
    this.onPressed,
    this.key,
    this.focusNode,
    this.hint,
  });
  final String label;
  final Widget icon;

  /// Trailing `ContextMenuShortcut`: how else to do this ("⌘ Click").
  final String? hint;
  final VoidCallback? onPressed;
  final Key? key;
  final FocusNode? focusNode;
}

/// Web MessageItem.tsx context menu (`ContextMenuPopup role=menu`), shared by
/// desktop right-click and mobile long-press: an optional quick-reaction row,
/// then [sections] separated by `ContextMenuDivider` (`ContextMenuSeparator`).
class RaftMessageContextMenu extends StatelessWidget {
  const RaftMessageContextMenu({
    super.key,
    required this.sections,
    this.onReact,
    this.reactionLabel,
    this.onDismiss,
    this.width,
  });

  /// Item groups; empty groups are skipped, a divider sits between groups.
  final List<List<RaftMessageContextMenuItem>> sections;

  /// Quick reaction row (`!isSystem && canReact`); null hides the row.
  final ValueChanged<String>? onReact;
  final String Function(String emoji)? reactionLabel;
  final VoidCallback? onDismiss;

  /// An authored CSS width, bounded below by the context-menu recipe.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final resolver = RaftRecipeTokens(t);
    final s = RaftContextMenuRecipe.resolve(
      states: t.recipeStates(responsive: true),
      tokens: resolver,
    );
    final content = s.content;
    final separator = s.separator;
    Widget divider() {
      final width = separator.borderWidth.top;
      final m = separator.margin;
      final color = width > 0
          ? separator
                .borderColorOf('top')
                ?.resolve(resolver, currentColor: t.strong)
          : separator.backgroundColor?.resolve(resolver);
      // Elegant `-mx-1 my-1 h-px bg-line-hairline` bleeds into the popup's
      // p-1 padding; brutal is `border-t-2 border-black` with no margin.
      return Padding(
        padding: EdgeInsets.only(top: m.top, bottom: m.bottom),
        child: CustomPaint(
          size: Size(0, width > 0 ? width : (separator.height ?? 1)),
          painter: _SeparatorPainter(
            color ?? t.strong,
            left: m.left,
            right: m.right,
          ),
        ),
      );
    }

    final groups = sections.where((g) => g.isNotEmpty).toList();
    final children = <Widget>[
      if (onReact != null)
        _QuickReactionRow(onReact: onReact!, label: reactionLabel),
      if (onReact != null &&
          groups.isNotEmpty &&
          t.option('messageMenu.reactionDivider', or: 'hidden') == 'shown')
        divider(),
      for (var i = 0; i < groups.length; i++) ...[
        if (i > 0) divider(),
        for (final item in groups[i])
          RaftMenuButtonItem(
            key: item.key,
            focusNode: item.focusNode,
            label: item.label,
            icon: SizedBox.square(
              // MenuItem.tsx v1.24: the first icon is 16.
              dimension: 16,
              child: item.icon,
            ),
            trailing: item.hint == null
                ? null
                : RaftRecipeBox(
                    style: s.shortcut,
                    tokens: resolver,
                    child: Text(item.hint!),
                  ),
            onPressed: item.onPressed,
          ),
      ],
    ];
    final gap = content.rowGap ?? 0;
    final minWidth = t.size(
      'size.menuPopupMin',
      fallback: content.minWidth ?? 192,
    );
    final requestedWidth = width;
    final fixedWidth = requestedWidth == null
        ? null
        : math.max(requestedWidth, minWidth);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            onDismiss?.call(),
      },
      child: FocusTraversalGroup(
        policy: ReadingOrderTraversalPolicy(),
        child: Semantics(
          role: SemanticsRole.menu,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: fixedWidth ?? minWidth,
              maxWidth: fixedWidth ?? double.infinity,
            ),
            child: IntrinsicWidth(
              child: RaftPopoverSurface(
                key: const ValueKey('raft-message-context-menu'),
                surfaceStyle: content,
                // `maxHeight: calc(100dvh - 16px); overflowY: auto`.
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < children.length; i++) ...[
                        if (i > 0 && gap > 0) SizedBox(height: gap),
                        children[i],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `flex h-9 items-center gap-1 bg-layer-panel px-2 theme-brutal:bg-white`
/// with seven `size-7 rounded` buttons holding 18px ReactionGlyphs.
class _QuickReactionRow extends StatelessWidget {
  const _QuickReactionRow({required this.onReact, this.label});
  final ValueChanged<String> onReact;
  final String Function(String emoji)? label;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftQuickReactionRecipe(t);
    return Container(
      key: const ValueKey('message-menu-reaction-quick-row'),
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      color: t.colors['layer-panel'],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < raftQuickReactions.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            RaftControl(
              key: ValueKey('message-menu-react-${raftQuickReactions[i]}'),
              recipe: recipe,
              onPressed: () => onReact(raftQuickReactions[i]),
              semanticLabel: label?.call(raftQuickReactions[i]),
              tooltip: label?.call(raftQuickReactions[i]),
              minimumTargetSize: 28,
              visualHeight: 28,
              visualWidth: 28,
              padding: EdgeInsets.zero,
              child: RaftReactionGlyph(raftQuickReactions[i], size: 18),
            ),
          ],
        ],
      ),
    );
  }
}

/// Web `placeFloatingOverlay` axis rule (ui/floatingOverlayPosition.ts):
/// open toward the end when it fits, else flip before the anchor, else clamp.
double raftPlaceOverlayAxis({
  required double anchor,
  required double size,
  required double viewportSize,
  double padding = 8,
}) {
  final min = padding;
  final max = viewportSize - size - padding;
  double clamp(double v) => math.min(math.max(v, min), math.max(min, max));
  if (anchor + size <= viewportSize - padding) return clamp(anchor);
  if (anchor - size >= min) return anchor - size;
  return clamp(anchor);
}

/// Opens [menu] as the MessageItem context-menu portal at [anchor] (global):
/// a transparent dismiss backdrop, then the popup placed by the measured
/// `useFloatingOverlayPosition` rule with an 8px viewport margin.
/// [placementSize] matches call sites that place a menu using an estimate
/// before CSS applies the popup's minimum width and content height.
Future<T?> showRaftMessageContextMenu<T>({
  required BuildContext context,
  required Offset anchor,
  required Widget Function(BuildContext context) builder,
  Size? placementSize,
  bool shiftInsideViewport = false,
}) {
  return Navigator.of(context).push<T>(
    // ignore: raft_lints/avoid_window_cover_route -- web-modal: packages/web/src/components/message/MessageItem.tsx:4779 (context menu over a full-window DismissBackdrop)
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (routeContext, _, _) => CustomSingleChildLayout(
        delegate: _RaftContextMenuLayout(
          anchor,
          placementSize,
          shiftInsideViewport,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: builder(routeContext),
        ),
      ),
    ),
  );
}

class _RaftContextMenuLayout extends SingleChildLayoutDelegate {
  const _RaftContextMenuLayout(
    this.anchor,
    this.placementSize,
    this.shiftInsideViewport,
  );
  final Offset anchor;
  final Size? placementSize;
  final bool shiftInsideViewport;

  static const _margin = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(
          math.max(0, constraints.maxWidth - _margin * 2),
          math.max(0, constraints.maxHeight - _margin * 2),
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final placement = placementSize ?? childSize;
    double axis(double point, double estimate, double viewport) {
      final extent = math.min(estimate, math.max(0.0, viewport - _margin * 2));
      return shiftInsideViewport
          ? point.clamp(_margin, math.max(_margin, viewport - extent - _margin))
          : raftPlaceOverlayAxis(
              anchor: point,
              size: extent,
              viewportSize: viewport,
              padding: _margin,
            );
    }

    return Offset(
      axis(anchor.dx, placement.width, size.width),
      axis(anchor.dy, placement.height, size.height),
    );
  }

  @override
  bool shouldRelayout(_RaftContextMenuLayout old) =>
      old.anchor != anchor ||
      old.placementSize != placementSize ||
      old.shiftInsideViewport != shiftInsideViewport;
}

/// Convenience: a lucide icon for a menu row, 16px (MenuItem.tsx v1.24).
Widget raftMessageMenuIcon(RaftGlyph glyph) => Builder(
  builder: (context) =>
      RaftIcon(glyph, size: 16, color: IconTheme.of(context).color),
);

class _SeparatorPainter extends CustomPainter {
  const _SeparatorPainter(this.color, {this.left = 0, this.right = 0});
  final Color color;
  final double left, right;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(left, 0, size.width - right, size.height),
    Paint()..color = color,
  );
  @override
  bool shouldRepaint(_SeparatorPainter old) =>
      old.color != color || old.left != left || old.right != right;
}
