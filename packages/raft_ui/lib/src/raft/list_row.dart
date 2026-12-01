import 'package:flutter/material.dart';
import 'package:raft_theme/recipes/recipe_utilities.g.dart' as source;

import '../design_primitives.dart';
import '../indicators.dart';
import '../interaction.dart';
import '../icons.dart';
import '../localization.dart';
import '../recipe_surface.dart';
import '../recipes/list_row.g.dart';
import '../recipes/list_row_skeleton.g.dart';
import '../recipes/recipe_runtime.dart';
import '../theme.dart';
import 'ui_tokens.dart';

enum RaftListRowVariant { standard, plain, entry }

enum RaftListRowTone { normal, unread, muted, away, warning, danger }

@immutable
class RaftListRowInk {
  const RaftListRowInk(this.ink, this.ink2, this.ink3);
  final Color ink, ink2, ink3;

  static RaftListRowInk resolve(
    RaftUiColors ui, {
    RaftListRowTone tone = RaftListRowTone.normal,
    bool disabled = false,
  }) {
    if (disabled) {
      return RaftListRowInk(
        ui.foregroundDisabled,
        ui.foregroundDisabled,
        ui.foregroundDisabled,
      );
    }
    return switch (tone) {
      RaftListRowTone.normal ||
      RaftListRowTone.warning ||
      RaftListRowTone.danger => RaftListRowInk(
        ui.foreground,
        ui.foregroundMuted,
        ui.foregroundHint,
      ),
      RaftListRowTone.unread => RaftListRowInk(
        ui.foreground,
        ui.foreground,
        ui.foregroundHint,
      ),
      RaftListRowTone.muted => RaftListRowInk(
        ui.foregroundMuted,
        ui.foregroundMuted,
        ui.foregroundHint,
      ),
      RaftListRowTone.away => RaftListRowInk(
        ui.foregroundHint,
        ui.foregroundHint,
        ui.foregroundHint,
      ),
    };
  }
}

class _ListRowScope extends InheritedWidget {
  const _ListRowScope({
    required this.ink,
    required this.tone,
    required this.contentWidth,
    this.recipe,
    required super.child,
  });
  final RaftListRowInk ink;
  final RaftListRowTone tone;

  final double contentWidth;
  final RaftListRowRecipeStyle? recipe;

  static _ListRowScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ListRowScope>();

  @override
  bool updateShouldNotify(_ListRowScope old) =>
      ink != old.ink ||
      tone != old.tone ||
      contentWidth != old.contentWidth ||
      recipe != old.recipe;
}

final _sourceIndices = {
  for (var i = 0; i < source.raftRecipeUtilities.length; i++)
    source.raftRecipeUtilities[i].name: i,
};

bool _unbound(CssValue value) => switch (value) {
  CssUnset() => true,
  CssCalc(:final expr) => _unbound(expr),
  CssOp(:final a, :final b) => _unbound(a) || _unbound(b),
  CssFunction(:final args) => args.any(_unbound),
  CssList(:final items) || CssSeq(:final items) => items.any(_unbound),
  _ => false,
};

RaftSlotStyle _inheritRowVariables(RaftSlotStyle slot, RaftSlotStyle root) {
  final variables = {
    for (final entry in root.properties.entries)
      if (entry.key.startsWith('--list-row-')) entry.key: entry.value,
  };
  final projected =
      RaftRecipeEngine(source.raftRecipeUtilities, {
        ...source.raftRecipeEngine.registered,
        ...variables,
      }).resolveSlot(
        [for (final name in slot.classes) _sourceIndices[name]!],
        slot.context!.states,
        slot.tokens,
      );
  Map<String, CssValue> fill(
    Map<String, CssValue> original,
    Map<String, CssValue> inherited,
  ) => {
    for (final entry in original.entries)
      entry.key: _unbound(entry.value)
          ? inherited[entry.key] ?? entry.value
          : entry.value,
  };
  return slot.copyWith(
    properties: fill(slot.properties, projected.properties),
    targets: {
      for (final target in slot.targets.entries)
        target.key: fill(
          target.value,
          projected.targets[target.key] ?? const {},
        ),
    },
  );
}

RaftSlotStyle _part(
  BuildContext context,
  RaftSlotStyle Function(RaftListRowRecipeStyle) select, {
  bool wrap = false,
}) {
  final t = RaftTokens.of(context);
  final scope = _ListRowScope.maybeOf(context);
  final recipe = wrap
      ? RaftListRowRecipe.resolve(
          wrap: true,
          states: scope?.recipe?.root.context?.states ?? t.recipeStates(),
          tokens: t.recipeTokens,
        )
      : scope?.recipe ??
            RaftListRowRecipe.resolve(
              states: t.recipeStates(),
              tokens: t.recipeTokens,
            );
  return _inheritRowVariables(
    select(recipe),
    scope?.recipe?.root ?? recipe.root,
  );
}

TextStyle _partText(BuildContext context, RaftSlotStyle slot) => slot.text(
  RaftTokens.of(context).recipeTokens,
  base: DefaultTextStyle.of(context).style.copyWith(color: _inkOf(context).ink),
);

RaftListRowInk _inkOf(BuildContext context) =>
    _ListRowScope.maybeOf(context)?.ink ??
    RaftListRowInk.resolve(RaftTokens.of(context).ui);

class RaftListRow extends StatelessWidget {
  const RaftListRow({
    super.key,
    required this.children,
    this.variant = RaftListRowVariant.standard,
    this.tone = RaftListRowTone.normal,
    this.selected = false,
    this.interactive = true,
    this.disabled = false,
    this.onPressed,
    this.topRule = false,
    this.attached = false,
    this.afterTarget = false,
    this.focusNode,
    this.semanticLabel,
  });

  final List<Widget> children;
  final RaftListRowVariant variant;
  final RaftListRowTone tone;
  final bool selected;

  final bool interactive;
  final bool disabled;
  final VoidCallback? onPressed;

  final bool topRule;

  final bool attached;

  final bool afterTarget;
  final FocusNode? focusNode;
  final String? semanticLabel;

  RaftListRow copyWith({bool? topRule, bool? afterTarget}) => RaftListRow(
    key: key,
    variant: variant,
    tone: tone,
    selected: selected,
    interactive: interactive,
    disabled: disabled,
    onPressed: onPressed,
    topRule: topRule ?? this.topRule,
    attached: attached,
    afterTarget: afterTarget ?? this.afterTarget,
    focusNode: focusNode,
    semanticLabel: semanticLabel,
    children: children,
  );

  double get ruleStart => variant == RaftListRowVariant.standard ? 63 : 16;

  Widget _recipeBody(BuildContext context, RaftInteractionState interaction) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final states = t.recipeStates(
      hovered: interaction.hovered,
      pressed: interaction.pressed,
      focusVisible: interaction.focusVisible,
      disabled: disabled,
      responsive: true,
      pointerCoarse: RaftInteraction.of(context).touch,
      extra: {
        if (selected) 'data-selected',
        if (tone != RaftListRowTone.normal) 'data-tone=${tone.name}',
        if (tone != RaftListRowTone.normal)
          'group/list-row:data-tone=${tone.name}',
        if (topRule && !attached) 'ancestor:data-slot=list-row',
        if (topRule && attached && afterTarget)
          'ancestor:data-slot=list-row+data-interactive+not:data-attached',
      },
    );
    final recipe = RaftListRowRecipe.resolve(
      variant: switch (variant) {
        RaftListRowVariant.standard => RaftListRowRecipeVariant.default_,
        RaftListRowVariant.plain => RaftListRowRecipeVariant.plain,
        RaftListRowVariant.entry => RaftListRowRecipeVariant.entry,
      },
      interactive: interactive,
      attached: attached,
      states: states,
      tokens: tokens,
    );
    Color ink(String property) =>
        RaftColorRef.fromCss(recipe.root[property])!.resolve(tokens);
    final inherited = RaftListRowInk(
      ink('--list-row-ink'),
      ink('--list-row-ink-2'),
      ink('--list-row-ink-3'),
    );
    final row = LayoutBuilder(
      builder: (context, constraints) => RaftRecipeBox(
        style: recipe.root,
        tokens: tokens,
        width: double.infinity,
        child: _ListRowScope(
          ink: inherited,
          tone: tone,
          recipe: recipe,
          contentWidth: constraints.maxWidth.isFinite
              ? constraints.maxWidth -
                    recipe.root.padding.horizontal -
                    recipe.root.borderWidth.horizontal
              : 0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(width: recipe.root.columnGap ?? 0),
                children[i] is RaftListRowBody
                    ? Expanded(child: children[i])
                    : children[i],
              ],
            ],
          ),
        ),
      ),
    );
    final before = recipe.root.before;
    if (!topRule ||
        before == null ||
        before['display'] is! CssKeyword ||
        (before['display'] as CssKeyword).value == 'none') {
      return row;
    }
    return Stack(
      children: [
        row,
        Positioned(
          top: before.length('top'),
          left: before.length('left'),
          right: before.length('right'),
          height: before.borderWidth.top,
          child: IgnorePointer(
            child: ColoredBox(
              color: before.borderColorOf('top')!.resolve(tokens),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body(RaftInteractionState st) {
      return _recipeBody(context, st);
    }

    if (!interactive) {
      return Semantics(
        container: true,
        selected: selected,
        label: semanticLabel,
        child: body(const RaftInteractionState()),
      );
    }
    return RaftInteractive(
      onPressed: disabled ? null : onPressed,
      focusNode: focusNode,
      selected: selected,
      semanticLabel: semanticLabel,
      builder: (context, st) => body(st),
    );
  }
}

class RaftListRowBody extends StatelessWidget {
  const RaftListRowBody({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final slot = _part(context, (recipe) => recipe.body);
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: slot.rowGap ?? 2),
          children[i],
        ],
      ],
    );
    return RaftRecipeBox(
      style: slot,
      tokens: RaftTokens.of(context).recipeTokens,
      child: column,
    );
  }
}

Widget _line(BuildContext context, List<Widget> children) {
  final slot = _part(context, (recipe) => recipe.line);
  final gap = slot.columnGap ?? 8;
  Widget cell(Widget child, double? lineWidth) => switch (child) {
    RaftListRowTitle() ||
    RaftListRowSubtitle() ||
    RaftListRowDescription() => Expanded(child: child),
    _SkeletonText(expands: true) => Expanded(child: child),
    RaftListRowMeta() when lineWidth != null => ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: (lineWidth - gap * (children.length - 1)).clamp(
          0,
          double.infinity,
        ),
      ),
      child: child,
    ),
    _ => child,
  };
  Widget build(double? lineWidth) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        cell(children[i], lineWidth),
      ],
    ],
  );
  final row = LayoutBuilder(
    builder: (context, c) => build(c.maxWidth.isFinite ? c.maxWidth : null),
  );
  return RaftRecipeBox(
    style: slot,
    tokens: RaftTokens.of(context).recipeTokens,
    child: row,
  );
}

class RaftListRowTop extends StatelessWidget {
  const RaftListRowTop({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => _line(context, children);
}

class RaftListRowBottom extends StatelessWidget {
  const RaftListRowBottom({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => _line(context, children);
}

class RaftListRowTitle extends StatelessWidget {
  const RaftListRowTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      raftText(context, text),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: _partText(context, _part(context, (recipe) => recipe.title)),
    );
  }
}

class RaftListRowSubtitle extends StatelessWidget {
  const RaftListRowSubtitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = _partText(
      context,
      _part(context, (recipe) => recipe.subtitle),
    );
    return Text(
      raftText(context, text),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

class RaftListRowDescription extends StatelessWidget {
  const RaftListRowDescription(this.text, {super.key, this.wrap = false});
  final String text;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    return Text(
      raftText(context, text),
      maxLines: wrap ? null : 1,
      softWrap: wrap,
      overflow: wrap ? TextOverflow.clip : TextOverflow.ellipsis,
      style: _partText(
        context,
        _part(context, (recipe) => recipe.description, wrap: wrap),
      ),
    );
  }
}

class RaftListRowMeta extends StatelessWidget {
  const RaftListRowMeta(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: _partText(context, _part(context, (recipe) => recipe.meta)),
    );
  }
}

class RaftListRowValue extends StatelessWidget {
  const RaftListRowValue(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final scope = _ListRowScope.maybeOf(context);
    final width = scope?.contentWidth ?? 0;
    final slot = _part(context, (recipe) => recipe.value);
    final max = slot['max-width'];
    final fraction = max is CssNum && max.unit == '%' ? max.value / 100 : null;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: width > 0 ? width * (fraction ?? 1) : double.infinity,
      ),
      child: Text(
        raftText(context, text),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: _partText(context, slot),
      ),
    );
  }
}

class RaftListRowIcon extends StatelessWidget {
  const RaftListRowIcon(this.glyph, {super.key});
  final RaftGlyph glyph;

  @override
  Widget build(BuildContext context) {
    return _recipeIcon(context, glyph, (recipe) => recipe.icon);
  }
}

class RaftListRowChevron extends StatelessWidget {
  const RaftListRowChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return _recipeIcon(
      context,
      RaftGlyph.chevronRight,
      (recipe) => recipe.chevron,
    );
  }
}

Widget _recipeIcon(
  BuildContext context,
  RaftGlyph glyph,
  RaftSlotStyle Function(RaftListRowRecipeStyle) select,
) {
  final tokens = RaftTokens.of(context).recipeTokens;
  final slot = _part(context, select);
  final svg = slot.target('& > svg')!;
  return ExcludeSemantics(
    child: RaftRecipeBox(
      style: slot,
      tokens: tokens,
      child: SizedBox(
        width: svg.width,
        height: svg.height,
        child: RaftIcon(
          glyph,
          size: svg.width!,
          color: slot.foreground(tokens, inherited: _inkOf(context).ink3),
        ),
      ),
    ),
  );
}

List<Widget> _withRules(List<Widget> children) => [
  for (var i = 0; i < children.length; i++)
    children[i] is RaftListRow && i > 0 && children[i - 1] is RaftListRow
        ? (children[i] as RaftListRow).copyWith(
            topRule: true,
            afterTarget: _isTarget(children[i - 1] as RaftListRow),
          )
        : children[i],
];

bool _isTarget(RaftListRow row) => row.interactive && !row.attached;

class RaftListRowList extends StatelessWidget {
  const RaftListRowList({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: _withRules(children),
  );
}

class RaftListRowGroup extends StatelessWidget {
  const RaftListRowGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final group = RaftListRowRecipe.resolve(
      states: t.recipeStates(),
      tokens: t.recipeTokens,
    ).group;
    return RaftRecipeBox(
      style: group,
      tokens: t.recipeTokens,
      clip: true,
      child: RaftListRowList(children: children),
    );
  }
}

class RaftListRowSkeleton extends StatelessWidget {
  const RaftListRowSkeleton({
    super.key,
    this.variant = RaftListRowVariant.standard,
    this.index = 0,
    this.leading,
    this.description,
  });

  final RaftListRowVariant variant;

  final int index;

  final bool? leading;

  final bool? description;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftListRowSkeletonRecipe.resolve(
      states: t.recipeStates(
        extra: [
          if (index % 3 == 1) 'nth-child(3n+2)',
          if (index % 3 == 2) 'nth-child(3n)',
        ],
      ),
      tokens: t.recipeTokens,
    );
    double percent(String property) {
      final v = recipe.row[property];
      return v is CssNum ? v.value / 100 : 1;
    }

    final standard = variant == RaftListRowVariant.standard;
    final lead = standard ? recipe.avatar : recipe.icon;
    return ExcludeSemantics(
      child: RaftListRow(
        variant: variant,
        interactive: false,
        children: [
          if (leading ?? standard)
            RaftSkeleton(
              key: const ValueKey('list-row-skeleton-leading'),
              fromRecipe: true,
              width: lead.width,
              height: lead.height,
            ),
          RaftListRowBody(
            children: [
              RaftListRowTop(
                children: [
                  _SkeletonText(
                    slot: (r) => r.title,
                    fraction: percent('--list-row-skeleton-title'),
                    barKey: const ValueKey('list-row-skeleton-title'),
                  ),
                  if (standard)
                    _SkeletonText(
                      slot: (r) => r.meta,
                      width: recipe.metaBar.width,
                      barKey: const ValueKey('list-row-skeleton-meta'),
                    ),
                ],
              ),
              if (description ?? standard)
                RaftListRowBottom(
                  children: [
                    _SkeletonText(
                      slot: (r) => r.description,
                      fraction: percent('--list-row-skeleton-description'),
                      barKey: const ValueKey('list-row-skeleton-description'),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonText extends StatelessWidget {
  const _SkeletonText({
    required this.slot,
    required this.barKey,
    this.fraction,
    this.width,
  });
  final RaftSlotStyle Function(RaftListRowRecipeStyle) slot;
  final Key barKey;
  final double? fraction, width;

  bool get expands => width == null;

  @override
  Widget build(BuildContext context) {
    final style = _partText(context, _part(context, slot));
    final em = MediaQuery.textScalerOf(context).scale(style.fontSize ?? 16);
    Widget text(double? boxWidth) => Text.rich(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: RaftSkeleton(
          key: barKey,
          variant: RaftSkeletonVariant.line,
          fromRecipe: true,
          width: width ?? (boxWidth ?? 0) * (fraction ?? 1),
          height: em * .75,
        ),
      ),
      maxLines: 1,
      style: style,
    );
    if (!expands) return text(null);
    return LayoutBuilder(builder: (context, c) => text(c.maxWidth));
  }
}
