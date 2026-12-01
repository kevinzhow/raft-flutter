import 'raft/button.dart';
import 'delegated_face.dart' show RaftAvatarCorner;
export 'empty_state.dart';

import 'raft/css_box.dart' show raftControlBorderPx;
import 'interaction.dart';
import 'hover_region.dart';

import 'text_selection_toolbar.dart';

import 'dart:async' show unawaited;

import 'control_typography.dart';
import 'composer_composing_text.dart';
import 'composer_action_row.dart';
import 'composer_mention_undo.dart';
import 'composer_paste.dart';
import 'composer_editing.dart';
import 'composer_expand.dart';
import 'presentation.dart';
import 'markdown_editing.dart';
import 'markdown_autolink.dart';
import 'markdown_cjk_emphasis.dart';
import 'markdown_scrollbar.dart';
import 'message_semantics.dart';
import 'selected_text_quote.dart';
import 'message_body.dart' show raftBodyEndsInCode;
import 'message_row_recipe.dart';
import 'message_content_tokens.dart';
import 'raft/ui_tokens.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'mounted_reaction_recipe.dart';
import 'composer_recipe.dart';
import 'separator.dart';
import 'focus_visible.dart';
import 'system_inset.dart';
import 'tap_slop.dart';
import 'text_input_refresh.dart';
import 'composer_suggestions.dart';
import 'composer_send_key.dart';
import 'collapsible.dart';
import 'sidebar_indicators.dart';
import 'sidebar_thread_unread.dart';
import 'mouse_double_click.dart';
import 'name_description_row.dart';
import 'sidebar_text.dart';
import 'space.dart';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import 'raft_selection_area.dart';

import 'error_presentation.dart' show RaftToastHost;
import 'localization.dart';
import 'text_scaling.dart' show RaftChrome;
import 'toast.dart' show RaftToastController;

import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import 'theme.dart';
import 'recipes/badge.g.dart';
import 'recipes/composer_suggestion_list.g.dart';
import 'recipes/token_binding.dart';
import 'mounted_avatar_recipe.dart';
import 'raft/avatar.dart';
import 'design_primitives.dart';
import 'css_pixel_snap.dart';
import 'icons.dart';
import 'indicators.dart' show RaftBadge;
import 'panel_layout.dart' show RaftCssText, RaftCssLineBox;
import 'recipe_surface.dart';
export 'raft/button.dart' show RaftButton, RaftButtonVariant, RaftButtonSize;
import 'recipes/card.g.dart';
import 'recipes/recipe_router.dart' show resolveAuthoredClasses;
import 'tooltip.dart' show RaftTooltip;
import 'text_scaling.dart' show RaftScaled;
import 'sized_image.dart';

part 'composer_expansion_state.dart';

enum RaftPanelStyle { panel, card, legacyCard }

class RaftPanel extends StatelessWidget {
  const RaftPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.shadow = false,
    this.style,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  final bool shadow;
  final RaftPanelStyle? style;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final resolved =
        style ?? (shadow ? RaftPanelStyle.legacyCard : RaftPanelStyle.panel);
    final body = Material(
      type: MaterialType.transparency,
      textStyle: DefaultTextStyle.of(context).style,
      child: child,
    );
    switch (resolved) {
      case RaftPanelStyle.card:
        final rt = t.recipeTokens;
        final s = RaftCardRecipe.resolve(
          states: t.recipeStates(),
          tokens: rt,
        ).root;
        return RaftRecipeBox(
          style: s,
          tokens: rt,
          padding: padding.resolve(Directionality.of(context)),
          clip: true,
          child: body,
        );
      case RaftPanelStyle.legacyCard:
        final rt = t.recipeTokens;
        final s = resolveAuthoredClasses(
          ['border', 'border-line-muted', 'bg-layer-panel', 'shadow-raft-md'],
          t.recipeStates(),
          rt,
        );
        return RaftRecipeBox(
          style: s,
          tokens: rt,
          padding: padding.resolve(Directionality.of(context)),
          applyText: false,
          decorationOverride: null,
          child: body,
        );
      case RaftPanelStyle.panel:
        return Container(
          padding: padding,
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: t.border),
            borderRadius: BorderRadius.circular(t.radius),
          ),
          child: body,
        );
    }
  }
}

enum RaftAvatarKind { human, agent, server, app }

class RaftAvatar extends StatelessWidget {
  const RaftAvatar({
    super.key,
    required this.name,
    this.size = 36,
    this.uiSize,
    this.kind = RaftAvatarKind.human,
    this.imageUrl,
    this.content,
    this.mountedContext,
    this.presence,
    this.deactivated = false,
    this.muted = false,
    this.corner,
  });
  final String name;
  final double size;

  final Widget? corner;

  final RaftAvatarSize? uiSize;
  final RaftAvatarKind kind;
  final String? imageUrl;

  final Widget? content;

  final RaftMountedAvatarContext? mountedContext;
  final RaftAvatarPresence? presence;
  final bool deactivated;

  final bool muted;
  @override
  Widget build(BuildContext context) {
    final mountedRole = mountedContext;
    if (mountedRole != null) {
      final identity = switch (kind) {
        RaftAvatarKind.human => RaftMountedAvatarIdentity.human,
        RaftAvatarKind.agent => RaftMountedAvatarIdentity.agent,
        RaftAvatarKind.server => RaftMountedAvatarIdentity.server,
        RaftAvatarKind.app => RaftMountedAvatarIdentity.app,
      };
      final fallback = RaftMountedAvatarFallback(
        avatarContext: mountedRole,
        identity: identity,
        initials: name,
      );
      final mounted = RaftMountedAvatarFrame(
        name: name,
        avatarContext: mountedRole,
        identity: identity,
        extent: uiSize?.extent,
        presence: presence,
        deactivated: deactivated,
        muted: muted,
        child:
            content ??
            (imageUrl == null
                ? fallback
                : RaftSizedImage.avatar(
                    imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  )),
      );
      return corner == null
          ? mounted
          : RaftAvatarCorner(avatar: mounted, corner: corner!);
    }
    final sizeClass = uiSize ?? RaftAvatarSize.nearest(size);
    final identity = switch (kind) {
      RaftAvatarKind.human => RaftMountedAvatarIdentity.human,
      RaftAvatarKind.agent => RaftMountedAvatarIdentity.agent,
      RaftAvatarKind.server => RaftMountedAvatarIdentity.server,
      RaftAvatarKind.app => RaftMountedAvatarIdentity.app,
    };
    final initials = switch (kind) {
      RaftAvatarKind.human => raftAvatarInitials(name),
      RaftAvatarKind.agent => raftAvatarInitials(name, max: 1),
      RaftAvatarKind.server =>
        name.trim().isEmpty ? '' : raftAvatarInitials(name, max: 1),
      RaftAvatarKind.app =>
        name.trim().characters.take(2).toString().toUpperCase(),
    };
    final fallback = initials.isEmpty
        ? RaftAvatarPlaceholder(size: sizeClass)
        : RaftAvatarInitials(initials, size: sizeClass);
    final admitted = kind == RaftAvatarKind.agent && !deactivated && !muted
        ? presence
        : null;
    Widget avatar = RaftStickerAvatar(
      size: sizeClass,
      extent: uiSize == null ? size : null,
      type: identity == RaftMountedAvatarIdentity.human
          ? RaftAvatarType.human
          : RaftAvatarType.agent,
      presence: admitted?.light,
      presenceLabel: admitted?.label,
      child:
          content ??
          (imageUrl == null
              ? fallback
              : RaftSizedImage.avatar(
                  imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )),
    );
    if (muted) avatar = Opacity(opacity: .6, child: avatar);
    if (corner != null) {
      avatar = RaftAvatarCorner(
        avatar: avatar,
        corner: corner!,
        size: sizeClass,
      );
    }
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: avatar,
    );
  }
}

enum RaftNavItemRole { generic, search, activity, saved }

class RaftMountedSidebarNavigationRecipe extends RaftControlRecipe {
  const RaftMountedSidebarNavigationRecipe(
    super.tokens, {
    required this.role,
    required this.viewportWidth,
    required this.viewportHeight,
    super.selected,
    this.pointerPressed = false,
    this.accentSelection = false,
  }) : assert(role != RaftNavItemRole.generic);
  final RaftNavItemRole role;
  final bool pointerPressed;
  final bool accentSelection;
  final double viewportWidth, viewportHeight;
  bool get compact =>
      viewportHeight <= 600 ||
      (viewportWidth >= 768 && ((role != RaftNavItemRole.saved)));
  bool get active => selected && role != RaftNavItemRole.search;
  bool get phoneSaved =>
      role == RaftNavItemRole.saved &&
      viewportWidth < RaftLayoutMetrics.desktopBreakpoint;
  double get sourceBorder => phoneSaved ? 0 : 1;
  double get glyphSize => tokens.size(
    viewportWidth < 768
        ? 'size.sidebarEntryGlyphPhone'
        : 'size.sidebarEntryGlyph',
    fallback: 14,
  );
  double get glyphSlot => role == RaftNavItemRole.saved
      ? tokens.size(
          viewportWidth < 768
              ? 'size.sidebarSavedSlotPhone'
              : 'size.sidebarSavedSlot',
          fallback: glyphSize,
        )
      : glyphSize;
  double get gap => tokens.size(
    viewportWidth < 768
        ? 'space.sidebarEntryGapPhone'
        : 'space.sidebarEntryGap',
    fallback: 6,
  );
  double get marginBottom =>
      tokens.size('space.sidebarEntryMarginBottom', fallback: 4);
  double get marginTop =>
      tokens.size('space.sidebarEntryMarginTop', fallback: 0);
  double get fontSize => tokens.size(
    viewportWidth < 768
        ? role == RaftNavItemRole.saved
              ? 'type.sidebarSavedPhone.size'
              : 'type.sidebarEntryPhone.size'
        : role == RaftNavItemRole.saved
        ? 'type.sidebarSaved.size'
        : 'type.sidebarEntry.size',
    fallback: role == RaftNavItemRole.saved ? 13 : 14,
  );
  double get contentHeight => tokens.size(
    viewportWidth < 768
        ? role == RaftNavItemRole.saved
              ? 'type.sidebarSavedPhone.line'
              : 'type.sidebarEntryPhone.line'
        : role == RaftNavItemRole.saved
        ? 'type.sidebarSaved.line'
        : 'type.sidebarEntry.line',
    fallback: role == RaftNavItemRole.saved ? 19.5 : 20,
  );
  double get verticalInset => compact
      ? 4
      : (role == RaftNavItemRole.saved)
      ? 6
      : 8;
  double get sourceHeight {
    if (phoneSaved && !compact) {
      return RaftLayoutMetrics.sidebarRowHeight(tokens, viewportWidth);
    }
    final prefix = role == RaftNavItemRole.saved
        ? 'size.sidebarSaved'
        : 'size.sidebarEntry';
    final suffix = viewportHeight <= 600
        ? viewportWidth < 768
              ? 'PhoneCompact'
              : 'Compact'
        : viewportWidth < 768
        ? 'Phone'
        : '';
    return tokens.size(
      '$prefix$suffix',
      fallback: contentHeight + verticalInset * 2 + sourceBorder * 2,
    );
  }

  @override
  bool get transformsOnInteraction => false;
  @override
  EdgeInsets get padding => phoneSaved
      ? const EdgeInsets.symmetric(horizontal: RaftSpace.x3)
      : role == RaftNavItemRole.saved
      ? EdgeInsets.only(
          left: tokens.size('space.sidebarSavedStart', fallback: 6),
          right: tokens.size('space.sidebarSavedEnd', fallback: 6),
        )
      : const EdgeInsets.symmetric(horizontal: 8);
  @override
  BorderRadius get radius => BorderRadius.circular(
    role == RaftNavItemRole.saved
        ? tokens.size('radius.sidebarSaved', fallback: 6)
        : 0,
  );
  @override
  Gradient? get overlayGradient => null;
  @override
  double get insetHighlightAlpha => 0;
  @override
  Color get foreground => active && accentSelection
      ? tokens.colors['foreground-sidebar-item-active']!
      : role == RaftNavItemRole.saved && !active
      ? tokens.colors['foreground-sidebar-entry'] ?? tokens.muted
      : tokens.strong;
  @override
  Color foregroundFor({bool hovered = false}) =>
      ((hovered || pointerPressed)) && role == RaftNavItemRole.saved && !active
      ? tokens.ink
      : foreground;
  @override
  Color iconForegroundFor({bool hovered = false}) {
    if (active) return foregroundFor(hovered: hovered);
    final key = role == RaftNavItemRole.saved
        ? hovered || pointerPressed
              ? 'foreground-sidebar-saved-icon-hover'
              : 'foreground-sidebar-saved-icon'
        : 'foreground-sidebar-entry-icon';
    return tokens.colors[key] ?? foregroundFor(hovered: hovered);
  }

  @override
  Color get background => !active
      ? Colors.transparent
      : tokens.colors[accentSelection
            ? 'layer-sidebar-item-active'
            : 'fill-muted']!;
  @override
  Color backgroundFor({bool hovered = false}) {
    if (active || (!hovered && !pointerPressed)) {
      return background;
    }

    if (role != RaftNavItemRole.saved) {
      return tokens.colors['fill-muted']!;
    }
    return tokens.dark
        ? tokens.colors['ink-6']!
        : tokens.colors['fill-strong']!.withValues(
            alpha: tokens.colors['fill-strong']!.a * .8,
          );
  }

  @override
  Color backgroundForInteraction({
    bool hovered = false,
    bool pressed = false,
  }) => backgroundFor(hovered: hovered || pressed);
  @override
  BorderSide side({bool hovered = false}) => BorderSide(
    width: sourceBorder,
    color:
        (role == RaftNavItemRole.saved) ||
            (!active && !hovered && !pointerPressed)
        ? Colors.transparent
        : tokens.colors['line-strong']!,
  );
  @override
  TextStyle get textStyle => RaftTypography.heading(
    tokens,
    size: fontSize,
    line: contentHeight,
    weight: active && role == RaftNavItemRole.activity
        ? FontWeight.w700
        : raftFontWeight(
            tokens.size(
              viewportWidth < 768
                  ? 'type.sidebarEntryPhone.weight'
                  : 'type.sidebarEntry.weight',
              fallback: 500,
            ),
          ),
  ).copyWith(color: null);
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) {
    if (focused) {
      return [BoxShadow(color: tokens.colors['line-strong']!, spreadRadius: 2)];
    }
    if (!active && !hovered && !pressed) {
      return const [];
    }
    if ((role == RaftNavItemRole.saved)) {
      return const [];
    }

    return tokens.shadows;
  }

  TextStyle get savedCount =>
      RaftTypography.mono(
        tokens,
        size: tokens.size('type.sidebarMeta.size', fallback: 10),
        line: tokens.size('type.sidebarMeta.line', fallback: 15),
        color: tokens.colors['foreground-sidebar-meta'],
      ).copyWith(
        fontWeight: raftFontWeight(
          tokens.size('type.sidebarMeta.weight', fallback: 500),
        ),
      );
}

enum RaftConversationNavKind { channel, directMessage, directory }

enum RaftChannelGlyphVariant { mountedProduct, genericComponent }

class RaftMountedConversationControlRecipe extends RaftControlRecipe {
  const RaftMountedConversationControlRecipe(
    super.tokens, {
    super.selected,
    this.pointerPressed = false,
    this.menuOpen = false,
    this.phone = false,
    this.borderWidth,
  }) : super(kind: RaftControlKind.sidebar);
  final double? borderWidth;
  final bool pointerPressed;
  final bool phone;

  final bool menuOpen;
  @override
  bool get transformsOnInteraction => false;
  @override
  Gradient? get overlayGradient => null;
  @override
  double get insetHighlightAlpha => 0;
  @override
  BorderRadius get radius =>
      BorderRadius.circular(tokens.size('radius.sidebarItem', fallback: 6));
  @override
  EdgeInsets get padding => phone
      ? const EdgeInsets.symmetric(horizontal: RaftSpace.x3)
      : EdgeInsets.only(
          left: tokens.size('space.sidebarItemStart', fallback: 6),
          right: tokens.size('space.sidebarItemEnd', fallback: 6),
        );
  @override
  double get focusOutlineWidth => 2;
  @override
  double get focusOutlineOffset => 2;
  @override
  Color get focusRing => tokens.colors['line-strong']!;
  @override
  Color get foreground => selected
      ? tokens.colors['foreground-sidebar-item-active']!
      : tokens.colors['foreground-sidebar-item']!;
  @override
  Color foregroundFor({bool hovered = false}) =>
      hovered || pointerPressed || selected
      ? (tokens.colors['foreground-sidebar-item-active']!)
      : foreground;
  @override
  Color get background => !selected
      ? (menuOpen ? tokens.colors['fill-pressed']! : Colors.transparent)
      : tokens.colors['layer-sidebar-item-active']!;
  @override
  Color backgroundFor({bool hovered = false}) {
    if (selected || menuOpen || (!hovered && !pointerPressed)) {
      return background;
    }
    final color = tokens.colors['layer-sidebar-item-hover']!;
    return color.withValues(
      alpha:
          color.a *
          (tokens.dark
              ? 1
              : tokens.size('opacity.sidebarItemHover', fallback: .8)),
    );
  }

  @override
  Color backgroundForInteraction({
    bool hovered = false,
    bool pressed = false,
  }) => backgroundFor(hovered: hovered || pressed);
  @override
  BorderSide side({bool hovered = false}) => BorderSide(
    width: phone
        ? 0
        : borderWidth ?? tokens.size('stroke.sidebarItem', fallback: 1),
    color: selected
        ? tokens.colors['line-sidebar-item-active']!
        : Colors.transparent,
  );
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) => [
    if (selected && tokens.size('stroke.sidebarItemRing', fallback: 0) > 0)
      BoxShadow(
        color: tokens.colors['line-sidebar-item-ring']!,
        spreadRadius: tokens.size('stroke.sidebarItemRing', fallback: 0),
      ),
  ];
}

class RaftConversationNavigationRecipe {
  const RaftConversationNavigationRecipe(
    this.tokens, {
    required this.kind,
    this.channelGlyphVariant = RaftChannelGlyphVariant.mountedProduct,
  });
  final RaftTokens tokens;
  final RaftConversationNavKind kind;
  final RaftChannelGlyphVariant channelGlyphVariant;

  double? get glyphSize => kind == RaftConversationNavKind.directMessage
      ? null
      : channelGlyphVariant == RaftChannelGlyphVariant.mountedProduct
      ? tokens.size('size.sidebarItemGlyph', fallback: 14)
      : 14;
  double? get glyphSlotSize =>
      kind == RaftConversationNavKind.channel &&
          channelGlyphVariant == RaftChannelGlyphVariant.mountedProduct
      ? tokens.size('size.sidebarItemSlot', fallback: 18)
      : null;
  double get glyphStrokeWidth =>
      kind == RaftConversationNavKind.channel &&
          channelGlyphVariant == RaftChannelGlyphVariant.genericComponent
      ? 1.5
      : 2;

  TextStyle? titleStyle({
    required bool loudUnread,
    double viewportWidth = 1280,
    bool selected = false,
  }) =>
      (kind == RaftConversationNavKind.directMessage ||
          channelGlyphVariant == RaftChannelGlyphVariant.mountedProduct)
      ? RaftTypography.heading(
          tokens,
          size: tokens.size(
            viewportWidth < 768
                ? 'type.sidebarItemPhone.size'
                : 'type.sidebarItem.size',
            fallback: 14,
          ),
          line: tokens.size(
            viewportWidth < 768
                ? 'type.sidebarItemPhone.line'
                : 'type.sidebarItem.line',
            fallback: 20,
          ),
          weight: loudUnread
              ? FontWeight.w700
              : selected
              ? raftFontWeight(
                  tokens.size('type.sidebarItemActive.weight', fallback: 500),
                )
              : raftFontWeight(
                  tokens.size(
                    viewportWidth < 768
                        ? 'type.sidebarItemPhone.weight'
                        : 'type.sidebarItem.weight',
                    fallback: 500,
                  ),
                ),
        )
      : null;

  double rowHeight({
    required double viewportWidth,
    required double viewportHeight,
  }) => RaftLayoutMetrics.sidebarRowHeight(tokens, viewportWidth);

  double get countHeight => tokens.size('size.sidebarCount', fallback: 16);
  double get countMinimumWidth => countHeight;
  EdgeInsets get countPadding => EdgeInsets.symmetric(
    horizontal: tokens.size('space.sidebarCountInline', fallback: 4),
    vertical: 0,
  );
  double get countLayoutEdge =>
      tokens.size('space.sidebarCountEdge', fallback: 1);
  Color get countBackground => tokens.colors['layer-sidebar-count']!;
  Color get countForeground => tokens.colors['foreground-sidebar-count']!;
  BoxDecoration get countDecoration => BoxDecoration(
    color: countBackground,
    border: Border.all(
      color: tokens.colors['line-sidebar-count']!,
      width: tokens.size('stroke.sidebarCount', fallback: 0),
      strokeAlign: BorderSide.strokeAlignInside,
    ),
    borderRadius: BorderRadius.circular(
      tokens.size('radius.sidebarCount', fallback: 4),
    ),
  );
  TextStyle get countTextStyle =>
      RaftTypography.body(
        tokens,
        size: tokens.size('type.sidebarCount.size', fallback: 10),
        line: tokens.size('type.sidebarCount.line', fallback: 10),
        weight: raftFontWeight(
          tokens.size('type.sidebarCount.weight', fallback: 400),
        ),
      ).copyWith(
        fontFamily: tokens.fontFamily('font.sidebarCount'),
        fontFamilyFallback: tokens.fontFamilyFallback('font.sidebarCount'),
        color: countForeground,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

class RaftSidebarUnreadCount extends StatelessWidget {
  const RaftSidebarUnreadCount({super.key, required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final recipe = RaftConversationNavigationRecipe(
      RaftTokens.of(context),
      kind: RaftConversationNavKind.directMessage,
    );
    final bounded = RaftChrome.boundedScalerOf(context);
    final size = recipe.countTextStyle.fontSize ?? 11;
    final grown = bounded.scale(size) > size + 1e-6;
    return Container(
      height: grown ? null : recipe.countHeight,
      constraints: BoxConstraints(
        minWidth: recipe.countMinimumWidth,
        minHeight: grown ? recipe.countHeight : 0,
      ),
      padding: recipe.countPadding,
      decoration: BoxDecoration(
        color: recipe.countBackground,
        boxShadow: [
          if (recipe.tokens.size('stroke.sidebarCountRing', fallback: 0) > 0)
            BoxShadow(
              color: recipe.tokens.colors['line-sidebar-count-ring']!,
              spreadRadius: recipe.tokens.size(
                'stroke.sidebarCountRing',
                fallback: 0,
              ),
            ),
        ],
        borderRadius: recipe.countDecoration.borderRadius,
        border: Border.all(
          color: Colors.transparent,
          width: recipe.countLayoutEdge,
        ),
      ),
      foregroundDecoration: BoxDecoration(
        border: recipe.countDecoration.border,
        borderRadius: recipe.countDecoration.borderRadius,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: grown ? 1 : null,
        child: RaftSidebarText(
          count > 99 ? '99+' : '$count',
          style: recipe.countTextStyle,
          textScaler: bounded,
        ),
      ),
    );
  }
}

class RaftConversationUnreadCount extends StatelessWidget {
  const RaftConversationUnreadCount({
    super.key,
    required this.count,
    required this.kind,
  });
  final int count;
  final RaftConversationNavKind kind;
  @override
  Widget build(BuildContext context) {
    return RaftSidebarUnreadCount(count: count);
  }
}

class RaftNavItem extends StatelessWidget {
  const RaftNavItem({
    super.key,
    required this.label,
    this.icon,
    this.glyph,
    this.glyphSize,
    required this.onTap,
    this.selected = false,
    this.unread = 0,
    this.accentSelection = false,
    this.trailing,
    this.leading,
    this.description,
    this.labelSuffix,
    this.tag,
    this.role = RaftNavItemRole.generic,
    this.precededByEntry = false,
    this.viewportHeight,
    this.count,
    this.conversationKind,
    this.channelGlyphVariant = RaftChannelGlyphVariant.mountedProduct,
    this.joined = true,
    this.activityMuted = false,
    this.hasDraft = false,
    this.mention = false,
    this.quietNew = false,
    this.markedUnread = false,
    this.threadUnread = 0,
    this.threadUnreadLabel = '',
    this.providerBadge,
    this.onDoubleClick,
    this.ignoreSecondClick = false,
    this.wrap = false,
    this.onContextMenu,
    this.contextMenuOnLongPress = true,
    this.menuOpen = false,
    this.activityText,
    this.metaText,
  }) : assert(icon != null || glyph != null || leading != null),
       assert(conversationKind == null || role == RaftNavItemRole.generic);
  final String label;
  final IconData? icon;
  final RaftGlyph? glyph;
  final double? glyphSize;
  final VoidCallback onTap;
  final bool selected;
  final bool accentSelection;
  final int unread;
  final Widget? trailing, leading;
  final String? description, labelSuffix;

  final Widget? tag;
  final RaftNavItemRole role;

  final bool precededByEntry;
  final double? viewportHeight;

  final int? count;

  final RaftConversationNavKind? conversationKind;
  final RaftChannelGlyphVariant channelGlyphVariant;

  final bool joined, activityMuted, hasDraft;

  final bool mention;

  final bool quietNew;

  final bool markedUnread;

  final int threadUnread;
  final String threadUnreadLabel;

  final String? providerBadge;

  final VoidCallback? onDoubleClick;

  final bool ignoreSecondClick;

  VoidCallback get _tap => ignoreSecondClick
      ? () {
          if (!RaftMouseDoubleClick.secondClick) onTap();
        }
      : onTap;

  final bool wrap;

  final ValueChanged<Offset>? onContextMenu;

  final bool contextMenuOnLongPress;

  final bool menuOpen;

  final ValueListenable<String?>? activityText;

  final String? metaText;
  bool get _channel => conversationKind == RaftConversationNavKind.channel;
  bool get _mutedIcon => _channel && joined && activityMuted;
  bool get _mention => mention && _channel && joined;
  bool get _quietNew => quietNew && _channel && !joined && unread <= 0;
  bool get _threadSegment => threadUnread > 0 && _channel && joined;
  bool get _loudUnread =>
      (unread > 0 || _threadSegment) && (!_channel || joined && !_mutedIcon);
  bool get _markedDot =>
      markedUnread && unread <= 0 && !_threadSegment && !_quietNew;
  bool get _markedTone =>
      _markedDot && (_channel ? joined && !_mutedIcon : !activityMuted);
  bool get _dimmed => _channel && !selected && !joined;
  Color? _titleColor(BuildContext context, RaftTokens t) => _dimmed
      ? t.colors['foreground-placeholder']
      : _channel && activityMuted
      ? t.colors['foreground-muted']
      : conversationKind == null
      ? t.strong
      : DefaultTextStyle.of(context).style.color;
  Widget _title(RaftTokens t, TextStyle style) => labelSuffix == null
      ? RaftSidebarText(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        )
      : RaftSidebarText.rich(
          TextSpan(
            text: label,
            children: [
              TextSpan(
                text: ' $labelSuffix',
                style: style.copyWith(
                  color: t.colors['foreground-placeholder'],
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
  @override
  Widget build(BuildContext context) => activityText == null
      ? _build(context, null)
      : ValueListenableBuilder<String?>(
          valueListenable: activityText!,
          builder: (context, value, _) => _build(context, value),
        );

  Widget _build(BuildContext context, String? activityValue) {
    final t = RaftTokens.of(context);
    if (role != RaftNavItemRole.generic) {
      return RaftMouseDoubleClick(
        onDoubleClick: onDoubleClick,
        child: _mounted(context, t),
      );
    }
    final activity = unread == 0 && (activityValue?.isNotEmpty ?? false)
        ? activityValue
        : null;
    final description = this.description;
    final metadata = unread == 0 ? activity ?? metaText : null;
    final conversation = conversationKind == null
        ? null
        : RaftConversationNavigationRecipe(
            t,
            kind: conversationKind!,
            channelGlyphVariant: channelGlyphVariant,
          );
    final phoneConversation =
        conversation != null &&
        conversationKind != RaftConversationNavKind.directory &&
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint;
    final leading =
        this.leading ??
        (glyph != null
            ? RaftIcon(
                glyph!,
                size: glyphSize ?? conversation?.glyphSize ?? (18),
                strokeWidth: conversation?.glyphStrokeWidth ?? 2,
                color: _dimmed
                    ? t.colors['foreground-placeholder']
                    : t.colors[selected && conversationKind != null
                          ? 'foreground-sidebar-item-icon-active'
                          : 'foreground-sidebar-item-icon'],
              )
            : RaftSymbol(
                icon!,
                size: conversation?.glyphSize ?? (18),
                color: _dimmed
                    ? t.colors['foreground-placeholder']
                    : t.colors[selected && conversationKind != null
                          ? 'foreground-sidebar-item-icon-active'
                          : 'foreground-sidebar-item-icon'],
              ));
    Widget wrappedTitle(BuildContext context) {
      final style =
          RaftTypography.heading(
            t,
            size: 14,
            line: 17.5,
            weight:
                _loudUnread ||
                    _markedTone ||
                    (description != null && unread > 0)
                ? FontWeight.w700
                : FontWeight.w500,
          ).copyWith(
            color: description != null
                ? (DefaultTextStyle.of(context).style.color)
                : _titleColor(context, t),
          );
      final text = RaftSidebarText(label, style: style);
      if (description == null) return text;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          text,
          const SizedBox(height: 2),
          RaftSidebarText(
            description,
            style: RaftTypography.heading(
              t,
              size: 12,
              line: 15,
              weight: FontWeight.w500,
            ).copyWith(color: t.colors['foreground-muted']),
          ),
        ],
      );
    }

    Widget titleContent(BuildContext context) => wrap
        ? wrappedTitle(context)
        : description == null
        ? _title(
            t,
            (conversation?.titleStyle(
                      loudUnread: _loudUnread || _markedTone,
                      selected: selected,
                      viewportWidth: MediaQuery.sizeOf(context).width,
                    ) ??
                    RaftTypography.body(
                      t,
                      size: 13,
                      line: 20,
                      weight: selected || unread > 0
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ))
                .copyWith(color: _titleColor(context, t)),
          )
        : RaftNameDescriptionRow(
            hasTag: tag != null,
            children: [
              _title(
                t,
                (conversation?.titleStyle(
                          loudUnread: unread > 0,
                          selected: selected,
                          viewportWidth: MediaQuery.sizeOf(context).width,
                        ) ??
                        RaftTypography.heading(
                          t,
                          size: 14,
                          line: 20,
                          weight: unread > 0
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ))
                    .copyWith(color: DefaultTextStyle.of(context).style.color),
              ),
              Padding(
                padding: EdgeInsets.only(top: tag == null ? 0 : 2),
                child: RaftSidebarText(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      RaftTypography.heading(
                        t,
                        size: t.size('type.sidebarSubtitle.size', fallback: 12),
                        line: t.size('type.sidebarSubtitle.line', fallback: 16),
                        weight: raftFontWeight(
                          t.size('type.sidebarSubtitle.weight', fallback: 500),
                        ),
                      ).copyWith(
                        color: selected
                            ? t.colors['foreground-sidebar-item-active']
                            : t.colors['foreground-muted'],
                      ),
                ),
              ),
              if (tag != null) RaftCssPixelSnap(child: tag!),
            ],
          );
    Widget titleWithIndicators(BuildContext context) =>
        _mutedIcon || providerBadge != null
        ? Row(
            children: [
              Flexible(child: titleContent(context)),
              if (providerBadge != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: RaftBadge(
                    label: providerBadge!,
                    appearance: RaftBadgeRecipeAppearance.soft,
                    variant: RaftBadgeRecipeVariant.accent,
                  ),
                ),
              if (_mutedIcon)
                RaftSidebarMutedIcon(
                  label: raftText(context, 'Activity muted'),
                ),
            ],
          )
        : titleContent(context);
    Widget row(bool pointerPressed) => RaftControl(
      recipe: conversationKind == null
          ? null
          : RaftMountedConversationControlRecipe(
              t,
              selected: selected,
              pointerPressed: pointerPressed,
              menuOpen: menuOpen,
              phone: phoneConversation,
              borderWidth: raftControlBorderPx(
                context,
                t.size('stroke.sidebarItem', fallback: 1),
              ),
            ),
      onPressed: _tap,
      selected: selected,
      minimumTargetSize: conversationKind != null
          ? conversation!.rowHeight(
                  viewportWidth: MediaQuery.sizeOf(context).width,
                  viewportHeight:
                      viewportHeight ?? MediaQuery.sizeOf(context).height,
                ) -
                (wrap ? 2 : 0)
          : null,
      kind: RaftControlKind.sidebar,
      visualHeight: conversationKind != null
          ? conversation!.rowHeight(
                  viewportWidth: MediaQuery.sizeOf(context).width,
                  viewportHeight:
                      viewportHeight ?? MediaQuery.sizeOf(context).height,
                ) -
                (wrap ? 2 : 0)
          : 32,
      flexibleHeight: wrap,
      padding: wrap
          ? EdgeInsets.symmetric(
              horizontal: phoneConversation ? RaftSpace.x3 : 6,
              vertical: 6,
            )
          : null,
      variant: selected ? RaftControlVariant.surface : RaftControlVariant.ghost,
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: wrap
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (conversation?.glyphSlotSize case final double slot)
              SizedBox.square(
                dimension: slot,
                child: Center(child: leading),
              )
            else
              leading,
            SizedBox(width: t.size('space.sidebarItemGap', fallback: 6)),
            Expanded(child: titleWithIndicators(context)),
            if (_mutedIcon && (unread > 0 || hasDraft))
              const SizedBox(width: 4),
            if (_mention) ...[
              SizedBox(width: t.size('space.sidebarItemGap', fallback: 6) + 4),
              RaftSidebarMentionMarker(
                label: raftText(context, 'Mentioned you'),
              ),
              SizedBox(width: t.size('space.sidebarItemGap', fallback: 6)),
            ],
            if (!_mention &&
                (trailing != null ||
                    unread > 0 ||
                    _threadSegment ||
                    _quietNew ||
                    _markedDot ||
                    hasDraft ||
                    metadata?.isNotEmpty == true))
              SizedBox(width: t.size('space.sidebarItemGap', fallback: 6)),
            if (!_channel &&
                unread <= 0 &&
                (hasDraft || metadata?.isNotEmpty == true))
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * .58),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasDraft) const RaftSidebarDraftIcon(),
                    if (hasDraft && metadata?.isNotEmpty == true)
                      const SizedBox(width: 6),
                    if (metadata?.isNotEmpty == true)
                      Flexible(
                        child: ExcludeSemantics(
                          child: RaftSidebarText(
                            metadata!,
                            key: Key(
                              activity == null
                                  ? 'nav-item-runtime'
                                  : 'nav-item-activity',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: activity == null
                                ? RaftTypography.mono(
                                    t,
                                    size: t.size(
                                      'type.sidebarMeta.size',
                                      fallback: 12,
                                    ),
                                    line: t.size(
                                      'type.sidebarMeta.line',
                                      fallback: 16,
                                    ),
                                    color: selected
                                        ? t.colors['foreground-sidebar-item-active']
                                        : t.colors['foreground-sidebar-meta'],
                                  ).copyWith(
                                    fontWeight: raftFontWeight(
                                      t.size(
                                        'type.sidebarMeta.weight',
                                        fallback: 400,
                                      ),
                                    ),
                                  )
                                : RaftTypography.heading(
                                    t,
                                    size: t.size(
                                      'type.sidebarSubtitle.size',
                                      fallback: 13,
                                    ),
                                    line: t.size(
                                      'type.sidebarSubtitle.line',
                                      fallback: 18,
                                    ),
                                    weight: raftFontWeight(
                                      t.size(
                                        'type.sidebarSubtitle.weight',
                                        fallback: 400,
                                      ),
                                    ),
                                    color: selected
                                        ? t.colors['foreground-sidebar-item-active']
                                        : t.colors['foreground-muted'],
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else if (trailing != null)
              trailing!
            else if (_threadSegment)
              Padding(
                padding: EdgeInsets.only(left: _mention ? 4 : 0),
                child: RaftSidebarThreadUnreadCount(
                  unread: unread,
                  threads: threadUnread,
                  label: threadUnreadLabel,
                  loud: _loudUnread,
                ),
              )
            else if (unread > 0 && _channel && !_loudUnread)
              Padding(
                padding: EdgeInsets.only(left: _mention ? 4 : 0),
                child: RaftSidebarQuietUnreadCount(count: unread),
              )
            else if (unread > 0 && conversationKind != null)
              wrap && !_channel
                  ? SizedBox(
                      height: 18,
                      child: Center(
                        child: RaftConversationUnreadCount(
                          count: unread,
                          kind: conversationKind!,
                        ),
                      ),
                    )
                  : RaftConversationUnreadCount(
                      count: unread,
                      kind: conversationKind!,
                    )
            else if (unread > 0)
              RaftSidebarUnreadCount(count: unread)
            else if (_quietNew)
              RaftSidebarQuietNewDot(label: raftText(context, 'New messages'))
            else if (_markedDot)
              KeyedSubtree(
                key: const ValueKey('sidebar-marked-unread-dot'),
                child: RaftSidebarQuietNewDot(
                  label: raftText(context, 'Marked as unread'),
                ),
              )
            else if (hasDraft && conversationKind != null)
              wrap && !_channel
                  ? const SizedBox(
                      height: 18,
                      child: Center(child: RaftSidebarDraftIcon()),
                    )
                  : const RaftSidebarDraftIcon(),
          ],
        ),
      ),
    );
    final semanticLabel = description == null ? label : '$label $description';
    final stateLabel = [
      unread > 0
          ? raftFormat(context, '{label}, {count} unread', {
              'label': semanticLabel,
              'count': unread,
            })
          : semanticLabel,
      if (_threadSegment) '$threadUnread $threadUnreadLabel',
      if (_mutedIcon) raftText(context, 'Activity muted'),
      if (_quietNew) raftText(context, 'New messages'),
      if (_markedDot) raftText(context, 'Marked as unread'),
      if (_channel && !joined) raftText(context, 'Not joined'),
      if (hasDraft &&
          unread <= 0 &&
          !_threadSegment &&
          conversationKind != null)
        raftText(context, 'Draft'),
    ].join(', ');
    const halfRowGap = RaftLayoutMetrics.sidebarRowGap / 2;
    final geometry = t.themeOverrides?.geometry;
    final item = Semantics(
      selected: selected,
      onTap: _tap,
      button: true,
      label: stateLabel,
      excludeSemantics: true,
      child: conversationKind == null
          ? row(false)
          : Padding(
              padding: EdgeInsets.only(
                top: geometry?['space.sidebarItemMarginTop'] ?? halfRowGap,
                bottom:
                    geometry?['space.sidebarItemMarginBottom'] ?? halfRowGap,
              ),
              child: _MountedNavigationPointerSurface(
                builder: (pressed) =>
                    RaftDensityScope.of(context) == RaftDensity.touch
                    ? RaftTouchTarget(child: row(pressed))
                    : row(pressed),
              ),
            ),
    );
    if (onContextMenu == null) {
      return RaftMouseDoubleClick(onDoubleClick: onDoubleClick, child: item);
    }
    return RaftMouseDoubleClick(
      onDoubleClick: onDoubleClick,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapDown: (d) => onContextMenu!(d.globalPosition),
        onLongPressStart: contextMenuOnLongPress
            ? (d) => onContextMenu!(d.globalPosition)
            : null,
        child: item,
      ),
    );
  }

  Widget _mounted(BuildContext context, RaftTokens t) {
    return _MountedNavigationPointerSurface(
      builder: (pointerPressed) {
        final size = MediaQuery.sizeOf(context);
        final recipe = RaftMountedSidebarNavigationRecipe(
          t,
          role: role,
          viewportWidth: size.width,
          viewportHeight: viewportHeight ?? size.height,
          selected: selected,
          pointerPressed: pointerPressed,
          accentSelection: accentSelection,
        );
        final saved =
            role == RaftNavItemRole.saved && count != null && count! > 0;
        final savedLabel = saved
            ? Localizations.localeOf(context).languageCode == 'zh'
                  ? '$count 项'
                  : '$count'
            : '';
        return Padding(
          padding: EdgeInsets.only(
            top: precededByEntry
                ? (recipe.marginTop - recipe.marginBottom).clamp(
                    0,
                    double.infinity,
                  )
                : recipe.marginTop,
            bottom: recipe.marginBottom,
          ),
          child: Semantics(
            selected: selected,
            button: true,
            onTap: _tap,
            excludeSemantics: true,
            label: saved
                ? '$label, $savedLabel'
                : unread > 0
                ? raftFormat(context, '{label}, {count} unread', {
                    'label': label,
                    'count': unread,
                  })
                : label,
            child: RaftControl(
              kind: RaftControlKind.sidebar,
              selected: selected,
              visualHeight: recipe.sourceHeight,
              minimumTargetSize: recipe.sourceHeight,
              recipe: recipe,
              onPressed: _tap,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: recipe.glyphSlot,
                    child: Center(
                      child: glyph != null
                          ? RaftIcon(glyph!, size: recipe.glyphSize)
                          : RaftSymbol(icon!, size: recipe.glyphSize),
                    ),
                  ),
                  SizedBox(width: recipe.gap),
                  Expanded(
                    child: RaftSidebarText(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (trailing != null)
                    trailing!
                  else if (saved)
                    RaftSidebarText(savedLabel, style: recipe.savedCount)
                  else if (role == RaftNavItemRole.activity && unread > 0)
                    RaftSidebarUnreadCount(count: unread),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MountedNavigationPointerSurface extends StatefulWidget {
  const _MountedNavigationPointerSurface({required this.builder});
  final Widget Function(bool pressed) builder;
  @override
  State<_MountedNavigationPointerSurface> createState() =>
      _MountedNavigationPointerSurfaceState();
}

class _MountedNavigationPointerSurfaceState
    extends State<_MountedNavigationPointerSurface> {
  int? pointer;
  void release(int id) {
    if (mounted && id == pointer) {
      setState(() => pointer = null);
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      if (pointer == null && (event.buttons & 1) == 1) {
        setState(() => pointer = event.pointer);
      }
    },
    onPointerUp: (event) => release(event.pointer),
    onPointerCancel: (event) => release(event.pointer),
    child: widget.builder(pointer != null),
  );
}

class RaftMessageTile extends StatelessWidget {
  const RaftMessageTile({
    super.key,
    required this.author,
    required this.content,
    required this.timestamp,
    this.continuationTimestamp,
    this.timestampTooltip,
    this.onThread,
    this.onTouchTap,
    this.onTouchDoubleTap,
    this.onActions,
    this.onActionsAt,
    this.onLink,
    this.threadLabel,
    this.threadPreview,
    this.readStatus,
    this.bodyTrailing,
    this.taskReference,
    this.taskList,
    this.savedIndicator,
    this.threadRepliesBadge,
    this.badge,
    this.departureLabel,
    this.modelLabel,
    this.subtitle,
    this.delegatedLabel,
    this.avatar,
    this.attachments = const [],
    this.translation,
    this.onAttachment,
    this.attachmentBuilder,
    this.attachmentGallery,
    this.reactions = const [],
    this.reactedEmojis = const {},
    this.failedReactionEmojis = const {},
    this.reactionViewerId,
    this.onReaction,
    this.onReact,
    this.onReactionAdd,
    this.collapseLongMessages = true,
    this.initiallyExpanded = false,
    this.onMessageExpanded,
    this.bodyFontSize,
    this.body,
    this.hoverToolbar,
    this.selectionLeading,
    this.checked = false,
    this.onAuthor,
    this.onAuthorMenu,
    this.onTap,
    this.rowContext = RaftMessageRowContext.main,
    this.continuation = false,
    this.followedBy,
    this.followsSystem = false,
    this.coarsePointer = false,
    this.popupOpen = false,
    this.highlighted = false,
    this.searchMatch = false,
    this.compactSemantics = false,
    this.semanticsContent,
    this.semanticsActions = const [],
  });
  final String author, content, timestamp;

  final String? continuationTimestamp, timestampTooltip;
  final RaftMessageRowContext rowContext;
  final String? threadLabel, badge;

  final bool compactSemantics;

  final String? semanticsContent;
  final List<RaftMessageSemanticsAction> semanticsActions;

  final String? departureLabel;

  final String? modelLabel, subtitle;

  final String? delegatedLabel;
  final Widget? avatar;
  final bool collapseLongMessages;

  final bool initiallyExpanded;

  final void Function(bool expanded, BuildContext row)? onMessageExpanded;
  final double? bodyFontSize;

  final Widget? body, threadPreview, taskReference;
  final bool searchMatch;

  final Widget? taskList;

  final Widget? readStatus;
  final Widget? bodyTrailing;

  final Widget? savedIndicator;

  final Widget? threadRepliesBadge;

  final Widget? translation;
  final VoidCallback? onThread, onActions, onReact;

  final VoidCallback? onTouchTap;
  final ValueChanged<Offset>? onTouchDoubleTap;
  final ValueChanged<Offset>? onActionsAt;
  final void Function(String href)? onLink;
  final List<Map<String, dynamic>> attachments, reactions;
  final Set<String> reactedEmojis, failedReactionEmojis;

  final String? reactionViewerId;
  final void Function(Map<String, dynamic>)? onAttachment;
  final Widget Function(Map<String, dynamic>)? attachmentBuilder;
  final Widget? attachmentGallery;
  final void Function(String)? onReaction;
  final void Function(BuildContext anchor)? onReactionAdd;

  final Widget? hoverToolbar;

  final Widget? selectionLeading;
  final bool checked;
  final VoidCallback? onAuthor, onTap;

  final ValueChanged<Offset>? onAuthorMenu;
  final bool continuation, coarsePointer, popupOpen, highlighted;

  final RaftMessageFollowedBy? followedBy;
  final bool followsSystem;

  Widget withContinuationLabel(BuildContext context, Widget content) {
    final label = delegatedLabel;
    if (label == null || !continuation) return content;
    final t = RaftTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        content,
        RaftCssText(
          label,
          key: const ValueKey('message-delegated-continuation'),
          style: t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted),
        ),
      ],
    );
  }

  Widget compactProse(Widget prose) => compactSemantics
      ? RaftMessageProseSemantics(
          links: raftMessageSemanticsLinks(content),
          onLink: onLink,
          child: prose,
        )
      : prose;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final effectiveBodyFontSize =
        bodyFontSize ?? RaftMessageSizeTier.md.bodySizeFor(t);
    final recipe = RaftMessageRowRecipe(
      t,
      viewportWidth: MediaQuery.sizeOf(context).width,
      rowContext: rowContext,
      sizeTier: RaftMessageSizeTier.forDisplay(t, effectiveBodyFontSize),
    );
    return RaftMessageRow(
      author: author,
      timestamp: timestamp,
      continuationTimestamp: continuationTimestamp,
      timestampTooltip: timestampTooltip,
      semanticsLabel: compactSemantics
          ? [
              author,
              ?departureLabel,
              if (badge != null && badge!.trim().isNotEmpty) badge!,
              if (timestamp.isNotEmpty) timestamp,
            ].join(', ')
          : null,
      semanticsText: compactSemantics
          ? raftMessageSemanticsText(context, semanticsContent ?? content)
          : '',
      semanticsActions: semanticsActions,
      avatar: avatar ?? RaftAvatar(name: author, size: 32),
      onAuthor: onAuthor,
      onAuthorMenu: onAuthorMenu,
      onActions: onActions,
      onActionsAt: onActionsAt,
      onTap: onTap,
      onTouchTap: onTouchTap,
      onTouchDoubleTap: onTouchDoubleTap,
      rowContext: rowContext,
      continuation: continuation,
      followedBy: followedBy,
      followsSystem: followsSystem,
      bodyEndsInCode: followedBy != null && raftBodyEndsInCode(content),
      sizeTier: RaftMessageSizeTier.forDisplay(t, effectiveBodyFontSize),
      coarsePointer: coarsePointer,
      popupOpen: popupOpen,
      highlighted: highlighted,
      searchMatch: searchMatch,
      toolbar: hoverToolbar,
      selectionLeading: selectionLeading,
      checked: checked,
      subtitle: subtitle,
      metadata:
          modelLabel == null &&
              badge == null &&
              departureLabel == null &&
              (delegatedLabel == null || continuation)
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (modelLabel != null && modelLabel!.trim().isNotEmpty)
                  Flexible(
                    child: RaftTooltip(
                      onlyWhenTruncated: true,
                      message: modelLabel!,
                      child: RaftCssText(
                        modelLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: recipe.modelLabelStyle,
                      ),
                    ),
                  ),
                if (badge != null)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        badge!,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: recipe.time.copyWith(fontSize: 10),
                      ),
                    ),
                  ),
                if (departureLabel != null)
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: t.colors['fill-muted'],
                        border: Border.all(color: t.colors['line-muted']!),
                      ),
                      child: RaftCssText(
                        departureLabel!,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: recipe.body.copyWith(
                          fontSize: 10,
                          height: null,
                          fontWeight: FontWeight.w700,
                          color: t.muted,
                        ),
                      ),
                    ),
                  ),
                if (delegatedLabel != null && !continuation)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: RaftCssText(
                        delegatedLabel!,
                        key: const ValueKey('message-delegated-by'),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(
                          RaftTypeScale.caption,
                          color: t.ui.foregroundMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      content: withContinuationLabel(
        context,
        RaftCollapsible(
          enabled: collapseLongMessages,
          initiallyExpanded: initiallyExpanded,
          onExpandedChanged: onMessageExpanded,
          child:
              body ??
              compactProse(
                RaftSelectionArea(
                  child: MarkdownBody(
                    data: content,
                    scrollbarBuilder: buildMarkdownScrollbar,
                    inlineSyntaxes: [
                      ...raftCjkEmphasisSyntaxes(),
                      RaftBareUrlSyntax(),
                    ],
                    onTapLink: (_, href, _) {
                      if (href != null) onLink?.call(href);
                    },
                    styleSheet:
                        MessageContentRecipe(
                              t,
                              fontSize: effectiveBodyFontSize,
                              mountedMessage: true,
                            )
                            .stylesheet(context)
                            .copyWith(
                              code: TextStyle(
                                fontFamily: t.monoFont,
                                fontSize: 12,
                                color: t.ink,
                                backgroundColor: t.sidebar,
                              ),
                              codeblockDecoration: BoxDecoration(
                                color: t.sidebar,
                                borderRadius: BorderRadius.circular(t.radius),
                              ),
                            ),
                  ),
                ),
              ),
        ),
      ),
      attachments: attachments.isEmpty
          ? null
          : attachmentGallery ??
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: attachments
                      .map(
                        (a) =>
                            attachmentBuilder?.call(a) ??
                            RaftButton.outlined(
                              onPressed: () => onAttachment?.call(a),
                              icon: const Icon(Icons.attach_file, size: 16),
                              label: Text(
                                '${a['filename'] ?? a['name'] ?? 'Attachment'}',
                              ),
                            ),
                      )
                      .toList(),
                ),
      translation: translation,
      inlineReplies: threadPreview,
      readStatus: readStatus,
      bodyTrailing: bodyTrailing,
      footer:
          taskReference == null &&
              taskList == null &&
              savedIndicator == null &&
              threadRepliesBadge == null &&
              reactions.isEmpty &&
              (threadPreview != null ||
                  onThread == null ||
                  hoverToolbar != null)
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?taskList,
                if (taskReference != null ||
                    savedIndicator != null ||
                    threadRepliesBadge != null ||
                    reactions.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ?taskReference,
                      ?savedIndicator,
                      ?threadRepliesBadge,
                      ...reactions
                          .where(
                            (r) =>
                                r['emoji'] is String &&
                                r['count'] is int &&
                                r['count'] > 0,
                          )
                          .map((r) {
                            final reacted = reactedEmojis.contains(r['emoji']);
                            final reactors = raftReactionReactors(
                              context,
                              r,
                              viewerId: reactionViewerId,
                              reacted: reacted,
                            );
                            return RaftReactionReactorsHover(
                              key: ValueKey('reaction-reactors-${r['emoji']}'),
                              emoji: r['emoji'],
                              names: reactors.names,
                              hiddenCount: reactors.hidden,
                              child: RaftMountedReaction(
                                key: ValueKey('reaction-${r['emoji']}'),
                                label: '${r['emoji']}: ${r['count']}',
                                glyph: RaftReactionGlyph(r['emoji']),
                                count: r['count'],
                                reacted: reacted,
                                failure: failedReactionEmojis.contains(
                                  r['emoji'],
                                ),
                                onPressed: onReaction == null
                                    ? null
                                    : () => onReaction!(r['emoji']),
                              ),
                            );
                          })
                          .toList(),
                      if (RaftInteraction.of(context).touch &&
                          reactions.any(
                            (r) =>
                                r['emoji'] is String &&
                                r['count'] is int &&
                                r['count'] > 0,
                          ) &&
                          (onReactionAdd != null || onReact != null))
                        Builder(
                          builder: (anchor) => RaftMountedReactionAdd(
                            key: const ValueKey('message-reaction-add'),
                            label: raftText(context, 'Add reaction'),
                            onPressed: () {
                              if (onReactionAdd != null) {
                                onReactionAdd!(anchor);
                              } else {
                                onReact!();
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                if (hoverToolbar == null &&
                    threadPreview == null &&
                    threadRepliesBadge == null &&
                    onThread != null)
                  RaftButton.text(
                    onPressed: onThread,
                    icon: const Icon(Icons.forum_outlined, size: 15),
                    label: Text(
                      threadLabel ?? raftText(context, 'Reply in thread'),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _RaftToggleExpandIntent extends Intent {
  const _RaftToggleExpandIntent();
}

class _RaftForceTaskSendIntent extends Intent {
  const _RaftForceTaskSendIntent();
}

class RaftComposerHandle {
  Object? _owner;
  bool Function(RaftComposerSuggestion)? _insert;
  bool Function(String)? _quote;
  bool insertMention(RaftComposerSuggestion suggestion) =>
      suggestion.isMention && (_insert?.call(suggestion) ?? false);

  bool appendQuote(String quote) => _quote?.call(quote) ?? false;

  void quoteSelection(String selected) {
    if (raftHasQuotableSelection(selected)) {
      appendQuote(raftFormatSelectedTextQuote(selected));
    }
  }

  void _bind(
    Object owner,
    bool Function(RaftComposerSuggestion) insert,
    bool Function(String) quote,
  ) {
    _owner = owner;
    _insert = insert;
    _quote = quote;
  }

  void _release(Object owner) {
    if (!identical(owner, _owner)) return;
    _owner = null;
    _insert = null;
    _quote = null;
  }
}

class RaftComposer extends StatefulWidget {
  const RaftComposer({
    super.key,
    required this.onSend,
    this.onAttach,
    this.onImagePick,
    this.taskAction,
    this.accessoryRow,
    this.suggestionOverlay,
    this.bottomSafeInset,
    this.submitBusy = false,
    this.clearOnSubmit = false,
    this.variant = RaftComposerVariant.normal,
    this.hint = 'Message',
    this.autofocus = false,
    this.canAutofocus,
    this.enabled = true,
    this.canSend = true,
    this.onSendBlocked,
    this.submitSpinner = false,
    this.submitTooltip,
    this.hasAttachments = false,
    this.attachments,
    this.initialDraft = '',
    this.draftRevision = 0,
    this.onDraftChanged,
    this.suggestions = const [],
    this.onSendWithMentions,
    this.onForceTaskSendWithMentions,
    this.onSuggestionsRequested,
    this.handle,
    this.onPasteAttachments,
    this.pasteAttachmentsAvailable,
    this.onContentInserted,
    this.frame,
    this.previewBuilder,
  }) : assert(bottomSafeInset == null || bottomSafeInset >= 0);
  final List<RaftComposerSuggestion> suggestions;
  final Future<bool> Function(String, List<Map<String, dynamic>>)?
  onSendWithMentions;
  final Future<bool> Function(String, List<Map<String, dynamic>>)?
  onForceTaskSendWithMentions;
  final ValueChanged<String>? onSuggestionsRequested;
  final RaftComposerHandle? handle;
  final Future<bool> Function(String) onSend;
  final VoidCallback? onAttach, onImagePick;
  final Widget? taskAction, accessoryRow, suggestionOverlay;

  final double? bottomSafeInset;
  final bool submitBusy;

  final bool clearOnSubmit;
  final RaftComposerVariant variant;
  final String hint;

  final bool autofocus;
  final bool Function()? canAutofocus;
  final bool enabled, canSend;

  final VoidCallback? onSendBlocked;

  final bool submitSpinner;

  final String? submitTooltip;

  final bool hasAttachments;

  final Widget? attachments;
  final String initialDraft;

  final int draftRevision;
  final ValueChanged<String>? onDraftChanged;

  final Future<bool> Function()? onPasteAttachments;

  final ValueListenable<bool>? pasteAttachmentsAvailable;

  final ValueChanged<KeyboardInsertedContent>? onContentInserted;

  final Widget Function(BuildContext context, Widget composer, bool enabled)?
  frame;

  final Widget Function(BuildContext context, String content)? previewBuilder;
  @override
  State<RaftComposer> createState() => _RaftComposerState();
}

class _RaftComposerState extends State<RaftComposer> {
  late final RaftMarkdownEditingController controller;
  final focusVisibility = RaftFocusVisible.shared;
  final focus = FocusNode();

  final expandedFocus = FocusNode();
  final undoHistory = UndoHistoryController();
  final expandedLink = LayerLink();
  final expandedPortal = OverlayPortalController();
  final expandedChanges = ValueNotifier<int>(0);
  bool expandedRefreshQueued = false;
  Future<void>? expansion;
  Route<void>? expandedRoute;
  bool get expanded => expansion != null;
  void rebuild() => setState(() {});
  FocusNode get activeFocus => expanded ? expandedFocus : focus;
  final suggestionScroll = ScrollController();
  final suggestionPortal = OverlayPortalController();
  final suggestionLink = LayerLink();
  final suggestionKeys = <String, GlobalKey>{};
  bool suggestionUpdateScheduled = false;
  bool presentationActive = true;
  bool initialFocusHandled = false, initialFocusQueued = false;

  final toastAvoidKey = GlobalKey(debugLabel: 'composer-toast-avoid');
  RaftToastController? toastHost;
  bool toastAvoidActive = true;

  void queueInitialFocus() {
    if (initialFocusHandled || initialFocusQueued || !widget.autofocus) return;
    initialFocusQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      initialFocusQueued = false;
      if (!mounted ||
          !presentationActive ||
          !widget.enabled ||
          !widget.autofocus ||
          widget.canAutofocus?.call() == false) {
        return;
      }
      initialFocusHandled = true;
      focus.requestFocus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    presentationActive = Visibility.of(context);
    queueInitialFocus();
    updateSuggestionPortal(defer: true);
  }

  bool sending = false;
  bool composerFocused = false;
  void focusRingChanged() {
    if (composerFocused) rebuild();
  }

  bool restoringDraft = false;
  RaftDeferredComposerDraft? deferredDraft;
  bool deferredFlushQueued = false;
  RaftComposerTrigger? trigger;
  int suggestionIndex = 0;
  String? dismissedValue;
  final mentions = <String, Map<String, dynamic>>{};

  RaftMentionUndoSnapshot? mentionUndo;
  bool get composing =>
      controller.value.composing.isValid &&
      !controller.value.composing.isCollapsed;
  List<RaftComposerSuggestion> get matches {
    if (!presentationActive ||
        trigger == null ||
        composing ||
        sending ||
        widget.submitBusy ||
        !widget.enabled) {
      return [];
    }
    final q = trigger!.query.toLowerCase();
    final result = widget.suggestions
        .where(
          (s) =>
              (trigger!.prefix == '#'
                  ? s.type == 'channel'
                  : s.type != 'channel') &&
              ('${s.name} ${s.title ?? ''} ${s.detail ?? ''} ${s.serverLabel ?? ''} ${s.originServers.join(' ')}')
                  .toLowerCase()
                  .contains(q),
        )
        .toList();
    final order = {for (final (i, s) in result.indexed) s: i};
    result.sort((a, b) {
      final group = suggestionGroup(a).compareTo(suggestionGroup(b));
      if (group != 0) return group;
      final ar = a.threadRank ?? 1 << 30, br = b.threadRank ?? 1 << 30;
      if (ar != br) return ar.compareTo(br);
      final ap = a.name.toLowerCase().startsWith(q),
          bp = b.name.toLowerCase().startsWith(q);
      return ap != bp
          ? ap
                ? -1
                : 1
          : order[a]!.compareTo(order[b]!);
    });
    return q.isEmpty ? result : result.take(30).toList();
  }

  int suggestionGroup(RaftComposerSuggestion s) => s.type == 'channel'
      ? 0
      : s.type == 'external'
      ? 1
      : s.inChannel
      ? 0
      : 2;

  void changed() {
    if (dismissedValue != null && dismissedValue != controller.text) {
      dismissedValue = null;
    }
    if (mentionUndo != null && mentionUndo!.afterText != controller.text) {
      mentionUndo = null;
    }
    if (!restoringDraft) {
      widget.onDraftChanged?.call(
        deferredDraft?.resolve(controller.text) ?? controller.text,
      );
    }
    queueDeferredDraftFlush();
    mentions.removeWhere(
      (name, _) => !raftStructuredMentionAppears(controller.text, name),
    );
    final next = composing || dismissedValue == controller.text
        ? null
        : raftComposerTrigger(controller.text, controller.selection.baseOffset);
    if (next?.query != trigger?.query || next?.prefix != trigger?.prefix) {
      suggestionIndex = 0;
    }
    trigger = next;
    if (presentationActive && next != null) {
      widget.onSuggestionsRequested?.call(next.prefix);
    }
    if (mounted) {
      setState(() {});
      updateSuggestionPortal();
    }
  }

  void queueDeferredDraftFlush() {
    if (deferredDraft == null || composing || deferredFlushQueued) return;
    deferredFlushQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      deferredFlushQueued = false;
      if (!mounted || composing || deferredDraft == null) return;
      commitDeferredDraft();
      widget.onDraftChanged?.call(controller.text);
    });
  }

  void commitDeferredDraft() {
    final pending = deferredDraft;
    if (pending == null || composing) return;
    final next = pending.resolveValue(controller.value);
    deferredDraft = null;
    restoringDraft = true;
    controller.value = next;
    restoringDraft = false;
  }

  void applyProgrammaticDraft(String text, {bool preferPrepend = false}) {
    final next = raftProgrammaticEditingText(text), value = controller.value;
    if (next == value.text) {
      deferredDraft = null;
      return;
    }
    if (composing) {
      final previous = deferredDraft;
      final projected = previous?.resolve(value.text) ?? value.text;
      if (next == projected) return;
      deferredDraft = RaftDeferredComposerDraft(
        projected,
        next,
        following: previous,
        preferPrepend: preferPrepend,
      );
      widget.onDraftChanged?.call(deferredDraft!.resolve(value.text));
      return;
    }
    deferredDraft = null;
    restoringDraft = true;
    controller.value = TextEditingValue(
      text: next,
      selection: raftProgrammaticSelection(value, next),
    );
    restoringDraft = false;
  }

  void insert(RaftComposerSuggestion suggestion) {
    final range = trigger;
    if (!presentationActive ||
        range == null ||
        composing ||
        sending ||
        widget.submitBusy ||
        !widget.enabled) {
      return;
    }
    final next = controller.text.replaceRange(
      raftSafeEditingOffset(controller.text, range.start),
      raftSafeEditingOffset(controller.text, range.end, forward: true),
      '${suggestion.insertion} ',
    );
    mentionUndo = suggestion.isMention
        ? RaftMentionUndoSnapshot(
            beforeText: controller.text,
            beforeCursor: raftSafeEditingOffset(
              controller.text,
              controller.selection.baseOffset < 0
                  ? controller.text.length
                  : controller.selection.baseOffset,
            ),
            beforeMentions: mentions,
            afterText: next,
          )
        : null;
    if (suggestion.isMention) mentions[suggestion.name] = suggestion.mention;
    dismissedValue = next;
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(
        offset:
            raftSafeEditingOffset(controller.text, range.start) +
            suggestion.insertion.length +
            1,
      ),
    );
    activeFocus.requestFocus();
  }

  bool insertQuote(String quote) {
    if (!presentationActive ||
        composing ||
        sending ||
        widget.submitBusy ||
        !widget.enabled) {
      return false;
    }
    final next = raftAppendQuoteToComposer(controller.text, quote);
    dismissedValue = next;
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    activeFocus.requestFocus();
    return true;
  }

  bool insertSender(RaftComposerSuggestion suggestion) {
    if (!presentationActive ||
        composing ||
        sending ||
        widget.submitBusy ||
        !widget.enabled ||
        !suggestion.isMention) {
      return false;
    }
    final cursor = raftSafeEditingOffset(
      controller.text,
      controller.selection.baseOffset < 0
          ? controller.text.length
          : controller.selection.baseOffset,
    );
    final before = controller.text.substring(0, cursor);
    final after = controller.text.substring(cursor);
    final leading = before.isNotEmpty && !RegExp(r'\s$').hasMatch(before);
    final trailing = after.isEmpty || !RegExp(r'^\s').hasMatch(after);
    final insertion =
        '${leading ? ' ' : ''}@${suggestion.name}${trailing ? ' ' : ''}';
    final next = '$before$insertion$after';
    mentionUndo = RaftMentionUndoSnapshot(
      beforeText: controller.text,
      beforeCursor: cursor,
      beforeMentions: mentions,
      afterText: next,
    );
    mentions[suggestion.name] = suggestion.mention;
    dismissedValue = next;
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(
        offset: before.length + insertion.length,
      ),
    );
    activeFocus.requestFocus();
    return true;
  }

  bool undoMention(KeyEvent event) {
    final snapshot = mentionUndo;
    if (snapshot == null ||
        composing ||
        !raftIsMentionUndoKey(event) ||
        snapshot.afterText != controller.text) {
      return false;
    }
    mentionUndo = null;
    mentions
      ..clear()
      ..addAll(snapshot.beforeMentions);
    dismissedValue = snapshot.beforeText;
    controller.value = raftMentionUndoValue(snapshot);
    activeFocus.requestFocus();
    return true;
  }

  KeyEventResult suggestionKey(FocusNode node, KeyEvent event) {
    final options = matches;
    if (event is! KeyDownEvent ||
        composing ||
        options.isEmpty ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      setState(
        () => suggestionIndex =
            (suggestionIndex + (key == LogicalKeyboardKey.arrowDown ? 1 : -1)) %
            options.length,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || matches.isEmpty) return;
        final selected = matches[suggestionIndex.clamp(0, matches.length - 1)];
        final target =
            suggestionKeys['${selected.type}:${selected.id}']?.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(target, alignment: .5);
        }
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab ||
        (key == LogicalKeyboardKey.enter &&
            !HardwareKeyboard.instance.isShiftPressed)) {
      insert(options[suggestionIndex.clamp(0, options.length - 1)]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(() {
        dismissedValue = controller.text;
        trigger = null;
      });
      updateSuggestionPortal();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult composerKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.escape && composing) {
      return KeyEventResult.skipRemainingHandlers;
    }
    if (undoMention(event)) return KeyEventResult.handled;
    final suggested = suggestionKey(node, event);
    if (suggested == KeyEventResult.handled) return suggested;
    final key = event.logicalKey;
    if (event is KeyUpEvent ||
        composing ||
        (key != LogicalKeyboardKey.enter &&
            key != LogicalKeyboardKey.numpadEnter)) {
      return KeyEventResult.ignored;
    }
    if (!RaftInteraction.of(context).enterSends) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    if (keyboard.isShiftPressed ||
        expanded ||
        RaftComposerSendKeyScope.of(context) ==
            RaftComposerSendKey.modifiedEnter) {
      insertNewline();
    } else if (event is KeyDownEvent) {
      send();
    }
    return KeyEventResult.handled;
  }

  void insertNewline() {
    if (!widget.enabled) return;
    final value = controller.value;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final start = raftSafeEditingOffset(value.text, selection.start);
    final end = raftSafeEditingOffset(value.text, selection.end, forward: true);
    controller.value = TextEditingValue(
      text: value.text.replaceRange(start, end, '\n'),
      selection: TextSelection.collapsed(offset: start + 1),
    );
  }

  @override
  void initState() {
    super.initState();
    focusVisibility.addRingListener(focusRingChanged);
    controller = RaftMarkdownEditingController(
      text: raftProgrammaticEditingText(widget.initialDraft),
    );
    controller.addListener(changed);
    widget.handle?._bind(this, insertSender, insertQuote);
    RaftTextInputRefresh.retain();
    updateSuggestionPortal(defer: true);
    toastHost = RaftToastHost.maybeOf(context)
      ?..avoid(toastAvoidKey, () => mounted && toastAvoidActive);
  }

  @override
  void didUpdateWidget(covariant RaftComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    queueInitialFocus();
    if (oldWidget.handle != widget.handle) {
      oldWidget.handle?._release(this);
      widget.handle?._bind(this, insertSender, insertQuote);
    }
    updateSuggestionPortal(defer: true);
    if (!widget.enabled && expanded) closeExpanded();
    if (oldWidget.draftRevision != widget.draftRevision) {
      syncDraft(() => applyProgrammaticDraft(widget.initialDraft));
    } else if (oldWidget.initialDraft != widget.initialDraft) {
      syncDraft(() {
        if (controller.text.isEmpty && !activeFocus.hasFocus && !sending) {
          restoringDraft = true;
          controller.text = raftProgrammaticEditingText(widget.initialDraft);
          restoringDraft = false;
        }
      });
    }
  }

  void syncDraft(VoidCallback write) {
    if (!expanded) {
      write();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) write();
    });
  }

  void hideEditorToolbar() => activeFocus.context
      ?.findAncestorStateOfType<EditableTextState>()
      ?.hideToolbar();

  void focusEditor() {
    if (focus.hasFocus) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      return;
    }
    if (composing) {
      focus.requestFocus();
      return;
    }
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    focus.requestFocus();
  }

  Future<void> send({bool forceTask = false}) async {
    if (!composing && deferredDraft != null) {
      commitDeferredDraft();
    }
    final draft = controller.text;
    final text = draft.trim();
    if (!presentationActive ||
        sending ||
        widget.submitBusy ||
        composing ||
        !widget.enabled ||
        (text.isEmpty && !widget.hasAttachments)) {
      return;
    }
    if (!widget.canSend) {
      widget.onSendBlocked?.call();
      return;
    }
    if (widget.clearOnSubmit) return handOff(draft, text, forceTask);
    setState(() => sending = true);
    updateSuggestionPortal();
    try {
      final selected = mentions.values
          .where((m) => raftStructuredMentionAppears(text, m['name'] as String))
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      final submit = forceTask
          ? widget.onForceTaskSendWithMentions ?? widget.onSendWithMentions
          : widget.onSendWithMentions;
      final succeeded = submit == null
          ? await widget.onSend(text)
          : await submit(text, selected);
      if (succeeded && mounted) closeExpanded();
      if (succeeded && mounted && controller.text == draft) {
        mentions.clear();
        controller.clear();
        hideEditorToolbar();
      }
    } finally {
      if (mounted) {
        setState(() => sending = false);
        updateSuggestionPortal();
      }
    }
  }

  Future<void> handOff(String draft, String text, bool forceTask) async {
    final submitted = Map.of(mentions);
    final selected = submitted.values
        .where((m) => raftStructuredMentionAppears(text, m['name'] as String))
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
    final submit = forceTask
        ? widget.onForceTaskSendWithMentions ?? widget.onSendWithMentions
        : widget.onSendWithMentions;
    mentions.clear();
    controller.clear();
    closeExpanded();
    hideEditorToolbar();
    final succeeded = submit == null
        ? await widget.onSend(text)
        : await submit(text, selected);
    if (succeeded || !mounted) return;
    final current = controller.text;
    final restored = current.isEmpty
        ? draft
        : draft.isEmpty
        ? current
        : '$draft${draft.endsWith('\n') || current.startsWith('\n') ? '' : '\n'}$current';
    for (final entry in submitted.entries) {
      mentions.putIfAbsent(entry.key, () => entry.value);
    }
    if (composing || deferredDraft != null) {
      final projected = deferredDraft?.resolve(current) ?? current;
      final recovery = projected.isEmpty
          ? draft
          : '$draft${draft.endsWith('\n') || projected.startsWith('\n') ? '' : '\n'}$projected';
      applyProgrammaticDraft(recovery, preferPrepend: true);
      queueDeferredDraftFlush();
    } else {
      controller.value = TextEditingValue(
        text: raftProgrammaticEditingText(restored),
        selection: TextSelection.collapsed(offset: restored.length),
      );
    }
  }

  @override
  void dispose() {
    focusVisibility.removeRingListener(focusRingChanged);
    toastHost?.unavoid(toastAvoidKey);
    widget.handle?._release(this);
    RaftTextInputRefresh.release();
    closeExpandedAfterDispose();
    controller.dispose();
    focus.dispose();
    expandedFocus.dispose();
    undoHistory.dispose();
    expandedChanges.dispose();
    suggestionScroll.dispose();
    super.dispose();
  }

  void updateSuggestionPortal({bool defer = false}) {
    if (!defer) {
      applySuggestionPortal();
      return;
    }
    if (suggestionUpdateScheduled) return;
    suggestionUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      suggestionUpdateScheduled = false;
      if (mounted) applySuggestionPortal();
    });
  }

  void applySuggestionPortal() {
    final show =
        presentationActive &&
        widget.enabled &&
        !sending &&
        !widget.submitBusy &&
        (widget.suggestionOverlay != null || matches.isNotEmpty);
    for (final (portal, wanted) in [
      (suggestionPortal, show && !expanded),
      (expandedPortal, show && expanded),
    ]) {
      if (wanted && !portal.isShowing) {
        portal.show();
      } else if (!wanted && portal.isShowing) {
        portal.hide();
      }
    }
  }

  Widget suggestionPopup(
    RaftComposerRecipe recipe,
    double width, {
    LayerLink? link,
  }) {
    final options = matches;
    if (widget.suggestionOverlay == null && options.isEmpty) {
      return const SizedBox.shrink();
    }
    final showChannelHeading = options.any((item) {
      final group = suggestionGroup(item);
      return group == 1 || group == 2;
    });
    final inset = link == null && widget.suggestionOverlay == null
        ? recipe.hostInset
        : EdgeInsets.zero;
    final popupWidth = (width - inset.horizontal).clamp(0.0, width);
    return Positioned(
      left: 0,
      top: 0,
      width: popupWidth,
      child: CompositedTransformFollower(
        link: link ?? suggestionLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.topLeft,
        followerAnchor: Alignment.bottomLeft,
        offset: Offset(
          inset.left,
          inset.top -
              recipe.suggestionBottomGap +
              ((recipe.hostDecoration.border as Border?)?.top.width ?? 0),
        ),
        child: Align(
          alignment: Alignment.topLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox(
            key: const ValueKey('composer-suggestions-slot'),
            width: popupWidth,
            child:
                widget.suggestionOverlay ??
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: recipe.suggestionMaximum,
                  ),
                  child: RaftRecipeBox(
                    style: recipe.suggestionSurface,
                    tokens: recipe.tokens.recipeTokens,
                    applyText: false,
                    padding: recipe.suggestionInset,
                    child: ListView.builder(
                      controller: suggestionScroll,
                      primary: false,
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final s = options[index];
                        final group = suggestionGroup(s);
                        final startGroup =
                            index == 0 ||
                            (suggestionGroup(options[index - 1]) == 1
                                    ? 0
                                    : suggestionGroup(options[index - 1])) !=
                                (group == 1 ? 0 : group);
                        final label = group == 2
                            ? 'Not in this channel'
                            : group == 3
                            ? 'Computers'
                            : group == 4
                            ? 'Apps'
                            : showChannelHeading
                            ? 'In this channel'
                            : null;
                        final row = _RaftComposerSuggestionRow(
                          key: ValueKey(
                            'composer-suggestion-${s.type}-${s.id}',
                          ),
                          anchorKey: suggestionKeys.putIfAbsent(
                            '${s.type}:${s.id}',
                            () => GlobalKey(),
                          ),
                          suggestion: s,
                          highlighted: index == suggestionIndex,
                          recipe: recipe,
                          onPressed: () => insert(s),
                        );
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (startGroup && group > 1)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 4),
                                child: RaftSeparator(),
                              ),
                            if (startGroup && label != null)
                              Padding(
                                padding: recipe.suggestionGroupInset,
                                child: RaftCssText(
                                  raftText(context, label),
                                  style: recipe.suggestionGroupLabel,
                                ),
                              ),
                            row,
                          ],
                        );
                      },
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (expanded) queueExpandedRefresh();
    final composer = DefaultTextHeightBehavior(
      textHeightBehavior: raftCssTextHeightBehavior,
      child: Builder(
        builder: (context) => RaftNavigationBarStyle(
          background: RaftTokens.of(context).panel,
          child: buildContent(context),
        ),
      ),
    );
    return widget.frame?.call(
          context,
          composer,
          presentationActive && widget.enabled,
        ) ??
        composer;
  }

  Widget pasteAwareMenu(BuildContext context, EditableTextState state) {
    if (SystemContextMenu.isSupportedByField(state)) {
      final items = SystemContextMenu.getDefaultItems(state);
      if (widget.onPasteAttachments == null ||
          widget.pasteAttachmentsAvailable?.value != true ||
          items.any((item) => item is IOSSystemContextMenuItemPaste)) {
        return RaftTextSelectionToolbar.editableText(context, state);
      }
      final index = items.lastIndexWhere(
        (item) =>
            item is IOSSystemContextMenuItemCut ||
            item is IOSSystemContextMenuItemCopy,
      );
      return SystemContextMenu.editableText(
        editableTextState: state,
        items: [...items]
          ..insert(index + 1, const IOSSystemContextMenuItemPaste()),
      );
    }
    void paste() {
      state.hideToolbar();
      final take = widget.onPasteAttachments;
      if (take == null) {
        state.pasteText(SelectionChangedCause.toolbar);
        return;
      }
      unawaited(
        pasteComposerClipboard(
          state,
          take,
          cause: SelectionChangedCause.toolbar,
        ),
      );
    }

    final items = [
      for (final item in state.contextMenuButtonItems)
        item.type == ContextMenuButtonType.paste
            ? item.copyWith(onPressed: paste)
            : item,
    ];
    if (widget.onPasteAttachments != null &&
        widget.pasteAttachmentsAvailable?.value == true &&
        !items.any((item) => item.type == ContextMenuButtonType.paste)) {
      final index = items.lastIndexWhere(
        (item) =>
            item.type == ContextMenuButtonType.cut ||
            item.type == ContextMenuButtonType.copy,
      );
      items.insert(
        index + 1,
        ContextMenuButtonItem(
          type: ContextMenuButtonType.paste,
          onPressed: paste,
        ),
      );
    }
    return RaftTextSelectionToolbar.buttonItems(
      anchors: state.contextMenuAnchors,
      buttonItems: items,
    );
  }

  Widget inlineStandIn(RaftComposerRecipe recipe) {
    final empty = controller.text.isEmpty;
    return ExcludeSemantics(
      child: RaftCssLineBox(
        style: recipe.editorText,
        textScaler: MediaQuery.textScalerOf(context),
        child: Text(
          empty ? widget.hint : controller.text,
          maxLines: 6,
          overflow: TextOverflow.clip,
          style: empty ? recipe.placeholder : recipe.editorText,
        ),
      ),
    );
  }

  Widget buildEditorField(
    BuildContext context,
    RaftComposerRecipe recipe, {
    bool expanded = false,
  }) {
    if (!expanded && this.expanded) return inlineStandIn(recipe);
    final fieldFocus = expanded ? expandedFocus : focus;
    final field = Focus(
      onKeyEvent: composerKey,
      child: Shortcuts(
        shortcuts: {
          const SingleActivator(
            LogicalKeyboardKey.enter,
            control: true,
            shift: true,
          ): const _RaftForceTaskSendIntent(),
          const SingleActivator(
            LogicalKeyboardKey.enter,
            meta: true,
            shift: true,
          ): const _RaftForceTaskSendIntent(),
          const SingleActivator(
            LogicalKeyboardKey.keyE,
            control: true,
            shift: true,
          ): const _RaftToggleExpandIntent(),
          const SingleActivator(
            LogicalKeyboardKey.keyE,
            meta: true,
            shift: true,
          ): const _RaftToggleExpandIntent(),
          const SingleActivator(LogicalKeyboardKey.enter, control: true):
              const ActivateIntent(),
          const SingleActivator(LogicalKeyboardKey.enter, meta: true):
              const ActivateIntent(),
        },
        child: Actions(
          actions: {
            _RaftForceTaskSendIntent: CallbackAction<_RaftForceTaskSendIntent>(
              onInvoke: (_) {
                if (!composing) send(forceTask: true);
                return null;
              },
            ),
            _RaftToggleExpandIntent: CallbackAction<_RaftToggleExpandIntent>(
              onInvoke: (_) {
                toggleExpanded();
                return null;
              },
            ),
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                if (!composing) send();
                return null;
              },
            ),
            if (widget.onPasteAttachments != null)
              PasteTextIntent: RaftComposerPasteAction(
                () => widget.onPasteAttachments,
              ),
            if (widget.onPasteAttachments case final take?)
              RaftPasteAttachmentsIntent:
                  CallbackAction<RaftPasteAttachmentsIntent>(
                    onInvoke: (_) => take(),
                  ),
          },
          child: RaftCssLineBox(
            style: recipe.editorText,
            textScaler: MediaQuery.textScalerOf(context),
            child: RaftComposerComposingText(
              controller: controller,
              focusNode: fieldFocus,
              color: recipe.editorText.color!,
              enabled: widget.enabled,
              child: TextField(
                autofillHints: null,
                autofocus: expanded,
                controller: controller,
                focusNode: fieldFocus,
                onChanged: (_) {
                  if (controller.selection.isCollapsed) {
                    fieldFocus.context
                        ?.findAncestorStateOfType<EditableTextState>()
                        ?.hideToolbar();
                  }
                },
                enabled: widget.enabled,
                undoController: undoHistory,
                expands: expanded,
                textAlignVertical: expanded ? TextAlignVertical.top : null,
                minLines: expanded ? null : 1,
                maxLines: expanded ? null : 6,
                style: recipe.editorText,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: recipe.placeholder,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
                textCapitalization: TextCapitalization.sentences,
                contextMenuBuilder: widget.onPasteAttachments == null
                    ? RaftTextSelectionToolbar.editableText
                    : pasteAwareMenu,
                contentInsertionConfiguration: widget.onContentInserted == null
                    ? null
                    : ContentInsertionConfiguration(
                        onContentInserted: (content) {
                          if (presentationActive && widget.enabled) {
                            widget.onContentInserted?.call(content);
                          }
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    return expanded
        ? CallbackShortcuts(
            bindings: raftMarkdownShortcuts(applyFormat),
            child: field,
          )
        : field;
  }

  Widget buildContent(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftComposerRecipe(
      t,
      desktop:
          MediaQuery.sizeOf(context).width >=
          RaftLayoutMetrics.desktopBreakpoint,
      variant: widget.variant,
      bottomSafeInset: widget.bottomSafeInset ?? raftBottomInset(context),
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    final firstActionOffset =
        !recipe.compact &&
            (widget.onImagePick != null || widget.onAttach != null)
        ? recipe.firstActionOffset
        : 0.0;
    final busy = sending || widget.submitBusy;
    final submitEnabled = submitReady;
    toastAvoidActive = TickerMode.valuesOf(context).enabled;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return OverlayPortal(
          controller: suggestionPortal,
          overlayChildBuilder: (_) => suggestionPopup(recipe, width),
          child: CompositedTransformTarget(
            key: toastAvoidKey,
            link: suggestionLink,
            child: RaftTapSlopHost(
              child: Container(
                key: const ValueKey('composer-host-slot'),
                decoration: recipe.hostDecoration,
                padding: recipe.hostInset,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.accessoryRow != null) ...[
                      KeyedSubtree(
                        key: const ValueKey('composer-accessory-slot'),
                        child: widget.accessoryRow!,
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (widget.attachments != null) ...[
                      KeyedSubtree(
                        key: const ValueKey('composer-attachments-slot'),
                        child: widget.attachments!,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Focus(
                      onFocusChange: (value) {
                        if (composerFocused != value) {
                          setState(() => composerFocused = value);
                        }
                      },
                      child: RaftTapSlopBackground(
                        child: GestureDetector(
                          key: const ValueKey('composer-tap-area'),
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: widget.enabled ? focusEditor : null,
                          child: Container(
                            key: const ValueKey('composer-shell-slot'),
                            decoration: recipe.shellDecoration(
                              focused:
                                  composerFocused &&
                                  focusVisibility.ringVisible,
                            ),
                            padding: recipe.shellPadding(firstActionOffset),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ConstrainedBox(
                                  key: const ValueKey('composer-editor-slot'),
                                  constraints: BoxConstraints(
                                    minHeight: recipe.editorMinimum,
                                    maxHeight:
                                        RaftScaled.extent(
                                          context,
                                          RaftScaled.grows(context)
                                              ? (6 *
                                                        (recipe
                                                                .editorText
                                                                .fontSize ??
                                                            14) *
                                                        (recipe
                                                                .editorText
                                                                .height ??
                                                            1))
                                                    .clamp(
                                                      recipe.editorMaximum,
                                                      double.infinity,
                                                    )
                                                    .toDouble()
                                              : recipe.editorMaximum,
                                          fontSize:
                                              recipe.editorText.fontSize ?? 14,
                                        ) +
                                        (RaftScaled.grows(context)
                                            ? recipe.editorInset.vertical
                                            : 0),
                                  ),
                                  child: RaftComposerExpandable(
                                    text: controller.text,
                                    recipe: recipe,
                                    editorInset: recipe.editorInsetFor(
                                      firstActionOffset,
                                    ),
                                    onExpand: widget.enabled && !busy
                                        ? openExpanded
                                        : null,
                                    builder: (inset) => Padding(
                                      padding: inset,
                                      child: buildEditorField(context, recipe),
                                    ),
                                  ),
                                ),
                                SizedBox(height: recipe.shellGap),
                                RaftComposerActionRow(
                                  recipe: recipe,
                                  enabled: widget.enabled,
                                  busy: busy,
                                  onImagePick: widget.onImagePick,
                                  onAttach: widget.onAttach,
                                  taskAction: widget.taskAction,
                                  hint: raftComposerSendKeyHint(
                                    context,
                                    hasDraft:
                                        controller.text.trim().isNotEmpty ||
                                        widget.hasAttachments,
                                  ),
                                  submitTooltip: widget.submitTooltip,
                                  spinner: widget.submitSpinner,
                                  submitEnabled: submitEnabled,
                                  onSend: send,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RaftComposerSuggestionRow extends StatefulWidget {
  const _RaftComposerSuggestionRow({
    super.key,
    required this.anchorKey,
    required this.suggestion,
    required this.highlighted,
    required this.recipe,
    required this.onPressed,
  });
  final GlobalKey anchorKey;
  final RaftComposerSuggestion suggestion;
  final bool highlighted;
  final RaftComposerRecipe recipe;
  final VoidCallback onPressed;
  @override
  State<_RaftComposerSuggestionRow> createState() =>
      _RaftComposerSuggestionRowState();
}

class _RaftComposerSuggestionRowState
    extends State<_RaftComposerSuggestionRow> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.suggestion;
    final recipe = widget.recipe;
    final option = recipe.suggestionOption(
      highlighted: widget.highlighted,
      hovered: hovered,
    );

    final title = recipe.suggestionTitle(
      highlighted: widget.highlighted,
      hovered: hovered,
    );
    return Semantics(
      key: widget.anchorKey,
      button: true,
      selected: widget.highlighted,
      onTap: widget.onPressed,
      child: RaftHoverRegion(
        onEnter: (_) => setState(() => hovered = true),
        onExit: (_) => setState(() => hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: option.minHeight ?? 36),
            child: Opacity(
              opacity: !s.inChannel && s.isMention ? .6 : 1,
              child: Container(
                padding: option.padding,
                decoration: option.decoration(recipe.tokens.recipeTokens),
                child: Row(
                  children: [
                    if (s.isMention && s.avatar != null) ...[
                      SizedBox.square(
                        dimension: RaftAvatarSize.xs.extent,
                        child: s.inChannel
                            ? s.avatar
                            : (s.mutedAvatar ?? s.avatar),
                      ),
                      if (!s.inChannel) ...[
                        const SizedBox(width: 6),
                        RaftIcon(
                          RaftGlyph.userX,
                          size: 12,
                          color: recipe.suggestionAuxiliary,
                        ),
                      ],
                      if (s.type == 'external') ...[
                        const SizedBox(width: 6),
                        RaftIcon(
                          RaftGlyph.arrowLeftRight,
                          size: 10,
                          strokeWidth: 2.5,
                          color: recipe.suggestionAuxiliary,
                        ),
                      ],
                    ] else if (s.type == 'channel')
                      const _FramedSuggestionIcon(glyph: RaftGlyph.hash)
                    else
                      RaftIcon(
                        switch (s.type) {
                          'agent' => RaftGlyph.bot,
                          _ => RaftGlyph.user,
                        },
                        size: 14,
                        color: title.color,
                      ),
                    SizedBox(width: 10),
                    Expanded(
                      child: s.isMention
                          ? _MentionSuggestionBody(
                              suggestion: s,
                              recipe: recipe,
                              title: title,
                              highlighted: widget.highlighted,
                            )
                          : _ChannelSuggestionBody(
                              name: s.type == 'channel'
                                  ? s.name
                                  : (s.title ?? s.name),
                              detail: s.detail,
                              archived: s.archived,
                              title: title,
                              meta: recipe.suggestionMetaFor(
                                highlighted: widget.highlighted,
                              ),
                            ),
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

class _ChannelSuggestionBody extends StatelessWidget {
  const _ChannelSuggestionBody({
    required this.name,
    required this.detail,
    required this.title,
    required this.meta,
    this.archived = false,
  });
  final String name;
  final String? detail;
  final TextStyle title, meta;

  final bool archived;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final hasMeta = detail?.trim().isNotEmpty == true;
      final painter = TextPainter(
        text: TextSpan(text: name, style: title),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final available = (bounds.maxWidth - (hasMeta ? 6 : 0)).clamp(
        0.0,
        double.infinity,
      );
      final width = painter.width.clamp(0.0, available);
      painter.dispose();
      return Row(
        children: [
          SizedBox(
            width: width,
            child: Text(
              name,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: title,
            ),
          ),
          if (hasMeta) ...[
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                detail!,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: meta,
              ),
            ),
          ] else if (archived)
            const Spacer(),
          if (archived) ...[
            const SizedBox(width: 6),
            RaftArchivedBadge(label: raftText(context, 'archived')),
          ],
        ],
      );
    },
  );
}

class _FramedSuggestionIcon extends StatelessWidget {
  const _FramedSuggestionIcon({required this.glyph});
  final RaftGlyph glyph;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final resolver = RaftRecipeTokens(t);
    final s = RaftComposerSuggestionListRecipe.resolve(
      iconVariant: RaftComposerSuggestionListRecipeIconVariant.framed,
      tokens: resolver,
    ).icon;
    return Container(
      width: s.width,
      height: s.height,
      alignment: Alignment.center,
      decoration: s.decoration(resolver),
      child: RaftIcon(glyph, size: 11, color: s.color?.resolve(resolver)),
    );
  }
}

class _MentionSuggestionBody extends StatelessWidget {
  const _MentionSuggestionBody({
    required this.suggestion,
    required this.recipe,
    required this.title,
    required this.highlighted,
  });
  final RaftComposerSuggestion suggestion;
  final RaftComposerRecipe recipe;
  final TextStyle title;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final description = s.detail?.trim().replaceAll(RegExp(r'\s+'), ' ');
    final badge = RaftActorTypeBadge(
      label: raftText(context, switch (s.type) {
        'agent' => 'Agent',
        'external' => 'Slack',
        _ => 'Human',
      }),
    );
    final handle = Text(
      '@${s.name}',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: recipe.suggestionCode,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final handlePainter = TextPainter(
          text: TextSpan(text: '@${s.name}', style: recipe.suggestionCode),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final handleWidth = handlePainter.width.clamp(
          0.0,
          (constraints.maxWidth * .33).clamp(0.0, 112.0),
        );
        handlePainter.dispose();
        final hasDescription = description != null && description.isNotEmpty;
        final origins = s.originServers;
        final server = origins.length > 1
            ? '${origins.first} +${origins.length - 1}'
            : origins.firstOrNull ?? s.serverLabel?.trim() ?? '';
        final hasServer = server.isNotEmpty;
        final meta = recipe.suggestionMetaFor(highlighted: highlighted);
        final guest = s.guest ? raftText(context, 'Guest') : null;
        final guestPainter = TextPainter(
          text: TextSpan(text: guest, style: meta),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final guestWidth = guest == null ? 0.0 : guestPainter.width + 6;
        guestPainter.dispose();
        final titleMaximum =
            (constraints.maxWidth -
                    badge.naturalWidth(context) -
                    handleWidth -
                    guestWidth -
                    (hasDescription ? 18 : 12) -
                    (hasServer ? 6 : 0))
                .clamp(0.0, 192.0);
        final titleText = s.title?.isNotEmpty == true ? s.title! : s.name;
        final titleMinimum = 64.0.clamp(0.0, titleMaximum);
        var serverWidth = 0.0;
        if (hasServer) {
          final titlePainter = TextPainter(
            text: TextSpan(text: titleText, style: title),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final free =
              (constraints.maxWidth -
                      titlePainter.width.clamp(titleMinimum, titleMaximum) -
                      badge.naturalWidth(context) -
                      handleWidth -
                      guestWidth -
                      (hasDescription ? 24 : 18))
                  .clamp(0.0, double.infinity);
          titlePainter.dispose();
          final serverPainter = TextPainter(
            text: TextSpan(text: server, style: meta),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          serverWidth = serverPainter.width.clamp(0.0, free.clamp(0.0, 128.0));
          serverPainter.dispose();
        }
        return Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: titleMinimum,
                maxWidth: titleMaximum,
              ),
              child: Text(
                titleText,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: title,
              ),
            ),
            const SizedBox(width: 6),
            badge,
            if (hasServer) ...[
              const SizedBox(width: 6),
              SizedBox(
                width: serverWidth,
                child: RaftTooltip(
                  message: raftFormat(context, 'Source server: {server}', {
                    'server': origins.isEmpty ? server : origins.join(', '),
                  }),
                  child: Text(
                    server,
                    key: const ValueKey('mention-source-server'),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: meta,
                  ),
                ),
              ),
            ],
            if (guest != null) ...[
              const SizedBox(width: 6),
              Text(guest, style: meta),
            ],
            if (hasDescription) ...[
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  description,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: meta,
                ),
              ),
            ] else
              const Spacer(),
            const SizedBox(width: 6),
            SizedBox(width: handleWidth, child: handle),
          ],
        );
      },
    );
  }
}

class RaftActorTypeBadge extends StatelessWidget {
  const RaftActorTypeBadge({super.key, required this.label});
  final String label;
  ({
    BoxDecoration decoration,
    TextStyle text,
    double? height,
    EdgeInsets padding,
  })
  _resolved(BuildContext context) {
    final t = RaftTokens.of(context);
    final resolver = RaftRecipeTokens(t);
    final s = RaftBadgeRecipe.resolve(
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: RaftBadgeRecipeVariant.muted,
      tokens: resolver,
    ).root;
    final text = RaftControlTypography.of(
      context,
      s
          .textStyle(resolver)
          .copyWith(
            fontFamily: t.headingFont,
            leadingDistribution: TextLeadingDistribution.even,
          ),
    );
    return (
      decoration: s.decoration(resolver),
      text: text,
      height: s.height,
      padding: s.padding,
    );
  }

  double naturalWidth(BuildContext context) {
    final style = _resolved(context);
    final painter = TextPainter(
      text: TextSpan(text: label, style: style.text),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width =
        painter.width +
        style.padding.horizontal +
        style.decoration.padding.horizontal;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final style = _resolved(context);
    return Container(
      constraints: BoxConstraints(minHeight: style.height ?? 0),
      padding: style.padding,
      decoration: style.decoration,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(label, style: style.text),
      ),
    );
  }
}

class RaftArchivedBadge extends StatelessWidget {
  const RaftArchivedBadge({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final resolver = RaftRecipeTokens(t);
    final s = RaftBadgeRecipe.resolve(
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: RaftBadgeRecipeVariant.muted,
      tokens: resolver,
    ).root;
    return Container(
      constraints: BoxConstraints(minHeight: s.height ?? 0),
      padding: s.padding,
      decoration: s.decoration(resolver),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: RaftControlTypography.of(
            context,
            s
                .textStyle(resolver)
                .copyWith(
                  fontFamily: t.headingFont,
                  leadingDistribution: TextLeadingDistribution.even,
                ),
          ),
        ),
      ),
    );
  }
}
