import 'package:flutter/material.dart';

import 'design_primitives.dart' show RaftInteractive;
import 'icons.dart';
import 'localization.dart';
import 'recipe_surface.dart';
import 'recipes/text_selection_toolbar.g.dart';
import 'theme.dart';

String raftFormatSelectedTextQuote(String text) => text
    .replaceAll(RegExp(r'\r\n?'), '\n')
    .replaceFirst(RegExp(r'\s+$'), '')
    .split('\n')
    .map((line) => line.trim().isNotEmpty ? '> $line' : '>')
    .join('\n');

bool raftHasQuotableSelection(String text) => text.trim().isNotEmpty;

String raftAppendQuoteToComposer(String existing, String quote) {
  final base = existing.replaceFirst(RegExp(r'\s*$'), '');
  return base.isEmpty ? '$quote\n\n' : '$base\n\n$quote\n\n';
}

class RaftSelectionShortcutScope extends InheritedWidget {
  const RaftSelectionShortcutScope({
    super.key,
    required this.onQuote,
    required super.child,
  });

  final ValueChanged<String> onQuote;

  static RaftSelectionShortcutScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RaftSelectionShortcutScope>();

  @override
  bool updateShouldNotify(RaftSelectionShortcutScope old) =>
      old.onQuote != onQuote;
}

class RaftSelectionShortcut {
  RaftSelectionShortcut({required this.onQuote});
  final ValueChanged<String> onQuote;

  String text = '';
}

class RaftSelectionShortcutBar extends StatelessWidget {
  const RaftSelectionShortcutBar({
    super.key,
    required this.anchors,
    required this.onQuote,
    required this.onCopy,
  });
  final TextSelectionToolbarAnchors anchors;
  final VoidCallback onQuote, onCopy;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final below = anchors.secondaryAnchor ?? anchors.primaryAnchor;
    return _raft(context, t, below);
  }
}

extension on RaftSelectionShortcutBar {
  Widget _raft(BuildContext context, RaftTokens t, Offset below) {
    final rt = t.recipeTokens;
    RaftTextSelectionToolbarRecipeStyle recipe({
      bool hovered = false,
      bool pressed = false,
      bool focusVisible = false,
    }) => RaftTextSelectionToolbarRecipe.resolve(
      states: t.recipeStates(
        hovered: hovered,
        pressed: pressed,
        focusVisible: focusVisible,
        responsive: true,
      ),
      tokens: rt,
    );
    final rest = recipe();
    final toolbarText = rest.toolbar.text(
      rt,
      base: DefaultTextStyle.of(context).style
          .copyWith(decoration: TextDecoration.none),
    );
    Widget item(Key key, String label, RaftGlyph glyph, VoidCallback onTap) =>
        RaftInteractive(
          key: key,
          onPressed: onTap,
          semanticLabel: label,
          builder: (_, state) {
            final s = recipe(
              hovered: state.hovered,
              pressed: state.pressed,
              focusVisible: state.focusVisible,
            ).button;
            final svg = s.target('& svg');
            return RaftRecipeBox(
              style: s,
              tokens: rt,
              applyText: false,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RaftIcon(
                    glyph,
                    size: svg?.width ?? 16,
                    color: svg?.color?.resolve(rt) ?? t.muted,
                  ),
                  SizedBox(width: s.columnGap ?? 6),
                  Text(label, style: s.text(rt, base: toolbarText)),
                ],
              ),
            );
          },
        );
    return TapRegion(
      groupId: SelectableRegion,
      child: Semantics(
        label: raftText(context, 'Selected text actions'),
        container: true,
        child: CustomSingleChildLayout(
          delegate: _ShortcutLayout(
            above:
                anchors.primaryAnchor -
                const Offset(0, RaftSelectionShortcutBar._gap),
            below: below + const Offset(0, RaftSelectionShortcutBar._gap),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: DefaultTextStyle(
              style: toolbarText,
              child: RaftRecipeBox(
                key: const Key('selection-shortcut-frame'),
                style: rest.toolbar,
                tokens: rt,
                applyText: false,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    item(
                      const Key('selection-shortcut-quote'),
                      raftText(context, 'Quote'),
                      RaftGlyph.textQuote,
                      onQuote,
                    ),
                    SizedBox(width: rest.toolbar.columnGap ?? 4),
                    RaftRecipeBox(
                      key: const Key('selection-shortcut-separator'),
                      style: rest.separator,
                      tokens: rt,
                      width: rest.separator.width ?? 1,
                      height: rest.separator.height ?? 20,
                    ),
                    SizedBox(width: rest.toolbar.columnGap ?? 4),
                    item(
                      const Key('selection-shortcut-copy'),
                      raftText(context, 'Copy'),
                      RaftGlyph.copy,
                      onCopy,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutLayout extends SingleChildLayoutDelegate {
  const _ShortcutLayout({required this.above, required this.below});
  final Offset above, below;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (above.dx - childSize.width / 2).clamp(
      8.0,
      (size.width - childSize.width - 8).clamp(8.0, double.infinity),
    );
    final aboveY = above.dy - childSize.height;
    final y = aboveY >= 8 ? aboveY : below.dy;
    return Offset(
      x,
      y.clamp(
        8.0,
        (size.height - childSize.height - 8).clamp(8.0, double.infinity),
      ),
    );
  }

  @override
  bool shouldRelayout(_ShortcutLayout old) =>
      old.above != above || old.below != below;
}

const raftSelectionShortcutDelay = Duration(milliseconds: 100);
