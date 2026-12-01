import 'card.dart' show RaftCard;

import 'package:flutter/material.dart';

import 'agent_profile.dart' show raftGray400;
import 'design_primitives.dart' hide RaftPanelHeaderRecipe;
import 'error_presentation.dart' show RaftErrorBanner;
import 'icons.dart';
import 'localization.dart';
import 'indicators.dart' show RaftBadge, RaftSkeletonRow;
import 'panel_layout.dart' show RaftCssText;
import 'recipe_surface.dart' show raftCssText, RaftRecipeBox;
import 'recipes/badge.g.dart';
import 'recipes/card.g.dart';
import 'recipes/panel_header.g.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/token_binding.dart';
import 'sidebar_section.dart' show RaftSidebarSectionActionRecipe;
import 'theme.dart';

class RaftPanelHeaderIconTile extends StatelessWidget {
  const RaftPanelHeaderIconTile({
    super.key,
    required this.glyph,
    required this.background,
    this.borderless = false,
  });
  final RaftGlyph glyph;
  final Color background;
  final bool borderless;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final s = RaftPanelHeaderRecipe.resolve(
      states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
      tokens: rt,
    ).headerIcon;
    var decoration = s.decoration(rt).copyWith(color: background);
    if (borderless) {
      decoration = decoration.copyWith(
        border: Border.all(width: 0, color: Colors.transparent),
      );
    }
    return Container(
      width: s.width,
      height: s.height,
      alignment: Alignment.center,
      decoration: decoration,
      child: RaftIcon(glyph, size: 18, color: t.colors['foreground-strong']),
    );
  }
}

class RaftRuntimeChip extends StatelessWidget {
  const RaftRuntimeChip({
    super.key,
    required this.label,
    required this.detected,
    this.trailing,
  });
  final String label;
  final bool detected;

  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return RaftBadge(
      label: label,
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: detected
          ? RaftBadgeRecipeVariant.information
          : RaftBadgeRecipeVariant.muted,
      trailing: trailing,
    );
  }
}

class RaftUnderlineTextButton extends StatelessWidget {
  const RaftUnderlineTextButton({
    super.key,
    required this.label,
    required this.style,
    this.onPressed,
  });
  final String label;
  final TextStyle style;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => RaftInteractive(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, state) =>
        RaftCssText(label, style: style, underline: true),
  );
}

class RaftOptionCard extends StatelessWidget {
  const RaftOptionCard({
    super.key,
    required this.selected,
    required this.selectedFill,
    required this.child,
    this.onPressed,
  });
  final bool selected;
  final Color selectedFill;
  final Widget child;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => RaftInteractive(
    onPressed: onPressed,
    selected: selected,
    builder: (context, state) {
      final t = RaftTokens.of(context);
      final rt = RaftRecipeTokens(t);
      final root = RaftCardRecipe.resolve(
        states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
        tokens: rt,
      ).root;
      final border = t.dark
          ? Colors.transparent
          : selected
          ? (t.colors['line-muted']!)
          : state.hovered
          ? (t.colors['line-strong']!)
          : (t.colors['line-muted']!);
      return RaftRecipeBox(
        style: root,
        tokens: rt,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        applyText: false,
        decorationOverride: (base) => base.copyWith(
          color: selected
              ? Color.alphaBlend(selectedFill, t.colors['layer-panel']!)
              : t.colors['layer-panel'],
          border: Border.all(color: border, width: 1),
          boxShadow: base.boxShadow,
        ),
        child: child,
      );
    },
  );
}

class RaftComputerSidebarHeading extends StatelessWidget {
  const RaftComputerSidebarHeading({
    super.key,
    required this.label,
    required this.count,
    this.onAdd,
    this.addKey,
    this.addLabel = 'Add computer',
  });
  final String label;
  final int count;
  final VoidCallback? onAdd;
  final Key? addKey;
  final String addLabel;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final strong = t.colors['foreground-strong']!;
    final style = raftCssText.merge(
      RaftTypography.body(
        t,
        size: 12,
        line: 16,
        weight: FontWeight.w700,
        color: strong,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: SizedBox(
        height: 24,
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: label),
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: '$count',
                      style: TextStyle(
                        fontFamily: t.monoFont,
                        color: t.colors['foreground-placeholder'],
                      ),
                    ),
                  ],
                ),
                style: style,
                maxLines: 1,
              ),
            ),
            if (onAdd != null)
              RaftControl(
                key: addKey,
                semanticLabel: addLabel,
                tooltip: addLabel,
                visualHeight: 24,
                visualWidth: 24,
                minimumTargetSize: 24,
                recipe: RaftSidebarSectionActionRecipe(t),
                onPressed: onAdd,
                child: const RaftIcon(RaftGlyph.plus, size: 14),
              ),
          ],
        ),
      ),
    );
  }
}

class RaftComputerRow extends StatelessWidget {
  const RaftComputerRow({
    super.key,
    required this.name,
    required this.runLabel,
    required this.offline,
    required this.dot,
    this.description,
    this.availableVersion,
    this.diskLow = false,
    this.selected = false,
    this.onTap,
    this.dotTooltip,
    this.mobile = false,
  });
  final String name, runLabel;
  final String? description, availableVersion, dotTooltip;
  final bool offline, diskLow, selected;

  final RaftComputerDot dot;
  final VoidCallback? onTap;

  final bool mobile;

  @override
  Widget build(BuildContext context) => RaftInteractive(
    onPressed: onTap,
    semanticLabel: name,
    selected: selected,
    builder: (context, state) {
      final t = RaftTokens.of(context);
      final hover = state.hovered && !selected;
      Color? fill;
      Color border;
      List<BoxShadow>? shadow;
      fill = selected
          ? (t.dark ? t.colors['layer-card'] : t.colors['layer-panel'])
          : hover
          ? (t.dark ? t.colors['ink-6'] : t.colors['fill-muted'])
          : null;
      border = hover ? t.colors['line-strong']! : Colors.transparent;
      if (hover) shadow = t.themeShadows.sm.paintOrder;
      if (selected) {
        shadow = [
          if (!t.dark)
            BoxShadow(
              color: t.colors['line-muted']!.withValues(alpha: .45),
              spreadRadius: 1,
            ),
          ...t.themeShadows.sm.paintOrder,
        ];
      }
      if (mobile) {
        fill = t.panel;
        border = t.colors['line-muted']!;
        shadow = (hover ? t.themeShadows.md : t.themeShadows.sm).paintOrder;
      }
      final ink = t.colors['foreground-strong']!;
      final muted = mobile
          ? t.colors['foreground-hint']!
          : t.colors['foreground-muted']!;
      final metaLine = mobile ? 16.5 : 11 * 1.5;
      final meta = raftCssText.merge(
        RaftTypography.mono(
          t,
          size: 11,
          line: metaLine,
          color: muted,
        ).copyWith(fontWeight: mobile ? FontWeight.w400 : FontWeight.w500),
      );
      final orange = meta.copyWith(
        color: t.product.brutalOrange,
        fontWeight: FontWeight.w700,
      );
      final cardRoot = RaftCardRecipe.resolve(
        states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
        tokens: RaftRecipeTokens(t),
      ).root;
      final cardBorder = cardRoot.borderWidth.top;
      final paint = fill == null || fill.a == 1
          ? fill
          : Color.alphaBlend(fill, t.sidebar);
      final runText = RaftCssText(
        runLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: offline
            ? meta.copyWith(
                fontStyle: FontStyle.italic,
                color: mobile ? muted : t.colors['foreground-placeholder'],
              )
            : meta,
      );
      final chips = <Widget>[
        if (availableVersion != null)
          RaftCssText('→ v$availableVersion', style: orange),
        if (diskLow)
          RaftCssText(
            mobile ? raftText(context, 'Low disk') : 'Low disk',
            style: orange,
          ),
      ];
      return Container(
        constraints: mobile ? BoxConstraints(minHeight: 66) : null,
        transform: mobile && (state.pressed || hover)
            ? Matrix4.translationValues(
                state.pressed ? 1 : 0,
                state.pressed ? 1 : -1,
                0,
              )
            : null,
        padding: mobile
            ? const EdgeInsets.all(12)
            : EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: paint,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: border, width: 1),
          boxShadow: shadow,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: mobile ? 40 : 36,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: mobile
                        ? Container(
                            decoration: BoxDecoration(
                              color: t.colors['layer-inset'],
                              border: Border.all(
                                color: t.colors['line-muted']!,
                                width: 1,
                              ),
                            ),
                            child: Center(
                              child: RaftIcon(
                                RaftGlyph.monitor,
                                size: 20,
                                color: ink,
                              ),
                            ),
                          )
                        : RaftCard(
                            child: Center(
                              child: RaftIcon(
                                RaftGlyph.monitor,
                                size: 18,
                                color: ink,
                              ),
                            ),
                          ),
                  ),
                  Positioned(
                    right: (mobile ? (1) : cardBorder) - 4,
                    top: (mobile ? (1) : cardBorder) - 4,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: switch (dot) {
                          RaftComputerDot.upgrade => t.product.brutalPink,
                          RaftComputerDot.online => t.product.brutalLime,
                          RaftComputerDot.offline => raftGray400,
                          RaftComputerDot.upgrading => t.product.brutalCyan,
                        },
                        border: Border.all(color: t.colors['line-strong']!),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: mobile ? 12 : 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RaftCssText(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: raftCssText.merge(
                      RaftTypography.body(
                        t,
                        size: 14,
                        line: 20,
                        weight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                  if (description != null && description!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    SizedBox(
                      height: mobile ? null : 13.75,
                      child: RaftCssText(
                        description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: raftCssText.merge(
                          RaftTypography.body(
                            t,
                            size: mobile ? 12 : 11,
                            line: mobile ? 15 : 13.75,
                            weight: mobile ? FontWeight.w400 : FontWeight.w500,
                            color: mobile
                                ? t.colors['foreground-muted']
                                : t.colors['foreground-muted']!,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  SizedBox(
                    height: mobile ? null : metaLine,
                    child: mobile
                        ? Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            children: [runText, ...chips],
                          )
                        : Row(
                            children: [
                              Flexible(child: runText),
                              for (final chip in chips) ...[
                                const SizedBox(width: 6),
                                chip,
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

enum RaftComputerDot { upgrade, online, offline, upgrading }

class RaftComputerSidebarList extends StatelessWidget {
  const RaftComputerSidebarList({
    super.key,
    required this.label,
    required this.count,
    required this.rows,
    required this.loading,
    required this.emptyText,
    this.errorText,
    this.onAdd,
    this.addKey,
    this.addLabel = 'Add computer',
    this.listKey,
  });
  final String label, emptyText, addLabel;
  final int count;
  final List<Widget> rows;
  final bool loading;
  final String? errorText;
  final VoidCallback? onAdd;
  final Key? addKey, listKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final bleed = 6.0;
    final description = RaftTypography.mono(
      t,
      size: 12,
      line: 16.5,
      color: t.colors['foreground-muted'],
    );
    return ListView(
      key: listKey,
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      children: [
        RaftComputerSidebarHeading(
          label: label,
          count: count,
          addKey: addKey,
          addLabel: addLabel,
          onAdd: onAdd,
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: RaftErrorBanner(errorText!, small: true),
          ),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Transform.translate(offset: Offset(-bleed, 0), child: row),
          ),
        if (rows.isEmpty)
          loading
              ? Column(
                  children: [
                    for (var i = 0; i < 2; i++)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: RaftSkeletonRow(
                          avatar: true,
                          gap: 6,
                          lineFractions: [.6],
                        ),
                      ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(emptyText, style: description),
                ),
      ],
    );
  }
}
