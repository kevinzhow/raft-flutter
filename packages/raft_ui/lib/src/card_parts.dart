import 'package:flutter/material.dart';

import 'recipe_surface.dart';
import 'recipes/card.g.dart';
import 'recipes/token_binding.dart';
import 'theme.dart';

class RaftCardScope extends InheritedWidget {
  const RaftCardScope({super.key, required this.variant, required super.child});

  final RaftCardRecipeVariant variant;

  static RaftCardRecipeVariant of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftCardScope>()?.variant ??
      RaftCardRecipeVariant.default_;

  @override
  bool updateShouldNotify(RaftCardScope old) => variant != old.variant;
}

({RaftCardRecipeStyle slots, RaftRecipeTokens tokens}) _resolve(
  BuildContext context,
) {
  final t = RaftTokens.of(context);
  final tokens = t.recipeTokens;
  return (
    slots: RaftCardRecipe.resolve(
      variant: RaftCardScope.of(context),
      states: t.recipeStates(responsive: true),
      tokens: tokens,
    ),
    tokens: tokens,
  );
}

class RaftCardSectionHeader extends StatelessWidget {
  const RaftCardSectionHeader({
    super.key,
    this.leading,
    this.title,
    this.description,
    this.trailing,
    this.aboveContent = false,
  });

  final RaftCardLeading? leading;
  final RaftCardTitle? title;
  final RaftCardDescription? description;
  final RaftCardTrailing? trailing;
  final bool aboveContent;

  @override
  Widget build(BuildContext context) {
    final r = _resolve(context);
    final slot = r.slots.header;
    final padding = slot.padding;
    final colGap = slot.columnGap ?? 0;
    final rowGap = slot.rowGap ?? 0;
    final titleRow = [
      if (title != null) Expanded(child: title!) else const Spacer(),
      if (trailing != null) ...[SizedBox(width: colGap), trailing!],
    ];
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null || trailing != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: titleRow,
          ),
        if (description != null) ...[
          if (title != null || trailing != null) SizedBox(height: rowGap),
          description!,
        ],
      ],
    );
    return RaftRecipeBox(
      style: slot,
      tokens: r.tokens,
      width: double.infinity,
      padding: aboveContent ? padding.copyWith(bottom: 0) : padding,
      applyText: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null) ...[leading!, SizedBox(width: colGap)],
          Expanded(child: text),
        ],
      ),
    );
  }
}

class RaftCardTitle extends StatelessWidget {
  const RaftCardTitle(this.title, {super.key, this.maxLines, this.overflow});

  final Widget title;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final r = _resolve(context);
    return DefaultTextStyle.merge(
      style: r.slots.title.text(
        r.tokens,
        base: DefaultTextStyle.of(context).style,
      ),
      maxLines: maxLines,
      overflow: overflow,
      child: title,
    );
  }
}

class RaftCardDescription extends StatelessWidget {
  const RaftCardDescription(this.description, {super.key});

  final Widget description;

  @override
  Widget build(BuildContext context) {
    final r = _resolve(context);
    return DefaultTextStyle.merge(
      style: r.slots.description.text(
        r.tokens,
        base: DefaultTextStyle.of(context).style,
      ),
      child: description,
    );
  }
}

class RaftCardLeading extends StatelessWidget {
  const RaftCardLeading(this.leading, {super.key});

  final Widget leading;

  @override
  Widget build(BuildContext context) {
    final r = _resolve(context);
    final slot = r.slots.leading;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: slot.minHeight ?? 0),
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        alignment: Alignment.centerLeft,
        child: leading,
      ),
    );
  }
}

class RaftCardTrailing extends StatelessWidget {
  const RaftCardTrailing(this.trailing, {super.key});

  final Widget trailing;

  @override
  Widget build(BuildContext context) => trailing;
}

class RaftCardContent extends StatelessWidget {
  const RaftCardContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = _resolve(context);
    return RaftRecipeBox(
      style: r.slots.content,
      tokens: r.tokens,
      width: double.infinity,
      applyText: false,
      child: child,
    );
  }
}

class RaftCardFooter extends StatelessWidget {
  const RaftCardFooter({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final r = _resolve(context);
    final slot = r.slots.footer;
    final gap = slot.columnGap ?? 0;
    final color = slot.color?.resolve(r.tokens);
    return RaftRecipeBox(
      style: slot,
      tokens: r.tokens,
      width: double.infinity,
      child: IconTheme.merge(
        data: IconThemeData(size: 14, color: color),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Flexible(child: children[i]),
            ],
          ],
        ),
      ),
    );
  }
}
