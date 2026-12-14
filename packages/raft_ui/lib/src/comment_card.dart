import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'dashed_rounded_border.dart';
import 'raft/css_box.dart' show raftSnapBorder;
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'recipes/comment.g.dart';
import 'space.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

class RaftCommentCard extends StatelessWidget {
  const RaftCommentCard({
    super.key,
    required this.children,
    this.active = false,
    this.privateDraft = false,
    this.onActivate,
  });

  final List<Widget> children;
  final bool active, privateDraft;
  final VoidCallback? onActivate;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final resolver = tokens.recipeTokens;
    final slot = RaftCommentRecipe.resolve(
      states: tokens.recipeStates(extra: [if (active) 'data-active']),
      tokens: resolver,
    ).card;
    final surface = slot.decoration(resolver);
    final decoration = raftSnapBorder(
      context,
      surface.copyWith(
        boxShadow: [
          for (final shadow in surface.boxShadow ?? const <BoxShadow>[])
            BoxShadow(
              color: shadow.color,
              offset: shadow.offset,
              blurRadius: raftCssBlurRadius(shadow.blurRadius),
              spreadRadius: shadow.spreadRadius,
            ),
        ],
      ),
    );
    final border = decoration.border?.top;
    final radius = slot.borderRadius?.topLeft.x ?? tokens.radius;
    final card = DecoratedBox(
      decoration: privateDraft
          ? decoration.copyWith(border: const Border())
          : decoration,
      child: Padding(
        padding: slot.padding.add(decoration.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: slot.rowGap ?? 0,
          children: children,
        ),
      ),
    );
    if (privateDraft && border != null) {
      return CustomPaint(
        foregroundPainter: RaftDashedRoundedPainter(
          color: border.color,
          width: border.width,
          radius: radius,
        ),
        child: card,
      );
    }
    if (onActivate == null) return card;
    return Semantics(
      selected: active,
      child: Focus(
        skipTraversal: true,
        canRequestFocus: false,
        // Focus coming into a card already chosen (its Reply, its reply box)
        // is not the reader choosing it again: only a press on the card is.
        onFocusChange: (focused) {
          if (focused && !active) onActivate?.call();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onActivate,
          child: card,
        ),
      ),
    );
  }
}

/// Where a comment card's new comments start (Web
/// ArtifactCommentThreadCard `NewRepliesDivider`): `flex items-center gap-2
/// py-0.5`, a `h-[1.5px] flex-1 bg-brand` rule either side of the [label] in
/// `font-mono text-mono-meta font-bold text-foreground`. A separator to
/// assistive technology, read as its label. The label wraps before the rules
/// give way: each keeps a tenth of the line. On a line narrower than its two
/// gaps (a panel folding away) the gaps shrink with it.
class RaftCommentNewDivider extends StatelessWidget {
  const RaftCommentNewDivider({super.key, required this.label});

  final String label;

  /// `h-[1.5px]`.
  static const double rule = 1.5;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final line = Expanded(
      child: SizedBox(
        height: rule,
        child: ColoredBox(color: t.ui.brand),
      ),
    );
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: RaftSpace.half),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final gap = math.min(RaftSpace.x2, width / 4);
              return Row(
                spacing: gap,
                children: [
                  line,
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(0, width * .8 - 2 * gap),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: t.scale(
                        RaftTypeScale.monoMeta,
                        mono: true,
                        weight: FontWeight.w700,
                        color: t.ui.foreground,
                      ),
                    ),
                  ),
                  line,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
