import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

import 'agent_create_form.dart' show RaftAgentInlineText;
import 'banner_action_slot.dart';
import 'banner_recipe.dart';
import 'hover_region.dart';
import 'icons.dart';
import 'localization.dart';
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;
import 'raft/ui_tokens.dart' show raftChromeBlend;
import 'raft_underline.dart';
import 'recipe_surface.dart';
import 'recipes/banner.g.dart';
import 'recipes/recipe_runtime.dart' show RaftSlotStyle, RaftTokenResolver;
import 'space.dart';
import 'surface_background_scope.dart';
import 'theme.dart';

export 'recipes/banner.g.dart'
    show RaftBannerRecipeStatus, RaftBannerRecipeSize;

class RaftBanner extends StatelessWidget {
  const RaftBanner({
    super.key,
    this.description = '',
    this.live = true,
    this.descriptionBuilder,
    this.title,
    this.titleBuilder,
    this.status = RaftBannerRecipeStatus.warning,
    this.size = RaftBannerRecipeSize.md,
    this.strongPrefix,
    this.leading,
    this.descriptionWeight,
    this.titleGap,
    this.glyph,
    this.action,
    this.actions,
    this.centerAction = false,
    this.descriptionTail,
    this.descriptionTailWeight,
    this.textAlign,
    this.footer,
    this.linkAction,
    this.linkSeparator = ' ',
    this.backgroundColor,
    this.foregroundColor,
    this.actionForeground,
    this.onClose,
    this.closeLabel,
  }) : assert(action == null || actions == null);

  final ({String? label, VoidCallback? onPressed})? linkAction;
  final VoidCallback? onClose;
  final String? closeLabel;
  final String linkSeparator;
  final Color? backgroundColor, foregroundColor, actionForeground;
  final ({String label, VoidCallback onPressed})? descriptionTail;
  final FontWeight? descriptionTailWeight;
  final TextAlign? textAlign;
  final RaftGlyph? glyph;
  final Widget Function(TextStyle style)? descriptionBuilder;
  final Widget? footer;
  final Widget? action;
  final List<Widget>? actions;
  final Widget Function(TextStyle style)? titleBuilder;
  final bool centerAction;
  final double? titleGap;
  final Widget? leading;
  final FontWeight? descriptionWeight;
  final String? strongPrefix;
  final String description;
  final bool live;
  final String? title;
  final RaftBannerRecipeStatus status;
  final RaftBannerRecipeSize size;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final hasTitle = title != null || titleBuilder != null;
    final hasDescription =
        descriptionBuilder != null ||
        description.isNotEmpty ||
        linkAction != null ||
        descriptionTail != null;
    final hasAction = action != null || (actions?.isNotEmpty ?? false);
    final source = RaftBannerRecipe.resolve(
      status: status,
      size: size,
      states: t.recipeStates(
        extra: {
          'group/banner:data-size=${size.css}',
          'group/banner:data-status=${status.css}',
          if (glyph != null) 'has:>svg',
          if (hasAction) 'has:>data-slot=banner-action',
          if (hasTitle && hasDescription)
            'has:>data-slot=banner-description+has:>data-slot=banner-title',
        },
      ),
      tokens: tokens,
    );
    final recipe = raftBannerSlots(
      t,
      source,
      size,
      status,
      hasButton: hasAction || onClose != null,
    );
    final below = !centerAction;
    final trailing = below || !hasAction
        ? null
        : actions == null
        ? action
        : Wrap(
            spacing: recipe.action.columnGap ?? RaftSpace.x2,
            runSpacing: recipe.action.rowGap ?? RaftSpace.x2,
            children: actions!,
          );
    final base = recipe.root.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final descStyle = recipe.description.text(tokens, base: base);
    final fill =
        backgroundColor ??
        recipe.root.backgroundColor?.resolve(tokens, currentColor: base.color);
    final surface = RaftSurfaceBackgroundScope.of(context);
    final background =
        fill != null && fill.a < 1 && surface != null && surface.a == 1
        ? raftChromeBlend(fill, surface)
        : backgroundColor;
    final role = !live
        ? null
        : status != RaftBannerRecipeStatus.destructive
        ? SemanticsRole.status
        : SemanticsRole.alert;
    final descriptionWidgets = <Widget>[
      if (!hasDescription)
        const SizedBox.shrink()
      else if (descriptionBuilder != null)
        descriptionBuilder!(descStyle)
      else if (strongPrefix != null && description.startsWith(strongPrefix!))
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: strongPrefix,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: description.substring(strongPrefix!.length)),
            ],
          ),
          style: descStyle,
        )
      else if (linkAction != null)
        _linkDescription(recipe, tokens, descStyle)
      else if (descriptionTail != null)
        _tailedDescription(context, descStyle)
      else
        Text(
          raftText(context, description),
          textAlign: textAlign,
          style: descStyle,
        ),
    ];
    final titleIsText = hasTitle && !hasDescription && below && hasAction;
    final titleStyle = recipe.title
        .text(tokens, base: base)
        .copyWith(color: foregroundColor);
    final Widget? titleWidget = !hasTitle
        ? null
        : Padding(
            padding: recipe.title.margin.copyWith(
              bottom: hasDescription
                  ? titleGap ?? recipe.root.rowGap ?? recipe.title.margin.bottom
                  : 0,
            ),
            child:
                titleBuilder?.call(titleStyle) ??
                Text(raftText(context, title!), style: titleStyle),
          );
    Widget box(bool wide) => RaftRecipeBox(
      style: recipe.root,
      tokens: tokens,
      decorationOverride: background == null
          ? null
          : (d) => d.copyWith(color: background),
      child: _withLeading(
        context,
        t,
        recipe,
        trailing,
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasTitle && !titleIsText) titleWidget!,
            if (below && hasAction)
              RaftBannerBody(
                besideAllowed: wide && footer == null,
                gap: recipe.root.columnGap ?? 8,
                belowGap: recipe.action.margin.top,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: titleIsText
                        ? [titleWidget!, ?footer]
                        : [...descriptionWidgets, ?footer],
                  ),
                  RaftBannerActionSlot(
                    style: recipe.action,
                    inline: true,
                    children: actions ?? [action!],
                  ),
                ],
              )
            else ...[
              ...descriptionWidgets,
              ?footer,
            ],
          ],
        ),
      ),
    );
    final Widget content;
    if (!(below && hasAction)) {
      content = box(false);
    } else {
      // `@min-[452px]` container query measures the root's content box.
      final inset = recipe.root.padding.horizontal;
      content = LayoutBuilder(
        builder: (context, c) => box(c.maxWidth - inset >= 452),
      );
    }
    return Semantics(role: role, child: content);
  }

  Widget _linkDescription(
    RaftBannerRecipeStyle recipe,
    RaftTokenResolver tokens,
    TextStyle text,
  ) {
    final color = foregroundColor ?? text.color;
    return RaftAgentInlineText(
      description,
      action: linkAction!.label,
      actionSeparator: linkSeparator,
      onAction: linkAction!.onPressed,
      style: text.copyWith(color: color),
      actionForeground:
          actionForeground ??
          recipe.description
              .target('& button')
              ?.color
              ?.resolve(tokens, currentColor: color),
    );
  }

  Widget _tailedDescription(BuildContext context, TextStyle style) {
    final tail = descriptionTail!;
    return Text.rich(
      TextSpan(
        text: raftText(context, description),
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: RaftHoverRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: tail.onPressed,
                  child: RaftUnderlinedText(
                    raftText(context, tail.label),
                    style: style.copyWith(fontWeight: descriptionTailWeight),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      textAlign: textAlign,
      style: style,
      // Keep baseline-aligned inline-block link within CSS line-height.
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    );
  }

  Widget _withLeading(
    BuildContext context,
    RaftTokens t,
    RaftBannerRecipeStyle recipe,
    Widget? action,
    Widget content,
  ) {
    final close = _close(context, t);
    final gap = recipe.root.columnGap ?? 8;
    if (glyph == null && action == null && close == null) {
      return leading == null
          ? content
          : Row(
              children: [
                leading!,
                SizedBox(width: gap),
                Expanded(child: content),
              ],
            );
    }
    final svg = recipe.root.target('& > svg');
    final stacked = title != null || titleBuilder != null;
    final brutal = recipe.root.borderWidth.top > 0;
    return LayoutBuilder(
      builder: (context, box) {
        final below = action != null && box.maxWidth <= 384;
        final main = _rowOf(
          t,
          stacked,
          gap,
          svg,
          content,
          below ? null : action,
          close,
        );
        if (!below) return main;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            main,
            Padding(
              padding: EdgeInsets.only(top: brutal ? 8 : 4),
              child: Align(alignment: Alignment.centerRight, child: action),
            ),
          ],
        );
      },
    );
  }

  Widget _rowOf(
    RaftTokens t,
    bool stacked,
    double gap,
    RaftSlotStyle? svg,
    Widget content,
    Widget? action,
    Widget? close,
  ) {
    if (centerAction && action != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: _rowOf(t, stacked, gap, svg, content, null, close)),
          SizedBox(width: gap),
          action,
        ],
      );
    }
    final glyphSize = size == RaftBannerRecipeSize.md
        ? t.size('size.bannerGlyph', fallback: 16)
        : svg?.width ?? 16;
    return Row(
      crossAxisAlignment: stacked || !centerAction
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (glyph != null) ...[
          Padding(
            // `[&>svg]:mt-[calc((1lh-<size>)/2)]`: centre glyph on first text line.
            padding: EdgeInsets.only(
              top: !centerAction
                  ? math.max(
                      0,
                      (t.typeSlot('callout').lineHeight - glyphSize) / 2,
                    )
                  : 0,
            ),
            child: RaftIcon(glyph!, size: glyphSize, color: t.ink),
          ),
          SizedBox(width: gap),
        ],
        Expanded(child: content),
        if (action != null) ...[SizedBox(width: gap), action],
        if (close != null) ...[SizedBox(width: gap), close],
      ],
    );
  }

  Widget? _close(BuildContext context, RaftTokens t) {
    if (onClose == null) return null;
    final label = raftText(context, closeLabel ?? 'Dismiss');
    final button = t.desktop ? 34.0 : 32.0;
    return RaftOverhang(
      width: button - (button - 18) / 2,
      height: t.typeSlot('callout').lineHeight,
      child: RaftButton(
        key: const ValueKey('banner-close'),
        label: '',
        glyph: RaftGlyph.x,
        uiVariant: RaftButtonVariant.ghost,
        uiSize: RaftButtonSize.iconMd,
        tooltip: label,
        semanticLabel: label,
        onPressed: onClose,
      ),
    );
  }
}

class RaftHistoryLimitBanner extends StatelessWidget {
  const RaftHistoryLimitBanner({
    super.key,
    required this.message,
    this.linkLabel,
    this.onLink,
    this.inset = false,
  });

  final String message;
  final String? linkLabel;
  final VoidCallback? onLink;
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final banner = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: RaftBanner(
            key: const ValueKey('history-limit-banner'),
            size: RaftBannerRecipeSize.sm,
            textAlign: TextAlign.center,
            description: message,
            descriptionTail: linkLabel == null
                ? null
                : (label: linkLabel!, onPressed: onLink ?? () {}),
          ),
        ),
      ),
    );
    return inset
        ? Padding(padding: const EdgeInsets.all(16), child: banner)
        : banner;
  }
}
