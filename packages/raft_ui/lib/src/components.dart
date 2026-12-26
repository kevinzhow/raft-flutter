import 'raft/button.dart';
import 'delegated_face.dart' show RaftAvatarCorner;
export 'empty_state.dart';

import 'raft/css_box.dart' show raftControlBorderPx;
import 'interaction.dart';
import 'hover_region.dart';

import 'text_selection_toolbar.dart';

import 'dart:async' show FutureOr, unawaited;

import 'control_typography.dart';
import 'composer_composing_text.dart';
import 'composer_action_row.dart';
import 'composer_mention_undo.dart';
import 'composer_paste.dart';
import 'composer_quote_chip.dart';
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

import '../quote_content.dart';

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
part 'composer_dictation_edit.dart';
part 'composer_quote_fields.dart';

/// Surface styles of [RaftPanel].
enum RaftPanelStyle {
  /// Flat bordered panel (no shadow).
  panel,

  /// raft-ui `Card` root (`card` recipe, variant default).
  card,

  /// The Web client's `.card-brutal` composition class
  /// (packages/web/src/index.css): `border border-line-muted bg-layer-panel
  /// shadow-raft-md`.
  legacyCard,
}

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

  /// Shorthand for [RaftPanelStyle.legacyCard] when [style] is null.
  final bool shadow;
  final RaftPanelStyle? style;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final resolved =
        style ?? (shadow ? RaftPanelStyle.legacyCard : RaftPanelStyle.panel);
    // Material ancestor for ink/fields, without resetting CSS-inherited text.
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
        // Web index.css `.card-brutal` is a product composition, including
        // all dark-theme inset layers of `shadow-raft-md`. Use the shared
        // CSS painter in every theme to retain live child state on switching.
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

/// raft-ui `Avatar`: a square sticker. [size] is the outer edge in px (the generic sticker sizes are 19 / 27 /
/// 35 / 51 / 99; any other value is kept and borrows the nearest size's text, icon and badge); [uiSize] picks a
/// raft-ui size class instead. A person's fallback is the initials of [name] (or the placeholder icon for a
/// blank name), an agent's its first letter; host artwork comes in through [content] / [imageUrl].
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

  /// `AvatarSlot corner`: a badge-sized widget (the delegated face) pinned to
  /// the bottom-right like an `AvatarBadge`.
  final Widget? corner;

  /// raft-ui size class; wins over [size].
  final RaftAvatarSize? uiSize;
  final RaftAvatarKind kind;
  final String? imageUrl;

  /// Authorized artwork/image content supplied by the host; frame stays shared.
  final Widget? content;

  /// Explicit mounted AvatarSlot role; null preserves generic sizing/paint.
  /// The role supplies the default extent when [uiSize] is omitted.
  final RaftMountedAvatarContext? mountedContext;
  final RaftAvatarPresence? presence;
  final bool deactivated;

  /// MentionCandidateAvatar's muted mounted frame, for an absent channel member.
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
        extent: uiSize?.extent,
        avatarSize: uiSize,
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

/// Mounted Sidebar.tsx product roles; generic preserves existing SDK callers.
enum RaftNavItemRole { generic, search, activity, saved }

/// Source border/content/padding composition, not a fixed Material row height.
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

/// Mounted ChannelRow and DM unread counts are product variants, independent
/// of the generic SidebarItemChannelIcon slot and management/navigation rows.
enum RaftConversationNavKind { channel, directMessage, directory, memberRoster }

/// ChannelKindIcon is the mounted product default. The generic component slot
/// is retained explicitly for SDK compositions that actually mount that slot.
enum RaftChannelGlyphVariant { mountedProduct, genericComponent }

/// Mounted Sidebar.tsx ChannelRow/DmRow use an unstyled Base UI button.
/// Its selected utility overrides generic SidebarItem accents in both light
/// and dark; it never inherits styled Button gradients, inset edges or transforms.
class RaftMountedConversationControlRecipe extends RaftControlRecipe {
  const RaftMountedConversationControlRecipe(
    super.tokens, {
    super.selected,
    this.pointerPressed = false,
    this.menuOpen = false,
    this.menuOpenColor,
    this.phone = false,
    this.borderWidth,
  }) : super(kind: RaftControlKind.sidebar);
  final double? borderWidth;
  final bool pointerPressed;
  final bool phone;

  /// Sidebar.tsx `menuOpen`: an unselected Raft row keeps `bg-fill-pressed`
  /// while its context menu is open.
  final bool menuOpen;
  final Color? menuOpenColor;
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
      ? (menuOpen
            ? menuOpenColor ?? tokens.colors['fill-pressed']!
            : Colors.transparent)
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

  // Sidebar.tsx866: fixed18 slot; channelKindIcon.tsx4: default14, Lucide2.
  // RUI index.mjs3824/3852/3880: separate generic SVG12Br/14El, stroke1.5.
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

  // Mounted ChannelRow title inherits Sidebar's heading face. Selection does
  // not make it bold: only the loud unread marker applies font-bold.
  TextStyle? titleStyle({
    required bool loudUnread,
    double viewportWidth = 1280,
    bool selected = false,
    bool fullWidthCell = false,
  }) =>
      (kind == RaftConversationNavKind.directMessage ||
          channelGlyphVariant == RaftChannelGlyphVariant.mountedProduct)
      ? RaftTypography.heading(
          tokens,
          size: fullWidthCell && viewportWidth >= 768
              ? tokens.typeSlot('callout').fontSize
              : tokens.size(
                  viewportWidth < 768
                      ? 'type.sidebarItemPhone.size'
                      : 'type.sidebarItem.size',
                  fallback: 14,
                ),
          line: fullWidthCell && viewportWidth >= 768
              ? tokens.typeSlot('callout').lineHeight
              : tokens.size(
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

  /// SidebarItem's row rhythm, shared by its loading placeholder.
  double rowHeight({
    required double viewportWidth,
    required double viewportHeight,
  }) => RaftLayoutMetrics.sidebarRowHeight(tokens, viewportWidth);

  // SidebarItemCount solid/accent merges Sidebar count and Badge recipes.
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
  // Inherits the mounted Sidebar Inter face. Generic navigation and DM label
  // typography stay unchanged.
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

/// Only the loud positive unread badge. Quiet/muted/draft indicators and DM
/// avatars are separate product contracts; this widget invents none of them.
class RaftSidebarUnreadCount extends StatelessWidget {
  const RaftSidebarUnreadCount({super.key, required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    // Source AgentRow/DMRow/ChannelRow all mount SidebarItemCount accent.
    final recipe = RaftConversationNavigationRecipe(
      RaftTokens.of(context),
      kind: RaftConversationNavKind.directMessage,
    );
    // A counter is fixed chrome: its text is bounded (RaftChrome) and the pill
    // is a minimum height that grows with that bounded text.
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
      // Not `Container(alignment: center)`: an Align fills the loose height a
      // Row (or the width a Stack) offers and the chip becomes a tall bar. A
      // factor of 1 keeps the chip as big as its text, centred inside the
      // 16px minimum.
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
    this.descriptionChild,
    this.descriptionMono = false,
    this.labelSuffix,
    this.tag,
    this.titleTrailing,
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
    this.quietActivity,
    this.metaText,
    this.fullWidthCell = false,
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
  final Widget? trailing, leading, descriptionChild, titleTrailing;
  final String? description, labelSuffix;
  final bool descriptionMono;

  /// Chip between the label and the description (a Guest `RaftSidebarTag`).
  final Widget? tag;
  final RaftNavItemRole role;

  /// An adjacent mounted entry in the sidebar's block flow. Its bottom margin
  /// and this entry's top margin collapse, as they do in CSS. Flex-list rows
  /// and standalone entries keep their full margins.
  final bool precededByEntry;
  final double? viewportHeight;

  /// Saved total is metadata, independent of an unread/activity badge.
  final int? count;

  /// Opt in for mounted conversation/directory rows; existing roles/defaults stay
  /// unchanged. DM avatars must be supplied by the product, not inferred here.
  final RaftConversationNavKind? conversationKind;
  final RaftChannelGlyphVariant channelGlyphVariant;
  final bool fullWidthCell;

  /// Mounted channel membership and accepted notification preference. They
  /// change emphasis and count appearance; they never disable navigation.
  final bool joined, activityMuted, hasDraft;

  /// Sidebar.tsx ChannelRow `showMentionMarker`: the member is mentioned in
  /// an unread message of this joined channel (an @ chip before the count).
  final bool mention;

  /// Unread summary `hasNew` of a non-joined channel: past the cursor, no
  /// exact count. Lights only a quiet dot (Sidebar.tsx `showQuietNewDot`).
  final bool quietNew;

  /// Marked unread with nothing countable (Web markedUnreadStore): unread
  /// with no number, so the quiet dot instead of a count, and the unread
  /// title of a joined, unmuted channel or an unmuted DM
  /// (channelUnreadIndicator.ts `showMarkedUnreadDot`, `unreadTone`).
  final bool markedUnread;

  /// Followed threads under this channel with new replies
  /// (`thread_unread_badge_v0`): a separate segment of the same badge, so a
  /// channel with only thread unread still lights it. [threadUnreadLabel] is
  /// its screen-reader copy.
  final int threadUnread;
  final String threadUnreadLabel;

  /// Bridge provider chip after the channel name (Slack: `bridge.provider`).
  final String? providerBadge;

  /// Source `onDoubleClick` of member rows and the Activity entry. Mouse and
  /// trackpad only; a tap keeps its [onTap].
  final VoidCallback? onDoubleClick;

  /// The second click of a mouse double-click does not tap again (Activity
  /// entry: `if (e.detail >= 2) return`). The first click is never held back.
  final bool ignoreSecondClick;

  VoidCallback get _tap => ignoreSecondClick
      ? () {
          if (!RaftMouseDoubleClick.secondClick) onTap();
        }
      : onTap;

  /// Sidebar.tsx `allowWrap` (Pinned rows): `items-start whitespace-normal
  /// leading-tight`, the title wraps and the row grows from a 30 / 32 minimum
  /// (an 18px icon slot + padding, the 17.5px line is shorter than the slot).
  final bool wrap;

  /// Right click / long press at the global pointer position (Sidebar.tsx
  /// row `onContextMenu` + long-press handlers).
  final ValueChanged<Offset>? onContextMenu;

  /// False when a long press belongs to the host instead (a reorderable row
  /// lifts on long press); right click still opens [onContextMenu].
  final bool contextMenuOnLongPress;

  /// This row's context menu is open (keeps the muted fill).
  final bool menuOpen;

  /// What a working agent is doing. While it has text (and no unread count
  /// takes its place), the text replaces the description / runtime on the
  /// right of the row: `text-footnote`, `foreground-muted`, at most 58% of
  /// the row, and hidden from assistive technology (the name stays the
  /// row's label and the light already carries the state).
  final ValueListenable<String?>? activityText;

  /// Shown as [activityText] is while that has none, with its whole
  /// sentence on hover: an agent busy only through its Workers says
  /// "Working…" ("Working through 2 Workers"; Web SidebarAgentMeta).
  final ValueListenable<RaftNavQuietActivity?>? quietActivity;

  /// Stable right-hand agent metadata (its runtime); live activity replaces it.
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
                  fontWeight:
                      conversationKind == RaftConversationNavKind.memberRoster
                      ? FontWeight.w400
                      : null,
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
  @override
  Widget build(BuildContext context) => quietActivity == null
      ? _live(context, null)
      : ValueListenableBuilder<RaftNavQuietActivity?>(
          valueListenable: quietActivity!,
          builder: (context, quiet, _) => _live(context, quiet),
        );

  Widget _live(BuildContext context, RaftNavQuietActivity? quiet) =>
      activityText == null
      ? _build(context, null, quiet)
      : ValueListenableBuilder<String?>(
          valueListenable: activityText!,
          builder: (context, value, _) => _build(context, value, quiet),
        );

  Widget _build(
    BuildContext context,
    String? activityValue, [
    RaftNavQuietActivity? quietActivity,
  ]) {
    final t = RaftTokens.of(context);
    if (role != RaftNavItemRole.generic) {
      return RaftMouseDoubleClick(
        onDoubleClick: onDoubleClick,
        child: _mounted(context, t),
      );
    }
    final cellBorder = raftControlBorderPx(
      context,
      t.size('stroke.sidebarItem', fallback: 1),
    );
    final itemGap = t.size('space.sidebarItemGap', fallback: 6);
    final live = activityValue?.isNotEmpty ?? false;
    final quiet = live ? null : quietActivity;
    final activity = unread == 0
        ? live
              ? activityValue
              : quiet == null
              ? null
              : raftText(context, quiet.word)
        : null;
    final activityTooltip = quiet == null
        ? null
        : raftFormat(context, quiet.sentence, quiet.values);
    final uniform =
        t.option('sidebarItem.sectionContent', or: 'sectionScoped') ==
        'uniform';
    // Current SidebarPeerRowBody keeps its subtitle beside the name; activity
    // replaces only the runtime in the separate trailing column.
    final description = activity != null && !uniform ? null : this.description;
    final metadata = unread == 0 ? activity ?? metaText : null;
    final conversation = conversationKind == null
        ? null
        : RaftConversationNavigationRecipe(
            t,
            kind: conversationKind!,
            channelGlyphVariant: channelGlyphVariant,
          );
    final rosterRow = conversationKind == RaftConversationNavKind.memberRoster;
    final phoneConversation =
        conversation != null &&
        !rosterRow &&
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
      final rosterTitle = Row(
        mainAxisSize: titleTrailing != null
            ? MainAxisSize.max
            : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: RaftSpace.x1,
        children: [
          Flexible(
            child: _title(
              t,
              t.scale(
                RaftTypeScale.body,
                weight: FontWeight.w600,
                color: selected ? _titleColor(context, t) : null,
              ),
            ),
          ),
          ?tag,
        ],
      );
      final text = rosterRow
          ? titleTrailing != null
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: rosterTitle),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: RaftSpace.x2,
                        ),
                        child: titleTrailing!,
                      ),
                    ],
                  )
                : rosterTitle
          : RaftSidebarText(label, style: style);
      if (description == null && descriptionChild == null) return text;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          text,
          if (!rosterRow) const SizedBox(height: 2),
          descriptionChild ??
              RaftSidebarText(
                description!,
                maxLines: rosterRow && !RaftScaled.grows(context) ? 1 : null,
                overflow: rosterRow && !RaftScaled.grows(context)
                    ? TextOverflow.ellipsis
                    : null,
                style: rosterRow
                    ? t.scale(
                        descriptionMono
                            ? RaftTypeScale.monoMeta
                            : RaftTypeScale.footnote,
                        mono: descriptionMono,
                        color: t.ui.foregroundMuted,
                      )
                    : RaftTypography.heading(
                        t,
                        size: 12,
                        line: 15,
                        weight: FontWeight.w500,
                      ).copyWith(color: t.colors['foreground-muted']),
              ),
        ],
      );
    }

    Widget titleContent(BuildContext context) => wrap || rosterRow
        ? wrappedTitle(context)
        : description == null
        ? _title(
            t,
            (conversation?.titleStyle(
                      loudUnread: _loudUnread || _markedTone,
                      selected: selected,
                      viewportWidth: MediaQuery.sizeOf(context).width,
                      fullWidthCell: fullWidthCell,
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
        // Web v1.21.12: the name keeps its natural width and only gives way
        // when the line is full (`min-w-0 truncate`); the description
        // (`min-w-0 flex-1 truncate`) takes what is left. The 70% cap of
        // v1.21.2 (`shrink-0 max-w-[70%]`) is gone.
        : RaftNameDescriptionRow(
            // `items-baseline`; a `self-center` tag switches the row to
            // centre alignment with the description's 3px baseline step
            // (a 20px name line, a 16px description line) kept explicit.
            hasTag: tag != null,
            children: [
              _title(
                t,
                (conversation?.titleStyle(
                          loudUnread: unread > 0,
                          selected: selected,
                          viewportWidth: MediaQuery.sizeOf(context).width,
                          fullWidthCell: fullWidthCell,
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
    final cappedMetadata =
        uniform &&
        !_channel &&
        unread <= 0 &&
        (hasDraft || metadata?.isNotEmpty == true);
    Widget rowContent(BuildContext context, {double? metadataWidth}) => Row(
      crossAxisAlignment: wrap
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (conversation?.glyphSlotSize case final double slot)
          SizedBox.square(
            dimension: slot,
            child: Center(child: leading),
          )
        else if (rosterRow && wrap)
          Padding(
            padding: EdgeInsets.only(
              top:
                  (MediaQuery.textScalerOf(context)
                              .scale(RaftTypeScale.body.fontSize) *
                          RaftTypeScale.body.height -
                      19) /
                  2,
            ),
            child: leading,
          )
        else
          leading,
        SizedBox(
          width: fullWidthCell && !phoneConversation
              ? itemGap - cellBorder
              : itemGap,
        ),
        Expanded(
          child: activity != null && !uniform
              ? LayoutBuilder(
                  builder: (context, box) => Row(
                    children: [
                      Expanded(child: titleWithIndicators(context)),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: box.maxWidth * .58,
                        ),
                        child: ExcludeSemantics(
                          child: RaftSidebarText(
                            activity,
                            key: const Key('nav-item-activity'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: RaftTypography.heading(
                              t,
                              size: 12,
                              line: 16,
                              weight: FontWeight.w500,
                            ).copyWith(color: t.colors['foreground-muted']),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : titleWithIndicators(context),
        ),
        if (_mutedIcon && (unread > 0 || hasDraft)) const SizedBox(width: 4),
        if (_mention) ...[
          // gap-1.5 (6) + `ml-1` (4) before the chip, gap-1.5 after it.
          SizedBox(width: t.size('space.sidebarItemGap', fallback: 6) + 4),
          RaftSidebarMentionMarker(label: raftText(context, 'Mentioned you')),
          SizedBox(width: t.size('space.sidebarItemGap', fallback: 6)),
        ],
        if (uniform &&
            !_mention &&
            (trailing != null ||
                unread > 0 ||
                _threadSegment ||
                _quietNew ||
                _markedDot ||
                hasDraft ||
                metadata?.isNotEmpty == true))
          SizedBox(width: t.size('space.sidebarItemGap', fallback: 6)),
        if (metadataWidth != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: metadataWidth),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasDraft) const RaftSidebarDraftIcon(),
                if (hasDraft && metadata?.isNotEmpty == true)
                  const SizedBox(width: 6),
                if (metadata?.isNotEmpty == true)
                  Flexible(
                    child: _NavMetaTooltip(
                      message: activity == null ? null : activityTooltip,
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
          // DM rows keep `self-center` in a top-aligned wrap row.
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
    );
    Widget row(bool pointerPressed, {double? paintWidth}) => RaftControl(
      recipe: conversationKind == null
          ? null
          : RaftMountedConversationControlRecipe(
              t,
              selected: selected,
              pointerPressed: pointerPressed,
              menuOpen: menuOpen,
              menuOpenColor: rosterRow ? t.colors['fill-cell-hover'] : null,
              phone: phoneConversation,
              borderWidth: cellBorder,
            ),
      onPressed: _tap,
      selected: selected,
      // Mounted directory rows share Source's box; expand their touch area
      // without inserting 48px of layout between the section's entities.
      minimumTargetSize: conversationKind != null
          ? conversation!.rowHeight(
                  viewportWidth: MediaQuery.sizeOf(context).width,
                  viewportHeight:
                      viewportHeight ?? MediaQuery.sizeOf(context).height,
                ) -
                (wrap || rosterRow ? 2 : 0)
          : null,
      kind: RaftControlKind.sidebar,
      visualWidth: paintWidth,
      visualHeight: conversationKind != null
          ? conversation!.rowHeight(
                  viewportWidth: MediaQuery.sizeOf(context).width,
                  viewportHeight:
                      viewportHeight ?? MediaQuery.sizeOf(context).height,
                ) -
                (wrap || rosterRow ? 2 : 0)
          : 32,
      flexibleHeight: wrap,
      padding: fullWidthCell
          ? EdgeInsets.symmetric(
              horizontal: phoneConversation ? 12 : 8 - cellBorder,
              vertical: wrap ? 6 : 0,
            )
          : wrap || rosterRow
          ? EdgeInsets.symmetric(
              horizontal: phoneConversation || rosterRow
                  ? RaftSpace.x3
                  : RaftSpace.x1_5,
              vertical: rosterRow && wrap ? RaftSpace.x2 : RaftSpace.x1_5,
            )
          : null,
      variant: selected ? RaftControlVariant.surface : RaftControlVariant.ghost,
      child: cappedMetadata
          ? LayoutBuilder(
              builder: (context, box) =>
                  rowContent(context, metadataWidth: box.maxWidth * .58),
            )
          : Builder(builder: rowContent),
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
    final pointerSurface = _MountedNavigationPointerSurface(
      builder: (pressed) {
        final control = fullWidthCell
            ? LayoutBuilder(
                builder: (_, box) => row(
                  pressed,
                  paintWidth:
                      (box.maxWidth -
                              RaftLayoutMetrics.sidebarCellPadding.horizontal)
                          .clamp(0, double.infinity),
                ),
              )
            : row(pressed);
        return RaftDensityScope.of(context) == RaftDensity.touch
            ? RaftTouchTarget(child: control)
            : control;
      },
    );
    final item = Semantics(
      selected: selected,
      onTap: _tap,
      button: true,
      label: stateLabel,
      excludeSemantics: true,
      child: conversationKind == null
          ? row(false)
          : fullWidthCell
          ? pointerSurface
          : Padding(
              padding: RaftLayoutMetrics.sidebarRowSpacing(t),
              child: pointerSurface,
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
              // Same box as the Web mobile sidebar row (no 48dp inflation).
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
                    // Sidebar.tsx mounts the same `SidebarItemCount accent`
                    // here as in the channel and DM rows. Do not rebuild the
                    // chip: a `Container(alignment:)` in this Row fills the
                    // row height (a tall bar) instead of keeping its size.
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

// RaftControl owns activation/focus/hover. This projects source :active into
// border/foreground recipes, whose shared side() API currently receives hover only.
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
    this.editedLabel,
    this.editedTooltip,
    this.onThread,
    this.onTouchTap,
    this.onTouchDoubleTap,
    this.onActions,
    this.onActionsAt,
    this.onLink,
    this.threadLabel,
    this.threadPreview,
    this.readStatus,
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

  /// Clock-only continuation label and its complete date/time tooltip.
  /// [timestamp] still supplies the full header and compact semantics label.
  final String? continuationTimestamp, timestampTooltip;

  /// Web `EditedMarker`: "(edited)" after the time on a message its author
  /// changed, and the "Edited {time}" its tooltip shows. Null on a message
  /// nobody edited, and wherever the feature is off.
  final String? editedLabel, editedTooltip;
  final RaftMessageRowContext rowContext;
  final String? threadLabel, badge;

  /// Timeline rows: one semantics node labelled with author, status, time and
  /// the plain [content]; prose nodes are dropped (links, code blocks and
  /// controls stay reachable). [semanticsActions] become its custom actions.
  final bool compactSemantics;

  /// Markdown the compact label announces instead of [content]; empty when a
  /// custom [body] (an action card, a forwarded bundle) keeps its own nodes.
  final String? semanticsContent;
  final List<RaftMessageSemanticsAction> semanticsActions;

  /// Authorized left/removed/deleted sender status, separate from custom badges.
  final String? departureLabel;

  /// Permitted adapter-projected label; this component performs no model lookup.
  final String? modelLabel, subtitle;

  /// RFC 077 "sent by Friday": after the sender in a header, or "(sent by
  /// Friday)" under the body of a continuation row (Web DelegatedByLabel).
  final String? delegatedLabel;
  final Widget? avatar;
  final bool collapseLongMessages;

  /// First mount only. The row keeps its expand state after that.
  final bool initiallyExpanded;

  /// The reader's expand or collapse. Null when the row does not track it.
  final void Function(bool expanded, BuildContext row)? onMessageExpanded;
  final double? bodyFontSize;

  /// Business adapters may supply a richer body without replacing message
  /// actions, thread controls, attachments, or reactions.
  final Widget? body, threadPreview, taskReference;
  final bool searchMatch;

  /// Web v1.24 `TaskChipList`: the tasks created from this message (task
  /// v2), a block under the content, above the footer row.
  final Widget? taskList;

  /// A separate status line after the footer and inline replies, not a badge.
  final Widget? readStatus;

  /// Web `MessageItemSavedIndicator`: shown in the footer of a saved message.
  final Widget? savedIndicator;

  /// Web MessageItem footer `ThreadRepliesBadge`, after the task badge and
  /// before reactions (hidden when the inline reply surface replaces it).
  final Widget? threadRepliesBadge;

  /// Message translation status line, between attachments and footer.
  final Widget? translation;
  final VoidCallback? onThread, onActions, onReact;

  /// See [RaftMessageRow.onTouchTap] and [RaftMessageRow.onTouchDoubleTap].
  final VoidCallback? onTouchTap;
  final ValueChanged<Offset>? onTouchDoubleTap;
  final ValueChanged<Offset>? onActionsAt;
  final void Function(String href)? onLink;
  final List<Map<String, dynamic>> attachments, reactions;
  final Set<String> reactedEmojis, failedReactionEmojis;

  /// The viewer, listed as "You" first in a reaction's reactor names.
  final String? reactionViewerId;
  final void Function(Map<String, dynamic>)? onAttachment;
  final Widget Function(Map<String, dynamic>)? attachmentBuilder;
  final Widget? attachmentGallery;
  final void Function(String)? onReaction;
  final void Function(BuildContext anchor)? onReactionAdd;

  /// Exact source action strip, supplied only with authorized callbacks.
  final Widget? hoverToolbar;

  /// Multi-select checkbox shown while the app is in select mode.
  final Widget? selectionLeading;
  final bool checked;
  final VoidCallback? onAuthor, onTap;

  /// See [RaftMessageRow.onAuthorMenu].
  final ValueChanged<Offset>? onAuthorMenu;
  final bool continuation, coarsePointer, popupOpen, highlighted;

  /// Rhythm markers (`data-followed-by`, `data-follows-system`).
  final RaftMessageFollowedBy? followedBy;
  final bool followsSystem;

  /// The row carries no header: a [continuation] of the run above it, or a row
  /// with no sender to name at all, which is a message hidden for its reader
  /// (Web MessageItem sets `showAvatar` and `showName` false for both, and
  /// gives each its clock in the avatar's column instead).
  bool get headerless => continuation || author.isEmpty;

  /// A continuation row's "(sent by Friday)" ends its body (Web
  /// `message-delegated-continuation`).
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

  /// The default Markdown body in a compact row contributes only its links.
  Widget compactProse(Widget prose) => compactSemantics
      ? RaftMessageProseSemantics(
          links: raftMessageSemanticsLinks(content),
          onLink: onLink,
          child: prose,
        )
      : prose;

  static final _plainBody = RegExp(
    r'^[\p{L}\p{N}][\p{L}\p{N} ,!?，。！？]*\.?$',
    unicode: true,
  );

  static bool plainBodyFits(
    BuildContext context,
    String text, {
    required double rowWidth,
    required RaftMessageRowContext rowContext,
    required double fontSize,
  }) {
    if (text.length > 256 || !_plainBody.hasMatch(text)) return false;
    final tokens = RaftTokens.of(context);
    final row = RaftMessageRowRecipe(
      tokens,
      viewportWidth: MediaQuery.sizeOf(context).width,
      rowContext: rowContext,
    );
    final width =
        rowWidth -
        row.margin.horizontal -
        row.padding.horizontal -
        row.gutterWidth -
        row.gap -
        2 * row.borderWidth;
    if (width <= 0) return false;
    final style = MessageContentRecipe(
      tokens,
      fontSize: fontSize,
      mountedMessage: true,
    ).body;
    final painter = TextPainter(
      text: TextSpan(text: text.trimRight(), style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout(maxWidth: width);
    final fits =
        !painter.didExceedMaxLines &&
        painter.height < RaftCollapsible.heightLimit;
    painter.dispose();
    return fits;
  }

  List<({Map<String, dynamic> data, String emoji, int count})>
  get visibleReactions => [
    for (final reaction in reactions)
      if (reaction case {'emoji': final String emoji, 'count': final int count}
          when count > 0)
        (data: reaction, emoji: emoji, count: count),
  ];

  String compactHeading(
    List<({Map<String, dynamic> data, String emoji, int count})> visible,
  ) => [
    // A row with no sender to name (a message hidden for its reader) opens
    // with its time instead, not with an empty first part.
    if (author.isNotEmpty) author,
    ?departureLabel,
    if (badge != null && badge!.trim().isNotEmpty) badge!,
    if (timestamp.isNotEmpty) timestamp,
    // The marker follows the time it belongs to, as it does on screen.
    ?editedLabel,
    if (coarsePointer)
      for (final reaction in visible) '${reaction.emoji}: ${reaction.count}',
  ].join(', ');

  List<RaftMessageSemanticsAction> compactActions(
    List<({Map<String, dynamic> data, String emoji, int count})> visible,
  ) => coarsePointer && compactSemantics && onReaction != null
      ? [
          ...semanticsActions,
          for (final reaction in visible)
            RaftMessageSemanticsAction(
              '${reaction.emoji}: ${reaction.count}',
              (_) => onReaction!(reaction.emoji),
            ),
        ]
      : semanticsActions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final touch = RaftInteraction.of(context).touch;
    final mergeActions = coarsePointer && compactSemantics;
    final visibleReactions = this.visibleReactions;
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
      editedMarker: editedLabel == null
          ? null
          : raftMessagePointerTooltip(
              coarsePointer: coarsePointer,
              message: editedTooltip ?? editedLabel!,
              excludeFromSemantics: compactSemantics,
              // Web `MessageItemMeta` with the meta size class and `px-0.5`,
              // like the model label: not the clock's face.
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: RaftCssText(
                  editedLabel!,
                  maxLines: 1,
                  softWrap: false,
                  style: recipe.modelLabelStyle,
                ),
              ),
            ),
      semanticsLabel: compactSemantics
          ? compactHeading(visibleReactions)
          : null,
      semanticsText: compactSemantics
          ? raftMessageSemanticsText(context, semanticsContent ?? content)
          : '',
      semanticsActions: compactActions(visibleReactions),
      avatar: avatar ?? RaftAvatar(name: author, size: 32),
      onAuthor: onAuthor,
      onAuthorMenu: onAuthorMenu,
      onActions: onActions,
      onActionsAt: onActionsAt,
      onTap: onTap,
      onTouchTap: onTouchTap,
      onTouchDoubleTap: onTouchDoubleTap,
      rowContext: rowContext,
      continuation: headerless,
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
                    child: raftMessagePointerTooltip(
                      coarsePointer: coarsePointer,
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
                // The header gives this cluster less than its natural width
                // when the row is narrow (Web: the tail is `min-w-0
                // overflow-hidden`), so every part can shrink instead of
                // overflowing.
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
                        // Brutal, measured on the Web capture (deleted-human, 3x): the
                        // bordered py-0.5 badge is exactly 20px tall, the same
                        // as the sender line, and the header row does not grow;
                        // the inherited 20/14 ratio (14.29px) made Flutter's row
                        // 1/3px taller and pushed the body down a device row.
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
                        // `text-caption text-foreground-muted`.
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
          onLayout: RaftMessageCollapseObserver.forTile(context, key),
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
                  // `mt-1.5 flex flex-wrap items-center gap-1.5`.
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ?taskReference,
                      ?savedIndicator,
                      ?threadRepliesBadge,
                      ...visibleReactions.map((entry) {
                        final (data: r, :emoji, :count) = entry;
                        final reacted = reactedEmojis.contains(emoji);
                        final reaction = RaftMountedReaction(
                          key: ValueKey('reaction-$emoji'),
                          label: '$emoji: $count',
                          glyph: RaftReactionGlyph(emoji),
                          count: count,
                          reacted: reacted,
                          failure: failedReactionEmojis.contains(emoji),
                          onPressed: onReaction == null
                              ? null
                              : () => onReaction!(emoji),
                        );
                        if (mergeActions) {
                          return ExcludeSemantics(child: reaction);
                        }
                        if (touch) return reaction;
                        final reactors = raftReactionReactors(
                          context,
                          r,
                          viewerId: reactionViewerId,
                          reacted: reacted,
                        );
                        return RaftReactionReactorsHover(
                          key: ValueKey('reaction-reactors-$emoji'),
                          emoji: emoji,
                          names: reactors.names,
                          hiddenCount: reactors.hidden,
                          child: reaction,
                        );
                      }).toList(),
                      if (touch &&
                          visibleReactions.isNotEmpty &&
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

/// Controlled editor action seam; identity/authority belongs to the caller.
/// Only the current mounted editor can accept an insertion, and offstage,
/// disabled, IME-composing and busy editors reject it without moving focus.
class RaftComposerHandle {
  _RaftComposerState? _owner;
  bool Function(RaftComposerSuggestion)? _insert;
  bool Function(String)? _quote;
  bool Function(RaftQuoteReference)? _quoteMessage;
  bool Function(bool toEnd)? _focus;
  RaftComposerDictationEdit? Function()? _dictation;
  bool insertMention(RaftComposerSuggestion suggestion) =>
      suggestion.isMention && (_insert?.call(suggestion) ?? false);

  /// Web `appendQuoteToComposer`: adds [quote] (already a Markdown blockquote)
  /// to the draft and focuses the composer. False when there is no composer
  /// that takes it.
  bool appendQuote(String quote) => _quote?.call(quote) ?? false;

  /// Inserts a reference to a message in the current composer scope.
  bool quoteMessage(RaftQuoteReference quote) =>
      _quoteMessage?.call(quote) ?? false;

  /// Puts the cursor in the composer's field (Web
  /// requestComposerFocusOnceShown), after its text when [toEnd] (Web
  /// MessageInput taking an edit's hand-off). False when there is no composer
  /// that takes it.
  bool focus({bool toEnd = false}) => _focus?.call(toEnd) ?? false;

  /// Submits the draft as the send button does (Web `requestSubmit`): it ends
  /// a running composition; an empty, busy or blocked draft sends nothing.
  void submit() {
    final owner = _owner;
    if (owner != null && owner.mounted) unawaited(owner.send());
  }

  /// Captures a selection in the current mounted editor for a dictation run.
  RaftComposerDictationEdit? beginDictation() => _dictation?.call();

  /// Whether the editor's active expansion is current. Null uses the inline
  /// editor's route.
  bool? get expansionIsCurrent {
    final route = _owner?.expandedRoute;
    return route != null && route.isActive ? route.isCurrent : null;
  }

  /// Observes a mounted editor's expansion becoming covered or current.
  Listenable? get expansionPresentation => _owner?.expandedPresentation;

  /// Quotes selected message text (Web `emitSelectedTextQuote`).
  void quoteSelection(String selected) {
    if (raftHasQuotableSelection(selected)) {
      appendQuote(raftFormatSelectedTextQuote(selected));
    }
  }

  void _bind(
    _RaftComposerState owner,
    bool Function(RaftComposerSuggestion) insert,
    bool Function(String) quote,
    bool Function(RaftQuoteReference) quoteMessage,
    bool Function(bool toEnd) focus,
    RaftComposerDictationEdit? Function() dictation,
  ) {
    _owner = owner;
    _insert = insert;
    _quote = quote;
    _quoteMessage = quoteMessage;
    _focus = focus;
    _dictation = dictation;
  }

  void _release(_RaftComposerState owner) {
    if (!identical(owner, _owner)) return;
    _owner = null;
    _insert = null;
    _quote = null;
    _quoteMessage = null;
    _focus = null;
    _dictation = null;
  }
}

/// A mounted dictation host. Its action and submission handoff are absent
/// until the recorder and server rollout are available.
typedef RaftComposerDictation = ({
  Widget? action,
  bool pending,
  FutureOr<bool> Function()? prepare,
  RaftComposerDictationPreview? Function()? preview,
  VoidCallback cancel,
  Widget? notice,
});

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
    this.dictation,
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
    List<RaftComposerSuggestion> suggestions = const [],
    this.loadSuggestions,
    this.suggestionsChanged,
    this.onSendWithMentions,
    this.onForceTaskSendWithMentions,
    this.onSuggestionsRequested,
    this.handle,
    this.structuredQuotes = false,
    this.quoteSender,
    this.onPasteAttachments,
    this.pasteAttachmentsAvailable,
    this.onContentInserted,
    this.frame,
    this.previewBuilder,
    this.liveMarkdownFlag,
  }) : _suggestions = suggestions,
       assert(bottomSafeInset == null || bottomSafeInset >= 0);
  final List<RaftComposerSuggestion> _suggestions;
  final List<RaftComposerSuggestion> Function()? loadSuggestions;
  final Listenable? suggestionsChanged;
  List<RaftComposerSuggestion> get suggestions =>
      loadSuggestions?.call() ?? _suggestions;
  final Future<bool> Function(String, List<Map<String, dynamic>>)?
  onSendWithMentions;
  final Future<bool> Function(String, List<Map<String, dynamic>>)?
  onForceTaskSendWithMentions;
  final ValueChanged<String>? onSuggestionsRequested;
  final RaftComposerHandle? handle;
  final bool structuredQuotes;

  /// Sender details from the host's current conversation, when available.
  final ({String author, Widget avatar, bool partial})? Function(
    String messageId,
    String excerpt,
  )?
  quoteSender;
  final Future<bool> Function(String) onSend;
  final VoidCallback? onAttach, onImagePick;
  final Widget? taskAction, accessoryRow, suggestionOverlay;

  /// Extra bottom padding inside the host (Web `safe-bottom`). Defaults to
  /// [raftBottomInset]: the host background already extends to the screen edge,
  /// so the composer clears the system bar without a host-painted strip, and
  /// it is 0 while the keyboard is up.
  final double? bottomSafeInset;
  final bool submitBusy;

  /// Web MessageInput submit: the editor clears as the message is handed off
  /// (the host presents it optimistically) and stays usable for the next one.
  /// A rejected send merges its text back ahead of anything typed since.
  final bool clearOnSubmit;

  /// Prepares pending dictation before the draft is read or cleared.
  final RaftComposerDictation? dictation;
  final RaftComposerVariant variant;
  final String hint;

  /// Initial controlled focus; the caller admits current identity and scope.
  final bool autofocus;
  final bool Function()? canAutofocus;
  final bool enabled, canSend;

  /// A send was attempted (Ctrl+Enter or Send) while [canSend] is false and
  /// something is ready to send: Web `handleSubmit` explains why in the
  /// banner.
  final VoidCallback? onSendBlocked;

  /// Web `showSubmitSpinner`: Send shows its spinner while files are being
  /// checked or uploaded (it is disabled either way).
  final bool submitSpinner;

  /// Web `submitTitle` while the send action is blocked by files.
  final String? submitTooltip;

  /// Pending files exist (Web `pendingFiles.length > 0`): a message may then
  /// be sent without text.
  final bool hasAttachments;

  /// Pending attachments and failed-upload rows (Web `ComposerAttachments`),
  /// inside the composer root below the notices and above the card.
  final Widget? attachments;
  final String initialDraft;

  /// Owner-initiated draft changes update the mounted editor without changing
  /// focus. Ordinary draft persistence leaves this revision unchanged.
  final int draftRevision;
  final ValueChanged<String>? onDraftChanged;

  /// Web MessageInput `handlePaste`: a keyboard paste (Ctrl/Cmd+V) first asks
  /// the host whether the clipboard carries files or an image. It resolves
  /// true when it took them as attachments; the text paste is then skipped.
  /// Otherwise the ordinary text paste runs unchanged.
  final Future<bool> Function()? onPasteAttachments;

  /// Whether the clipboard has attachments, so the menu offers Paste without
  /// a string. Read when the menu is built. On iOS the host's native Paste
  /// then sends [RaftPasteAttachmentsIntent] to the focused composer; on
  /// Android the toolbar's Paste goes to [onPasteAttachments] first.
  final ValueListenable<bool>? pasteAttachmentsAvailable;

  /// Rich content committed by a software keyboard (Android IME image,
  /// GIF and sticker insertion). Null leaves the editor text-only.
  final ValueChanged<KeyboardInsertedContent>? onContentInserted;

  /// Host wrapper around the composer root (Web `ComposerRoot`), for
  /// example a platform file drop target with its overlay. [enabled] is
  /// false while the composer is disabled or not presented. Keep it set for
  /// the composer's lifetime: adding or removing it remounts the editor.
  final Widget Function(BuildContext context, Widget composer, bool enabled)?
  frame;

  /// Renders the draft as the expanded editor's preview. The default draws it
  /// with [RaftMessageBody], exactly as a sent message with no references
  /// resolves; a host that resolves @, # and task references passes its own.
  final Widget Function(BuildContext context, String content)? previewBuilder;

  /// Enables live styling in the expanded single-field pointer composer.
  /// A missing or disabled rollout leaves the draft as plain text.
  final ValueListenable<bool>? liveMarkdownFlag;

  @override
  State<RaftComposer> createState() => _RaftComposerState();
}

class _RaftComposerState extends State<RaftComposer> {
  late final RaftMarkdownEditingController plainController;
  final plainFocus = FocusNode();
  final plainExpandedFocus = FocusNode();
  final plainUndoHistory = UndoHistoryController();
  final focusVisibility = RaftFocusVisible.shared;
  final quoteFields = <int, _RaftComposerQuoteField>{};
  RaftQuoteDraft? quoteDraft;
  RaftQuoteReference? armedQuote;
  int activeQuoteIndex = 0;
  VoidCallback? checkHeldDictation;

  _RaftComposerQuoteField? get activeQuoteField =>
      quoteFields[activeQuoteIndex];
  RaftMarkdownEditingController get controller =>
      activeQuoteField?.controller ?? plainController;
  FocusNode get focus => activeQuoteField?.focus ?? plainFocus;
  FocusNode get expandedFocus =>
      activeQuoteField?.expandedFocus ?? plainExpandedFocus;
  UndoHistoryController get undoHistory =>
      activeQuoteField?.undo ?? plainUndoHistory;

  // The expanded editor (see composer_expansion_state.dart): its own focus
  // node over the same controller, one shared undo history, and a suggestion
  // popup anchored to its own field.
  final expandedLink = LayerLink();
  final expandedPortal = OverlayPortalController();
  final expandedChanges = ValueNotifier<int>(0);
  final expandedPresentation = ValueNotifier(false);
  bool expandedRefreshQueued = false;
  Future<void>? expansion;
  Route<void>? expandedRoute;
  bool get expanded => expansion != null;
  bool get supportsExpansion => widget.variant == RaftComposerVariant.normal;
  void rebuild() => setState(() {});
  FocusNode get activeFocus => expanded ? expandedFocus : focus;
  final suggestionScroll = ScrollController();
  final suggestionPortal = OverlayPortalController();
  final suggestionLink = LayerLink();
  final suggestionKeys = <String, GlobalKey>{};
  bool suggestionUpdateScheduled = false;
  bool presentationActive = true;
  bool initialFocusHandled = false, initialFocusQueued = false;

  // A narrow-layout toast sits above this composer, never over its input and
  // send button (see RaftToastController.avoid).
  final toastAvoidKey = GlobalKey(debugLabel: 'composer-toast-avoid');
  RaftToastController? toastHost;
  bool toastAvoidActive = true;

  bool focusField([bool toEnd = false]) {
    if (!mounted || !presentationActive || !widget.enabled) return false;
    // A running composition keeps its caret.
    if (!toEnd || composing) {
      activeFocus.requestFocus();
      return true;
    }
    // The end of the draft: with quotes, the end of the text after the last
    // one; in the expanded editor, its own field.
    final last = quoteFields.isEmpty
        ? null
        : quoteFields[quoteFields.keys.reduce((a, b) => a > b ? a : b)];
    final text = last?.controller ?? controller;
    text.selection = TextSelection.collapsed(offset: text.text.length);
    final target = last == null
        ? activeFocus
        : expanded
        ? last.expandedFocus
        : last.focus;
    target.requestFocus();
    return true;
  }

  /// The route the composer is on: once it is popped (closing, still
  /// animating out) the composer is no floor, as Web's dialog is gone.
  ModalRoute<Object?>? toastRoute;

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
  bool preparingSubmit = false;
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

  /// Web `mentionUndoSnapshotRef`: set by a mention insert, cleared by any
  /// other edit of the text.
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
    // List.sort is not stable past a few dozen rows; tie-break on the
    // supplied order so a long roster keeps Web's insertion order.
    final order = {for (final (i, s) in result.indexed) s: i};
    result.sort((a, b) {
      final group = suggestionGroup(a).compareTo(suggestionGroup(b));
      if (group != 0) return group;
      // Web buildMentionCandidateGroups: in a channel thread the recent
      // speakers lead each group, then the ranked (match) order.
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
    // Web rankComposerSuggestions: a blank query lists every candidate; a
    // typed query keeps the 30 best.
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
      // Persist the projected external draft while leaving native composition
      // untouched, so navigation cannot lose a deferred caption/recovery.
      widget.onDraftChanged?.call(
        deferredDraft?.resolve(draftText) ?? draftText,
      );
    }
    queueDeferredDraftFlush();
    final appears = raftStructuredMentionMatcher(replyText);
    mentions.removeWhere((name, _) => !appears(name));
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
      widget.onDraftChanged?.call(draftText);
    });
  }

  void commitDeferredDraft() {
    final pending = deferredDraft;
    if (pending == null || composing) return;
    deferredDraft = null;
    final projected = pending.resolve(draftText);
    if (applyStructuredDraft(projected)) return;
    restoringDraft = true;
    controller.value = pending.resolveValue(controller.value);
    restoringDraft = false;
  }

  void applyProgrammaticDraft(String text, {bool preferPrepend = false}) {
    final next = raftProgrammaticEditingText(text);
    final current = draftText;
    if (next == current) {
      deferredDraft = null;
      return;
    }
    if (composing) {
      final previous = deferredDraft;
      final projected = previous?.resolve(current) ?? current;
      if (next == projected) return;
      deferredDraft = RaftDeferredComposerDraft(
        projected,
        next,
        following: previous,
        preferPrepend: preferPrepend,
      );
      widget.onDraftChanged?.call(deferredDraft!.resolve(current));
      return;
    }
    deferredDraft = null;
    if (applyStructuredDraft(next)) return;
    restoringDraft = true;
    controller.value = TextEditingValue(
      text: next,
      selection: raftProgrammaticSelection(controller.value, next),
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

  /// Web `handleKeyDown`: Cmd/Ctrl+Z straight after an inserted mention
  /// restores the text, the caret and the mention set from before it.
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
    // The text is "@al" again; the picker stays closed until the next edit.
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

  /// Web `MessageInput.handleKeyDown`: a suggestion popover owns Enter/Tab,
  /// then on a desktop keyboard Enter sends and Shift+Enter inserts a newline.
  /// Mobile keeps the platform IME's newline (the Send button submits), like
  /// Web's `(pointer: coarse)` branch. Cmd/Ctrl(+Shift)+Enter stay on the
  /// [Shortcuts] below. Flutter's default text shortcuts consume a bare Enter
  /// (`DoNothingAndStopPropagationTextIntent`) and leave the newline to the
  /// platform text-input client, so on macOS (`insertNewline:`) the key
  /// otherwise neither sent nor reliably inserted anything.
  KeyEventResult composerKey(FocusNode node, KeyEvent event) {
    // Escape while an input method is composing cancels the composition. It
    // is the input method's key: nothing above this field (the dialog's
    // dismiss action) may take it, and it still reaches the platform.
    if (event.logicalKey == LogicalKeyboardKey.escape && composing) {
      return KeyEventResult.skipRemainingHandlers;
    }
    if (undoMention(event)) return KeyEventResult.handled;
    final suggested = suggestionKey(node, event);
    if (suggested == KeyEventResult.handled) {
      setArmedQuote(null);
      return suggested;
    }
    if (handleQuoteKey(event)) return KeyEventResult.handled;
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
    // The expanded editor is for long text: Enter adds a line there, and
    // Cmd/Ctrl+Enter (a Shortcut below) sends.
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
    widget.suggestionsChanged?.addListener(refreshSuggestions);
    plainController = RaftMarkdownEditingController(
      text: raftProgrammaticEditingText(widget.initialDraft),
      caretSensitiveStrong: true,
      styleAllowed: (context) =>
          supportsExpansion &&
          widget.liveMarkdownFlag?.value == true &&
          RaftInteraction.of(context).pointer,
    );
    if (widget.structuredQuotes) applyStructuredDraft(widget.initialDraft);
    plainController.addListener(changed);
    widget.handle?._bind(
      this,
      insertSender,
      insertQuote,
      insertMessageQuote,
      focusField,
      beginDictation,
    );
    RaftTextInputRefresh.retain();
    updateSuggestionPortal(defer: true);
    toastHost = RaftToastHost.maybeOf(context)
      ?..avoid(
        toastAvoidKey,
        () => mounted && toastAvoidActive && (toastRoute?.isActive ?? true),
      );
  }

  @override
  void didUpdateWidget(covariant RaftComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!widget.enabled && oldWidget.enabled) ||
        (!widget.canSend && oldWidget.canSend) ||
        (widget.submitBusy && !oldWidget.submitBusy)) {
      (widget.dictation ?? oldWidget.dictation)?.cancel();
    }
    if (oldWidget.suggestionsChanged != widget.suggestionsChanged) {
      oldWidget.suggestionsChanged?.removeListener(refreshSuggestions);
      widget.suggestionsChanged?.addListener(refreshSuggestions);
    }
    queueInitialFocus();
    if (oldWidget.handle != widget.handle) {
      oldWidget.handle?._release(this);
      widget.handle?._bind(
        this,
        insertSender,
        insertQuote,
        insertMessageQuote,
        focusField,
        beginDictation,
      );
    }
    updateSuggestionPortal(defer: true);
    if (expanded && (!widget.enabled || !supportsExpansion)) closeExpanded();
    if (oldWidget.draftRevision != widget.draftRevision) {
      syncDraft(() => applyProgrammaticDraft(widget.initialDraft));
    } else if (oldWidget.initialDraft != widget.initialDraft) {
      syncDraft(() {
        if (draftText.isEmpty && !activeFocus.hasFocus && !sending) {
          applyProgrammaticDraft(widget.initialDraft);
        }
      });
    }
  }

  /// Runs a draft write that came from the host. The expanded editor listens
  /// to the controller from its own route, outside this widget's subtree, so
  /// writing during this widget's update would rebuild it mid-build: while it
  /// is open the write waits for the end of the frame.
  void syncDraft(VoidCallback write) {
    if (!expanded) {
      write();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) write();
    });
  }

  /// Releases the live field's insertion handle (the inline field, or the
  /// expanded one while it is open; the other is not mounted).
  void hideEditorToolbar() => liveEditor?.hideToolbar();

  EditableTextState? get liveEditor {
    final field = activeFocus.context;
    if (field == null || !field.mounted) return null;
    return field.findAncestorStateOfType<EditableTextState>();
  }

  /// Focuses the draft from a shell or preview tap. Leaving a preview keeps
  /// its caret. If Android Back dismissed the keyboard, restores it.
  void focusEditor({FocusNode? editorFocus}) {
    final target = editorFocus ?? focus;
    final preview = dictationPreviewFor(context, controller);
    preview?._cancel();
    if (target.hasFocus) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      return;
    }
    if (preview == null && !composing) {
      controller.selection = TextSelection.collapsed(
        offset: controller.text.length,
      );
    }
    target.requestFocus();
  }

  /// Keeps the composing text as typed, tells the input method it is over and
  /// lets in a draft that waited for it.
  void endComposition() {
    if (!composing) return;
    controller.clearComposing();
    if (liveEditor case final editor?) raftResetInputMethod(editor);
    commitDeferredDraft();
  }

  /// Sends the visible draft. Send, unlike a key, does not belong to the input
  /// method: like a browser or a native app it ends a running composition
  /// (Gboard keeps the last word composing until a space). Key handlers check
  /// [composing] before they call this.
  Future<void> send({bool forceTask = false}) async {
    if (!composing && deferredDraft != null) {
      commitDeferredDraft();
    }
    if (!maySubmitDraft || preparingSubmit) return;
    if (!widget.canSend) {
      widget.onSendBlocked?.call();
      return;
    }
    final prepare = widget.dictation?.prepare;
    if (prepare != null && !await prepareDraftForSubmit(prepare)) return;
    // One change for the input method: told of the end first and of the empty
    // box second, it could take up the sent word again in between.
    final editor = composing ? liveEditor : null;
    final String draft, text;
    final bool ready;
    final Future<void>? handedOff;
    editor?.beginBatchEdit();
    try {
      endComposition();
      draft = draftText;
      text = draft.trim();
      // The draft that waited may have emptied the box.
      ready = maySubmitDraft;
      handedOff = ready && widget.clearOnSubmit
          ? handOff(draft, text, forceTask)
          : null;
    } finally {
      editor?.endBatchEdit();
    }
    if (!ready || handedOff != null) return handedOff;
    setState(() => sending = true);
    updateSuggestionPortal();
    try {
      final appears = raftStructuredMentionMatcher(replyText);
      final selected = mentions.values
          .where((m) => appears(m['name'] as String))
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      final submit = forceTask
          ? widget.onForceTaskSendWithMentions ?? widget.onSendWithMentions
          : widget.onSendWithMentions;
      final succeeded = submit == null
          ? await widget.onSend(text)
          : await submit(text, selected);
      if (succeeded && mounted) {
        final sentDraftIsCurrent = draftText == draft;
        // Release the insertion handle before either step replaces its editor.
        if (sentDraftIsCurrent) hideEditorToolbar();
        closeExpanded();
        if (sentDraftIsCurrent) {
          mentions.clear();
          clearDraft();
        }
      }
    } finally {
      if (mounted) {
        setState(() => sending = false);
        updateSuggestionPortal();
      }
    }
  }

  RaftComposerDictation? get sendReadyDictation =>
      widget.canSend ? widget.dictation : null;

  bool get maySubmitDraft =>
      presentationActive &&
      !sending &&
      !widget.submitBusy &&
      widget.enabled &&
      (hasReplyText ||
          widget.hasAttachments ||
          widget.dictation?.pending == true);

  Future<bool> prepareDraftForSubmit(FutureOr<bool> Function() prepare) async {
    final revision = widget.draftRevision;
    final handle = widget.handle;
    setState(() => preparingSubmit = true);
    if (expanded) expandedChanges.value++;
    try {
      final ready = await prepare();
      return ready &&
          mounted &&
          revision == widget.draftRevision &&
          identical(handle, widget.handle) &&
          maySubmitDraft &&
          (hasReplyText || widget.hasAttachments) &&
          widget.canSend;
    } finally {
      preparingSubmit = false;
      if (mounted) {
        rebuild();
        if (expanded) expandedChanges.value++;
      }
    }
  }

  Future<void> handOff(String draft, String text, bool forceTask) async {
    final submitted = Map.of(mentions);
    final appears = raftStructuredMentionMatcher(replyText);
    final selected = submitted.values
        .where((m) => appears(m['name'] as String))
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
    final submit = forceTask
        ? widget.onForceTaskSendWithMentions ?? widget.onSendWithMentions
        : widget.onSendWithMentions;
    mentions.clear();
    // Release the insertion handle while the sent draft's editor is mounted.
    hideEditorToolbar();
    clearDraft();
    closeExpanded();
    final succeeded = submit == null
        ? await widget.onSend(text)
        : await submit(text, selected);
    if (succeeded || !mounted) return;
    // Web `mergeFailedSendIntoDraft`.
    final current = draftText;
    final restored = raftMergeFailedQuoteDraft(draft, current);
    for (final entry in submitted.entries) {
      mentions.putIfAbsent(entry.key, () => entry.value);
    }
    if (composing || deferredDraft != null) {
      final projected = deferredDraft?.resolve(current) ?? current;
      final recovery = raftMergeFailedQuoteDraft(draft, projected);
      applyProgrammaticDraft(recovery, preferPrepend: true);
      queueDeferredDraftFlush();
    } else if (applyStructuredDraft(restored)) {
      changed();
    } else {
      controller.value = TextEditingValue(
        text: raftProgrammaticEditingText(restored),
        selection: TextSelection.collapsed(offset: restored.length),
      );
    }
  }

  @override
  void deactivate() {
    // Leaving the tree (its route closing): no longer a floor for the toast,
    // and no box to measure. build counts it again if it is reinserted.
    toastAvoidActive = false;
    super.deactivate();
  }

  @override
  void dispose() {
    focusVisibility.removeRingListener(focusRingChanged);
    widget.suggestionsChanged?.removeListener(refreshSuggestions);
    toastHost?.unavoid(toastAvoidKey);
    widget.handle?._release(this);
    RaftTextInputRefresh.release();
    closeExpandedAfterDispose();
    for (final field in quoteFields.values) {
      field.dispose();
    }
    plainController.dispose();
    plainFocus.dispose();
    plainExpandedFocus.dispose();
    plainUndoHistory.dispose();
    expandedChanges.dispose();
    expandedPresentation.dispose();
    suggestionScroll.dispose();
    super.dispose();
  }

  void refreshSuggestions() {
    if (!presentationActive || trigger == null) return;
    rebuild();
    updateSuggestionPortal(defer: true);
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
    // The popup belongs to whichever editor is showing: the inline composer's
    // portal while collapsed, the expanded editor's own while it is open.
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
    // The built-in list spans the composer column inside the padded host.
    // Expanded and caller-provided lists have their own anchors.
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
        // `bottom-full mb-2` resolves against the form's padding box, i.e.
        // inside its top border.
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
                      // A null padding would add the screen's safe-area
                      // insets (the status bar on edge-to-edge phones) as
                      // blank space above the first row.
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

  // CSS places line-height leading evenly above and below the glyphs.
  @override
  Widget build(BuildContext context) {
    if (expanded) queueExpandedRefresh();
    final composer = DefaultTextHeightBehavior(
      textHeightBehavior: raftCssTextHeightBehavior,
      // The host paints to the screen edge, so it decides nav icon contrast.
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

  /// The selection toolbar's Paste follows the same host-first order as
  /// the keyboard shortcut (Web: every paste fires the paste event).
  Widget pasteAwareMenu(BuildContext context, EditableTextState state) {
    if (SystemContextMenu.isSupportedByField(state)) {
      // iOS offers Paste only for a string and lets an app read another
      // app's copy without a prompt only inside its own Paste action. The host
      // extends that action to attachments; show it for them as well.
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
    // Android offers Paste only for text; a copied file is a content URI.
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

  /// The inline editor's place while the expanded editor is open: the draft as
  /// static text in the same box, so the composer behind the scrim keeps its
  /// size and look without a second field attached to the controller.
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

  /// The composer's text field with its key rules, shortcuts, IME and paste
  /// handling. The inline composer and the expanded editor both show it: same
  /// controller (one draft, selection and mentions) and undo history, each with
  /// its own focus node.
  Widget buildEditorField(
    BuildContext context,
    RaftComposerRecipe recipe, {
    bool expanded = false,
  }) {
    // While the expanded editor is open it is the only EditableText on the
    // draft: the inline composer shows its text, not a second live field.
    if (!expanded && this.expanded) return inlineStandIn(recipe);
    if (quoteDraft != null) {
      return buildQuoteFields(context, recipe, expanded: expanded);
    }
    return buildTextEditorField(
      context,
      recipe,
      fieldController: controller,
      fieldFocus: expanded ? expandedFocus : focus,
      fieldUndo: undoHistory,
      autofocus: expanded,
      expanded: expanded,
      fillsHeight: expanded,
      hint: widget.hint,
    );
  }

  Widget buildTextEditorField(
    BuildContext context,
    RaftComposerRecipe recipe, {
    required RaftMarkdownEditingController fieldController,
    required FocusNode fieldFocus,
    required UndoHistoryController fieldUndo,
    required bool autofocus,
    required bool expanded,
    required bool fillsHeight,
    String? hint,
  }) {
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
          if (supportsExpansion) ...{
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
          },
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
              controller: fieldController,
              focusNode: fieldFocus,
              color: recipe.editorText.color!,
              enabled: widget.enabled,
              child: TextField(
                autofillHints: null,
                autofocus: autofocus,
                controller: fieldController,
                focusNode: fieldFocus,
                onChanged: (_) {
                  // A typed collapsed caret replaces the
                  // previous insertion handle. Merely
                  // fading it leaves its overlay hit box
                  // above the Source composer toolbar.
                  if (fieldController.selection.isCollapsed) {
                    fieldFocus.context
                        ?.findAncestorStateOfType<EditableTextState>()
                        ?.hideToolbar();
                  }
                },
                enabled: widget.enabled,
                cursorWidth: recipe.quoteBlocks
                    ? RaftSpace.hairline
                    : RaftSpace.half,
                undoController: fieldUndo,
                expands: fillsHeight,
                textAlignVertical: expanded ? TextAlignVertical.top : null,
                minLines: fillsHeight ? null : 1,
                maxLines: fillsHeight ? null : 6,
                style: recipe.editorText,
                decoration: InputDecoration(
                  hintText: hint,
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
    final editor = buildDictationField(
      context,
      recipe,
      fieldController,
      fieldFocus,
      field,
    );
    return expanded
        ? CallbackShortcuts(
            bindings: raftMarkdownShortcuts(applyFormat),
            child: editor,
          )
        : editor;
  }

  Widget buildContent(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftComposerRecipe(
      t,
      desktop:
          MediaQuery.sizeOf(context).width >=
          RaftLayoutMetrics.desktopBreakpoint,
      variant: widget.variant,
      quoteBlocks: quoteDraft != null,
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
    // A composer under a covered route stops counting.
    toastAvoidActive = TickerMode.valuesOf(context).enabled;
    toastRoute = ModalRoute.of(context);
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
            // Routes touches near the 26-28dp attach / send buttons to them
            // (RaftComposerAction anchors) without moving a pixel.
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
                    if (widget.dictation?.notice case final notice?
                        when !expanded) ...[
                      notice,
                      const SizedBox(height: RaftSpace.x2),
                    ],
                    Focus(
                      onFocusChange: (value) {
                        if (composerFocused != value) {
                          setState(() => composerFocused = value);
                        }
                      },
                      // The whole composer box focuses the editor: a tap on
                      // its blank space (below the first line, between the
                      // toolbar buttons) opens the keyboard. Buttons and the
                      // text field keep their own taps: they join the gesture
                      // arena first and win it.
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
                            // CSS's first-action negative margin must also be
                            // in the parent's hit bounds; a paint translation
                            // alone hides the leftmost five pixels from taps.
                            padding: recipe.shellPadding(firstActionOffset),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ConstrainedBox(
                                  key: const ValueKey('composer-editor-slot'),
                                  constraints: BoxConstraints(
                                    minHeight: recipe.editorMinimum,
                                    // Default Web viewport: 128px. Above 1x,
                                    // leave room for six complete scaled lines
                                    // plus the editor's unscaled inset.
                                    maxHeight: quoteDraft != null
                                        ? quoteEditorMaximum(context, recipe)
                                        : RaftScaled.extent(
                                                context,
                                                // Keep complete editable lines at large
                                                // accessibility sizes. The default Web
                                                // viewport remains capped at 128px.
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
                                                            recipe
                                                                .editorMaximum,
                                                            double.infinity,
                                                          )
                                                          .toDouble()
                                                    : recipe.editorMaximum,
                                                fontSize:
                                                    recipe
                                                        .editorText
                                                        .fontSize ??
                                                    14,
                                              ) +
                                              (RaftScaled.grows(context)
                                                  ? recipe.editorInset.vertical
                                                  : 0),
                                  ),
                                  child: RaftComposerExpandable(
                                    text: controller.text,
                                    recipe: recipe,
                                    canExpand:
                                        supportsExpansion &&
                                        (quoteDraft == null || recipe.desktop),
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
                                  dictationAction: expanded
                                      ? null
                                      : sendReadyDictation?.action,
                                  hint: raftComposerSendKeyHint(
                                    context,
                                    hasDraft:
                                        hasReplyText || widget.hasAttachments,
                                  ),
                                  submitTooltip: widget.submitTooltip,
                                  spinner:
                                      widget.submitSpinner || preparingSubmit,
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
            // Not-in-channel options carry `opacity-60` on the whole button
            // (fill included, so a highlighted row is the lighter fill too).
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
                        // `ComposerSuggestionIcon variant="auxiliary"`:
                        // UserX 12, `gap-2.5 -ml-1`.
                        const SizedBox(width: 6),
                        RaftIcon(
                          RaftGlyph.userX,
                          size: 12,
                          color: recipe.suggestionAuxiliary,
                        ),
                      ],
                      if (s.type == 'external') ...[
                        // `ComposerSuggestionIcon variant="auxiliary"`: the
                        // Slack-side participant tag, ArrowLeftRight 10 / 2.5.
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

/// Source ComposerSuggestionTitle has flex-basis:auto, while Meta is
/// flex:1 1 0. Reserve only the title's natural width (not half the row).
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

  /// Web `isArchived`: the `ComposerSuggestionAside` carries the archived Badge.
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

/// `ComposerSuggestionIcon variant="framed"` (channel rows), from the
/// raft-ui composerSuggestionList recipe.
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

/// Web `MentionCandidateBody`: title (`max-w-[12rem] flex-[0_1_auto]`), the
/// soft/muted actor Badge, the description meta (`flex-1 basis-0
/// truncate`) and the `@handle` code meta in the aside (`ml-auto
/// max-w-[33%]`, `max-w-[7rem] truncate`).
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
    // The badge wears the row's own words when it has them: an external row
    // names the chat app it comes from. A row from before the provider came
    // with it reads as Slack, the only bridge there was, which is also the
    // fallback Web gives a missing externalProvider.
    final badge = RaftActorTypeBadge(
      label: raftText(
        context,
        s.typeLabel ??
            switch (s.type) {
              'agent' => 'Agent',
              'external' => 'Slack',
              _ => 'Human',
            },
      ),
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
        // Source aside is shrink-0 with max-w-[33%], rather than one third.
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
            // `min-w-16 max-w-[12rem] flex-[0_1_auto]`.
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

/// The mention actor's soft muted Badge at the canonical size.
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
      // The recipe height is a minimum: a taller line box (Android Chinese
      // control profile, larger text) grows the badge instead of clipping.
      constraints: BoxConstraints(minHeight: style.height ?? 0),
      padding: style.padding,
      decoration: style.decoration,
      // Centre without `alignment:`, which would fill a Row's height.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(label, style: style.text),
      ),
    );
  }
}

/// raft-ui `Badge appearance="soft" variant="muted"` at its default
/// size for the channel option's archived state.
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
      // The recipe height is a minimum: a taller line box (Android Chinese
      // control profile, larger text) grows the badge instead of clipping.
      constraints: BoxConstraints(minHeight: s.height ?? 0),
      padding: s.padding,
      decoration: s.decoration(resolver),
      // Centre without `alignment:`, which would fill a Row's height.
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

/// A row's short activity word while it has no live one, and the sentence
/// said on hover (catalog sources; [values] fill the sentence).
typedef RaftNavQuietActivity = ({
  String word,
  String sentence,
  Map<String, Object?> values,
});

/// The hover sentence over a row's short activity word, when it has one.
class _NavMetaTooltip extends StatelessWidget {
  const _NavMetaTooltip({required this.message, required this.child});
  final String? message;
  final Widget child;

  @override
  Widget build(BuildContext context) => message == null
      ? child
      : RaftTooltip(
          message: message!,
          excludeFromSemantics: true,
          child: child,
        );
}
