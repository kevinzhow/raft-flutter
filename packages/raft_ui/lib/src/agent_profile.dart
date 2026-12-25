// Visual building blocks of the Web member/agent detail panels
// (packages/web/src/components/agent/AgentDetailPanel.tsx, AgentActivityLog,
// AgentRemindersSection, AgentWorkspace, AgentAppAccessTab and
// components/member/HumanDetailPanel.tsx). Data loading stays in the app; the
// widgets here take plain view data and callbacks. Values cite the Tailwind
// classes / raft-ui recipes they come from.
import 'tap_slop.dart' show RaftTapTarget;
import 'card.dart' show RaftCard;
import 'follow_newest_list.dart' show RaftFollowNewestList;
import 'hover_region.dart';
import 'css_pixel_snap.dart';
import 'banner.dart';
import 'dialog_card.dart' show RaftRecipeButton;
import 'error_presentation.dart' show RaftLoadError;

import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import 'raft_selection_area.dart';

import 'package:flutter/services.dart';

import 'system_inset.dart';
import 'avatar_content.dart';
import 'human_avatar_recipe.dart' show isHumanAvatarUrl;
import 'icons.dart';
import 'interaction.dart';
import 'profile_link.dart';
import 'inline_badge_editor.dart';
import 'localization.dart';
import 'panel_layout.dart';
import 'raft/raft.dart';
import 'design_primitives.dart' hide RaftPanelHeaderRecipe;
import 'recipes/avatar.g.dart';
import 'recipes/badge.g.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/spinner.g.dart';
import 'recipes/token_binding.dart';
import 'list_items.dart';
import 'sized_image.dart' show RaftSizedImage;
import 'message_body.dart' show RaftMessageBody;
import 'page_tokens.dart';
import 'product_empty_state.dart';
import 'recipe_surface.dart'
    show RaftCssBoxDecoration, RaftCssOverflowY, RaftRecipeBox, raftCssText;
import 'split_pane.dart';
import 'surface_background_scope.dart';
import 'text_scaling.dart' show RaftScaled;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftDesktopMetrics, RaftTypeScale;
import 'tooltip.dart';
import 'status_bar.dart';
import 'viewport_breakpoints.dart';

/// utils/activity.ts getActivityDotClass mapped to v1.24 presence tokens.
Color raftActivityDotColor(RaftTokens t, String? activity) =>
    switch (activity) {
      'online' => t.ui.presence('online'),
      'thinking' || 'working' => t.ui.presence('busy'),
      'error' => t.ui.presence('error'),
      _ => t.ui.presence('offline'),
    };

/// Panel body text at 16/24 in the page's inherited family (the theme's
/// heading family).
///
/// [sans] is Web v1.21.12's `font-sans` on the profile panels' root
/// (`ProfilePanelBody className="... font-sans"` in AgentDetailPanel,
/// HumanDetailPanel and ExternalIdentityDetailPanel): text that names no
/// family of its own switches from Inter to Geist.
class RaftPanelTextScope extends StatelessWidget {
  const RaftPanelTextScope({super.key, required this.child, this.sans = false});
  final Widget child;
  final bool sans;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftInheritedFontScope(
      child: DefaultTextStyle(
        style: raftCssText.merge(
          (sans
                  ? RaftTypography.body(t, weight: FontWeight.w400)
                  : RaftTypography.heading(t, weight: FontWeight.w400))
              .copyWith(color: t.ink),
        ),
        // The panel body is the column's surface under a transparent header.
        child: RaftStatusBarSource(
          color: t.colors['layer-panel']!,
          child: ColoredBox(color: t.colors['layer-panel']!, child: child),
        ),
      ),
    );
  }
}

/// StatusDot.tsx: delegates to canonical [RaftStatus].
class RaftActivityDot extends StatelessWidget {
  const RaftActivityDot({super.key, required this.color, this.small = false});
  final Color color;
  final bool small;
  @override
  Widget build(BuildContext context) => RaftStatus(
    size: small ? RaftStatusSize.sm : RaftStatusSize.md,
    color: color,
  );
}

/// raft-ui Badge (`badge` recipe); [background] is a Web className override.
class RaftRecipeBadge extends StatelessWidget {
  const RaftRecipeBadge(
    this.label, {
    super.key,
    this.appearance = RaftBadgeRecipeAppearance.soft,
    this.variant,
    this.background,
    this.foreground,
    this.trailing,
    this.mono = false,
  });
  final String label;

  /// Web `font-mono` className override.
  final bool mono;

  /// Web className text colour override (`text-warning-strong`).
  final Color? foreground;
  final RaftBadgeRecipeAppearance appearance;
  final RaftBadgeRecipeVariant? variant;
  final Color? background;

  /// Inline content after the label (a runtime usage health Status).
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final s = RaftBadgeRecipe.resolve(
      appearance: appearance,
      variant: variant,
      states: RaftRecipeStates({
        if (t.dark) RaftRecipeStates.dark,
      }, MediaQuery.sizeOf(context).width),
      tokens: rt,
    ).root;
    final decoration = s.decoration(rt);
    final text = RaftCssText(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      controlLabel: true,
      style: raftCssText.merge(
        t
            .scale(RaftTypeScale.label)
            .merge(s.textStyle(rt))
            .copyWith(
              // Inside a panel the label inherits the page face (Inter).
              fontFamily: mono
                  ? t.monoFont
                  : RaftInheritedFontScope.active(context)
                  ? t.headingFont
                  : null,
              color: foreground,
            ),
      ),
    );
    // The recipe height is a minimum: a label whose line box is taller than the
    // box (Android Chinese control profile 1.3, or any text scale above 1) grows
    // the capsule instead of being squeezed into it, which clipped descenders
    // and, with the line box overflowing downwards, dropped the text low.
    // RaftCssOverflowY keeps a label that still meets a tighter parent centred.
    return Container(
      constraints: BoxConstraints(minHeight: s.height ?? 0),
      padding: s.padding,
      decoration: background == null
          ? decoration
          : decoration.copyWith(color: background),
      child: Center(
        widthFactor: 1,
        child: RaftCssOverflowY(
          child: trailing == null
              ? text
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [text, trailing!],
                ),
        ),
      ),
    );
  }
}

/// A Badge inline in a text line: `text-sm` (14/20) by default, or the body
/// 16/24 line when [bodyLine].
class RaftInlineBadge extends StatelessWidget {
  const RaftInlineBadge({
    super.key,
    required this.badge,
    this.bodyLine = false,
  });
  final Widget badge;
  final bool bodyLine;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (bodyLine) {
      const line = RaftTypeScale.body;
      final minHeight =
          MediaQuery.textScalerOf(context).scale(line.fontSize) *
          line.lineHeight /
          line.fontSize;
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Align(
          alignment: Alignment.bottomLeft,
          heightFactor: 1,
          child: badge,
        ),
      );
    }
    final s = RaftBadgeRecipe.resolve(
      states: RaftRecipeStates({
        if (t.dark) RaftRecipeStates.dark,
      }, MediaQuery.sizeOf(context).width),
      tokens: RaftRecipeTokens(t),
    ).root;
    return RaftCssInlineBox(
      lineText: RaftInfoRow.valueStyle(t),
      childText: t
          .scale(RaftTypeScale.label, weight: FontWeight.w700)
          .copyWith(
            fontFamily: t.headingFont,
            fontSize: s.fontSize,
            height: s.lineHeight,
          ),
      // Badges size to their content (`py-0.5` + 1px border).
      height:
          s.height ??
          (s.lineHeight ?? 1) * (s.fontSize ?? 10) + s.padding.vertical + 2,
      // The badge height is a minimum: a taller capsule grows its line.
      minHeight: true,
      child: Align(alignment: Alignment.centerLeft, child: badge),
    );
  }
}

/// Web AvatarSlot contexts (components/ui/AvatarSlot.tsx RAFT_AVATAR_SPEC).
enum RaftAvatarSlotContext {
  profileHero(64, 2),
  profileTile(64, 2),
  // AvatarSlot `mention-card`: `!size-12 !border-2` (hover cards).
  mentionCard(48, 2),
  panelHeader(36, 2),
  listRow(35, 2),
  surfaceList(32, 2),
  // AvatarSlot `compact-list`: `!size-5 !border` (SelectionPopover rows).
  compactList(20, 1),
  creatorLink(22, 1),
  // MobileNavServer's docked AvatarSlot overrides the library's xs extent.
  mobileNavServer(22, 1),
  previewMini(14, 1);

  const RaftAvatarSlotContext(this.size, this.border);
  final double size, border;
}

/// raft-ui Avatar sized for an AvatarSlot context; agents render their
/// `pixel:` artwork, humans the user glyph fallback.
class RaftAvatarSlot extends StatelessWidget {
  const RaftAvatarSlot({
    super.key,
    required this.name,
    required this.slot,
    this.agent = true,
    this.avatarUrl,
    this.content,
    this.sizeOverride,
    this.server = false,
    this.roundServer = false,
  });

  final bool server;
  final bool roundServer;
  final double? sizeOverride;
  final Widget? content;
  final String name;
  final RaftAvatarSlotContext slot;
  final bool agent;
  final String? avatarUrl;

  static String? pixelKey(String? url) =>
      url != null && url.startsWith('pixel:') ? url.substring(6) : null;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final extent =
        sizeOverride ??
        switch (slot) {
          RaftAvatarSlotContext.profileHero => t.size(
            'size.avatar.profileHero',
            fallback: slot.size,
          ),
          RaftAvatarSlotContext.profileTile => t.size(
            'size.avatar.profileTile',
            fallback: slot.size,
          ),
          RaftAvatarSlotContext.panelHeader => t.size(
            'size.avatar.panelHeader',
            fallback: slot.size,
          ),
          // AvatarSlot `mention-card` is the `lg` step: 51 (8n + two 1.5px
          // edges).
          RaftAvatarSlotContext.mentionCard => 51,
          _ => slot.size,
        };
    final sticker = t.option('sticker.ring', or: 'none') == 'dieCut';
    final round = server && roundServer;
    final square = !round && t.option('avatar.shape', or: 'circle') == 'square';
    final inkBorder = t.option('control.edge', or: 'ring') == 'inkBorder';
    final s = RaftAvatarRecipe.resolve(
      type_: agent ? RaftAvatarRecipeType.agent : RaftAvatarRecipeType.human,
      size: RaftAvatarRecipeSize.xl,
      tokens: rt,
    );
    // Avatar fallback `& > svg`: 24 at xl/lg, 18 at md, 12 at xs.
    final icon = sticker
        ? RaftAvatarSize.nearest(extent).icon
        : slot == RaftAvatarSlotContext.previewMini
        ? 10.0
        : slot.size >= 48
        ? 24.0
        : slot.size >= 35
        ? 18.0
        : 12.0;
    final key = pixelKey(avatarUrl);
    final base = s.root.decoration(rt);
    final avatarRadius = t.size('radius.avatar', fallback: 0);
    final avatarInnerRadius = t.size('radius.avatarInner', fallback: 2);
    final radius = square
        ? BorderRadius.circular(avatarRadius)
        : BorderRadius.circular(extent / 2);
    // `border-2 border-transparent bg-clip-padding`: the fill stops
    // at the padding box, so the transparent border shows the surface behind
    // (a BoxDecoration colour would also paint under the border).
    final clipPadding =
        s.root.properties['background-clip']?.toString() == 'padding-box';
    Widget child =
        content ??
        RaftAvatarContent(
          name: name,
          kind: server
              ? RaftAvatarContentKind.server
              : agent
              ? RaftAvatarContentKind.agent
              : RaftAvatarContentKind.human,
          pixelKey: agent
              ? key
              : isHumanAvatarUrl(avatarUrl)
              ? avatarUrl
              : null,
          uploadedUrl: key == null && !isHumanAvatarUrl(avatarUrl)
              ? avatarUrl
              : null,
          fallback: Center(
            child: RaftIcon(
              agent ? RaftGlyph.bot : RaftGlyph.user,
              size: icon,
              color: sticker ? t.ui.stickerInk : s.fallback.color?.resolve(rt),
            ),
          ),
        );
    if (sticker && server) {
      final border = raftControlBorderPx(context, 1.5);
      return RaftCssBox(
        width: extent,
        height: extent,
        radius: round ? extent / 2 : avatarRadius,
        fill: t.colors['layer-avatar-server']!,
        borderWidth: border,
        borderColor: t.colors['sticker-ink']!,
        rings: [
          RaftRing(
            1.5,
            slot == RaftAvatarSlotContext.mobileNavServer
                ? t.ui.stickerEdge
                : raftStickerEdge(t.ui, RaftSurfaceBackgroundScope.of(context)),
          ),
        ],
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            round ? math.max(0.0, extent / 2 - border) : avatarInnerRadius,
          ),
          child: SizedBox.expand(child: child),
        ),
      );
    }
    if (sticker && !server) {
      return RaftStickerAvatar(
        size: RaftAvatarSize.nearest(extent),
        extent: extent == RaftAvatarSize.nearest(extent).extent ? null : extent,
        type: agent ? RaftAvatarType.agent : RaftAvatarType.human,
        child: child,
      );
    }
    // `rounded-full bg-clip-padding border-2 border-transparent`: the circle
    // the artwork is clipped to is the padding box, `border` smaller than the
    // slot on each side (not the outer box, which would show the artwork's
    // corners cut by a circle wider than the padding box).
    final innerRadius = square
        ? t.size('radius.avatarInner', fallback: 0)
        : math.max(0.0, extent / 2 - slot.border);
    final BorderRadius? inner = BorderRadius.circular(innerRadius);
    if (clipPadding && base.color != null) {
      child = DecoratedBox(
        decoration: BoxDecoration(
          color: base.color,
          borderRadius: inner ?? radius,
        ),
        child: child,
      );
    }
    if (inner != null) {
      child = ClipRRect(borderRadius: inner, child: child);
    }
    return Container(
      width: extent,
      height: extent,
      clipBehavior: Clip.antiAlias,
      decoration: base.copyWith(
        color: server && inkBorder
            ? t.product.softSignal
            : clipPadding
            ? Colors.transparent
            : null,
        // `rounded-full` at every AvatarSlot size.
        borderRadius: radius,
        border: Border.all(
          color: s.root.borderColor?.resolve(rt) ?? t.ui.lineStrong,
          width: slot.border,
        ),
      ),
      child: child,
    );
  }
}

/// Web className text-size overrides on a Button: `text-[11px]`, `text-sm`.
enum RaftButtonText { recipe, px11, sm }

/// Recipe-resolved Button (`buttonVariants`) with a label and optional icon.
class RaftRecipeTextButton extends StatefulWidget {
  const RaftRecipeTextButton({
    super.key,
    required this.label,
    this.glyph,
    this.onPressed,
    this.variant = RaftButtonRecipeVariant.outline,
    this.size = RaftButtonRecipeSize.sm,
    this.text = RaftButtonText.recipe,
    this.bold = false,
    this.expand = false,
    this.horizontalPadding,
  });
  final String label;
  final RaftGlyph? glyph;
  final VoidCallback? onPressed;

  /// null = the recipe default variant.
  final RaftButtonRecipeVariant? variant;
  final RaftButtonRecipeSize size;

  /// className text-size override.
  final RaftButtonText text;
  final bool bold, expand;
  final double? horizontalPadding;
  @override
  State<RaftRecipeTextButton> createState() => _RaftRecipeTextButtonState();
}

class _RaftRecipeTextButtonState extends State<RaftRecipeTextButton> {
  bool hovered = false, pressed = false;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final s = RaftButtonRecipe.resolve(
      variant: widget.variant,
      size: widget.size,
      states: RaftRecipeStates({
        if (hovered) RaftRecipeStates.hover,
        if (pressed) RaftRecipeStates.active,
        if (widget.onPressed == null) RaftRecipeStates.disabled,
        if (t.dark) RaftRecipeStates.dark,
      }),
      tokens: rt,
    ).root;
    final scaleStyle = t.scale(
      widget.text == RaftButtonText.px11
          ? RaftTypeScale.label
          : RaftTypeScale.callout,
    );
    var text = scaleStyle.merge(
      s.textStyle(rt).copyWith(fontSize: scaleStyle.fontSize),
    );
    if (widget.bold) text = text.copyWith(fontWeight: FontWeight.w700);
    text = raftCssText.merge(text);
    final pad = widget.horizontalPadding;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: RaftHoverRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => hovered = true),
        onExit: (_) => setState(() => hovered = false),
        child: GestureDetector(
          onTapDown: (_) => setState(() => pressed = true),
          onTapUp: (_) => setState(() => pressed = false),
          onTapCancel: () => setState(() => pressed = false),
          onTap: widget.onPressed,
          child: Opacity(
            opacity: s.opacity ?? 1,
            child: Transform.translate(
              offset: s.translate ?? Offset.zero,
              // The recipe box paints the `::before` sheen and inset shadows
              // (solid buttons carry a vertical gradient).
              child: RaftRecipeBox(
                style: s,
                tokens: rt,
                height: s.height,
                padding: EdgeInsets.symmetric(
                  horizontal: pad ?? s.padding.left,
                ),
                applyText: false,
                applyOpacity: false,
                applyTransform: false,
                child: Row(
                  mainAxisSize: widget.expand
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.glyph != null) ...[
                      RaftIcon(widget.glyph!, size: 14, color: text.color),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: RaftCssText(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text,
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

/// A bordered section of a detail panel: `px-5 py-4 border-t
/// border-line-muted theme-brutal:border-black/10`.
class RaftPanelSection extends StatelessWidget {
  const RaftPanelSection({
    super.key,
    required this.children,
    this.topBorder = true,
    this.vertical = 16,
    this.horizontal = 20,
    this.gap = 12,
    this.hairline = false,
  });
  final List<Widget> children;
  final bool topBorder;
  final bool hairline;
  final double vertical, horizontal, gap;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final content = Padding(
      padding: EdgeInsets.only(
        left: horizontal,
        right: horizontal,
        top: vertical + (topBorder ? 1 : 0),
        bottom: vertical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      ),
    );
    if (!topBorder) return content;
    return RaftCssTopBorder(
      color: hairline ? t.ui.lineHairline : raftPanelRuleColor(t),
      child: content,
    );
  }
}

/// Panel section rule: `border-line-muted theme-brutal:border-black/10`.
/// The product JSX's border-black/10 literal uses the generated CSS composite
/// colour; do not replace it with a separately rounded alpha.
Color raftPanelRuleColor(RaftTokens t) => t.colors['line-muted']!;

/// Eyebrow followed by optional inline edit pencil (`flex items-center
/// gap-2`).
class RaftEditableEyebrow extends StatelessWidget {
  const RaftEditableEyebrow(
    this.label, {
    super.key,
    this.onEdit,
    this.editLabel,
    this.editKey,
    this.profileAction = false,
  });
  final String label;
  final VoidCallback? onEdit;
  final String? editLabel;
  final Key? editKey;
  final bool profileAction;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: RaftSectionEyebrow(label, cssBaseline: profileAction)),
      if (onEdit != null) ...[
        const SizedBox(width: 8),
        if (profileAction)
          _ProfileInlineAction(
            key: editKey,
            glyph: RaftGlyph.pencil,
            label: editLabel ?? label,
            onPressed: onEdit!,
          )
        else
          RaftInlineIconButton(
            key: editKey,
            glyph: RaftGlyph.pencil,
            tooltip: editLabel ?? label,
            onPressed: onEdit,
          ),
      ],
    ],
  );
}

/// Text styles shared by the panels.
abstract final class RaftPanelText {
  static TextStyle value(RaftTokens t) =>
      raftCssText.merge(t.scale(RaftTypeScale.callout, color: t.strong));

  static TextStyle emptySection(RaftTokens t) {
    final callout = t.typeSlot('callout');
    return t
        .scale(RaftTypeScale.callout, color: t.ui.foregroundHint)
        .copyWith(height: RaftTypeScale.body.lineHeight / callout.fontSize);
  }

  /// Web v1.21.12 profile value (`InfoRow` dd, `KeyValueRow` value, the
  /// description paragraph): `text-sm text-foreground-muted
  /// theme-brutal:text-black`.
  static TextStyle profileValue(RaftTokens t) => RaftInfoRow.valueStyle(t);

  /// [value] in bold (a heading line of a profile block).
  static TextStyle bold(RaftTokens t) =>
      value(t).copyWith(fontWeight: FontWeight.w700);

  /// [profileMono] in bold (a time range heading).
  static TextStyle boldMono(RaftTokens t) =>
      profileMono(t).copyWith(fontWeight: FontWeight.w700);

  /// `italic text-foreground-placeholder theme-brutal:text-black/40` in a
  /// profile value (Web v1.21.12 human description).
  static TextStyle profilePlaceholder(RaftTokens t) => profileValue(t).copyWith(
    fontStyle: FontStyle.italic,
    color: raftPanelInk(t, .4, t.colors['foreground-placeholder']!),
  );

  /// [profileValue] in the mono face (`font-mono` inside the profile value).
  static TextStyle profileMono(RaftTokens t) =>
      profileValue(t).copyWith(fontFamily: t.monoFont);

  /// Web v1.21.12 profile term (`InfoRow` dt, `KeyValueRow` label):
  /// `text-[13px] text-foreground-hint theme-brutal:text-black/50`.
  static TextStyle profileLabel(RaftTokens t) => RaftInfoRow.labelStyle(t);
  static TextStyle placeholder(RaftTokens t) => value(t).copyWith(
    fontStyle: FontStyle.italic,
    color: raftPanelInk(t, .4, t.colors['foreground-muted']!),
  );
  static TextStyle muted(RaftTokens t) =>
      value(t)
          .copyWith(color: raftPanelInk(t, .5, t.colors['foreground-muted']!));
  static TextStyle mono(RaftTokens t) =>
      value(t).copyWith(fontFamily: t.monoFont);
  static TextStyle label(RaftTokens t) => raftCssText.merge(
    t.scale(
      RaftTypeScale.caption,
      weight: FontWeight.w400,
      color: raftPanelInk(t, .5, t.colors['foreground-muted']!),
    ),
  );
  static TextStyle caption(RaftTokens t) => raftCssText.merge(
    t.scale(
      RaftTypeScale.caption,
      weight: FontWeight.w400,
      color: t.colors['foreground-muted'],
    ),
  );

  /// `text-xs font-bold text-warning-strong theme-brutal:text-brutal-orange`
  /// (a failed read's message under a section eyebrow).
  static TextStyle warningCaption(RaftTokens t) => raftCssText.merge(
    t.scale(
      RaftTypeScale.caption,
      weight: FontWeight.w700,
      color: t.colors['warning-strong'],
    ),
  );
  static TextStyle monoCaption(RaftTokens t) => raftCssText.merge(
    RaftTypography.mono(
      t,
      color: raftPanelInk(t, .5, t.colors['foreground-muted']!),
    ),
  );
}

/// A `<span>` placeholder inside a block whose own text is the 16/24 body
/// (HumanDetailPanel "No agents created yet"): the line box is 24px and the 14px
/// text sits 4px below its top.
class RaftSpanPlaceholder extends StatelessWidget {
  const RaftSpanPlaceholder(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 24,
    child: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Align(
        alignment: Alignment.topLeft,
        child: RaftCssText(
          text,
          style: RaftPanelText.placeholder(RaftTokens.of(context)),
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ identity

/// Profile header of the agent / human panels: `flex items-start gap-4 px-5
/// py-5` (+ `theme-brutal:min-h-[72px]` for agents), avatar tile, name
/// (`text-lg font-bold leading-tight`), mono handle and an optional status
/// line.
class RaftProfileIdentity extends StatelessWidget {
  const RaftProfileIdentity({
    super.key,
    required this.name,
    required this.handle,
    this.avatarUrl,
    this.agent = true,
    this.onEditName,
    this.onAvatar,
    this.avatarButton = false,
    this.statusColor,
    this.statusText,
    this.statusRow,
    this.minHeight = 0,
    this.youLabel,
    this.avatarLabel,
    this.avatarWrap,
  });

  /// Wraps the avatar tile in the host's own control (your own avatar as the
  /// way to change it: HumanAvatarEditMenu). [onAvatar] is then not used.
  final Widget Function(Widget avatar)? avatarWrap;

  /// The status as a chip with its links ([RaftAgentStatusRow]); replaces the
  /// [statusColor] / [statusText] line.
  final Widget? statusRow;

  /// The avatar action's label and tooltip (default "Choose Avatar").
  final String? avatarLabel;

  /// `(you)` after the handle: `shrink-0 text-sm font-mono text-foreground-muted`.
  final String? youLabel;
  final String name, handle;
  final String? avatarUrl;
  final bool agent, avatarButton;
  final VoidCallback? onEditName, onAvatar;
  final Color? statusColor;
  final String? statusText;
  final double minHeight;

  /// `text-sm PROFILE_HANDLE_SIZE_CLASS font-mono text-foreground-placeholder
  /// theme-brutal:...`: 14/20 mono; elegant raises the size to 15 (the
  /// line box stays `text-sm`'s 20) and uses the placeholder ink.
  static TextStyle _handleStyle(RaftTokens t, {required Color brutal}) =>
      raftCssText.merge(
        t.scale(
          RaftTypeScale.subhead,
          mono: true,
          color: t.colors['foreground-placeholder'],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final wrapHumanName = !agent && RaftScaled.grows(context);
    final inset =
        !agent &&
            raftBreakpointWidth(context) >=
                RaftLayoutMetrics.desktopBreakpoint &&
            RaftInteraction.of(context).pointer
        ? RaftDesktopMetrics.pageInset
        : 20.0;
    Widget avatar = RaftAvatarSlot(
      name: name,
      agent: agent,
      avatarUrl: avatarUrl,
      slot: RaftAvatarSlotContext.profileHero,
    );
    if (avatarButton) {
      // `<Button variant="outline" className="size-16 !p-0">` contributes
      // the outline shadow around the tile.
      final button = RaftButtonRecipe.resolve(
        variant: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.md,
        tokens: rt,
      ).root;
      avatar = DecoratedBox(
        decoration: RaftCssBoxDecoration(
          boxShadow: button.boxShadow.toBoxShadows(rt),
        ),
        child: avatar,
      );
    }
    if (avatarWrap != null) {
      avatar = avatarWrap!(avatar);
    } else if (onAvatar != null) {
      avatar = _ProfileAvatarAction(
        key: const ValueKey('agent-profile-avatar-trigger'),
        onPressed: onAvatar!,
        label: avatarLabel,
        child: avatar,
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: inset, vertical: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            avatar,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: RaftCssText(
                          name,
                          maxLines: wrapHumanName ? null : 1,
                          overflow: wrapHumanName
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: raftPanelTitleStyle(t).copyWith(
                            color: agent
                                ? t.ui.foregroundMuted
                                : t.ui.foreground,
                          ),
                        ),
                      ),
                      if (onEditName != null) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 22.5,
                          child: Center(
                            child: RaftInlineIconButton(
                              key: const ValueKey('agent-edit-display-name'),
                              glyph: RaftGlyph.pencil,
                              size: 14,
                              tooltip: raftText(context, 'Edit Display Name'),
                              onPressed: onEditName,
                            ),
                          ),
                        ),
                      ] else
                        // ignore: raft_lints/off_grid_spacing -- measured Web name-row height (leading-tight line box + pencil), not a spacing step
                        const SizedBox(height: 22.5),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: agent ? 0 : 2),
                    child: Row(
                      children: [
                        Flexible(
                          child: RaftCssText(
                            '@$handle',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: agent
                                ? _handleStyle(t, brutal: t.ui.foregroundMuted)
                                : t.scale(
                                    RaftTypeScale.monoMeta,
                                    mono: true,
                                    color: t.ui.foregroundHint,
                                  ),
                          ),
                        ),
                        if (youLabel != null) ...[
                          const SizedBox(width: 8),
                          RaftBadge(
                            label: youLabel!,
                            appearance: RaftBadgeRecipeAppearance.outline,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (statusRow != null)
                    // `mt-1.5 min-w-0`
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: statusRow,
                    )
                  else if (statusText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          RaftActivityDot(
                            color: statusColor ?? t.ui.presence('offline'),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: RaftCssText(
                              statusText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: raftCssText.merge(
                                t.scale(
                                  RaftTypeScale.callout,
                                  mono: true,
                                  color: raftPanelInk(
                                    t,
                                    .6,
                                    t.colors['foreground-muted']!,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline creator / member reference: avatar (creator-link), name
/// (`font-medium`), mono handle.
class RaftCreatorLink extends StatelessWidget {
  const RaftCreatorLink({
    super.key,
    required this.name,
    required this.handle,
    this.human = true,
    this.avatarUrl,
  });
  final String name, handle;
  final bool human;
  final String? avatarUrl;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Row(
      children: [
        RaftAvatarSlot(
          name: name,
          agent: !human,
          avatarUrl: avatarUrl,
          slot: RaftAvatarSlotContext.creatorLink,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: RaftCssText(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Web v1.21.12 drops `font-medium`: the name is regular weight.
            style: RaftInfoRow.detailsStyleOf(context),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: RaftCssText(
            '@$handle',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // `font-mono text-xs text-foreground-hint
            // theme-brutal:text-black/50` (v1.21.12).
            style: RaftPanelText.monoCaption(t).copyWith(
              color: raftPanelInk(t, .5, t.colors['foreground-hint']!),
            ),
          ),
        ),
      ],
    );
  }
}

/// Computer status value: dot + Connected / Offline.
class RaftConnectionValue extends StatelessWidget {
  const RaftConnectionValue({super.key, required this.online});
  final bool online;
  @override
  Widget build(BuildContext context) {
    // Web v1.24 AgentProfileInfo.tsx:718-726: `<span className="flex
    // items-center gap-1.5">` the Status pixel and "Online" / "Offline".
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RaftStatus(
          presence: online ? RaftPresence.online : RaftPresence.offline,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: RaftCssText(raftText(context, online ? 'Online' : 'Offline')),
        ),
      ],
    );
  }
}

/// EnvVarsSection read-only chips: `flex flex-wrap gap-2`, chip `inline-block
/// border border-line-muted bg-layer-card px-2 py-0.5 text-xs font-mono
/// theme-brutal:border-2 theme-brutal:border-black theme-brutal:bg-white`.
class RaftEnvVarChips extends StatelessWidget {
  const RaftEnvVarChips({super.key, required this.vars});
  final Map<String, String> vars;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = raftCssText.merge(
      t.scale(RaftTypeScale.monoMeta, mono: true, color: t.ui.foreground),
    );
    final stickerRadius = t.size('radius.sticker', fallback: 4);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in vars.entries)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: t.ui.fillMuted,
              borderRadius: BorderRadius.circular(stickerRadius),
            ),
            child: RaftCssText.rich(
              TextSpan(
                text: '${e.key}=',
                children: [
                  TextSpan(
                    text: '•' * (e.value.length < 8 ? e.value.length : 8),
                    style: TextStyle(color: t.ui.foregroundHint),
                  ),
                ],
              ),
              style: style,
            ),
          ),
      ],
    );
  }
}

/// KeyValueRow.tsx (Web v1.21.12): label (`mb-1 text-[13px]
/// text-foreground-hint`) above a `text-sm text-foreground-muted` value. The
/// value is a string ([value]) or any node ([child], which inherits the value
/// style the way Web's value cell does; nodes keep their own explicit
/// classes).
class RaftKeyValueRow extends StatelessWidget {
  const RaftKeyValueRow({
    super.key,
    required this.label,
    required String this.value,
    this.mono = false,
    this.breakAll = false,
  }) : child = null,
       _humanProfile = false;
  const RaftKeyValueRow.humanProfile({
    super.key,
    required this.label,
    required String this.value,
    this.mono = false,
    this.breakAll = false,
  }) : child = null,
       _humanProfile = true;
  const RaftKeyValueRow.child({
    super.key,
    required this.label,
    required Widget this.child,
    this.mono = false,
  }) : value = null,
       breakAll = false,
       _humanProfile = false;
  final String label;
  final String? value;
  final Widget? child;
  final bool mono, breakAll, _humanProfile;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final labelStyle = _humanProfile
        ? RaftInfoRow.termStyleOf(context)
        : RaftPanelText.profileLabel(t);
    final valueStyle = switch ((_humanProfile, mono)) {
      (true, true) => t.scale(
        RaftTypeScale.monoMeta,
        mono: true,
        color: t.ui.foreground,
      ),
      (true, false) => RaftInfoRow.detailsStyleOf(context),
      (false, true) => RaftPanelText.profileMono(t),
      (false, false) => RaftPanelText.profileValue(t),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RaftCssText(label, style: labelStyle),
        const SizedBox(height: 4),
        if (child case final node?)
          DefaultTextStyle.merge(style: valueStyle, child: node)
        else
          RaftCssText(
            breakAll ? value!.characters.join('\u200b') : value!,
            style: valueStyle,
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ activity

/// Text with inline references linkified (`RefText.tsx`): [style] is the base
/// of the surrounding text, the result its spans.
typedef RaftActivityLinkify = List<InlineSpan> Function(
  BuildContext context,
  String text,
  TextStyle style,
);

class RaftActivityLogEntry {
  const RaftActivityLogEntry({
    required this.time,
    required this.dot,
    required this.title,
    this.badge,
    this.inlineDetail,
    this.inlineMono = false,
    this.detail,
    this.compact = false,
    this.expandable = false,
    this.linkify,
    this.detailExtra = 0,
    this.id,
    this.onBadgeTap,
    this.actionLabel,
    this.onAction,
  });
  final String time, title;
  final Color dot;

  /// The entry's own stable key (Web `trajectoryEntryKey`): it stays the same
  /// across live appends, reloads and dropping off the top at the limit, so
  /// the row keeps its place, its expanded state and the reader's position.
  final String? id;

  /// The inline Subagent badge after the title (`SubagentBadge`).
  final String? badge;

  /// The badge opens that subagent (`SubagentBadge` as a button); a plain
  /// badge when null.
  final VoidCallback? onBadgeTap;

  /// A link line under the row (`activity.subagents.openFromLog`).
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Same-line secondary text (`ml-1.5`): status detail or tool input.
  final String? inlineDetail;
  final bool inlineMono;

  /// Second-line mono text (`text-xs font-mono mt-0.5 whitespace-pre-wrap`).
  final String? detail;

  /// Status rows use `py-1`, the rest `py-1.5`.
  final bool compact;

  /// A long entry (> 200 characters): the title is a button with a chevron that
  /// expands the two-line clamp.
  final bool expandable;

  /// Reference pills in [inlineDetail] / [detail] (status, system and action
  /// rows only).
  final RaftActivityLinkify? linkify;

  /// Height the detail's reference pills add (a 16.41px chip in a 16px mono
  /// line grows that line by 0.41; [RaftCssText] keeps whole 16px lines).
  final double detailExtra;
}

/// AgentDetailPanel Activity tab: diagnostics header (`border-b-2 px-5 py-2`
/// + copy action) and AgentActivityLog rows (`flex items-start gap-2 px-3`).
/// No rows show the Web EmptyState (the log has no loading or error state).
class RaftActivityLogView extends StatefulWidget {
  const RaftActivityLogView({
    super.key,
    required this.entries,
    this.onCopy,
    this.newStepsLabel,
    this.semanticLabel,
  });
  final List<RaftActivityLogEntry> entries;
  final VoidCallback? onCopy;

  /// The Back to bottom pill's text for [count] arrivals ("3 new steps").
  final String Function(int count)? newStepsLabel;

  /// The log's region name (Web `aria-label` "Activity").
  final String? semanticLabel;
  @override
  State<RaftActivityLogView> createState() => _RaftActivityLogViewState();
}

class _RaftActivityLogViewState extends State<RaftActivityLogView> {
  final scroll = ScrollController();

  List<RaftActivityLogEntry> get entries => widget.entries;
  VoidCallback? get onCopy => widget.onCopy;

  /// Web `bottomRef.scrollIntoView()` on mount and whenever `log.length`
  /// changes: the log always ends at its newest row. Rows build lazily, so the
  /// extent can still grow after the first jump: jump again once it settles.
  void _toBottom({int again = 2}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final end = scroll.position.maxScrollExtent;
      if (scroll.offset != end) scroll.jumpTo(end);
      if (again > 0) _toBottom(again: again - 1);
    });
  }

  @override
  void initState() {
    super.initState();
    _toBottom();
  }

  @override
  void didUpdateWidget(RaftActivityLogView old) {
    super.didUpdateWidget(old);
    if (old.entries.length != widget.entries.length) _toBottom();
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    // v1.21.23 RawActivityLog: no diagnostics header, a hairline-strung list of
    // square presence pixels (`px-4 py-3`, rows `py-1.5`); a57b9dab kept the
    // diagnostics header and the 1-line rows (agentActivity.look).
    if (t.option('agentActivity.look', or: 'web23') == 'web23') {
      return ColoredBox(
        color: t.colors['layer-canvas']!,
        child: entries.isEmpty
            ? RaftProductEmptyState(
                title: raftText(context, 'No activity yet'),
                description: raftText(
                  context,
                  'Start the agent to see its activity log.',
                ),
                icon: (context, size, color) =>
                    RaftIcon(RaftGlyph.activity, size: size, color: color),
              )
            : RaftFollowNewestList(
                rowKeys: [
                  for (var i = 0; i < entries.length; i++)
                    entries[i].id ?? 'row-$i',
                ],
                newStepsLabel: widget.newStepsLabel,
                semanticLabel: widget.semanticLabel,
                padding: raftScrollPadding(
                  context,
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                itemBuilder: (context, i) => RaftActivityLogRow(
                  entries[i],
                  first: i == 0,
                  last: i == entries.length - 1,
                ),
              ),
      );
    }
    return ColoredBox(
      color: t.colors['layer-panel']!,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            // `px-5 py-2`; the ghost copy action sits in an inline
            // `<span>` whose line box is 1px taller than the 24px button.
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              // ignore: raft_lints/off_grid_spacing -- measured 1px taller header split over both sides
              vertical: 8.5,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: t.colors['line-muted']!),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: RaftSectionEyebrow(
                    raftText(context, 'Activity Diagnostics'),
                  ),
                ),
                // `CopyableCodeAction` of a `CopyableCodeRoot size="sm"`: a
                // ghost 24px icon button.
                RaftButton(
                  uiVariant: RaftButtonVariant.ghost,
                  uiSize: RaftButtonSize.iconXs,
                  glyph: RaftGlyph.copy,
                  glyphSize: 12,
                  tooltip: raftText(context, 'Copy diagnostic info'),
                  semanticLabel: raftText(context, 'Copy diagnostic info'),
                  foreground: t.colors['foreground-muted'],
                  onPressed: onCopy,
                ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? RaftProductEmptyState(
                    title: raftText(context, 'No activity yet'),
                    description: raftText(
                      context,
                      'Start the agent to see its activity log.',
                    ),
                    icon: (context, size, color) =>
                        RaftIcon(RaftGlyph.activity, size: size, color: color),
                  )
                : ListView(
                    controller: scroll,
                    padding: raftScrollPadding(
                      context,
                      const EdgeInsets.symmetric(vertical: 8),
                    ),
                    children: [for (final e in entries) _RaftActivityRow(e)],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Web `SubagentBadge` (AgentActivityLog.tsx): the row's subagent marker, an
/// outline mono badge after the title. With [onPressed] it is a button that
/// opens that subagent in the Subagents view; a plain badge otherwise.
class RaftSubagentBadge extends StatelessWidget {
  const RaftSubagentBadge({super.key, required this.label, this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final badge = RaftRecipeBadge(
      label,
      appearance: RaftBadgeRecipeAppearance.outline,
      variant: RaftBadgeRecipeVariant.default_,
      mono: true,
    );
    if (onPressed == null) return badge;
    return RaftInteractive(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, state) => badge,
    );
  }
}

/// One v1.21.23 `LogItem`: `grid grid-cols-[9px_1fr_auto] gap-x-3 py-1.5`, a
/// square presence pixel on a hairline (`before:left-1`), the title in Space
/// Mono 13/20 muted, the detail 2px below in mono 12/16 hint and the time on
/// the right (mono 12/20 hint).
class RaftActivityLogRow extends StatefulWidget {
  const RaftActivityLogRow(
    this.entry, {
    super.key,
    required this.first,
    required this.last,
  });
  final RaftActivityLogEntry entry;
  final bool first, last;
  @override
  State<RaftActivityLogRow> createState() => _RaftActivityLogRowState();
}

class _RaftActivityLogRowState extends State<RaftActivityLogRow> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final e = widget.entry;
    final c = t.colors;
    final title = t.scale(
      RaftTypeScale.monoCode,
      mono: true,
      color: c['foreground-muted'],
    );
    final detailStyle = t.scale(
      RaftTypeScale.monoMeta,
      mono: true,
      color: c['foreground-hint'],
    );
    final detail = e.detail ?? e.inlineDetail;
    final titleRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: RaftCssText(e.title, style: title)),
        if (e.badge != null) ...[
          const SizedBox(width: 6),
          RaftSubagentBadge(label: e.badge!, onPressed: e.onBadgeTap),
        ],
        if (e.expandable) ...[
          const SizedBox(width: 4),
          Transform.rotate(
            angle: expanded ? 1.5708 : 0,
            child: RaftIcon(
              RaftGlyph.chevronRight,
              size: 14,
              color: c['foreground-muted'],
            ),
          ),
        ],
      ],
    );
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 9,
            child: Padding(
              padding: const EdgeInsets.only(top: (20 - 9) / 2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(RaftStatusSize.md.radius),
                  // `shadow-[0_0_0_2px_var(--layer-canvas)]` knocks the pixel
                  // out of the hairline.
                  boxShadow: [
                    BoxShadow(color: t.ui.layerCanvas, spreadRadius: 2),
                  ],
                ),
                child: RaftStatus(color: e.dot),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                e.expandable
                    ? RaftTapTarget(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => expanded = !expanded),
                          child: titleRow,
                        ),
                      )
                    : titleRow,
                if (detail != null && detail.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: e.linkify == null
                        ? RaftCssText(
                            detail,
                            style: detailStyle,
                            maxLines: e.expandable && !expanded ? 2 : null,
                            overflow: e.expandable && !expanded
                                ? TextOverflow.ellipsis
                                : null,
                          )
                        // Reference pills in the structured-metadata rows
                        // (Web `RefText`).
                        : RaftCssText.rich(
                            TextSpan(
                              children: e.linkify!(
                                context,
                                detail,
                                detailStyle,
                              ),
                            ),
                            style: detailStyle,
                            maxLines: e.expandable && !expanded ? 2 : null,
                            overflow: e.expandable && !expanded
                                ? TextOverflow.ellipsis
                                : null,
                          ),
                  ),
                if (e.actionLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: RaftTextLink(
                      label: e.actionLabel!,
                      onPressed: e.onAction,
                      textStyle: t.scale(
                        RaftTypeScale.monoMeta,
                        mono: true,
                        color: c['foreground-hint'],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          RaftCssText(
            e.time.toUpperCase(),
            style: t.scale(
              RaftTypeScale.monoMeta,
              mono: true,
              color: c['foreground-hint'],
            ),
          ),
        ],
      ),
    );
    final line = widget.first && widget.last
        ? null
        : BoxDecoration(
            border: Border(left: BorderSide(color: t.ui.lineHairline)),
          );
    return Stack(
      children: [
        if (line != null)
          Positioned(
            left: 4,
            top: widget.first ? 16 : 0,
            bottom: widget.last ? null : 0,
            height: widget.last ? 16 : null,
            width: 1,
            child: DecoratedBox(decoration: line),
          ),
        body,
      ],
    );
  }
}

class _RaftActivityRow extends StatefulWidget {
  const _RaftActivityRow(this.entry);
  final RaftActivityLogEntry entry;
  @override
  State<_RaftActivityRow> createState() => _RaftActivityRowState();
}

class _RaftActivityRowState extends State<_RaftActivityRow> {
  bool expanded = false;

  /// The outline badge's box height (recipe height, else line + padding + border).
  double _badgeHeight(RaftTokens t) {
    final s = RaftBadgeRecipe.resolve(
      appearance: RaftBadgeRecipeAppearance.outline,
      variant: RaftBadgeRecipeVariant.default_,
      tokens: RaftRecipeTokens(t),
    ).root;
    return s.height ??
        (s.lineHeight ?? 1) * (s.fontSize ?? 10) + s.padding.vertical + 2;
  }

  List<InlineSpan> _text(
    BuildContext context,
    String text,
    TextStyle style, {
    required bool refs,
  }) {
    final link = widget.entry.linkify;
    if (!refs || link == null) return [TextSpan(text: text, style: style)];
    return [
      for (final span in link(context, text, style))
        if (span is TextSpan && span.style == null)
          TextSpan(text: span.text, style: style, children: span.children)
        else
          span,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final e = widget.entry;
    final strong = t.strong;
    final primary = raftCssText.merge(
      t.scale(RaftTypeScale.callout, weight: FontWeight.w500, color: strong),
    );
    final monoMuted = RaftPanelText.monoCaption(t);
    final inline = e.inlineDetail;
    final hasInline = inline != null && inline.isNotEmpty;
    final detailStyle = e.inlineMono
        // The zero-width break points split the run, and each glyph then
        // advances by a whole pixel (7.0 instead of the font's 7.2 at 12px):
        // `letterSpacing` (paid twice, by the glyph and its break point)
        // restores the fractional advance so lines wrap where Blink's do.
        ? monoMuted.copyWith(height: 20 / 12, letterSpacing: 0.05)
        : primary.copyWith(
            fontWeight: FontWeight.w400,
            color: raftPanelInk(t, .6, t.colors['foreground-muted']!),
          );
    final badgeH = e.badge == null ? 0.0 : _badgeHeight(t);
    // The badge centre sits 11.17 below the line top.
    final badgeTop = math.max(0.0, (11.17) - badgeH / 2);
    // CSS grows the line box when the middle-aligned badge ends below it;
    // [RaftCssText] keeps whole 20px lines, so the row takes the difference.
    final badgeGrowth = e.badge == null
        ? 0.0
        : math.max(0.0, badgeTop + badgeH - 20);
    final title = e.expandable
        ? RaftHoverRegion(
            cursor: SystemMouseCursors.click,
            child: RaftTapTarget(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => expanded = !expanded),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: RaftCssText(e.title, style: primary)),
                    // Web ExpandableEntry: the Subagent badge follows the title
                    // and precedes the chevron.
                    if (e.badge != null) ...[
                      const SizedBox(width: 6),
                      RaftRecipeBadge(
                        e.badge!,
                        appearance: RaftBadgeRecipeAppearance.outline,
                        variant: RaftBadgeRecipeVariant.default_,
                        mono: true,
                      ),
                    ],
                    const SizedBox(width: 4),
                    Transform.rotate(
                      angle: expanded ? 1.5708 : 0,
                      child: RaftIcon(
                        RaftGlyph.chevronRight,
                        size: 12,
                        color: strong,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        : RaftCssText.rich(
            TextSpan(
              children: [
                TextSpan(text: e.title, style: primary),
                if (e.badge != null) ...[
                  const WidgetSpan(child: SizedBox(width: 6)),
                  WidgetSpan(
                    // `align-middle`: the badge's centre sits at the baseline
                    // plus half the x-height, so its box starts `11.55 - h/2`
                    // below the line top (the row grows by [badgeGrowth]).
                    alignment: PlaceholderAlignment.top,
                    child: SizedBox(
                      height: 20,
                      child: Align(
                        alignment: Alignment.topLeft,
                        widthFactor: 1,
                        child: Transform.translate(
                          // A top-aligned placeholder starts 2px below the
                          // CSS line top in this paragraph (measured).
                          offset: Offset(0, badgeTop - 2),
                          // Blink snaps the badge's edges to whole pixels.
                          child: RaftCssPixelSnap(
                            child: SizedBox(
                              height: badgeH,
                              child: RaftRecipeBadge(
                                e.badge!,
                                appearance: RaftBadgeRecipeAppearance.outline,
                                variant: RaftBadgeRecipeVariant.default_,
                                mono: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (hasInline) ...[
                  const WidgetSpan(child: SizedBox(width: 6)),
                  if (e.inlineMono)
                    TextSpan(
                      // `break-all` mono input.
                      text: inline.characters.join('​'),
                      style: detailStyle,
                    )
                  else
                    ..._text(context, inline, detailStyle, refs: true),
                ],
              ],
            ),
            style: primary,
          );
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: e.compact ? 4 : 6,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: RaftCssText(
              e.time,
              style: raftCssText.merge(
                RaftTypography.mono(
                  t,
                  color: raftPanelInk(
                    t,
                    .4,
                    t.colors['foreground-placeholder']!,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: RaftActivityDot(color: e.dot, small: true),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (badgeGrowth > 0)
                  Padding(
                    padding: EdgeInsets.only(bottom: badgeGrowth),
                    child: title,
                  )
                else
                  title,
                // The `<p mt-0.5>` stays (2px) even when its text is empty.
                if (e.detail != null)
                  Padding(
                    padding: EdgeInsets.only(top: 2, bottom: e.detailExtra),
                    child: e.detail!.isEmpty
                        ? const SizedBox.shrink()
                        : RaftCssText.rich(
                            TextSpan(
                              children: _text(
                                context,
                                e.detail!,
                                monoMuted,
                                refs: true,
                              ),
                            ),
                            style: monoMuted,
                            maxLines: e.expandable && !expanded ? 2 : null,
                            overflow: e.expandable && !expanded
                                ? TextOverflow.ellipsis
                                : null,
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- skills

class RaftSkillItem {
  const RaftSkillItem({
    required this.name,
    required this.displayName,
    this.description = '',
    this.sourcePath = '',
    this.userInvocable = false,
  });
  final String name, displayName, description, sourcePath;
  final bool userInvocable;
}

/// Web `AgentSkills embedded`: `SectionHeader` + count, then Global and
/// Workspace sub-sections grouped by source path of `SurfaceListItem` cards.
/// Loading / error(+Retry) replace the section body like Web.
///
/// Owner decision (2026-10-18): the list is collapsed by default and opens on
/// a tap of its header. Agents carry many skills, and expanded they pushed the
/// profile's Actions and every section after them off the first screens.
class RaftSkillsSection extends StatefulWidget {
  const RaftSkillsSection({
    super.key,
    required this.global,
    required this.workspace,
    this.loading = false,
    this.error,
    this.onRetry,
    this.stale = false,
    this.initiallyExpanded = false,
    this.expanded,
    this.onExpandedChanged,
  });
  final List<RaftSkillItem> global, workspace;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  /// Web `state: "stale"`: the Computer did not answer in time and the list is
  /// its last one. A caption with a Retry link ([onRetry]) sits under the
  /// header.
  final bool stale;

  /// Opens the list on its first frame (a caller that remembers the choice).
  final bool initiallyExpanded;

  /// Controlled disclosure; when null the section keeps its own state.
  final bool? expanded;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<RaftSkillsSection> createState() => _RaftSkillsSectionState();
}

class _RaftSkillsSectionState extends State<RaftSkillsSection> {
  late bool open = widget.expanded ?? widget.initiallyExpanded;

  void hold(bool value) {
    if (widget.expanded == null) setState(() => open = value);
    widget.onExpandedChanged?.call(value);
  }

  Widget _group(
    BuildContext context,
    RaftTokens t,
    String label,
    RaftGlyph glyph,
    List<RaftSkillItem> skills,
    String empty,
  ) {
    final groups = <String, List<RaftSkillItem>>{};
    for (final s in skills) {
      (groups[s.sourcePath.isEmpty ? 'unknown' : s.sourcePath] ??= []).add(s);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftSectionHeader(
          label: raftText(context, label),
          icon: RaftIcon(glyph, size: 12),
          count: skills.length,
        ),
        const SizedBox(height: 8),
        if (skills.isEmpty)
          RaftCssText(raftText(context, empty), style: RaftPanelText.muted(t))
        else
          RaftGapColumn(
            gap: 16,
            children: [
              for (final g in groups.entries)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RaftCssText(
                      '${g.key} (${g.value.length})',
                      style: RaftPanelText.mono(t),
                    ),
                    const SizedBox(height: 8),
                    RaftGapColumn(
                      children: [for (final s in g.value) _card(t, s)],
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
  }

  Widget _card(RaftTokens t, RaftSkillItem s) => RaftCard.item(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: RaftCssText(
                s.displayName,
                style: RaftPanelText.value(t)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (s.userInvocable) ...[
              const SizedBox(width: 8),
              RaftRecipeBadge(
                '/${s.name}',
                variant: RaftBadgeRecipeVariant.success,
              ),
            ],
          ],
        ),
        if (s.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          RaftCssText(
            s.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: RaftPanelText.muted(t),
          ),
        ],
      ],
    ),
  );

  /// `data-testid="agent-skills-stale"`: `border-l border-line-hairline pl-2
  /// text-caption text-foreground-muted` with a strong TextLink Retry.
  Widget _staleCaption(BuildContext context, RaftTokens t) {
    final caption = t.scale(
      RaftTypeScale.caption,
      weight: FontWeight.w400,
      color: t.ui.foregroundMuted,
    );
    return Container(
      key: const ValueKey('agent-skills-stale'),
      padding: const EdgeInsetsDirectional.only(start: 8),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: t.colors['line-hairline']!),
        ),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          RaftCssText(
            raftText(
              context,
              'This Computer did not answer in time, so this skill list may be out of date.',
            ),
            style: caption,
          ),
          RaftTextLink(
            key: const ValueKey('agent-skills-stale-retry'),
            label: raftText(context, 'Retry'),
            variant: RaftTextLinkVariant.strong,
            textStyle: caption,
            onPressed: widget.onRetry,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final expanded = widget.expanded ?? open;
    if (widget.loading) {
      return RaftPanelSection(
        children: [
          RaftCssText(
            raftText(context, 'Loading skills…'),
            style: RaftPanelText.muted(t),
          ),
        ],
      );
    }
    if (widget.error != null) {
      // AgentSkills.tsx: centred `gap-3` column, mono muted message and an
      // outline `sm` Retry with the RefreshCw icon.
      return RaftLoadError(widget.error!, onRetry: widget.onRetry);
    }
    final total = widget.global.length + widget.workspace.length;
    final staleCaption = widget.stale ? _staleCaption(context, t) : null;
    // Web renders the header alone (with its 0) when nothing is installed;
    // with nothing to disclose the header stays a plain label.
    if (total == 0) {
      return RaftPanelSection(
        children: [
          RaftSectionHeader(label: raftText(context, 'Skills'), count: total),
          ?staleCaption,
        ],
      );
    }
    return RaftPanelSection(
      gap: 16,
      children: [
        RaftCollapsibleSectionHeader(
          label: raftText(context, 'Skills'),
          count: total,
          expanded: expanded,
          onExpandedChanged: hold,
          disclosureKey: const ValueKey('agent-skills-disclosure'),
          gap: 16,
          children: [
            // Under the header when the list is open; while it is closed the
            // notice stays visible below the header instead.
            if (expanded) ?staleCaption,
            _group(
              context,
              t,
              'Global',
              RaftGlyph.globe,
              widget.global,
              'No global skills on this computer yet',
            ),
            _group(
              context,
              t,
              'Workspace',
              RaftGlyph.folderOpen,
              widget.workspace,
              "No skills in this agent's workspace yet",
            ),
          ],
        ),
        if (!expanded) ?staleCaption,
      ],
    );
  }
}

// ----------------------------------------------------------------- reminders

class RaftReminderItem {
  const RaftReminderItem({
    required this.title,
    required this.relative,
    required this.dateTime,
    this.recurrence,
    this.msgRef,
    this.onOpenMessage,
  });
  final String title, relative, dateTime;
  final String? recurrence;

  /// The message the reminder was set from (`#channel:shortid`), shown as a
  /// chip; it opens that message when [onOpenMessage] is set (the server sent
  /// a `msgPermalink`), else it is plain text.
  final String? msgRef;
  final VoidCallback? onOpenMessage;
}

/// AgentRemindersSection variant="tab": `px-5 py-5`, `space-y-3` of
/// SurfaceListItem cards (title `text-sm font-bold`; meta row `mt-1 flex
/// flex-wrap items-center gap-2 text-xs`).
class RaftReminderListView extends StatelessWidget {
  const RaftReminderListView({
    super.key,
    required this.reminders,
    this.loading = false,
    this.error,
    this.onRetry,
  });
  final List<RaftReminderItem> reminders;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      role: SemanticsRole.region,
      label: raftText(context, 'Reminders'),
      explicitChildNodes: true,
      child: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final t = RaftTokens.of(context);
    final compact = raftBreakpointWidth(context) < 768;
    final inset = compact || RaftInteraction.of(context).touch ? 20.0 : 16.0;
    final padding = EdgeInsets.symmetric(horizontal: inset, vertical: 20);
    final loadingStyle = raftCssText.merge(
      t.scale(
        RaftTypeScale.footnote,
        weight: FontWeight.w700,
        color: t.ui.foregroundHint,
      ),
    );
    if (reminders.isEmpty && !loading && error == null) {
      return ColoredBox(
        color: t.ui.layerCanvas,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: raftScrollPadding(context, padding),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 40),
              ),
              child: Center(
                child: RaftProductEmptyState(
                  icon: (context, size, color) =>
                      RaftIcon(RaftGlyph.alarmClock, size: size, color: color),
                  title: raftText(context, 'No reminders yet'),
                  description: raftText(
                    context,
                    'This agent hasn\'t scheduled anything. To set one, just tell your agent: "remind me tomorrow to follow up."',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return ColoredBox(
      color: t.ui.layerCanvas,
      child: ListView(
        padding: raftScrollPadding(context, padding),
        children: [
          // Only an empty list waits on a first read; a refresh of rows already
          // shown never inserts a line above them.
          if (loading && reminders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RaftCssText(
                raftText(context, 'Loading reminders…'),
                style: loadingStyle,
              ),
            ),
          if (error case final message?)
            RaftBanner(
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              description: message,
              action: onRetry == null
                  ? null
                  : RaftRecipeButton(
                      label: raftText(context, 'Retry'),
                      glyph: RaftGlyph.refreshCw,
                      glyphSize: 16,
                      variant: RaftButtonRecipeVariant.outline,
                      size: RaftButtonRecipeSize.md,
                      onPressed: onRetry,
                    ),
            )
          else
            for (var i = 0; i < reminders.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _card(context, t, reminders[i]),
            ],
        ],
      ),
    );
  }

  Widget _card(BuildContext context, RaftTokens t, RaftReminderItem r) {
    final touchChip =
        raftBreakpointWidth(context) < 768 || RaftInteraction.of(context).touch;
    return RaftCard.item(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RaftCssText(
            r.title,
            style: raftCssText.merge(
              t.scale(
                RaftTypeScale.subhead,
                weight: FontWeight.w600,
                color: t.ui.foreground,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RaftIcon(
                    RaftGlyph.clock3,
                    size: 14,
                    color: t.ui.foregroundMuted,
                  ),
                  const SizedBox(width: 4),
                  RaftCssText(
                    r.relative,
                    style: raftCssText.merge(
                      t.scale(
                        RaftTypeScale.caption,
                        weight: FontWeight.w500,
                        color: t.ui.foregroundMuted,
                      ),
                    ),
                  ),
                ],
              ),
              RaftCssText(
                r.dateTime,
                style: raftCssText.merge(
                  t.scale(
                    RaftTypeScale.monoMeta,
                    mono: true,
                    weight: FontWeight.w500,
                    color: t.ui.foregroundHint,
                  ),
                ),
              ),
              if (r.recurrence != null && r.recurrence!.isNotEmpty)
                RaftBadge(
                  label: r.recurrence!,
                  appearance: RaftBadgeRecipeAppearance.outline,
                  glyph: RaftGlyph.repeat,
                ),
            ],
          ),
          if (r.msgRef != null && r.msgRef!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      MediaQuery.textScalerOf(context)
                              .scale(RaftTypeScale.body.fontSize) *
                          RaftTypeScale.body.height +
                      (touchChip ? 1 : 0),
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  heightFactor: 1,
                  child: _msgRef(context, t, r, touchChip: touchChip),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// `inline-flex max-w-full items-center gap-1 truncate` reminder link chip.
  Widget _msgRef(
    BuildContext context,
    RaftTokens t,
    RaftReminderItem r, {
    required bool touchChip,
  }) {
    final link = r.onOpenMessage != null;
    final stickerRadius = t.size('radius.sticker', fallback: 4);
    final chip = Container(
      key: const ValueKey('reminder-msg-ref'),
      constraints: BoxConstraints(minHeight: touchChip ? 22 : 20),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: link ? t.colors['info-soft'] : t.colors['inactive-soft'],
        borderRadius: BorderRadius.circular(stickerRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RaftIcon(RaftGlyph.link, size: 14, color: t.ui.foregroundMuted),
          const SizedBox(width: 4),
          Flexible(
            child: RaftCssText(
              r.msgRef!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.scale(
                RaftTypeScale.monoMeta,
                mono: true,
                color: link ? t.ui.foreground : t.ui.foregroundMuted,
              ),
            ),
          ),
        ],
      ),
    );
    return link
        ? RaftProfileLink(onPressed: r.onOpenMessage!, child: chip)
        : chip;
  }
}

// ----------------------------------------------------------------- workspace

/// Web v1.21.23 AgentWorkspace look (the Raft pack) or the a57b9dab one.
bool _workspaceWeb(RaftTokens t) =>
    t.option('agentWorkspace.look', or: 'web23') == 'web23';

class RaftWorkspaceNode {
  const RaftWorkspaceNode({
    required this.name,
    required this.depth,
    required this.directory,
    this.open = false,
    this.bold = false,
    this.hidden = false,
    this.selected = false,
    this.symlinkLabel,
    this.onTap,
  }) : loading = false,
       hint = false;

  /// A folder's listing in flight (`Spinner xs` + "Loading files…"), at the depth
  /// of the folder's children.
  const RaftWorkspaceNode.loading({required this.depth})
    : name = '',
      directory = false,
      open = false,
      bold = false,
      hidden = false,
      selected = false,
      symlinkLabel = null,
      loading = true,
      hint = false,
      onTap = null;

  /// The server cut a listing short (`TruncationHint`): [name] is the text,
  /// [depth] the children's depth (the root hint uses `indent` 8).
  const RaftWorkspaceNode.hint(this.name, {required this.depth})
    : directory = false,
      open = false,
      bold = false,
      hidden = false,
      selected = false,
      symlinkLabel = null,
      loading = false,
      hint = true,
      onTap = null;
  final String name;
  final int depth;

  /// `-1` depth is the root hint (`indent={8}`).
  final bool directory, open, bold, hidden, loading, hint;

  /// The open file's row (`bg-accent-soft`).
  final bool selected;

  /// A link in the workspace (`FileNode.isSymlink`): shown with a link icon,
  /// never opened ("Link — not opened in the workspace viewer"). The daemon
  /// never follows a link, so the row takes no tap. Null for every other row.
  final String? symlinkLabel;
  final VoidCallback? onTap;
}

/// AgentWorkspace.tsx: path bar (`border-b px-3 py-1.5`), tree header
/// (`border-b px-3 py-2`, hidden-files toggle `size-7` + refresh) and the
/// expandable tree (`py-1 pr-2 text-sm`, padding-left depth*16+8 / +22).
class RaftWorkspaceTreeView extends StatelessWidget {
  const RaftWorkspaceTreeView({
    super.key,
    required this.path,
    required this.nodes,
    this.showPath = true,
    this.loading = false,
    this.error,
    this.errorFinal = false,
    this.showHidden = false,
    this.onCopyPath,
    this.onToggleHidden,
    this.onRefresh,
    this.preview,
    this.treeWidth = 256,
    this.onTreeWidthChanged,
    this.treeResizeLabel = 'Resize file tree',
  });

  /// `isFinalLoadError`: a failure a retry cannot fix and that leaves no
  /// Computer path to show (an archived workspace deleted from its Computer):
  /// no path bar and no Retry.
  final bool errorFinal;

  /// Web `useResizablePanel("slock:workspaceTreeWidth", 160..600, 256)`: the
  /// tree column of the `md:` split. The host stores the width once a drag
  /// ends.
  final double treeWidth;
  final ValueChanged<double>? onTreeWidthChanged;
  final String treeResizeLabel;
  static const treeMinWidth = 160.0, treeMaxWidth = 600.0;

  /// Right pane of the `md:` split layout (an open file); when the pane is
  /// wide and this is null it shows "Select a file to view".
  ///
  /// `alone` is true where this view has no room for the split and the open
  /// file replaces the tree, so the preview is the only thing on screen and
  /// needs its own way back. The host cannot answer that from the window: the
  /// same view is the whole Agent page and a 300-600 px profile column.
  final Widget Function(BuildContext context, bool alone)? preview;
  final String path;
  final List<RaftWorkspaceNode> nodes;

  /// Cloud workspaces have no local Computer path to display or copy.
  final bool showPath;
  final bool loading, showHidden;
  final String? error;
  final VoidCallback? onCopyPath, onToggleHidden, onRefresh;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // The `md:` cut on this view's own box, not the window's.
    builder: (context, size) =>
        _pane(context, size.maxWidth >= RaftLayoutMetrics.desktopBreakpoint),
  );

  Widget _pane(BuildContext context, bool wide) {
    final t = RaftTokens.of(context);
    // Web v1.21.23 AgentWorkspace: every surface is `bg-layer-canvas`, every
    // rule `border-line-seam`, file names mono 13/20; the pre-theme looks keep
    // their cream file pane and ink-alpha hairlines (agentWorkspace.look).
    final web = _workspaceWeb(t);
    final hairline = web
        ? BorderSide(color: t.colors['line-seam']!)
        : BorderSide(color: raftPanelInk(t, .1, t.colors['line-muted']!));
    final placeholder = web
        ? t.colors['foreground-hint']!
        : raftPanelInk(t, .4, t.colors['foreground-placeholder']!);
    final pathBar = errorFinal || !showPath
        ? const SizedBox.shrink()
        : Container(
            height: 37,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(border: Border(bottom: hairline)),
            child: Row(
              children: [
                Flexible(
                  child: RaftCssText(
                    path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: web
                        ? t.scale(
                            RaftTypeScale.monoMeta,
                            mono: true,
                            color: t.colors['foreground-muted'],
                          )
                        : RaftPanelText.monoCaption(t),
                  ),
                ),
                const SizedBox(width: 8),
                RaftInlineIconButton(
                  glyph: RaftGlyph.copy,
                  tooltip: raftText(context, 'Copy Path'),
                  onPressed: onCopyPath,
                ),
              ],
            ),
          );
    final treeHeader = Container(
      padding: web
          ? const EdgeInsets.fromLTRB(12, 6, 6, 6)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(border: Border(bottom: hairline)),
      child: Row(
        children: [
          Expanded(
            child: web
                ? Text(
                    raftText(context, 'Workspace'),
                    style: t.sectionEyebrow(),
                  )
                : RaftSectionEyebrow(raftText(context, 'Workspace')),
          ),
          // `size-8` icon buttons (16px glyphs) in v1.21.23; `size-7` / 13px.
          SizedBox.square(
            dimension: web ? 32 : 28,
            child: Center(
              child: RaftInlineIconButton(
                glyph: showHidden ? RaftGlyph.eye : RaftGlyph.eyeOff,
                size: web ? 16 : 13,
                color: web && showHidden ? t.colors['foreground'] : null,
                tooltip: raftText(context, 'Hidden Files'),
                onPressed: onToggleHidden,
              ),
            ),
          ),
          SizedBox(width: web ? 4 : 4),
          SizedBox.square(
            dimension: web ? 32 : 28,
            child: Center(
              child: RaftInlineIconButton(
                glyph: RaftGlyph.refreshCw,
                size: web ? 16 : 12,
                color: web ? t.colors['foreground-muted'] : null,
                tooltip: raftText(context, 'Refresh'),
                onPressed: onRefresh,
              ),
            ),
          ),
        ],
      ),
    );
    // `px-3 py-4 text-center text-sm font-mono` placeholder lines (loading, no
    // files); the tree container is `py-1`.
    Widget message(String text) => SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: RaftCssText(
          raftText(
            context,
            web && text == 'Loading files…' ? 'Loading...' : text,
          ),
          textAlign: TextAlign.center,
          style: web
              ? t.scale(RaftTypeScale.callout, color: placeholder)
              : t.scale(RaftTypeScale.callout, mono: true, color: placeholder),
        ),
      ),
    );
    final treeList = Expanded(
      child: ListView(
        padding: raftScrollPadding(
          context,
          const EdgeInsets.symmetric(vertical: 4),
        ),
        children: loading && nodes.isEmpty
            ? [message('Loading files…')]
            : error != null
            // AgentWorkspace.tsx: `px-3 py-4 text-center` AlertTriangle
            // (warning-strong), the mono muted message
            // and an outline Retry.
            ? [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  child: Column(
                    children: [
                      RaftIcon(
                        RaftGlyph.triangleAlert,
                        size: 20,
                        color: t.colors['warning-strong'] ?? t.strong,
                      ),
                      const SizedBox(height: 6),
                      RaftCssText(
                        raftText(context, error!),
                        textAlign: TextAlign.center,
                        style: t.scale(
                          RaftTypeScale.callout,
                          mono: true,
                          color: t.muted,
                        ),
                      ),
                      if (!errorFinal) ...[
                        const SizedBox(height: 8),
                        RaftButton(
                          label: raftText(context, 'Retry'),
                          uiVariant: RaftButtonVariant.outline,
                          uiSize: RaftButtonSize.sm,
                          onPressed: onRefresh,
                        ),
                      ],
                    ],
                  ),
                ),
              ]
            : nodes.isEmpty
            ? [message('No files yet')]
            : [for (final n in nodes) _node(context, t, n)],
      ),
    );
    final panel = web ? t.colors['layer-canvas']! : t.colors['layer-panel']!;
    final pane = web ? t.colors['layer-canvas']! : t.sidebar;
    final edge = web ? t.colors['line-seam']! : t.colors['line-muted']!;
    if (!wide && preview != null) {
      // The phone shows the open file alone under the path bar (the tree pane
      // is `hidden`); the container is `bg-layer-canvas-muted`.
      return ColoredBox(
        color: pane,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(color: panel, child: pathBar),
            Expanded(child: preview!(context, true)),
          ],
        ),
      );
    }
    if (!wide) {
      return ColoredBox(
        color: panel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            pathBar,
            Expanded(
              child: DecoratedBox(
                // The tree pane keeps its `border-r` when it is not `compact`.
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: edge)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [treeHeader, treeList],
                ),
              ),
            ),
          ],
        ),
      );
    }
    // `md:` split: full-width path bar, a 256px tree column (`border-r`) and
    // the file pane on `bg-layer-canvas-muted`.
    return ColoredBox(
      // `bg-layer-canvas-muted`.
      color: pane,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(color: panel, child: pathBar),
          Expanded(
            child: RaftSplitPane(
              width: treeWidth,
              minWidth: treeMinWidth,
              maxWidth: treeMaxWidth,
              onWidthChanged: onTreeWidthChanged,
              resizeLabel: treeResizeLabel,
              start: Container(
                decoration: BoxDecoration(
                  color: panel,
                  border: Border(right: BorderSide(color: edge)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [treeHeader, treeList],
                ),
              ),
              end:
                  preview?.call(context, false) ??
                  (web
                      ? RaftProductEmptyState(
                          title: raftText(context, 'Select a file to view'),
                          icon: (context, size, color) => RaftIcon(
                            RaftGlyph.file,
                            size: size,
                            color: color,
                          ),
                        )
                      : null) ??
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: .3,
                          child: RaftIcon(
                            RaftGlyph.file,
                            size: 32,
                            color: placeholder,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RaftCssText(
                          raftText(context, 'Select a file to view'),
                          style: t.scale(
                            RaftTypeScale.callout,
                            mono: true,
                            color: placeholder,
                          ),
                        ),
                      ],
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _node(BuildContext context, RaftTokens t, RaftWorkspaceNode n) {
    final web = _workspaceWeb(t);
    final dim = web
        ? t.colors['foreground-hint']!
        : raftPanelInk(t, .4, t.colors['foreground-placeholder']!);
    if (n.loading || n.hint) {
      // `py-1 text-xs font-mono` placeholder rows at `padding-left` depth*16+22
      // (the root hint: 8); v1.21.23 draws them `text-caption` in the page font.
      final style = web
          ? t.scale(RaftTypeScale.caption, weight: FontWeight.w400, color: dim)
          : t.scale(RaftTypeScale.monoMeta, mono: true, color: dim);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          n.hint && n.depth < 0 ? 8 : n.depth * 16 + 22,
          4,
          n.hint ? 8 : 0,
          4,
        ),
        child: n.loading
            ? Row(
                children: [
                  IconTheme(
                    data: IconThemeData(color: dim),
                    child: RaftSpinner(
                      size:
                          RaftSpinnerRecipe.resolve(
                            size: RaftSpinnerRecipeSize.xs,
                            tokens: RaftRecipeTokens(t),
                          ).root.width ??
                          12,
                    ),
                  ),
                  const SizedBox(width: 6),
                  RaftCssText(
                    raftText(context, web ? 'Loading...' : 'Loading files…'),
                    style: style,
                  ),
                ],
              )
            : RaftCssText(n.name, style: style),
      );
    }
    final linkLabel = n.symlinkLabel;
    final weight = n.directory
        ? FontWeight.w500
        : n.bold
        ? FontWeight.w700
        : FontWeight.w400;
    // File names are machine text (Space Mono 13/20) in v1.21.23; hidden ones
    // read `text-foreground-hint`.
    final text = raftCssText.merge(
      web
          ? t.scale(
              RaftTypeScale.monoCode,
              mono: true,
              weight: weight,
              color: n.hidden ? t.colors['foreground-hint'] : t.strong,
            )
          : t.scale(
              RaftTypeScale.callout,
              weight: weight,
              color: n.hidden ? t.colors['foreground-muted'] : null,
            ),
    );
    final folder = web
        ? t.colors['foreground-muted']!
        : (t.colors['warning-strong'] ?? t.strong);
    final row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: linkLabel == null ? n.onTap : null,
      child: Container(
        decoration: n.selected
            ? (web
                  ? BoxDecoration(color: t.colors['info-soft'])
                  : BoxDecoration(
                      color: t.colors['accent-soft'],
                      border: Border(
                        right: BorderSide(color: t.colors['line-strong']!),
                      ),
                    ))
            : null,
        padding: EdgeInsets.fromLTRB(
          n.depth * 16 + (n.directory ? 8 : 22),
          4,
          8,
          4,
        ),
        child: Row(
          children: [
            if (n.directory) ...[
              Transform.rotate(
                angle: n.open ? 1.5708 : 0,
                child: RaftIcon(
                  RaftGlyph.chevronRight,
                  size: 14,
                  color: web ? t.colors['foreground-hint'] : t.strong,
                ),
              ),
              const SizedBox(width: 4),
              RaftIcon(
                n.open ? RaftGlyph.folderOpen : RaftGlyph.folderClosed,
                size: 14,
                color: folder,
              ),
            ] else if (linkLabel != null)
              RaftIcon(
                RaftGlyph.fileSymlink,
                size: 14,
                color: t.colors['foreground-hint'],
              )
            else
              RaftIcon(
                RaftGlyph.fileText,
                size: 14,
                color: web
                    ? t.colors['foreground-muted']
                    : raftPanelInk(t, .5, t.colors['foreground-muted']!),
              ),
            const SizedBox(width: 4),
            Expanded(
              child: RaftCssText(
                n.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text,
              ),
            ),
          ],
        ),
      ),
    );
    if (linkLabel == null) return row;
    // `title` + sr-only text: the link is shown but not opened.
    return Semantics(
      container: true,
      label: '${n.name}, $linkLabel',
      excludeSemantics: true,
      child: RaftTooltip(message: linkLabel, child: row),
    );
  }
}

/// AgentWorkspace right pane: a file header (back row on a phone, the path and,
/// for Markdown, the Raw / Preview toggle), the content and a bottom bar with
/// the file size and modification time. Text shows as mono source; a `.md`
/// file previews rendered (the default, like Web); an image the server sent
/// base64 shows as a picture; any other binary file says it cannot be shown.
class RaftWorkspaceFilePreview extends StatefulWidget {
  const RaftWorkspaceFilePreview({
    super.key,
    required this.path,
    required this.content,
    this.onBack,
    this.embedded = false,
    this.error,
    this.loading = false,
    this.imageBytes,
    this.binary = false,
    this.sizeLabel,
    this.modifiedLabel,
  });
  final String path, content;
  final VoidCallback? onBack;

  /// The read is in flight: the pane shows the centred "Loading files…" line
  /// (AgentWorkspace.tsx `loadingFile`), not an empty file.
  final bool loading;

  /// AgentWorkspace.tsx `fileError || fileLoadFailed`: the read failed, so the
  /// pane shows the centred mono placeholder text instead of the content.
  final String? error;

  /// Kept for call sites: the desktop right pane and the phone page share one
  /// layout (the back arrow shows when [onBack] is set).
  final bool embedded;

  /// `isWorkspaceImagePreview`: the decoded picture of a base64 image file.
  final Uint8List? imageBytes;

  /// A binary file that is not a picture: "Binary file — cannot display".
  final bool binary;

  /// The bottom bar (`formatSize`, `formatShortDateTime`); hidden when null.
  final String? sizeLabel, modifiedLabel;

  @override
  State<RaftWorkspaceFilePreview> createState() =>
      _RaftWorkspaceFilePreviewState();
}

class _RaftWorkspaceFilePreviewState extends State<RaftWorkspaceFilePreview> {
  /// `viewMode`: Web keeps it across files and starts on the preview.
  bool preview = true;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (widget.loading) return Center(child: _loadingText(context, t));
    if (widget.error != null) return Center(child: _errorText(context, t));
    final markdown = widget.path.endsWith('.md');
    final ink = t.strong;
    final web = _workspaceWeb(t);
    final hairline = web
        ? BorderSide(color: t.colors['line-seam']!)
        : BorderSide(color: raftPanelInk(t, .1, t.colors['line-muted']!));
    final barFill = web ? t.colors['layer-canvas'] : t.colors['layer-panel'];
    final mono = t.scale(
      web ? RaftTypeScale.monoCode : RaftTypeScale.callout,
      mono: true,
      color: ink,
    );
    // AgentWorkspace.tsx right pane (the phone shows it alone with a back
    // arrow; `md:hidden` / `compact`): header `gap-2 border-b bg-layer-panel
    // px-4 py-2`, `p-4` content.
    final Widget body;
    if (widget.imageBytes != null) {
      body = Center(
        child: RaftSizedImage.memory(
          widget.imageBytes!,
          key: const ValueKey('workspace-file-image'),
          fit: BoxFit.contain,
          evictOnDispose: true,
          semanticLabel: widget.path,
        ),
      );
    } else if (widget.binary) {
      body = Center(
        child: RaftCssText(
          raftText(context, 'Binary file — cannot display'),
          key: const ValueKey('workspace-file-binary'),
          style: t.scale(
            RaftTypeScale.callout,
            mono: true,
            color: raftPanelInk(t, .4, t.colors['foreground-placeholder']!),
          ),
        ),
      );
    } else if (markdown && preview) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: RaftMessageBody(
          key: const ValueKey('workspace-file-markdown'),
          content: widget.content,
          documentMode: true,
        ),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(widget.content, style: mono),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: barFill,
            border: Border(bottom: hairline),
          ),
          child: Row(
            children: [
              if (widget.onBack != null) ...[
                RaftInlineIconButton(
                  glyph: RaftGlyph.arrowLeft,
                  size: 16,
                  tooltip: raftText(context, 'Back'),
                  onPressed: widget.onBack,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: RaftCssText(
                  widget.path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.scale(
                    web ? RaftTypeScale.monoCode : RaftTypeScale.callout,
                    mono: true,
                    weight: web ? null : FontWeight.w500,
                    color: ink,
                  ),
                ),
              ),
              if (markdown) ...[
                const SizedBox(width: 8),
                RaftSegmentedControl<bool>(
                  key: const ValueKey('workspace-file-view-mode'),
                  label: raftText(context, 'Workspace file view mode'),
                  value: preview,
                  onChanged: (value) => setState(() => preview = value),
                  items: [
                    // Web v1.24 lists Preview first.
                    for (final previewOption
                        in web ? const [true, false] : const [false, true])
                      if (previewOption)
                        RaftSegmentedOption(
                          value: true,
                          label: raftText(context, 'Preview'),
                          itemKey: const ValueKey(
                            'workspace-file-view-preview',
                          ),
                        )
                      else
                        RaftSegmentedOption(
                          value: false,
                          label: raftText(context, 'Raw'),
                          itemKey: const ValueKey('workspace-file-view-raw'),
                        ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(child: body),
        if (widget.sizeLabel != null || widget.modifiedLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: barFill,
              border: Border(top: hairline),
            ),
            child: Row(
              children: [
                for (final text in [widget.sizeLabel, widget.modifiedLabel])
                  if (text != null && text.isNotEmpty) ...[
                    RaftCssText(
                      text,
                      style: web
                          ? t.scale(
                              RaftTypeScale.monoMeta,
                              mono: true,
                              color: t.colors['foreground-hint'],
                            )
                          : RaftPanelText.monoCaption(t),
                    ),
                    const SizedBox(width: 12),
                  ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _loadingText(BuildContext context, RaftTokens t) => _workspaceWeb(t)
      ? RaftCssText(
          raftText(context, 'Loading...'),
          style: t.scale(
            RaftTypeScale.callout,
            color: t.colors['foreground-hint'],
          ),
        )
      : RaftCssText(
          raftText(context, 'Loading files…'),
          style: t.scale(
            RaftTypeScale.callout,
            mono: true,
            color: raftPanelInk(t, .4, t.colors['foreground-placeholder']!),
          ),
        );

  Widget _errorText(BuildContext context, RaftTokens t) => Padding(
    padding: const EdgeInsets.all(16),
    child: Semantics(
      liveRegion: true,
      child: RaftCssText(
        raftText(context, widget.error!),
        textAlign: TextAlign.center,
        style: _workspaceWeb(t)
            ? t.scale(
                RaftTypeScale.callout,
                color: t.colors['foreground-muted'],
              )
            : t.scale(
                RaftTypeScale.callout,
                mono: true,
                color: t.colors['foreground-placeholder'],
              ),
      ),
    ),
  );
}

/// A scrolling column of panel groups separated by [gap]
/// (AgentAppAccessTab `px-5 py-4 space-y-6`).
class RaftPanelGroups extends StatelessWidget {
  const RaftPanelGroups({
    super.key,
    required this.groups,
    this.gap = 24,
    this.innerGap = 12,
  });
  final List<List<Widget>> groups;
  final double gap, innerGap;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return ColoredBox(
      color: t.colors['layer-panel']!,
      child: ListView(
        padding: raftScrollPadding(
          context,
          const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        children: [
          for (var g = 0; g < groups.length; g++) ...[
            if (g > 0) SizedBox(height: gap),
            for (var i = 0; i < groups[g].length; i++) ...[
              if (i > 0) SizedBox(height: innerGap),
              groups[g][i],
            ],
          ],
        ],
      ),
    );
  }
}

/// SectionHeader with the `mt-1 text-xs text-foreground-muted` description
/// line under it (AgentAppAccessTab sections).
class RaftDescribedSectionHeader extends StatelessWidget {
  const RaftDescribedSectionHeader({
    super.key,
    required this.label,
    required this.description,
    this.action,
    this.count,
  });
  final String label, description;
  final Widget? action;
  final int? count;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RaftSectionHeader(label: label, action: action, count: count),
      const SizedBox(height: 4),
      RaftCssText(
        description,
        style: RaftPanelText.caption(RaftTokens.of(context)),
      ),
    ],
  );
}

/// An app access / event card (`SurfaceListItem space-y-2`).
class RaftAccessCard extends StatelessWidget {
  const RaftAccessCard({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    this.details = const [],
    this.chips = const [],
    this.actions = const [],
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final Widget? badge;

  /// Rows between the header and the [chips] (an App's description and
  /// manifest on the Apps tab).
  final List<Widget> details;
  final List<String> chips;
  final List<Widget> actions;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftCard.item(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RaftCssText(
                      title,
                      style: RaftTypography.heading(t, weight: FontWeight.w700),
                    ),
                    if (subtitle != null)
                      RaftCssText(subtitle!, style: RaftPanelText.caption(t)),
                  ],
                ),
              ),
              ?badge,
            ],
          ),
          for (final row in details) ...[const SizedBox(height: 8), row],
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in chips)
                  RaftRecipeBadge(
                    c,
                    appearance: RaftBadgeRecipeAppearance.outline,
                  ),
              ],
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

/// Wrap of small filter/action buttons (`flex flex-wrap gap-1.5`).
class RaftButtonWrap extends StatelessWidget {
  const RaftButtonWrap({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 6, runSpacing: 6, children: children);
}

/// Wrapping row of badges, captions and buttons (`flex flex-wrap items-center
/// gap-x-* gap-y-*`).
class RaftFlowRow extends StatelessWidget {
  const RaftFlowRow({
    super.key,
    required this.children,
    this.gapX = 8,
    this.gapY = 8,
  });
  final List<Widget> children;
  final double gapX, gapY;
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: gapX,
    runSpacing: gapY,
    children: children,
  );
}

/// A non-wrapping row with a fixed gap (`flex items-baseline gap-*`).
class RaftGapRow extends StatelessWidget {
  const RaftGapRow({
    super.key,
    required this.children,
    this.gap = 8,
    this.baseline = false,
    this.shrinkWrap = false,
  });
  final List<Widget> children;
  final double gap;

  /// Align children on the alphabetic baseline (else centred).
  final bool baseline;

  /// Take only the width the children need.
  final bool shrinkWrap;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
    crossAxisAlignment: baseline
        ? CrossAxisAlignment.baseline
        : CrossAxisAlignment.center,
    textBaseline: baseline ? TextBaseline.alphabetic : null,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        children[i],
      ],
    ],
  );
}

/// AgentDetailPanel `startError` strip: `border-b bg-warning-soft px-5 py-2`
/// with the message (`text-sm font-bold`, truncated) and a dismiss `X`.
class RaftPanelErrorStrip extends StatelessWidget {
  const RaftPanelErrorStrip(this.message, {super.key, this.onDismiss});
  final String message;
  final VoidCallback? onDismiss;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: t.colors['warning-soft'],
          border: Border(bottom: BorderSide(color: t.colors['line-muted']!)),
        ),
        child: Row(
          children: [
            Expanded(
              child: RaftCssText(
                raftText(context, message),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.scale(
                  RaftTypeScale.callout,
                  weight: FontWeight.w700,
                  color: t.strong,
                ),
              ),
            ),
            if (onDismiss != null) ...[
              const SizedBox(width: 8),
              RaftInlineIconButton(
                glyph: RaftGlyph.x,
                size: 14,
                tooltip: raftText(context, 'Dismiss'),
                onPressed: onDismiss,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Detail-panel error line (`text-xs font-bold`).
class RaftPanelError extends StatelessWidget {
  const RaftPanelError(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: RaftCssText(
          message,
          style: RaftPanelText.caption(t).copyWith(
            fontWeight: FontWeight.w700,
            color: t.colors['danger-strong'] ?? t.strong,
          ),
        ),
      ),
    );
  }
}

/// Generic centred loading / message state of a panel body.
class RaftPanelMessage extends StatelessWidget {
  const RaftPanelMessage(this.message, {super.key, this.action});
  final String message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RaftCssText(message, style: RaftPanelText.mono(RaftTokens.of(context))),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

/// A column with uniform [gap] (Tailwind `space-y-*`).
class RaftGapColumn extends StatelessWidget {
  const RaftGapColumn({super.key, required this.children, this.gap = 8});
  final List<Widget> children;
  final double gap;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(height: gap),
        children[i],
      ],
    ],
  );
}

/// EnvVarsSection (read-only): `mt-3` block, eyebrow `mb-1`, chips.
class RaftEnvVarsBlock extends StatelessWidget {
  const RaftEnvVarsBlock({super.key, required this.vars});
  final Map<String, String> vars;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      RaftSectionEyebrow(raftText(context, 'Environment variables')),
      const SizedBox(height: 4),
      RaftEnvVarChips(vars: vars),
    ],
  );
}

/// Description section: eyebrow (+ pencil) `mb-1`, then the text or the
/// italic placeholder.
class RaftDescriptionBlock extends StatelessWidget {
  const RaftDescriptionBlock({
    super.key,
    required this.text,
    this.onEdit,
    this.editKey,
    this.selectable = true,
    this.human = false,
  });
  final String text;
  final VoidCallback? onEdit;
  final Key? editKey;
  final bool selectable;
  final bool human;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final empty = text.isEmpty;
    final body = RaftCssText(
      empty ? raftText(context, 'No description') : text,
      style: switch ((human, empty)) {
        (true, true) => RaftInfoRow.hintStyleOf(context),
        (true, false) => RaftInfoRow.mutedStyleOf(context),
        (false, true) => RaftPanelText.profilePlaceholder(t),
        (false, false) => RaftPanelText.profileValue(t),
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RaftEditableEyebrow(
          raftText(context, 'Description'),
          onEdit: onEdit,
          editKey: editKey,
          editLabel: raftText(context, 'Edit Description'),
          profileAction: human,
        ),
        const SizedBox(height: 4),
        selectable && !empty ? RaftSelectionArea(child: body) : body,
      ],
    );
  }
}

class _ProfileInlineAction extends StatelessWidget {
  const _ProfileInlineAction({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
  });

  final RaftGlyph glyph;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    widthFactor: 1,
    heightFactor: .75,
    child: RaftButton(
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.iconMd,
      glyph: glyph,
      tooltip: label,
      semanticLabel: label,
      foreground: RaftTokens.of(context).ui.foregroundHint,
      onPressed: onPressed,
    ),
  );
}

/// HumanDetailPanel role field: label row (`mb-1 flex items-center gap-2`)
/// with help / edit icons, then the role Badge inline in a body line.
class RaftRoleField extends StatelessWidget {
  const RaftRoleField({
    super.key,
    required this.label,
    required this.badge,
    this.onEdit,
    this.editKey,
    this.editor,
    this.onHelp,
    this.helpKey,
  });
  final String label;
  final RaftRecipeBadge badge;
  final VoidCallback? onEdit;
  final Key? editKey;

  /// The "Role permissions" help button (RolePermissionHelpDialog).
  final VoidCallback? onHelp;
  final Key? helpKey;

  /// The role editor (InlineBadgeEditor + Save / Cancel) shown in place of the
  /// badge while editing; the pencil is hidden then.
  final Widget? editor;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RaftCssText(label, style: RaftInfoRow.termStyleOf(context)),
            if (onHelp != null) ...[
              const SizedBox(width: 8),
              _ProfileInlineAction(
                key: helpKey,
                glyph: RaftGlyph.circleHelp,
                label: raftText(context, 'Human roles'),
                onPressed: onHelp!,
              ),
            ],
            if (onEdit != null && editor == null) ...[
              SizedBox(width: onHelp == null ? 8 : 12),
              _ProfileInlineAction(
                key: editKey,
                glyph: RaftGlyph.pencil,
                label: raftText(context, 'Edit Role'),
                onPressed: onEdit!,
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        if (editor case final editor?)
          Align(alignment: AlignmentDirectional.centerStart, child: editor)
        else
          RaftInlineBadge(badge: badge, bodyLine: true),
      ],
    );
  }
}

/// AgentProfileOverflowMenu: outline icon-sm trigger (EllipsisVertical 14)
/// opening a dropdown aligned to the trigger's end, `sideOffset={4}`.
class RaftOverflowMenuButton extends StatelessWidget {
  const RaftOverflowMenuButton({
    super.key,
    required this.entries,
    required this.tooltip,
  });
  final List<RaftMenuEntry> entries;
  final String tooltip;

  @override
  Widget build(BuildContext context) => RaftDropdownMenu(
    label: tooltip,
    tooltip: tooltip,
    kind: RaftMenuKind.dropdownMenu,
    side: RaftDropdownSide.bottom,
    align: RaftDropdownAlign.end,
    sideOffset: 4,
    entries: entries,
    triggerBuilder: (context, focus, onPressed) => RaftButton(
      focusNode: focus,
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.iconMd,
      glyph: RaftGlyph.ellipsisVertical,
      tooltip: tooltip,
      semanticLabel: tooltip,
      onPressed: onPressed,
    ),
  );
}

class _ProfileAvatarAction extends StatefulWidget {
  const _ProfileAvatarAction({
    super.key,
    required this.onPressed,
    required this.child,
    this.label,
  });
  final VoidCallback onPressed;
  final Widget child;
  final String? label;
  @override
  State<_ProfileAvatarAction> createState() => _ProfileAvatarActionState();
}

class _ProfileAvatarActionState extends State<_ProfileAvatarAction> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) => RaftTooltip(
    message: raftText(context, widget.label ?? 'Change avatar'),
    child: FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: raftText(context, widget.label ?? 'Change avatar'),
        child: RaftHoverRegion(
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: GestureDetector(
            onTap: widget.onPressed,
            child: Stack(
              children: [
                widget.child,
                if (hovered)
                  Builder(
                    builder: (context) {
                      final t = RaftTokens.of(context);
                      return Positioned.fill(
                        child: ColoredBox(
                          color: t.ui.stickerInk.withValues(alpha: .4),
                          child: Center(
                            child: RaftIcon(
                              RaftGlyph.pencil,
                              size: 18,
                              color: t.ui.stickerPaper,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Desktop PanelHeader icon tile: 36px `fill-muted` square, `rounded-md`,
/// 18px `foreground-icon` glyph.
class RaftPanelHeaderMutedTile extends StatelessWidget {
  const RaftPanelHeaderMutedTile({super.key, required this.icon});
  final Widget icon;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final chipRadius = t.size('radius.chip', fallback: 6);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.colors['fill-muted'],
        borderRadius: BorderRadius.circular(chipRadius),
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: 18, color: t.colors['foreground-icon']),
        child: icon,
      ),
    );
  }
}

/// HumanDetailPanel InlineBadgeEditor + Save / Cancel (`space-y-1.5`, buttons
/// `gap-1.5`) and the error line under them.
class RaftInlineRoleEditor extends StatelessWidget {
  const RaftInlineRoleEditor({
    super.key,
    required this.label,
    required this.selectedId,
    required this.options,
    required this.onSelect,
    required this.open,
    required this.onOpenChanged,
    required this.background,
    required this.foreground,
    required this.saveLabel,
    required this.cancelLabel,
    required this.canSave,
    required this.canCancel,
    required this.onSave,
    required this.onCancel,
    this.error,
    this.saveKey,
  });
  final String label, selectedId, saveLabel, cancelLabel;
  final List<RaftInlineBadgeOption> options;
  final ValueChanged<String> onSelect;
  final bool open, canSave, canCancel;
  final ValueChanged<bool> onOpenChanged;
  final Color background, foreground;
  final VoidCallback onSave, onCancel;
  final String? error;
  final Key? saveKey;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The editor badge sits in an `inline-block` line box (1px lower).
        // ds-allow: Web HumanDetailPanel.tsx InlineBadgeEditor inline-block line-box offset (browser baseline, no class)
        const SizedBox(height: 1),
        RaftInlineBadgeEditor(
          label: label,
          selectedId: selectedId,
          options: options,
          onSelect: onSelect,
          open: open,
          onOpenChanged: onOpenChanged,
          background: background,
          foreground: foreground,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            RaftRecipeTextButton(
              key: saveKey,
              label: saveLabel,
              variant: RaftButtonRecipeVariant.accent,
              horizontalPadding: 8,
              onPressed: canSave ? onSave : null,
            ),
            const SizedBox(width: 6),
            RaftRecipeTextButton(
              label: cancelLabel,
              horizontalPadding: 8,
              onPressed: canCancel ? onCancel : null,
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              raftText(context, error!),
              style: RaftPanelText.caption(t).copyWith(
                color: t.ui['warning-strong'],
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
