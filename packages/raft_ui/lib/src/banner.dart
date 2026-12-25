import 'tap_slop.dart' show RaftTapTarget;
import 'agent_create_form.dart' show RaftAgentInlineText;
import 'hover_region.dart';
import 'banner_recipe.dart';
import 'banner_action_slot.dart';
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;

import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

import 'raft_underline.dart';
import 'icons.dart';
import 'localization.dart';
import 'recipe_surface.dart';
import 'recipes/banner.g.dart';
import 'recipes/recipe_runtime.dart' show RaftSlotStyle, RaftTokenResolver;
import 'theme.dart';
import 'space.dart';
import 'surface_background_scope.dart';

export 'recipes/banner.g.dart'
    show RaftBannerRecipeStatus, RaftBannerRecipeSize;

/// Product ui/Banner.tsx composition: BannerDescription keeps its own font
/// weight even when the caller makes the root bold. Geometry and colors come
/// from the generated public Banner recipe, including the real density axis.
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
    this.browserFillBlend = false,
    this.foregroundColor,
    this.actionForeground,
    this.onClose,
    this.closeLabel,
  }) : assert(action == null || actions == null);

  /// The description as CSS text (even leading) that may end in a link action
  /// (`Button variant="link" size="inline"`: a word in the line that happens to
  /// be clickable), set after the text in the link button's weight and colour.
  /// A null `label` is no link; a null `onPressed` shows it disabled.
  final ({String? label, VoidCallback? onPressed})? linkAction;

  /// raft-ui `BannerClose`: the frameless x of a banner that has no button, at
  /// the end of the first line (Web `AppBanner` `onClose` + `closeLabel`).
  /// raft-ui warns when a banner has both this and an action. [closeLabel]
  /// names it for the tooltip and assistive technology (default "Dismiss").
  /// Raft look only.
  final VoidCallback? onClose;
  final String? closeLabel;

  /// Text between the description and its inline link.
  final String linkSeparator;

  /// Call-site `bg-*` / `text-*` classes on the Banner (a dark-only warning
  /// tint, say); null keeps the recipe. [actionForeground] colours the
  /// [linkAction].
  final Color? backgroundColor, foregroundColor, actionForeground;
  final bool browserFillBlend;

  /// An inline underlined link after the description copy, 4px (`ml-1`) from
  /// it: Web HistoryLimitBanner's `<button className="ml-1 underline">`.
  final ({String label, VoidCallback onPressed})? descriptionTail;

  /// Callsite `font-bold` on the tail link (ChatPanel's billing links).
  final FontWeight? descriptionTailWeight;

  /// Web `text-center` on the Banner root.
  final TextAlign? textAlign;

  /// ui/Banner.tsx `withIcon` / `icon`: the leading `svg` grid cell
  /// (`[&>svg]` size and intent colour from the recipe).
  final RaftGlyph? glyph;

  /// Rich body replacing the [description] text (Web `Banner` children that
  /// are not a plain string, e.g. a `<p>` with a `<strong>` plus a checkbox
  /// row). Receives the recipe description text style.
  final Widget Function(TextStyle style)? descriptionBuilder;

  /// Extra body content after the description (a button row).
  final Widget? footer;

  /// `actions` -> `BannerAction` (trailing grid cell, `gap-x` from the
  /// recipe).
  final Widget? action;

  /// Multiple children of the public BannerAction slot. Its layout and gaps
  /// belong to the Banner recipe, rather than to a caller-built button row.
  final List<Widget>? actions;

  /// Rich BannerTitle content, such as a translated heading containing a
  /// monospace channel name. Receives the same recipe style as [title].
  final Widget Function(TextStyle style)? titleBuilder;

  /// Web `[&>div:last-child]:self-center`: center the action against the whole
  /// icon/body group while keeping the leading glyph aligned with its title.
  final bool centerAction;

  /// Measured space between title and description where the Web grid adds
  /// it (MachineDetailPanel disk-low banner: 4px); null keeps the recipe.
  final double? titleGap;

  /// Icon / Status node before the copy (Web Banner `icon`, `gap-x-2`).
  final Widget? leading;

  /// Callsite weight of the description content (e.g. a `font-bold` span).
  final FontWeight? descriptionWeight;

  /// Leading part of [description] rendered `<strong>` (rich catalog copy).
  final String? strongPrefix;
  final String description;

  /// False makes a dialog explanation static rather than a live alert.
  final bool live;
  final String? title;
  final RaftBannerRecipeStatus status;
  final RaftBannerRecipeSize size;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final raft = t.option('banner.style', or: 'recipe') == 'raft';
    final hasTitle = title != null || titleBuilder != null;
    // Web's adapter does not mount BannerDescription for an empty body.
    final hasDescription =
        !raft ||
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
    final surface = RaftSurfaceBackgroundScope.of(context);
    final recipe = raftBannerSlots(
      t,
      source,
      size,
      status,
      hasButton: hasAction || (raft && onClose != null),
      surface: surface,
      browserFillBlend: browserFillBlend,
    );
    // raft-ui 0.7 `banner`: `BannerAction` is `col-start-(--banner-text-col)
    // mt-2 flex flex-wrap gap-2`, a row under the copy; the description keeps
    // its own `font-normal` whatever the caller put on the root.
    // A caller that centres its action (`centerAction`) keeps it in the trailing cell.
    final below = raft && !centerAction;
    final trailing = below || !hasAction
        ? null
        : actions == null
        ? action
        : Wrap(
            spacing: recipe.action.columnGap ?? RaftSpace.x2,
            runSpacing: recipe.action.rowGap ?? RaftSpace.x2,
            children: actions!,
          );
    final weight = raft ? null : descriptionWeight;
    final base = recipe.root.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final fill =
        backgroundColor ??
        recipe.root.backgroundColor?.resolve(tokens, currentColor: base.color);
    final background =
        raft && fill != null && fill.a < 1 && surface != null && surface.a == 1
        ? raftBannerFill(fill, surface, browserBlend: browserFillBlend)
        : backgroundColor;
    // raft-ui `Banner`: `role = destructive ? "alert" : "status"`.
    final role = !live
        ? null
        : raft && status != RaftBannerRecipeStatus.destructive
        ? SemanticsRole.status
        : SemanticsRole.alert;
    final descriptionWidgets = <Widget>[
      if (!hasDescription)
        const SizedBox.shrink()
      else if (descriptionBuilder != null)
        descriptionBuilder!(recipe.description.text(tokens, base: base))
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
          style: recipe.description.text(tokens, base: base),
        )
      else if (linkAction != null)
        _linkDescription(context, recipe, tokens, base)
      else if (descriptionTail != null)
        _TailedDescription(
          text: raftText(context, description),
          tail: descriptionTail!,
          tailWeight: descriptionTailWeight,
          style: recipe.description
              .text(tokens, base: base)
              .copyWith(fontWeight: weight),
          textAlign: textAlign,
        )
      else
        Text(
          raftText(context, description),
          textAlign: textAlign,
          style: recipe.description
              .text(tokens, base: base)
              .copyWith(fontWeight: weight),
        ),
    ];
    // raft-ui: with no description the title is the text the action sits by.
    final titleIsText = hasTitle && !hasDescription && below && hasAction;
    final Widget? titleWidget = !hasTitle
        ? null
        : Padding(
            // Current Banner uses the generated root's gap-y-0.
            // Callers with an explicit Web margin retain their override.
            padding: recipe.title.margin.copyWith(
              bottom: hasDescription
                  ? titleGap ??
                        (raft
                            ? recipe.root.rowGap ?? recipe.title.margin.bottom
                            : 4)
                  : 0,
            ),
            child:
                titleBuilder?.call(
                  recipe.title
                      .text(tokens, base: base)
                      .copyWith(color: foregroundColor),
                ) ??
                Text(
                  raftText(context, title!),
                  style: recipe.title
                      .text(tokens, base: base)
                      .copyWith(color: foregroundColor),
                ),
          );
    Widget box(bool wide) => RaftBannerOverhangHost(
      child: RaftRecipeBox(
        declareSurface: true,
        style: recipe.root,
        tokens: tokens,
        decorationOverride: background == null
            ? null
            : (d) => d.copyWith(color: background),
        child: _withLeading(
          context,
          recipe,
          tokens,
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
      ),
    );
    Widget bannerBox() {
      if (!(below && hasAction)) return box(false);
      // The container query of raft-ui `banner` (`@min-[452px]`) measures the
      // root's content box.
      final inset = recipe.root.padding.horizontal;
      return LayoutBuilder(
        builder: (context, c) => box(c.maxWidth - inset >= 452),
      );
    }

    return Semantics(role: role, child: bannerBox());
  }

  Widget _linkDescription(
    BuildContext context,
    RaftBannerRecipeStyle recipe,
    RaftTokenResolver tokens,
    TextStyle base,
  ) {
    final text = recipe.description.text(tokens, base: base);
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

  Widget _withLeading(
    BuildContext context,
    RaftBannerRecipeStyle recipe,
    RaftTokenResolver tokens,
    Widget? action,
    Widget content,
  ) {
    final t = RaftTokens.of(context);
    final raft = t.option('banner.style', or: 'recipe') == 'raft';
    final close = raft ? _close(context, t) : null;
    if (glyph == null && action == null && close == null) {
      return leading == null
          ? content
          : Row(
              children: [
                leading!,
                // The spinner takes the icon column: same gap as the glyph.
                SizedBox(width: raft ? recipe.root.columnGap ?? 8 : 8),
                Expanded(child: content),
              ],
            );
    }
    final gap = recipe.root.columnGap ?? 8;
    final svg = recipe.root.target('& > svg');
    // Title + description: the svg spans both rows at the top (`mt-0.5`).
    final stacked = title != null || titleBuilder != null;
    final brutal = recipe.root.borderWidth.top > 0;
    return LayoutBuilder(
      builder: (context, box) {
        // `@max-[24rem]` on the root container: the action drops to its own
        // full-width row, end aligned (`mt-1`).
        final below = action != null && box.maxWidth <= 384;
        final main = _rowOf(
          context,
          stacked,
          gap,
          svg,
          recipe,
          tokens,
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
    BuildContext context,
    bool stacked,
    double gap,
    RaftSlotStyle? svg,
    RaftBannerRecipeStyle recipe,
    RaftTokenResolver tokens,
    Widget content,
    Widget? action,
    Widget? close,
  ) {
    if (centerAction && action != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: _rowOf(
              context,
              stacked,
              gap,
              svg,
              recipe,
              tokens,
              content,
              null,
              close,
            ),
          ),
          SizedBox(width: gap),
          action,
        ],
      );
    }
    final t = RaftTokens.of(context);
    final start = t.option('banner.iconAlignment', or: 'center') == 'start';
    final raft = t.option('banner.style', or: 'recipe') == 'raft';
    final glyphSize = size == RaftBannerRecipeSize.md
        ? t.size('size.bannerGlyph', fallback: 16)
        : svg?.width ?? 16;
    return Row(
      crossAxisAlignment: stacked || (start && !centerAction)
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (glyph != null) ...[
          Padding(
            // raft-ui `[&>svg]:mt-[calc((1lh-<size>)/2)]`: the glyph centres on
            // the first line of text.
            padding: EdgeInsets.only(
              top: raft && start && !centerAction
                  ? math.max(
                      0,
                      (t.typeSlot('callout').lineHeight - glyphSize) / 2,
                    )
                  : stacked && !start
                  ? 2
                  : 0,
            ),
            child: RaftIcon(
              glyph!,
              size: glyphSize,
              color: t.option('banner.iconColor', or: 'intent') == 'foreground'
                  ? t.ink
                  : svg?.textStyle(tokens).color ??
                        recipe.root.textStyle(tokens).color,
            ),
          ),
          SizedBox(width: gap),
        ],
        Expanded(child: content),
        if (action != null) ...[SizedBox(width: gap), action],
        if (close != null) ...[SizedBox(width: gap), close],
      ],
    );
  }

  /// raft-ui `BannerClose`: a ghost `icon-md` button with the x, centred on the
  /// first line (`-my-[calc((8-1lh)/2)]`) with its icon box, not the button,
  /// ending on the banner's padding (`-me-icon-inset`).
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

class _TailedDescription extends StatelessWidget {
  const _TailedDescription({
    required this.text,
    required this.tail,
    required this.style,
    this.tailWeight,
    this.textAlign,
  });
  final FontWeight? tailWeight;
  final String text;
  final ({String label, VoidCallback onPressed}) tail;
  final TextStyle style;
  final TextAlign? textAlign;

  /// The link is an atomic inline box (Web `<button className="ml-1">`): it
  /// wraps to the next line whole instead of breaking inside its label.
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: RaftHoverRegion(
              cursor: SystemMouseCursors.click,
              child: RaftTapTarget(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: tail.onPressed,
                  child: RaftUnderlinedText(
                    raftText(context, tail.label),
                    style: style.copyWith(fontWeight: tailWeight),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    textAlign: textAlign,
    style: style,
    // The baseline-aligned link box must not grow its line past the CSS
    // line-height (the inline-block link keeps the 20px line).
    strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
  );
}

/// Web HistoryLimitBanner.tsx: `Banner intent=warning density=sm` with
/// `mx-auto mb-3 max-w-md text-center font-bold justify-center` and an
/// underlined billing link. [inset] is the thread panel's `p-4` host.
class RaftHistoryLimitBanner extends StatelessWidget {
  const RaftHistoryLimitBanner({
    super.key,
    required this.message,
    this.linkLabel,
    this.onLink,
    this.inset = false,
  });

  /// [linkLabel] null renders the bare notice (ChatPanel's "Message not found"
  /// banner shares the HistoryLimitBanner classes without the billing link).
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
