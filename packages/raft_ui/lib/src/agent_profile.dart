import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'anchored_popup.dart';
import 'avatar_content.dart';
import 'card.dart' show RaftCard;
import 'design_primitives.dart' hide RaftPanelHeaderRecipe;
import 'dialog_card.dart' show RaftRecipeButton;
import 'dismiss_scope.dart';
import 'error_presentation.dart';
import 'follow_newest_list.dart' show RaftFollowNewestList;
import 'hover_region.dart';
import 'human_avatar_recipe.dart' show isHumanAvatarUrl;
import 'icons.dart';
import 'inline_badge_editor.dart';
import 'list_items.dart';
import 'localization.dart';
import 'message_body.dart' show RaftMessageBody;
import 'page_tokens.dart';
import 'panel_layout.dart';
import 'product_empty_state.dart';
import 'profile_link.dart';
import 'raft/avatar.dart';
import 'raft/css_box.dart';
import 'raft/segmented_control.dart'
    show RaftSegmentedControl, RaftSegmentedOption;
import 'raft/status.dart' show RaftPresence, RaftStatus;
import 'raft/ui_tokens.dart';
import 'raft_selection_area.dart';
import 'recipe_surface.dart'
    show RaftCssBoxDecoration, RaftCssOverflowY, RaftRecipeBox, raftCssText;
import 'recipes/avatar.g.dart';
import 'recipes/badge.g.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/spinner.g.dart';
import 'recipes/token_binding.dart';
import 'sized_image.dart' show RaftSizedImage;
import 'split_pane.dart';
import 'status_bar.dart';
import 'system_inset.dart';
import 'theme.dart';
import 'tooltip.dart';

const raftGray400 = Color(0xFF99A1AF);
const raftBlue300 = Color(0xFF8EC5FF);

Color raftActivityDotColor(RaftTokens t, String? activity) =>
    switch (activity) {
      'online' => t.product.brutalLime,
      'thinking' || 'working' => t.product.statusBusy,
      'error' => t.product.brutalOrange,
      _ => raftGray400,
    };

Color raftPanelRuleColor(RaftTokens t) => t.line;

TextStyle _mono(
  RaftTokens t, {
  double size = 12,
  double line = 16,
  Color? color,
  FontWeight? weight,
}) => RaftTypography.mono(
  t,
  size: size,
  line: line,
  color: color,
).copyWith(fontWeight: weight);

TextStyle _body(
  RaftTokens t, {
  double size = 14,
  double line = 20,
  Color? color,
  FontWeight weight = FontWeight.w400,
}) => RaftTypography.body(
  t,
  size: size,
  line: line,
  color: color,
  weight: weight,
);

RaftCssText _ellipsis(
  String text, {
  TextStyle? style,
  bool controlLabel = false,
}) => RaftCssText(
  text,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  controlLabel: controlLabel,
  style: style,
);

Column _col(
  List<Widget> children, {
  double spacing = 0,
  CrossAxisAlignment align = CrossAxisAlignment.stretch,
  bool shrink = false,
}) => Column(
  crossAxisAlignment: align,
  mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
  spacing: spacing,
  children: children,
);

Widget _seamBar(
  RaftTokens t, {
  required Widget child,
  EdgeInsetsGeometry? padding,
  bool top = false,
  Color? color,
  double? height,
}) {
  final side = BorderSide(color: t.ui.lineSeam);
  return Container(
    height: height,
    alignment: height != null ? Alignment.centerLeft : null,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: top ? Border(top: side) : Border(bottom: side),
    ),
    child: child,
  );
}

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
        child: RaftStatusBarSource(
          color: t.panel,
          child: ColoredBox(color: t.panel, child: child),
        ),
      ),
    );
  }
}

class RaftActivityDot extends StatelessWidget {
  const RaftActivityDot({super.key, required this.color, this.small = false});

  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 8.0 : 10.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: RaftTokens.of(context).ui.lineStrong),
      ),
    );
  }
}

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
  final bool mono;
  final Color? foreground, background;
  final RaftBadgeRecipeAppearance appearance;
  final RaftBadgeRecipeVariant? variant;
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
    final text = _ellipsis(
      label,
      controlLabel: true,
      style: raftCssText.merge(
        _body(t, size: 10, line: 10)
            .merge(s.textStyle(rt))
            .copyWith(
              fontFamily: mono
                  ? t.monoFont
                  : RaftInheritedFontScope.active(context)
                  ? t.headingFont
                  : null,
              color: foreground,
            ),
      ),
    );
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
    final s = RaftBadgeRecipe.resolve(
      states: RaftRecipeStates({
        if (t.dark) RaftRecipeStates.dark,
      }, MediaQuery.sizeOf(context).width),
      tokens: RaftRecipeTokens(t),
    ).root;
    final fontSize = s.fontSize ?? 10;
    final lineHeight = (s.lineHeight ?? 1) * fontSize;
    return RaftCssInlineBox(
      lineText: bodyLine
          ? raftCssText.merge(
              RaftTypography.heading(t, weight: FontWeight.w400),
            )
          : RaftInfoRow.valueStyle(t),
      childText: RaftTypography.heading(
        t,
        size: fontSize,
        line: lineHeight,
        weight: FontWeight.w700,
      ),
      height: s.height ?? lineHeight + s.padding.vertical + 2,
      minHeight: true,
      child: Align(alignment: Alignment.centerLeft, child: badge),
    );
  }
}

enum RaftAvatarSlotContext {
  profileHero(64, 2),
  profileTile(64, 2),
  mentionCard(48, 2),
  panelHeader(36, 2),
  surfaceList(32, 2),
  compactList(20, 1),
  creatorLink(22, 1),
  mobileNavServer(22, 1),
  previewMini(14, 1);

  const RaftAvatarSlotContext(this.size, this.border);
  final double size, border;
}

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
  });

  final bool server, agent;
  final double? sizeOverride;
  final Widget? content;
  final String name;
  final RaftAvatarSlotContext slot;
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
          RaftAvatarSlotContext.profileHero ||
          RaftAvatarSlotContext.profileTile ||
          RaftAvatarSlotContext.panelHeader => t.size(
            'size.avatar.${slot.name}',
            fallback: slot.size,
          ),
          RaftAvatarSlotContext.mentionCard => 51,
          _ => slot.size,
        };
    final sticker = t.option('sticker.ring', or: 'none') == 'dieCut';
    final inkBorder = t.option('control.edge', or: 'ring') == 'inkBorder';
    final s = RaftAvatarRecipe.resolve(
      type_: agent ? RaftAvatarRecipeType.agent : RaftAvatarRecipeType.human,
      size: RaftAvatarRecipeSize.xl,
      tokens: rt,
    );
    final icon = sticker
        ? RaftAvatarSize.nearest(extent).icon
        : switch (slot.size) {
            >= 48 => 24.0,
            >= 36 => 18.0,
            <= 14 => 10.0,
            _ => 12.0,
          };
    final key = pixelKey(avatarUrl);
    final base = s.root.decoration(rt);
    final radius = BorderRadius.circular(t.size('radius.avatar', fallback: 0));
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
      return RaftCssBox(
        width: extent,
        height: extent,
        radius: t.size('radius.avatar', fallback: 4),
        fill: t.colors['layer-avatar-server']!,
        borderWidth: raftControlBorderPx(context, 1.5),
        borderColor: t.ui.stickerInk,
        rings: [
          RaftRing(
            1.5,
            slot == RaftAvatarSlotContext.mobileNavServer
                ? t.ui.stickerEdge
                : raftStickerEdge(t.ui),
          ),
        ],
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            t.size('radius.avatarInner', fallback: 2),
          ),
          child: SizedBox.expand(child: child),
        ),
      );
    }
    if (sticker) {
      final nearest = RaftAvatarSize.nearest(extent);
      return RaftStickerAvatar(
        size: nearest,
        extent: extent == nearest.extent ? null : extent,
        type: agent ? RaftAvatarType.agent : RaftAvatarType.human,
        child: child,
      );
    }
    final inner = BorderRadius.circular(
      t.size('radius.avatarInner', fallback: 0),
    );
    if (clipPadding && base.color != null) {
      child = DecoratedBox(
        decoration: BoxDecoration(color: base.color, borderRadius: inner),
        child: child,
      );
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
        borderRadius: radius,
        border: Border.all(
          color: s.root.borderColor?.resolve(rt) ?? Colors.black,
          width: slot.border,
        ),
      ),
      child: ClipRRect(borderRadius: inner, child: child),
    );
  }
}

enum RaftButtonText { recipe, px11, sm }

class RaftRecipeTextButton extends StatelessWidget {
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
  final RaftButtonRecipeVariant? variant;
  final RaftButtonRecipeSize size;
  final RaftButtonText text;
  final bool bold, expand;
  final double? horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    return RaftInteractive(
      onPressed: onPressed,
      semanticLabel: label,
      expandTouchTarget: false,
      builder: (_, state) {
        final s = RaftButtonRecipe.resolve(
          variant: variant,
          size: size,
          states: RaftRecipeStates({
            if (state.hovered) RaftRecipeStates.hover,
            if (state.pressed) RaftRecipeStates.active,
            if (onPressed == null) RaftRecipeStates.disabled,
            if (t.dark) RaftRecipeStates.dark,
          }),
          tokens: rt,
        ).root;
        final fontSize = switch (text) {
          RaftButtonText.px11 => 11.0,
          RaftButtonText.sm => 14.0,
          RaftButtonText.recipe => s.fontSize ?? 14,
        };
        final style = raftCssText.merge(
          _body(t, size: fontSize, line: fontSize * 1.4286)
              .merge(s.textStyle(rt).copyWith(fontSize: fontSize))
              .copyWith(fontWeight: bold ? FontWeight.w700 : null),
        );
        return ExcludeSemantics(
          child: Opacity(
            opacity: s.opacity ?? 1,
            child: Transform.translate(
              offset: s.translate ?? Offset.zero,
              child: RaftRecipeBox(
                style: s,
                tokens: rt,
                height: s.height,
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding ?? s.padding.left,
                ),
                applyText: false,
                applyOpacity: false,
                applyTransform: false,
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 8,
                  children: [
                    if (glyph != null)
                      RaftIcon(glyph!, size: 14, color: style.color),
                    Flexible(child: _ellipsis(label, style: style)),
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

class RaftPanelSection extends StatelessWidget {
  const RaftPanelSection({
    super.key,
    required this.children,
    this.topBorder = true,
    this.vertical = 16,
    this.horizontal = 20,
    this.gap = 12,
  });

  final List<Widget> children;
  final bool topBorder;
  final double vertical, horizontal, gap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: EdgeInsets.only(
        left: horizontal,
        right: horizontal,
        top: vertical + (topBorder ? 1 : 0),
        bottom: vertical,
      ),
      child: _col(spacing: gap, children),
    );
    return topBorder
        ? RaftCssTopBorder(
            color: raftPanelRuleColor(RaftTokens.of(context)),
            child: content,
          )
        : content;
  }
}

class RaftEditableEyebrow extends StatelessWidget {
  const RaftEditableEyebrow(
    this.label, {
    super.key,
    this.onEdit,
    this.editLabel,
    this.editKey,
  });

  final String label;
  final VoidCallback? onEdit;
  final String? editLabel;
  final Key? editKey;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Flexible(child: RaftSectionEyebrow(label)),
      if (onEdit != null)
        RaftInlineIconButton(
          key: editKey,
          glyph: RaftGlyph.pencil,
          tooltip: editLabel ?? label,
          onPressed: onEdit,
        ),
    ],
  );
}

abstract final class RaftPanelText {
  static TextStyle value(RaftTokens t) =>
      raftCssText.merge(_body(t, color: t.strong));
  static TextStyle profileValue(RaftTokens t) => RaftInfoRow.valueStyle(t);
  static TextStyle bold(RaftTokens t) =>
      value(t).copyWith(fontWeight: FontWeight.w700);
  static TextStyle boldMono(RaftTokens t) =>
      profileMono(t).copyWith(fontWeight: FontWeight.w700);
  static TextStyle profilePlaceholder(RaftTokens t) => profileValue(t).copyWith(
    fontStyle: FontStyle.italic,
    color: t.colors['foreground-placeholder'],
  );
  static TextStyle profileMono(RaftTokens t) =>
      profileValue(t).copyWith(fontFamily: t.monoFont);
  static TextStyle profileLabel(RaftTokens t) => RaftInfoRow.labelStyle(t);
  static TextStyle placeholder(RaftTokens t) =>
      value(t).copyWith(fontStyle: FontStyle.italic, color: t.muted);
  static TextStyle muted(RaftTokens t) => value(t).copyWith(color: t.muted);
  static TextStyle mono(RaftTokens t) =>
      value(t).copyWith(fontFamily: t.monoFont);
  static TextStyle label(RaftTokens t) => caption(t);
  static TextStyle caption(RaftTokens t) =>
      raftCssText.merge(_body(t, size: 12, line: 16, color: t.muted));
  static TextStyle warningCaption(RaftTokens t) => raftCssText.merge(
    _body(
      t,
      size: 12,
      line: 16,
      weight: FontWeight.w700,
      color: t.colors['warning-strong'],
    ),
  );
  static TextStyle monoCaption(RaftTokens t) =>
      raftCssText.merge(_mono(t, color: t.muted));
}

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

  final Widget Function(Widget avatar)? avatarWrap;
  final Widget? statusRow;
  final String name, handle;
  final String? avatarUrl, avatarLabel, youLabel, statusText;
  final bool agent, avatarButton;
  final VoidCallback? onEditName, onAvatar;
  final Color? statusColor;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final handleStyle = raftCssText.merge(
      _mono(t, size: 15, line: 20, color: t.colors['foreground-placeholder']),
    );
    Widget avatar = RaftAvatarSlot(
      name: name,
      agent: agent,
      avatarUrl: avatarUrl,
      slot: RaftAvatarSlotContext.profileHero,
    );
    if (avatarButton) {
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
      final label = raftText(context, avatarLabel ?? 'Change avatar');
      final innerAvatar = avatar;
      avatar = RaftInteractive(
        key: const ValueKey('agent-profile-avatar-trigger'),
        onPressed: onAvatar,
        tooltip: label,
        semanticLabel: label,
        expandTouchTarget: false,
        builder: (_, state) => Stack(
          children: [
            innerAvatar,
            if (state.hovered)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: .4),
                  child: const Center(
                    child: RaftIcon(
                      RaftGlyph.pencil,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            avatar,
            Expanded(
              child: _col(align: CrossAxisAlignment.start, [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: onEditName != null ? 8 : 0,
                  children: [
                    Flexible(
                      child: _ellipsis(name, style: raftPanelTitleStyle(t)),
                    ),
                    if (onEditName != null)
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
                      )
                    else
                      // ignore: raft_lints/off_grid_spacing -- measured Web name-row height (leading-tight line box + pencil), not a spacing step
                      const SizedBox(height: 22.5),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Flexible(child: _ellipsis('@$handle', style: handleStyle)),
                    if (youLabel != null)
                      RaftCssText(youLabel!, maxLines: 1, style: handleStyle),
                  ],
                ),
                if (statusRow != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: statusRow,
                  )
                else if (statusText != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      spacing: 6,
                      children: [
                        RaftActivityDot(color: statusColor ?? raftGray400),
                        Expanded(
                          child: _ellipsis(
                            statusText!,
                            style: raftCssText.merge(
                              _mono(t, size: 14, line: 20, color: t.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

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
      spacing: 8,
      children: [
        RaftAvatarSlot(
          name: name,
          agent: !human,
          avatarUrl: avatarUrl,
          slot: RaftAvatarSlotContext.creatorLink,
        ),
        Flexible(
          child: _ellipsis(name, style: RaftInfoRow.detailsStyleOf(context)),
        ),
        Flexible(
          child: _ellipsis(
            '@$handle',
            style: RaftPanelText.monoCaption(t)
                .copyWith(color: t.ui.foregroundHint),
          ),
        ),
      ],
    );
  }
}

class RaftConnectionValue extends StatelessWidget {
  const RaftConnectionValue({super.key, required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      RaftStatus(presence: online ? RaftPresence.online : RaftPresence.offline),
      Flexible(
        child: RaftCssText(raftText(context, online ? 'Online' : 'Offline')),
      ),
    ],
  );
}

class RaftEnvVarChips extends StatelessWidget {
  const RaftEnvVarChips({super.key, required this.vars});

  final Map<String, String> vars;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = raftCssText.merge(_mono(t, color: t.strong));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in vars.entries)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line),
            ),
            child: RaftCssText.rich(
              TextSpan(
                text: '${e.key}=',
                children: [
                  TextSpan(
                    text: '•' * (e.value.length < 8 ? e.value.length : 8),
                    style: TextStyle(color: t.muted),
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

class RaftKeyValueRow extends StatelessWidget {
  const RaftKeyValueRow({
    super.key,
    required this.label,
    required String this.value,
    this.mono = false,
    this.breakAll = false,
  }) : child = null;

  const RaftKeyValueRow.child({
    super.key,
    required this.label,
    required Widget this.child,
    this.mono = false,
  }) : value = null,
       breakAll = false;

  final String label;
  final String? value;
  final Widget? child;
  final bool mono, breakAll;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = mono
        ? RaftPanelText.profileMono(t)
        : RaftPanelText.profileValue(t);
    return _col(align: CrossAxisAlignment.start, shrink: true, spacing: 4, [
      RaftCssText(label, style: RaftPanelText.profileLabel(t)),
      if (child case final node?)
        DefaultTextStyle.merge(style: style, child: node)
      else
        RaftCssText(
          breakAll ? value!.characters.join('\u200b') : value!,
          style: style,
        ),
    ]);
  }
}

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
  final String? id, badge, actionLabel, inlineDetail, detail;
  final VoidCallback? onBadgeTap, onAction;
  final bool inlineMono, compact, expandable;
  final RaftActivityLinkify? linkify;
  final double detailExtra;
}

class RaftActivityLogView extends StatelessWidget {
  const RaftActivityLogView({
    super.key,
    required this.entries,
    this.onCopy,
    this.newStepsLabel,
    this.semanticLabel,
  });

  final List<RaftActivityLogEntry> entries;
  final VoidCallback? onCopy;
  final String Function(int count)? newStepsLabel;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: RaftTokens.of(context).canvas,
    child: entries.isEmpty
        ? RaftProductEmptyState(
            title: raftText(context, 'No activity yet'),
            description: raftText(
              context,
              'Start the agent to see its activity log.',
            ),
            icon: (_, size, color) =>
                RaftIcon(RaftGlyph.activity, size: size, color: color),
          )
        : RaftFollowNewestList(
            rowKeys: [
              for (var i = 0; i < entries.length; i++)
                entries[i].id ?? 'row-$i',
            ],
            newStepsLabel: newStepsLabel,
            semanticLabel: semanticLabel,
            padding: raftScrollPadding(
              context,
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            itemBuilder: (_, i) => RaftActivityLogRow(
              entries[i],
              first: i == 0,
              last: i == entries.length - 1,
            ),
          ),
  );
}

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
    return onPressed == null
        ? badge
        : RaftInteractive(
            onPressed: onPressed,
            semanticLabel: label,
            builder: (_, _) => badge,
          );
  }
}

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
    final hint = t.ui.foregroundHint;
    final detailStyle = _mono(t, color: hint);
    final detail = e.detail ?? e.inlineDetail;
    final collapsed = e.expandable && !expanded;
    final titleRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: RaftCssText(
            e.title,
            style: _mono(t, size: 13, line: 20, color: t.muted),
          ),
        ),
        if (e.badge != null) ...[
          const SizedBox(width: 6),
          RaftSubagentBadge(label: e.badge!, onPressed: e.onBadgeTap),
        ],
        if (e.expandable) ...[
          const SizedBox(width: 4),
          Transform.rotate(
            angle: expanded ? 1.5708 : 0,
            child: RaftIcon(RaftGlyph.chevronRight, size: 14, color: t.muted),
          ),
        ],
      ],
    );
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: (20 - 9) / 2),
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: e.dot,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: t.ui.stickerInk, width: 1.5),
                boxShadow: [BoxShadow(color: t.canvas, spreadRadius: 2)],
              ),
            ),
          ),
          Expanded(
            child: _col(align: CrossAxisAlignment.start, spacing: 2, [
              e.expandable
                  ? GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => expanded = !expanded),
                      child: titleRow,
                    )
                  : titleRow,
              if (detail != null && detail.isNotEmpty)
                e.linkify == null
                    ? RaftCssText(
                        detail,
                        style: detailStyle,
                        maxLines: collapsed ? 2 : null,
                        overflow: collapsed ? TextOverflow.ellipsis : null,
                      )
                    : RaftCssText.rich(
                        TextSpan(
                          children: e.linkify!(context, detail, detailStyle),
                        ),
                        style: detailStyle,
                        maxLines: collapsed ? 2 : null,
                        overflow: collapsed ? TextOverflow.ellipsis : null,
                      ),
              if (e.actionLabel != null)
                RaftTextLink(
                  label: e.actionLabel!,
                  onPressed: e.onAction,
                  textStyle: detailStyle,
                ),
            ]),
          ),
          RaftCssText(
            e.time.toUpperCase(),
            style: _mono(t, line: 20, color: hint),
          ),
        ],
      ),
    );
    return Stack(
      children: [
        if (!(widget.first && widget.last))
          Positioned(
            left: 4,
            top: widget.first ? 16 : 0,
            bottom: widget.last ? null : 0,
            height: widget.last ? 16 : null,
            width: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: t.ui.lineHairline)),
              ),
            ),
          ),
        body,
      ],
    );
  }
}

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
  final bool loading, stale, initiallyExpanded;
  final String? error;
  final VoidCallback? onRetry;
  final bool? expanded;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<RaftSkillsSection> createState() => _RaftSkillsSectionState();
}

class _RaftSkillsSectionState extends State<RaftSkillsSection> {
  late bool open = widget.expanded ?? widget.initiallyExpanded;

  void _hold(bool value) {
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
    return _col(spacing: 8, [
      RaftSectionHeader(
        label: raftText(context, label),
        icon: RaftIcon(glyph, size: 12),
        count: skills.length,
      ),
      if (skills.isEmpty)
        RaftCssText(raftText(context, empty), style: RaftPanelText.muted(t))
      else
        RaftGapColumn(
          gap: 16,
          children: [
            for (final g in groups.entries)
              _col(spacing: 8, [
                RaftCssText(
                  '${g.key} (${g.value.length})',
                  style: RaftPanelText.mono(t),
                ),
                RaftGapColumn(children: [for (final s in g.value) _card(t, s)]),
              ]),
          ],
        ),
    ]);
  }

  Widget _card(RaftTokens t, RaftSkillItem s) => RaftCard.item(
    child: _col(align: CrossAxisAlignment.start, spacing: 4, [
      Row(
        spacing: 8,
        children: [
          Flexible(
            child: RaftCssText(s.displayName, style: RaftPanelText.bold(t)),
          ),
          if (s.userInvocable)
            RaftRecipeBadge(
              '/${s.name}',
              variant: RaftBadgeRecipeVariant.success,
            ),
        ],
      ),
      if (s.description.isNotEmpty)
        RaftCssText(
          s.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: RaftPanelText.muted(t),
        ),
    ]),
  );

  Widget _staleCaption(BuildContext context, RaftTokens t) {
    final caption = _body(t, size: 12, line: 16, color: t.muted);
    return Container(
      key: const ValueKey('agent-skills-stale'),
      padding: const EdgeInsetsDirectional.only(start: 8),
      decoration: BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: t.ui.lineHairline)),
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
      return RaftLoadError(widget.error!, onRetry: widget.onRetry);
    }
    final total = widget.global.length + widget.workspace.length;
    final staleCaption = widget.stale ? _staleCaption(context, t) : null;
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
          onExpandedChanged: _hold,
          disclosureKey: const ValueKey('agent-skills-disclosure'),
          gap: 16,
          children: [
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
  final String? recurrence, msgRef;
  final VoidCallback? onOpenMessage;
}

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
    final t = RaftTokens.of(context);
    return ColoredBox(
      color: t.panel,
      child: ListView(
        padding: raftScrollPadding(context, const EdgeInsets.all(20)),
        children: [
          if (loading && reminders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RaftCssText(
                raftText(context, 'Loading reminders…'),
                style: raftCssText.merge(
                  RaftTypography.heading(
                    t,
                    size: 12,
                    line: 16,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
              ),
            ),
          if (error != null)
            RaftErrorBanner(
              error!,
              small: true,
              bold: true,
              onRetry: onRetry,
              retryLabel: 'Retry',
            )
          else if (reminders.isEmpty && !loading)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Column(
                spacing: 12,
                children: [
                  RaftIcon(RaftGlyph.bellRing, size: 28, color: t.muted),
                  RaftCssText(
                    raftText(context, 'No reminders'),
                    style: RaftPanelText.bold(t),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < reminders.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _card(t, reminders[i]),
            ],
        ],
      ),
    );
  }

  Widget _chip(
    RaftTokens t, {
    Key? key,
    required Color fill,
    required Color foreground,
    required RaftGlyph glyph,
    required String text,
    bool ellipsis = false,
  }) {
    final style = _mono(t, size: 11, color: foreground);
    final label = ellipsis
        ? _ellipsis(text, style: style)
        : RaftCssText(text, style: style);
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: t.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          RaftIcon(glyph, size: 11, color: foreground),
          ellipsis ? Flexible(child: label) : label,
        ],
      ),
    );
  }

  Widget _card(RaftTokens t, RaftReminderItem r) => RaftCard.item(
    child: _col(align: CrossAxisAlignment.start, [
      RaftCssText(r.title, style: RaftPanelText.bold(t)),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              RaftIcon(RaftGlyph.clock3, size: 12, color: t.muted),
              RaftCssText(
                r.relative,
                style: raftCssText.merge(
                  RaftTypography.heading(
                    t,
                    size: 12,
                    line: 16,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ),
            ],
          ),
          RaftCssText(r.dateTime, style: RaftPanelText.monoCaption(t)),
          if (r.recurrence != null && r.recurrence!.isNotEmpty)
            _chip(
              t,
              fill: t.accentSoft,
              foreground: t.strong,
              glyph: RaftGlyph.repeat,
              text: r.recurrence!,
            ),
        ],
      ),
      if (r.msgRef != null && r.msgRef!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Align(alignment: Alignment.centerLeft, child: _msgRef(t, r)),
        ),
    ]),
  );

  Widget _msgRef(RaftTokens t, RaftReminderItem r) {
    final link = r.onOpenMessage != null;
    final chip = _chip(
      t,
      key: const ValueKey('reminder-msg-ref'),
      fill: t.panel,
      foreground: link ? t.strong : t.muted,
      glyph: RaftGlyph.link2,
      text: r.msgRef!,
      ellipsis: true,
    );
    return link
        ? RaftProfileLink(onPressed: r.onOpenMessage!, child: chip)
        : chip;
  }
}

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
  final bool directory, open, bold, hidden, loading, hint, selected;
  final String? symlinkLabel;
  final VoidCallback? onTap;
}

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

  static const treeMinWidth = 160.0, treeMaxWidth = 600.0;

  final bool errorFinal, showPath, loading, showHidden;
  final double treeWidth;
  final ValueChanged<double>? onTreeWidthChanged;
  final String treeResizeLabel, path;
  final Widget? preview;
  final List<RaftWorkspaceNode> nodes;
  final String? error;
  final VoidCallback? onCopyPath, onToggleHidden, onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final seam = BorderSide(color: t.ui.lineSeam);
    final hint = t.ui.foregroundHint;
    final wide = MediaQuery.sizeOf(context).width >= 768;

    Widget headerAction(
      RaftGlyph glyph,
      String tooltip,
      VoidCallback? onPressed, {
      Color? color,
    }) => SizedBox.square(
      dimension: 32,
      child: Center(
        child: RaftInlineIconButton(
          glyph: glyph,
          size: 16,
          color: color,
          tooltip: raftText(context, tooltip),
          onPressed: onPressed,
        ),
      ),
    );

    final pathBar = errorFinal || !showPath
        ? const SizedBox.shrink()
        : _seamBar(
            t,
            height: 37,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              spacing: 8,
              children: [
                Flexible(
                  child: _ellipsis(path, style: _mono(t, color: t.muted)),
                ),
                RaftInlineIconButton(
                  glyph: RaftGlyph.copy,
                  tooltip: raftText(context, 'Copy Path'),
                  onPressed: onCopyPath,
                ),
              ],
            ),
          );

    Widget message(String text) => SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: RaftCssText(
          raftText(context, text),
          textAlign: TextAlign.center,
          style: _body(t, color: hint),
        ),
      ),
    );

    final treePane = _col([
      _seamBar(
        t,
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        child: Row(
          spacing: 4,
          children: [
            Expanded(
              child: Text(
                raftText(context, 'Workspace'),
                style: t.sectionEyebrow(),
              ),
            ),
            headerAction(
              showHidden ? RaftGlyph.eye : RaftGlyph.eyeOff,
              'Hidden Files',
              onToggleHidden,
              color: showHidden ? t.ink : null,
            ),
            headerAction(
              RaftGlyph.refreshCw,
              'Refresh',
              onRefresh,
              color: t.muted,
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          padding: raftScrollPadding(
            context,
            const EdgeInsets.symmetric(vertical: 4),
          ),
          children: loading && nodes.isEmpty
              ? [message('Loading...')]
              : error != null
              ? [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    child: Column(
                      spacing: 6,
                      children: [
                        RaftIcon(
                          RaftGlyph.triangleAlert,
                          size: 20,
                          color: t.colors['warning-strong'] ?? t.strong,
                        ),
                        RaftCssText(
                          raftText(context, error!),
                          textAlign: TextAlign.center,
                          style: _mono(t, size: 14, line: 20, color: t.muted),
                        ),
                        if (!errorFinal)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: RaftRecipeButton(
                              label: raftText(context, 'Retry'),
                              variant: RaftButtonRecipeVariant.outline,
                              size: RaftButtonRecipeSize.sm,
                              onPressed: onRefresh,
                            ),
                          ),
                      ],
                    ),
                  ),
                ]
              : nodes.isEmpty
              ? [message('No files yet')]
              : [for (final n in nodes) _node(context, t, n)],
        ),
      ),
    ]);

    final Widget body;
    if (!wide && preview != null) {
      body = preview!;
    } else if (!wide) {
      body = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border(right: seam)),
        child: treePane,
      );
    } else {
      body = RaftSplitPane(
        width: treeWidth,
        minWidth: treeMinWidth,
        maxWidth: treeMaxWidth,
        onWidthChanged: onTreeWidthChanged,
        resizeLabel: treeResizeLabel,
        start: DecoratedBox(
          decoration: BoxDecoration(
            color: t.canvas,
            border: Border(right: seam),
          ),
          child: treePane,
        ),
        end:
            preview ??
            RaftProductEmptyState(
              title: raftText(context, 'Select a file to view'),
              icon: (_, size, color) =>
                  RaftIcon(RaftGlyph.file, size: size, color: color),
            ),
      );
    }

    return ColoredBox(
      color: t.canvas,
      child: _col([pathBar, Expanded(child: body)]),
    );
  }

  Widget _node(BuildContext context, RaftTokens t, RaftWorkspaceNode n) {
    final dim = t.ui.foregroundHint;
    if (n.loading || n.hint) {
      final style = _body(t, size: 12, line: 16, color: dim);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          n.hint && n.depth < 0 ? 8 : n.depth * 16 + 22,
          4,
          n.hint ? 8 : 0,
          4,
        ),
        child: n.loading
            ? Row(
                spacing: 6,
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
                  RaftCssText(raftText(context, 'Loading...'), style: style),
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
    final row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: linkLabel == null ? n.onTap : null,
      child: Container(
        color: n.selected ? t.colors['info-soft'] : null,
        padding: EdgeInsets.fromLTRB(
          n.depth * 16 + (n.directory ? 8 : 22),
          4,
          8,
          4,
        ),
        child: Row(
          spacing: 4,
          children: [
            if (n.directory) ...[
              Transform.rotate(
                angle: n.open ? 1.5708 : 0,
                child: RaftIcon(RaftGlyph.chevronRight, size: 14, color: dim),
              ),
              RaftIcon(
                n.open ? RaftGlyph.folderOpen : RaftGlyph.folderClosed,
                size: 14,
                color: t.muted,
              ),
            ] else
              RaftIcon(
                linkLabel != null ? RaftGlyph.fileSymlink : RaftGlyph.fileText,
                size: 14,
                color: linkLabel != null ? dim : t.muted,
              ),
            Expanded(
              child: _ellipsis(
                n.name,
                style: raftCssText.merge(
                  _mono(
                    t,
                    size: 13,
                    line: 20,
                    color: n.hidden ? dim : t.strong,
                    weight: weight,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return linkLabel == null
        ? row
        : Semantics(
            container: true,
            label: '${n.name}, $linkLabel',
            excludeSemantics: true,
            child: RaftTooltip(message: linkLabel, child: row),
          );
  }
}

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
  final bool loading, embedded, binary;
  final String? error, sizeLabel, modifiedLabel;
  final Uint8List? imageBytes;

  @override
  State<RaftWorkspaceFilePreview> createState() =>
      _RaftWorkspaceFilePreviewState();
}

class _RaftWorkspaceFilePreviewState extends State<RaftWorkspaceFilePreview> {
  bool preview = true;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (widget.loading) {
      return Center(
        child: RaftCssText(
          raftText(context, 'Loading...'),
          style: _body(t, color: t.ui.foregroundHint),
        ),
      );
    }
    if (widget.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Semantics(
            liveRegion: true,
            child: RaftCssText(
              raftText(context, widget.error!),
              textAlign: TextAlign.center,
              style: _body(t, color: t.muted),
            ),
          ),
        ),
      );
    }
    final markdown = widget.path.endsWith('.md');
    final mono = _mono(t, size: 13, line: 20, color: t.strong);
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
          style: _mono(
            t,
            size: 14,
            line: 20,
            color: t.colors['foreground-placeholder'],
          ),
        ),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: markdown && preview
            ? RaftMessageBody(
                key: const ValueKey('workspace-file-markdown'),
                content: widget.content,
                documentMode: true,
              )
            : SelectableText(widget.content, style: mono),
      );
    }
    final meta = [
      for (final text in [widget.sizeLabel, widget.modifiedLabel])
        if (text != null && text.isNotEmpty) text,
    ];
    return _col([
      _seamBar(
        t,
        color: t.canvas,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 8,
          children: [
            if (widget.onBack != null)
              RaftInlineIconButton(
                glyph: RaftGlyph.arrowLeft,
                size: 16,
                tooltip: raftText(context, 'Back'),
                onPressed: widget.onBack,
              ),
            Expanded(child: _ellipsis(widget.path, style: mono)),
            if (markdown)
              RaftSegmentedControl<bool>(
                key: const ValueKey('workspace-file-view-mode'),
                label: raftText(context, 'Workspace file view mode'),
                value: preview,
                onChanged: (value) => setState(() => preview = value),
                items: [
                  RaftSegmentedOption(
                    value: true,
                    label: raftText(context, 'Preview'),
                    itemKey: const ValueKey('workspace-file-view-preview'),
                  ),
                  RaftSegmentedOption(
                    value: false,
                    label: raftText(context, 'Raw'),
                    itemKey: const ValueKey('workspace-file-view-raw'),
                  ),
                ],
              ),
          ],
        ),
      ),
      Expanded(child: body),
      if (widget.sizeLabel != null || widget.modifiedLabel != null)
        _seamBar(
          t,
          top: true,
          color: t.canvas,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              for (final text in meta)
                RaftCssText(text, style: _mono(t, color: t.ui.foregroundHint)),
            ],
          ),
        ),
    ]);
  }
}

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
  Widget build(BuildContext context) => ColoredBox(
    color: RaftTokens.of(context).panel,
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
  Widget build(BuildContext context) => _col(spacing: 4, [
    RaftSectionHeader(label: label, action: action, count: count),
    RaftCssText(
      description,
      style: RaftPanelText.caption(RaftTokens.of(context)),
    ),
  ]);
}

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
  final List<Widget> details, actions;
  final List<String> chips;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftCard.item(
      onTap: onTap,
      child: _col(spacing: 8, [
        Row(
          children: [
            Expanded(
              child: _col(align: CrossAxisAlignment.start, [
                RaftCssText(
                  title,
                  style: RaftTypography.heading(t, weight: FontWeight.w700),
                ),
                if (subtitle != null)
                  RaftCssText(subtitle!, style: RaftPanelText.caption(t)),
              ]),
            ),
            ?badge,
          ],
        ),
        ...details,
        if (chips.isNotEmpty)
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
        if (actions.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: actions),
      ]),
    );
  }
}

class RaftButtonWrap extends StatelessWidget {
  const RaftButtonWrap({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 6, runSpacing: 6, children: children);
}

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
  final bool baseline, shrinkWrap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
    crossAxisAlignment: baseline
        ? CrossAxisAlignment.baseline
        : CrossAxisAlignment.center,
    textBaseline: baseline ? TextBaseline.alphabetic : null,
    spacing: gap,
    children: children,
  );
}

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
          border: Border(bottom: BorderSide(color: t.line)),
        ),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: _ellipsis(
                raftText(context, message),
                style: RaftTypography.heading(
                  t,
                  size: 14,
                  line: 20,
                  weight: FontWeight.w700,
                  color: t.strong,
                ),
              ),
            ),
            if (onDismiss != null)
              RaftInlineIconButton(
                glyph: RaftGlyph.x,
                size: 14,
                tooltip: raftText(context, 'Dismiss'),
                onPressed: onDismiss,
              ),
          ],
        ),
      ),
    );
  }
}

class RaftPanelMessage extends StatelessWidget {
  const RaftPanelMessage(this.message, {super.key, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        RaftCssText(message, style: RaftPanelText.mono(RaftTokens.of(context))),
        ?action,
      ],
    ),
  );
}

class RaftGapColumn extends StatelessWidget {
  const RaftGapColumn({super.key, required this.children, this.gap = 8});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => _col(spacing: gap, children);
}

class RaftEnvVarsBlock extends StatelessWidget {
  const RaftEnvVarsBlock({super.key, required this.vars});

  final Map<String, String> vars;

  @override
  Widget build(BuildContext context) =>
      _col(align: CrossAxisAlignment.start, spacing: 4, [
        RaftSectionEyebrow(raftText(context, 'Environment variables')),
        RaftEnvVarChips(vars: vars),
      ]);
}

class RaftDescriptionBlock extends StatelessWidget {
  const RaftDescriptionBlock({
    super.key,
    required this.text,
    this.onEdit,
    this.editKey,
    this.selectable = true,
  });

  final String text;
  final VoidCallback? onEdit;
  final Key? editKey;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final body = text.isEmpty
        ? RaftCssText(
            raftText(context, 'No description'),
            style: RaftPanelText.profilePlaceholder(t),
          )
        : RaftCssText(text, style: RaftPanelText.profileValue(t));
    return _col(align: CrossAxisAlignment.start, spacing: 4, [
      RaftEditableEyebrow(
        raftText(context, 'Description'),
        onEdit: onEdit,
        editKey: editKey,
        editLabel: raftText(context, 'Edit Description'),
      ),
      if (text.isNotEmpty && selectable)
        RaftSelectionArea(child: body)
      else
        body,
    ]);
  }
}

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
  final VoidCallback? onEdit, onHelp;
  final Key? editKey, helpKey;
  final Widget? editor;

  @override
  Widget build(BuildContext context) => _col(spacing: 4, [
    Row(
      spacing: 8,
      children: [
        RaftCssText(
          label,
          style: RaftPanelText.profileLabel(RaftTokens.of(context)),
        ),
        RaftInlineIconButton(
          key: helpKey,
          glyph: RaftGlyph.circleHelp,
          tooltip: raftText(context, 'Human roles'),
          onPressed: onHelp,
        ),
        if (onEdit != null && editor == null)
          RaftInlineIconButton(
            key: editKey,
            glyph: RaftGlyph.pencil,
            tooltip: raftText(context, 'Edit Role'),
            onPressed: onEdit,
          ),
      ],
    ),
    editor ?? RaftInlineBadge(badge: badge, bodyLine: true),
  ]);
}

class RaftOverflowMenuButton extends StatefulWidget {
  const RaftOverflowMenuButton({
    super.key,
    required this.entries,
    required this.tooltip,
  });

  final List<RaftMenuEntry> entries;
  final String tooltip;

  @override
  State<RaftOverflowMenuButton> createState() => _RaftOverflowMenuButtonState();
}

class _RaftOverflowMenuButtonState extends State<RaftOverflowMenuButton> {
  final menu = OverlayPortalController();
  final anchor = LayerLink();
  final popupAnchor = GlobalKey();
  final triggerFocus = FocusNode();
  bool keyboardOpened = false;

  void close() {
    if (!menu.isShowing) return;
    setState(menu.hide);
    triggerFocus.requestFocus();
  }

  void toggle({bool keyboard = false}) {
    if (menu.isShowing) {
      close();
    } else {
      keyboardOpened = keyboard;
      setState(menu.show);
    }
  }

  @override
  void dispose() {
    triggerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: menu,
    overlayChildBuilder: raftBackDismissed(
      close,
      (_) => RaftAnchoredPopup(
        anchorKey: popupAnchor,
        alignRight: true,
        movement: Scrollable.maybeOf(context)?.position,
        child: TapRegion(
          groupId: anchor,
          child: FocusScope(
            autofocus: true,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): close,
              },
              child: Focus(
                autofocus: !keyboardOpened,
                child: RaftMenuPanel(
                  onDismiss: close,
                  children: [
                    for (final (i, e) in widget.entries.indexed)
                      RaftMenuItem(
                        autofocus: keyboardOpened && i == 0,
                        label: e.label ?? '',
                        glyph: e.glyph,
                        leading: e.leading,
                        onPressed: () {
                          close();
                          e.onPressed?.call();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    child: TapRegion(
      groupId: anchor,
      enabled: menu.isShowing,
      consumeOutsideTaps: true,
      onTapOutside: (_) => close(),
      child: RaftHoverRegion(
        onEnter: (_) {
          if (menu.isShowing) setState(() {});
        },
        onExit: (_) {
          if (menu.isShowing) setState(() {});
        },
        child: RaftPanelIconButton(
          anchorLink: anchor,
          anchorKey: popupAnchor,
          focusNode: triggerFocus,
          glyph: RaftGlyph.ellipsisVertical,
          tooltip: widget.tooltip,
          onPressed: toggle,
          onKeyboardActivate: () => toggle(keyboard: true),
        ),
      ),
    ),
  );
}

class RaftPanelHeaderMutedTile extends StatelessWidget {
  const RaftPanelHeaderMutedTile({super.key, required this.icon});

  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.ui.fillMuted,
        borderRadius: BorderRadius.circular(6),
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: 18, color: t.colors['foreground-icon']),
        child: icon,
      ),
    );
  }
}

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
    return _col(align: CrossAxisAlignment.start, [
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
        spacing: 6,
        children: [
          RaftRecipeTextButton(
            key: saveKey,
            label: saveLabel,
            variant: RaftButtonRecipeVariant.accent,
            horizontalPadding: 8,
            onPressed: canSave ? onSave : null,
          ),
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
              color: t.product.brutalOrange,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
    ]);
  }
}
