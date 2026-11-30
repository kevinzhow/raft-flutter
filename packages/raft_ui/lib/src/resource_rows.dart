import 'package:flutter/material.dart';

import '../recipes.dart';
import 'design_primitives.dart';
import 'flex_shrink_row.dart';
import 'icons.dart';
import 'inline_badge_editor.dart';
import 'localization.dart';
import 'mobile_page_header.dart';
import 'raft/badge.dart';
import 'raft/button.dart';
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'search_result_surface.dart' show RaftTaskFilterButton;
import 'text_scaling.dart' show RaftScaled;
import 'theme.dart';

class RaftSavedItemMeta extends StatelessWidget {
  const RaftSavedItemMeta({
    super.key,
    required this.channelLabel,
    required this.time,
    this.thread = false,
    this.sender = '',
    this.avatar,
  });
  final String channelLabel, time, sender;
  final bool thread;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final muted = t.ui.foregroundHint;
    TextStyle meta(Color color) => RaftTypography.body(
      t,
      size: 12,
      line: 16,
      weight: FontWeight.w500,
      color: color,
    );
    return RaftFlexShrinkRow(
      truncating: true,
      fixed: {
        if (thread) 1,
        1 + (thread ? 1 : 0) + (sender.isNotEmpty ? 1 : 0),
      },
      gap: 8,
      children: [
        Text(
          channelLabel,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: meta(muted),
        ),
        if (thread)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              RaftIcon(RaftGlyph.thread, size: 12, color: muted),
              Flexible(
                child: Text(raftText(context, 'Thread'), style: meta(muted)),
              ),
            ],
          ),
        if (sender.isNotEmpty)
          RaftFlexShrinkRow(
            gap: 4,
            truncating: true,
            fixed: avatar != null ? const {0} : const {},
            children: [
              ?avatar,
              Text(
                sender,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: meta(t.colors['foreground-strong']!)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        Text(
          time,
          maxLines: 1,
          softWrap: false,
          style: RaftTypography.mono(t, size: 12, line: 16, color: muted),
        ),
      ],
    );
  }
}

class RaftSavedToggle extends StatelessWidget {
  const RaftSavedToggle({super.key, required this.onPressed, this.label});
  final VoidCallback onPressed;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: true,
    child: RaftButton(
      label: '',
      glyph: RaftGlyph.bookmarkMinus,
      semanticLabel: raftText(context, label ?? 'Remove Saved Message'),
      uiVariant: RaftButtonVariant.ghost,
      uiSize:
          MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint
          ? RaftButtonSize.iconLg
          : RaftButtonSize.iconMd,
      onPressed: onPressed,
    ),
  );
}

class RaftInfiniteScrollSentinel extends StatelessWidget {
  const RaftInfiniteScrollSentinel({super.key, required this.loading});
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(vertical: 12),
      alignment: Alignment.center,
      child: loading
          ? Text(
              raftText(context, 'Loading'),
              style: RaftTypography.body(
                t,
                size: 12,
                line: 16,
                weight: FontWeight.w700,
                color: t.colors['foreground-muted'],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class RaftNewTaskButton extends StatelessWidget {
  const RaftNewTaskButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: raftText(context, 'New task'),
    button: true,
    excludeSemantics: true,
    child: RaftTaskFilterButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const RaftIcon(RaftGlyph.plus, size: 12),
          Text(raftText(context, 'New task')),
        ],
      ),
    ),
  );
}

class RaftResourceBadge extends StatelessWidget {
  const RaftResourceBadge({
    super.key,
    required this.label,
    this.variant = RaftBadgeRecipeVariant.default_,
    this.appearance = RaftBadgeRecipeAppearance.solid,
    this.glyph,
  });
  final String label;
  final RaftBadgeRecipeVariant variant;
  final RaftBadgeRecipeAppearance appearance;
  final RaftGlyph? glyph;

  @override
  Widget build(BuildContext context) => RaftBadge(
    label: label,
    variant: variant,
    appearance: appearance,
    glyph: glyph,
  );
}

class RaftPanelBackAction extends StatelessWidget {
  const RaftPanelBackAction({super.key, this.onPressed, this.label = 'Back'});
  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width <
        RaftLayoutMetrics.desktopBreakpoint) {
      return RaftMobileBackButton(
        onPressed: onPressed,
        tooltip: raftText(context, label),
      );
    }
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    return RaftTouchTargetExpander(
      minSize: const Size.square(RaftMetrics.touchTarget),
      child: RaftInteractive(
        semanticLabel: raftText(context, label),
        onPressed: onPressed,
        builder: (context, state) {
          final base = RaftPanelActionRecipe.resolve(
            tokens: rt,
            states: t.recipeStates(
              hovered: state.hovered,
              pressed: state.pressed,
              focusVisible: state.focusVisible,
              disabled: !state.enabled,
            ),
          ).base;
          return RaftRecipeBox(
            style: base,
            tokens: rt,
            child: RaftIcon(
              RaftGlyph.arrowLeft,
              size: base.target('& > svg')?.width ?? 14,
            ),
          );
        },
      ),
    );
  }
}

abstract final class RaftResourceMetrics {
  static const double documentLineHeight = 1.5;
  static const double gap2 = 8;
  static const double gap1_5 = 6;
  static const double gap2_5 = 10;
  static const EdgeInsets searchResultsInset = EdgeInsets.all(16);
  static const EdgeInsets activityListInset = EdgeInsets.all(16);
  static const EdgeInsets searchSummaryInset = EdgeInsets.symmetric(
    horizontal: 4,
  );
  static const double activityToolbarHeight = 54;
  static const BoxConstraints activityToolbarConstraints = BoxConstraints(
    minHeight: activityToolbarHeight,
  );
  static const double activityToolbarGap = 12;
  static const double activityToolbarActionHeight = 32;
  static const EdgeInsets activityToolbarActionInset = EdgeInsets.symmetric(
    horizontal: 8,
  );
  static const TextStyle activityToolbarActionLabel = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
  );
  static const EdgeInsets elegantMobileHeaderInset = EdgeInsets.only(
    left: 20,
    right: 14,
  );
  static const double elegantHeaderGap = 8;
  static const double elegantHeaderMetaGap = 4;
  static const EdgeInsets activityToolbarInset = EdgeInsets.symmetric(
    horizontal: 16,
  );
}

class RaftResourceMarkReadButton extends StatelessWidget {
  const RaftResourceMarkReadButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RaftButton(
    label: 'Mark all read',
    semanticLabel: raftText(context, 'Mark all read'),
    uiVariant: RaftButtonVariant.ghost,
    uiSize: RaftButtonSize.sm,
    onPressed: onPressed,
  );
}

class RaftResourceFilterViewport extends StatelessWidget {
  const RaftResourceFilterViewport({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => !RaftScaled.grows(context)
      ? child
      : SingleChildScrollView(
          primary: false,
          scrollDirection: Axis.horizontal,
          child: child,
        );
}
