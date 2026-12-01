import 'hover_region.dart';
import 'space.dart';
export 'space.dart';
import 'panel_layout.dart' show RaftCssText, RaftPanelHeaderBar;
import 'recipe_surface.dart'
    show
        RaftLayeredDecoration,
        RaftOuterShadowPainter,
        RaftRecipeBinding,
        RaftRecipeBox;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;

import 'design_primitives.dart' hide RaftPanelHeaderRecipe;
import 'panel_edge.dart';
import 'control_typography.dart';
import 'icons.dart';
import 'indicators.dart';
import 'localization.dart';

import 'package:raft_theme/recipes/sidebar_recipe.g.dart' as raft_sidebar;
import 'package:raft_theme/recipes/sidebar_section_recipe.g.dart'
    as raft_sidebar_section;

import 'recipes/recipe_runtime.dart';
import 'recipes/recipes.g.dart';
import 'raft/ui_tokens.dart' show RaftTokensUi;
import 'recipes/token_binding.dart';
import 'status_bar.dart';
import 'text_scaling.dart' show RaftScaled;
import 'theme.dart';
import 'viewport_breakpoints.dart' show raftBreakpointWidth;

typedef RaftSettingsAnchorBuilder = Widget Function(String id, Widget child);

class RaftSettingsNavEntry {
  const RaftSettingsNavEntry({
    required this.id,
    required this.label,
    this.glyph,
    required this.onTap,
    this.attention = false,
    this.attentionDanger = false,
    this.semanticLabel,
    this.trailingText,
    this.external = false,
  });
  final String id, label;
  final RaftGlyph? glyph;
  final VoidCallback onTap;

  final String? semanticLabel;

  final String? trailingText;

  final bool external;

  final bool attentionDanger;

  final bool attention;
}

String _groupLabel(BuildContext context, String label) =>
    label == 'Server' || label == 'Workspace'
    ? raftTextZh(context, 'Workspace', '工作空间')
    : raftText(context, label);

class RaftSettingsNavGroup {
  const RaftSettingsNavGroup(this.label, this.items);
  final String label;
  final List<RaftSettingsNavEntry> items;
}

class RaftSettingsSidebarList extends StatelessWidget {
  const RaftSettingsSidebarList({
    super.key,
    required this.groups,
    this.activeId,
  });
  final List<RaftSettingsNavGroup> groups;
  final String? activeId;

  static EdgeInsets inset(RaftTokens t) =>
      const EdgeInsets.fromLTRB(8, 4, 8, 8);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final visible = groups.where((g) => g.items.isNotEmpty).toList();
    return _buildRaft(context, t, visible);
  }
}

extension on RaftSettingsSidebarList {
  Widget _buildRaft(
    BuildContext context,
    RaftTokens t,
    List<RaftSettingsNavGroup> visible,
  ) {
    final rt = t.recipeTokens;
    final size = MediaQuery.sizeOf(context);
    final states = t.recipeStates().copyWith(
      viewportWidth: size.width,
      viewportHeight: size.height,
    );
    final labelSlot = raft_sidebar.RaftSidebarRecipe.resolve(
      states: states,
      tokens: rt,
    ).sidebarGroupLabel;
    final listSlot = raft_sidebar_section.RaftSidebarSectionRecipe.resolve(
      states: states,
      tokens: rt,
    ).sidebarList;
    final label = labelSlot.textStyle(rt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in visible) ...[
          Padding(
            padding: labelSlot.padding,
            child: RaftCssText(
              _groupLabel(context, group.label),
              style: label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          RaftRecipeBox(
            style: listSlot,
            tokens: rt,
            applyText: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: listSlot.rowGap ?? 0,
              children: [
                for (final item in group.items)
                  RaftSettingsSidebarItem(
                    rowKey: ValueKey('workspace-settings-nav-${item.id}'),
                    entry: item,
                    active: item.id == activeId,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class RaftSettingsSidebarItem extends StatefulWidget {
  const RaftSettingsSidebarItem({
    super.key,
    required this.entry,
    this.active = false,
    this.rowKey,
    this.height,
  });
  final RaftSettingsNavEntry entry;
  final bool active;
  final double? height;

  final Key? rowKey;
  @override
  State<RaftSettingsSidebarItem> createState() =>
      _RaftSettingsSidebarItemState();
}

class _RaftSettingsSidebarItemState extends State<RaftSettingsSidebarItem> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = RaftRecipeTokens(t);
    final size = MediaQuery.sizeOf(context);
    final recipe = RaftSidebarItemRecipe.resolve(
      states: RaftRecipeStates(
        {
          if (hovered) RaftRecipeStates.hover,
          if (widget.active) ...[
            'data-active',
            'group/sidebar-item:data-active',
          ],
          if (t.dark) RaftRecipeStates.dark,
        },
        size.width,
        size.height,
      ),
      tokens: tokens,
    );
    final s = recipe.sidebarItem;
    final icon = recipe.sidebarItemIcon;
    final text = s.textStyle(tokens);
    final line = (text.fontSize ?? 15) * (text.height ?? 1.3);
    final iconBox = icon.width ?? 19;
    final title = raftText(
      context,
      widget.entry.label == 'Providers' ? 'AI Providers' : widget.entry.label,
    );
    final before = s.before;
    final hint = t.colors['foreground-hint'] ?? t.muted;
    return Semantics(
      button: true,
      selected: widget.active,
      label: widget.entry.external
          ? '${widget.entry.semanticLabel ?? widget.entry.label} '
                '${raftText(context, '(opens in a new tab)')}'
          : widget.entry.semanticLabel ?? widget.entry.label,
      child: RaftHoverRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => hovered = true),
        onExit: (_) => setState(() => hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.entry.onTap,
          child: Stack(
            key: widget.rowKey,
            clipBehavior: Clip.none,
            children: [
              if (before != null)
                Positioned(
                  left: before.length('left'),
                  right: before.length('right'),
                  top: before.length('top'),
                  bottom: before.length('bottom'),
                  child: IgnorePointer(
                    child: RaftRecipeBox(
                      style: before,
                      tokens: tokens,
                      applyText: false,
                    ),
                  ),
                ),
              RaftRecipeBox(
                style: s,
                tokens: tokens,
                height: widget.height,
                applyText: false,
                alignment: AlignmentDirectional.centerStart,
                growWithText: true,
                child: Row(
                  children: [
                    if (widget.entry.glyph case final glyph?) ...[
                      SizedBox.square(
                        dimension: iconBox,
                        child: RaftIcon(
                          glyph,
                          size: 16,
                          color: icon.color?.resolve(tokens),
                        ),
                      ),
                      SizedBox(width: s.columnGap ?? 8),
                    ],
                    Expanded(
                      child: RaftScaled.grows(context)
                          ? ConstrainedBox(
                              constraints: BoxConstraints(minHeight: line),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  title,
                                  style: RaftControlTypography.of(
                                    context,
                                    text,
                                  ),
                                ),
                              ),
                            )
                          : SizedBox(
                              height: line,
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: RaftControlTypography.of(
                                    context,
                                    text,
                                  ),
                                ),
                              ),
                            ),
                    ),
                    if (widget.entry.trailingText case final trailing?)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: ExcludeSemantics(
                          child: Text(
                            raftText(context, trailing),
                            maxLines: 1,
                            style: RaftControlTypography.of(
                              context,
                              t.scale(t.typeSlot('footnote'), color: hint),
                            ),
                          ),
                        ),
                      ),
                    if (widget.entry.external)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: ExcludeSemantics(
                          child: RaftIcon(
                            RaftGlyph.arrowUpRight,
                            size: 14,
                            color: hint,
                          ),
                        ),
                      ),
                    if (widget.entry.attention)
                      RaftAttentionDot(danger: widget.entry.attentionDanger),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RaftSettingsPanelHeader extends StatelessWidget {
  const RaftSettingsPanelHeader({
    super.key,
    required this.title,
    this.glyph,
    this.onMobileBack,
    this.mobile = true,
    this.backKey,
    this.backTooltip = 'Back',
    this.iconTile = false,
    this.titleSlot,
  });
  final String title;
  final RaftGlyph? glyph;

  final Widget? titleSlot;

  final bool iconTile;
  final VoidCallback? onMobileBack;
  final bool mobile;
  final Key? backKey;
  final String backTooltip;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftPanelHeaderBar(
      title: raftText(context, title),
      titleSlot: mobile ? null : titleSlot,
      iconSlot: !mobile && glyph != null && iconTile
          ? Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.colors['fill-muted'],
                borderRadius: BorderRadius.circular(t.fieldRadius),
              ),
              child: RaftIcon(glyph!, size: 18, color: t.muted),
            )
          : null,
      onBack: mobile ? onMobileBack : null,
      backKey: backKey,
      backTooltip: raftText(context, backTooltip),
    );
  }
}

class RaftSettingsBreadcrumb extends StatelessWidget {
  const RaftSettingsBreadcrumb({
    super.key,
    required this.tabLabel,
    required this.title,
    required this.onTab,
    this.tabKey,
  });
  final String tabLabel, title;
  final VoidCallback onTab;

  final Key? tabKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = t.scale(t.typeSlot('headline'), weight: FontWeight.w700);
    return Semantics(
      container: true,
      label: raftText(context, 'Breadcrumb'),
      child: Row(
        children: [
          RaftTextLink(
            key: tabKey,
            label: raftText(context, tabLabel),
            variant: RaftTextLinkVariant.muted,
            typeStyle: style,
            onPressed: onTab,
          ),
          const SizedBox(width: RaftSpace.x1),
          ExcludeSemantics(
            child: RaftIcon(
              RaftGlyph.chevronRight,
              size: style.fontSize ?? 16,
              color: t.muted,
            ),
          ),
          const SizedBox(width: RaftSpace.x1),
          Flexible(
            child: Semantics(
              header: true,
              child: RaftCssText(
                raftText(context, title),
                style: style,
                maxLines: RaftScaled.grows(context) ? null : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RaftSettingsSearchFrame extends StatelessWidget {
  const RaftSettingsSearchFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: child);
}

class RaftSettingsSearchResultList extends StatelessWidget {
  const RaftSettingsSearchResultList({
    super.key,
    this.listKey,
    required this.children,
  });
  final Key? listKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    key: listKey,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 2,
    children: children,
  );
}

class RaftSettingsSearchResultRow extends StatefulWidget {
  const RaftSettingsSearchResultRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onOpen,
    this.selected = false,
    this.focusNode,
    this.semanticLabel,
  });

  final Widget Function(BuildContext context, TextStyle style) title, subtitle;

  final void Function(bool fromKeyboard) onOpen;

  final bool selected;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  State<RaftSettingsSearchResultRow> createState() =>
      _RaftSettingsSearchResultRowState();
}

class _RaftSettingsSearchResultRowState
    extends State<RaftSettingsSearchResultRow> {
  bool hovered = false, focused = false;

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      widget.onOpen(true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = RaftRecipeTokens(t);
    final size = MediaQuery.sizeOf(context);
    final recipe = RaftSidebarItemRecipe.resolve(
      wrap: true,
      stacked: true,
      states: RaftRecipeStates(
        {
          if (hovered) RaftRecipeStates.hover,
          if (focused &&
              FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional)
            RaftRecipeStates.focusVisible,
          if (widget.selected) ...[
            'data-active',
            'group/sidebar-item:data-active',
          ],
          if (t.dark) RaftRecipeStates.dark,
        },
        size.width,
        size.height,
      ),
      tokens: tokens,
    );
    final s = recipe.sidebarItem;
    final before = s.before;
    final base = s.textStyle(tokens);
    final titleStyle = RaftControlTypography.of(
      context,
      base.merge(recipe.sidebarItemTitle.textStyle(tokens)),
    );
    final subtitleStyle = RaftControlTypography.of(
      context,
      base.merge(recipe.sidebarItemSubtitle.textStyle(tokens)),
    );
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: Focus(
        focusNode: widget.focusNode,
        onFocusChange: (value) => setState(() => focused = value),
        onKeyEvent: _key,
        child: RaftHoverRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onOpen(false),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (before != null)
                  Positioned(
                    left: before.length('left'),
                    right: before.length('right'),
                    top: before.length('top'),
                    bottom: before.length('bottom'),
                    child: IgnorePointer(
                      child: RaftRecipeBox(
                        style: before,
                        tokens: tokens,
                        applyText: false,
                      ),
                    ),
                  ),
                RaftRecipeBox(
                  style: s,
                  tokens: tokens,
                  applyText: false,
                  alignment: AlignmentDirectional.centerStart,
                  growWithText: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      widget.title(context, titleStyle),
                      widget.subtitle(context, subtitleStyle),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RaftSettingsPanelFrame extends StatelessWidget {
  const RaftSettingsPanelFrame({
    super.key,
    required this.header,
    required this.child,
    this.attached = true,
    this.contentColor,
  });

  Color contentSurfaceOf(RaftTokens t) =>
      t.colors['layer-settings-content'] ?? t.panel;

  final Color? contentColor;

  static Color feedbackSurface(RaftTokens t) =>
      t.colors['layer-settings-feedback-content'] ??
      (t.dark ? t.colors['layer-card']! : t.panel);

  final Widget? header;
  final Widget child;

  final bool attached;
  static const contentInset = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  );

  static EdgeInsets contentInsetFor(BuildContext context) =>
      raftBreakpointWidth(context) < 768
      ? const EdgeInsets.all(RaftSpace.x4)
      : contentInset;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final edge = t.colors['line-muted']!;
    final edgeBorder = attached ? RaftPanelEdge.left(context) : null;
    return Material(
      color: t.sidebar,
      child: RaftStatusBarSource(
        color: t.sidebar,
        border: edgeBorder,
        child: Container(
          decoration: edgeBorder == null
              ? null
              : BoxDecoration(border: edgeBorder),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null)
                if (!attached)
                  header!
                else
                  Container(
                    foregroundDecoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: edge)),
                    ),
                    child: header,
                  ),
              Expanded(
                child: RaftStatusBarSource(
                  color: contentColor ?? contentSurfaceOf(t),
                  child: Material(
                    color: contentColor ?? contentSurfaceOf(t),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

TextStyle raftSettingsBody(
  RaftTokens t, {
  double size = 16,
  double line = 24,
  FontWeight weight = FontWeight.w400,
  Color? color,
}) => RaftTypography.inherited(
  t,
  size: size,
  line: line,
  weight: weight,
  color: color ?? t.strong,
).copyWith(leadingDistribution: TextLeadingDistribution.even);

class RaftSettingsSectionHeader extends StatelessWidget {
  const RaftSettingsSectionHeader({
    super.key,
    required this.label,
    this.glyph,
    this.action,
    this.bottom = 12,
    this.count,
    this.display = false,
  });
  final String label;
  final RaftGlyph? glyph;
  final Widget? action;

  final int? count;

  final double bottom;

  final bool display;
  static TextStyle eyebrow(RaftTokens t, {bool display = false}) =>
      (display ? raftSettingsBody : RaftTypography.body)(
        t,
        size: t.size('type.sectionEyebrow.size', fallback: 13),
        line: t.size('type.sectionEyebrow.line', fallback: 18),
        weight: FontWeight.w700,
        color: t.muted,
      );
  Widget rich(InlineSpan span, TextStyle style) => display
      ? RaftCssText.rich(span, style: style)
      : Text.rich(span, style: style);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Row(
        children: [
          if (glyph != null) ...[
            RaftIcon(glyph!, size: 16, color: t.muted),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: rich(
              TextSpan(
                children: [
                  TextSpan(text: raftText(context, label)),
                  if (count != null && count! >= 0) ...[
                    const WidgetSpan(child: SizedBox(width: 8)),
                    TextSpan(
                      text: '$count',
                      style:
                          RaftTypography.mono(
                            t,
                            size: 12,
                            line: 16,
                            color: t.colors['foreground-placeholder'],
                          ).copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                    ),
                  ],
                ],
              ),
              eyebrow(t, display: display),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class RaftSettingsCard extends StatelessWidget {
  const RaftSettingsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;

  static const listItemInset = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  );
  static BoxDecoration decoration(RaftTokens t) {
    final decoration = BoxDecoration(
      color: t.colors['layer-settings-card'] ?? t.panel,
      borderRadius: BorderRadius.circular(
        t.size('radius.settingsCard', fallback: 0),
      ),
      border: Border.all(color: t.colors['line-muted']!, width: 1),
      boxShadow: t.themeShadows.sm.outer,
    );
    return RaftRecipeDecoration.from(decoration, cssGeometry: true);
  }

  @override
  Widget build(BuildContext context) =>
      box(RaftTokens.of(context), padding: padding, child: child);

  static Widget box(
    RaftTokens t, {
    required Widget child,
    EdgeInsetsGeometry? padding,
    Color? color,
    BorderRadius? radius,
    double? height,

    double? minHeight,
  }) {
    final constraints = minHeight == null
        ? null
        : BoxConstraints(minHeight: minHeight);
    final base = decoration(t).copyWith(color: color, borderRadius: radius);
    final effectiveRadius = (base.borderRadius ?? BorderRadius.zero).resolve(
      TextDirection.ltr,
    );
    final inset = t.themeShadows.sm.inset;
    if (inset.isEmpty) {
      return Container(
        height: height,
        constraints: constraints,
        alignment: minHeight == null ? null : AlignmentDirectional.centerStart,
        padding: padding,
        decoration: base,
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }
    return CustomPaint(
      painter: RaftOuterShadowPainter(
        base.boxShadow ?? const [],
        effectiveRadius,
      ),
      child: Container(
        height: height,
        constraints: constraints,
        alignment: minHeight == null ? null : AlignmentDirectional.centerStart,
        padding: padding,
        decoration: RaftLayeredDecoration(
          BoxDecoration(
            color: base.color,
            border: base.border,
            borderRadius: effectiveRadius,
          ),
          inset,
          effectiveRadius,
          null,
          const EdgeInsets.all(RaftSpace.hairline),
        ),
        child: child,
      ),
    );
  }
}

class RaftInheritedFont extends StatelessWidget {
  const RaftInheritedFont({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftInheritedFontScope(
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: t.headingFont,
          fontFamilyFallback: t.fontFallback,
        ),
        child: child,
      ),
    );
  }
}

@immutable
class RaftSettingsText {
  const RaftSettingsText(this.t, {this.semanticTypography = false});
  final RaftTokens t;

  final bool semanticTypography;
  bool get _semantic => semanticTypography;

  Color get strong => t.strong;

  Color get muted => t.muted;

  Color get faint => t.muted;

  Color get softEdge => t.colors['line-muted']!;

  Color get edge => t.colors['line-muted']!;

  Color get insetFill => t.colors['layer-inset']!;

  Color get panel => t.panel;

  Color get readonlyGroupBorder =>
      t.dark ? Colors.transparent : t.colors['line-strong']!;
  Color get readonlyGroupFill => t.dark ? t.colors['layer-card']! : insetFill;

  TextStyle get title => RaftTypography.inherited(
    t,
    size: _semantic ? t.typeSlot('subhead').fontSize : 14,
    line: _semantic ? t.typeSlot('subhead').lineHeight : 20,
    weight: _semantic ? FontWeight.w600 : FontWeight.w700,
    color: strong,
  );

  TextStyle get description => RaftTypography.inherited(
    t,
    size: _semantic ? t.typeSlot('footnote').fontSize : 12,
    line: _semantic ? t.typeSlot('footnote').lineHeight : 16,
    color: muted,
  );

  TextStyle get bodyMuted =>
      RaftTypography.inherited(t, size: 14, line: 20, color: muted);

  TextStyle get mono =>
      RaftTypography.mono(t, size: 14, line: 20, color: strong);

  TextStyle get monoBold => mono.copyWith(fontWeight: FontWeight.w700);

  TextStyle get alert => RaftTypography.inherited(
    t,
    size: 12,
    line: 16,
    weight: FontWeight.w700,
    color: t.colors['color-brutal-red'] ?? t.colors['danger'],
  );
}
