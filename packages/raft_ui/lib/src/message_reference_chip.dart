import 'hover_region.dart';

import 'package:flutter/material.dart';

import 'raft_underline.dart';
import 'raft/css_box.dart';
import 'hover_card.dart';
import 'icons.dart';
import 'localization.dart';
import 'mounted_task_chip.dart';
import 'panel_layout.dart' show raftCssBaseline;
import 'recipe_surface.dart'
    show RaftRecipeBinding, RaftRecipeBox, RaftSlotPaint;
import 'recipes/badge.g.dart';
import 'recipes/message_reference.g.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/task_chip.g.dart';
import 'recipes/token_binding.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

enum RaftReferenceKind {
  selfMention,

  mention,

  channel,

  thread,

  message,

  task,

  unknownTask,

  permalink,

  permalinkUnavailable,

  attachmentComment,
}

@immutable
class RaftReferenceAppearance {
  const RaftReferenceAppearance(
    this.kind, {
    this.taskStatus,
    this.hoverCard,
    this.label,
    this.agentRead,
  });
  final RaftReferenceKind kind;

  final bool? agentRead;

  final String? label;
  final RaftMessageTaskStatus? taskStatus;

  final WidgetBuilder? hoverCard;
}

InlineSpan raftMentionTextSpan(
  BuildContext context, {
  required String label,
  required TextStyle base,
  required bool own,
  bool useSourceTypography = false,
}) {
  if (!own) {
    final t = RaftTokens.of(context);
    return TextSpan(text: label, style: _secondaryMentionTextStyle(t, base));
  }
  return WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: RaftReferenceChip(
      label: label,
      appearance: const RaftReferenceAppearance(RaftReferenceKind.selfMention),
      fontSize: base.fontSize ?? RaftTypeScale.callout.fontSize,
      fontFamily: base.fontFamily,
      fontFamilyFallback: base.fontFamilyFallback,
      useSourceTypography: useSourceTypography,
    ),
  );
}

RaftSlotStyle _secondaryMention(RaftTokens tokens, RaftRecipeTokens resolver) =>
    RaftMessageReferenceRecipe.resolve(
      variant: RaftMessageReferenceRecipeVariant.secondary,
      states: tokens.recipeStates(),
      tokens: resolver,
    ).root;

TextStyle _secondaryMentionTextStyle(RaftTokens tokens, TextStyle base) => base
    .copyWith(fontWeight: FontWeight.w700, color: tokens.colors['foreground']);

InlineSpan raftReferenceSpan(
  BuildContext context, {
  required String label,
  required String href,
  required TextStyle base,
  RaftReferenceAppearance? appearance,
  TextStyle? linkStyle,
  VoidCallback? onTap,
}) {
  final t = RaftTokens.of(context);
  final resolver = RaftRecipeTokens(t);
  Widget child;
  if (appearance == null) {
    child = Text(label, style: base.merge(linkStyle));
  } else if (appearance.kind == RaftReferenceKind.mention) {
    final s = _secondaryMention(t, resolver);
    final decoration = RaftColorRef.fromCss(s['text-decoration-color']);
    final color = s.color?.resolve(resolver) ?? base.color;
    child = RaftUnderlinedText(
      label,
      style: _secondaryMentionTextStyle(t, base),
      underlineColor: decoration?.resolve(resolver, currentColor: color),
    );
  } else {
    child = RaftReferenceChip(
      label: appearance.label ?? label,
      appearance: appearance,
      fontSize: base.fontSize ?? 14,
      fontFamily: base.fontFamily,
      fontFamilyFallback: base.fontFamilyFallback,
    );
  }
  final read = appearance?.kind == RaftReferenceKind.mention
      ? appearance?.agentRead
      : null;
  if (read == true) child = _AgentReadMark(child: child);
  Widget link = _ReferenceLink(
    label: label,
    href: href,
    onTap: onTap,
    child: child,
  );
  if (appearance?.hoverCard case final card?) {
    link = RaftHoverCard(card: card, child: link);
  }
  return WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: link,
  );
}

class _ReferenceLink extends StatefulWidget {
  const _ReferenceLink({
    required this.label,
    required this.href,
    required this.child,
    this.onTap,
  });
  final String label, href;
  final Widget child;
  final VoidCallback? onTap;
  @override
  State<_ReferenceLink> createState() => _ReferenceLinkState();
}

class _ReferenceLinkState extends State<_ReferenceLink> {
  bool focused = false;
  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.onTap != null,
    onShowFocusHighlight: (value) => setState(() => focused = value),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          widget.onTap?.call();
          return null;
        },
      ),
    },
    child: Semantics(
      link: true,
      linkUrl: Uri.tryParse(widget.href),
      label: widget.label,
      onTap: widget.onTap,
      child: ExcludeSemantics(
        child: RaftHoverRegion(
          cursor: SystemMouseCursors.basic,
          child: GestureDetector(
            onTap: widget.onTap,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: focused
                    ? Border.all(color: RaftTokens.of(context).strong, width: 2)
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    ),
  );
}

class RaftReferenceChip extends StatelessWidget {
  const RaftReferenceChip({
    super.key,
    required this.label,
    required this.appearance,
    this.fontSize = 14,
    this.fontFamily,
    this.fontFamilyFallback,
    this.useSourceTypography = false,
  });
  final String label;
  final RaftReferenceAppearance appearance;
  final double fontSize;
  final String? fontFamily;
  final List<String>? fontFamilyFallback;

  final bool useSourceTypography;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (t.option('sticker.ring', or: 'none') == 'dieCut' &&
        (appearance.kind == RaftReferenceKind.selfMention ||
            appearance.kind == RaftReferenceKind.message)) {
      return _sourceChip(context, t, sticker: true);
    }
    if (const {
      RaftReferenceKind.channel,
      RaftReferenceKind.thread,
      RaftReferenceKind.permalink,
      RaftReferenceKind.permalinkUnavailable,
    }.contains(appearance.kind)) {
      return _sourceChip(context, t, sticker: false);
    }
    final resolver = RaftRecipeTokens(t);
    late final RaftSlotStyle s;
    Color? background, foreground, iconColor;
    Border? border;
    Widget? icon;
    var lineHeight = 1.2;
    var weight = FontWeight.w500;
    switch (appearance.kind) {
      case RaftReferenceKind.task:
        final status = appearance.taskStatus ?? RaftMessageTaskStatus.todo;
        // ignore: raft_lints/avoid_render_index_assertion -- The recipe evaluator always returns the 'root' node it was asked for.
        s = RaftTaskChipRecipe.resolveProps({
          'variant': 'inline',
          'status': switch (status) {
            RaftMessageTaskStatus.backlog => 'todo',
            RaftMessageTaskStatus.todo => 'todo',
            RaftMessageTaskStatus.inProgress => 'in-progress',
            RaftMessageTaskStatus.inReview => 'in-review',
            RaftMessageTaskStatus.done => 'done',
            RaftMessageTaskStatus.closed => 'closed',
          },
        }, tokens: resolver)['root']!;
        final colors = RaftMessageTaskChipRecipe(t, status);
        background = colors.background;
        foreground = colors.foreground;
        iconColor = colors.iconForeground;
        border = Border.fromBorderSide(colors.side());
        icon = SizedBox.square(
          dimension: fontSize * .857,
          child: FittedBox(
            child: RaftMessageTaskStatusIcon(status: status, color: iconColor),
          ),
        );
      case RaftReferenceKind.unknownTask:
        s = RaftBadgeRecipe.resolve(
          variant: RaftBadgeRecipeVariant.muted,
          tokens: resolver,
        ).root;
        lineHeight = 1;
      case RaftReferenceKind.selfMention || RaftReferenceKind.message:
        s = RaftMessageReferenceRecipe.resolve(
          variant: RaftMessageReferenceRecipeVariant.primary,
          states: t.recipeStates(),
          tokens: resolver,
        ).root;
      case RaftReferenceKind.channel:
        s = RaftMessageReferenceRecipe.resolve(
          variant: RaftMessageReferenceRecipeVariant.accent,
          states: t.recipeStates(),
          tokens: resolver,
        ).root;
      case RaftReferenceKind.thread || RaftReferenceKind.mention:
        s = RaftMessageReferenceRecipe.resolve(
          variant: RaftMessageReferenceRecipeVariant.link,
          states: t.recipeStates(),
          tokens: resolver,
        ).root;
      case RaftReferenceKind.attachmentComment:
        s = RaftMessageReferenceRecipe.resolve(
          variant: RaftMessageReferenceRecipeVariant.muted,
          states: t.recipeStates(),
          tokens: resolver,
        ).root;
      case RaftReferenceKind.permalink ||
          RaftReferenceKind.permalinkUnavailable:
        s = RaftMessageReferenceRecipe.resolve(
          variant: RaftMessageReferenceRecipeVariant.link,
          states: t.recipeStates(),
          tokens: resolver,
        ).root;
    }
    if (appearance.kind == RaftReferenceKind.permalink ||
        appearance.kind == RaftReferenceKind.permalinkUnavailable) {
      icon = const RaftIcon(RaftGlyph.link, size: 12);
    } else if (appearance.kind == RaftReferenceKind.attachmentComment) {
      icon = const RaftIcon(RaftGlyph.messageSquare, size: 12);
    }
    final decoration = s.decoration(resolver);
    final size = s.fontSize ?? fontSize;
    weight = s.fontWeight ?? weight;
    final text = TextStyle(
      fontFamily: fontFamily ?? t.headingFont,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      height:
          s['line-height'] is CssNum &&
              (s['line-height'] as CssNum).unit == 'em'
          ? (s['line-height'] as CssNum).value
          : s.lineHeight ?? lineHeight,
      fontWeight: weight,
      letterSpacing: s.letterSpacing,
      color: foreground ?? s.color?.resolve(resolver) ?? t.strong,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final gap = s.columnGap ?? 4;
    final chip = Container(
      height: appearance.kind == RaftReferenceKind.unknownTask
          ? s.height
          : null,
      padding: s.padding,
      decoration: decoration.copyWith(
        color: background ?? decoration.color,
        border: border ?? decoration.border,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon, SizedBox(width: gap)],
          Flexible(
            child: SizedBox(
              height: size * (text.height ?? lineHeight),
              child: Baseline(
                baseline: raftCssBaseline(
                  text.copyWith(
                    fontSize: MediaQuery.textScalerOf(context).scale(size),
                  ),
                ),
                baselineType: TextBaseline.alphabetic,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: text,
                  strutStyle: StrutStyle.fromTextStyle(
                    text,
                    leading: 0,
                    leadingDistribution: TextLeadingDistribution.even,
                    forceStrutHeight: true,
                  ),
                ),
              ),
            ),
          ),
          if (appearance.kind == RaftReferenceKind.permalink) ...[
            SizedBox(width: gap),
            Text(
              'msg',
              style: TextStyle(
                fontFamily: fontFamily ?? t.headingFont,
                fontFamilyFallback: fontFamilyFallback,
                fontSize: 10,
                height: 1,
                fontWeight: FontWeight.w400,
                color: t.colors['foreground-placeholder'],
              ),
            ),
          ],
        ],
      ),
    );
    return chip;
  }

  Widget _sourceChip(
    BuildContext context,
    RaftTokens t, {
    required bool sticker,
  }) {
    final source = useSourceTypography && sticker
        ? RaftMessageReferenceRecipe.resolve(
            variant: RaftMessageReferenceRecipeVariant.primary,
            states: t.recipeStates(responsive: true),
            tokens: t.recipeTokens,
          ).root
        : null;
    final size = switch (source?['font-size']) {
      CssNum(unit: 'em', :final value) => fontSize * value,
      _ => sticker ? fontSize : fontSize * .875,
    };
    final line = source?.lineHeightPx ?? (sticker ? size * 1.2 : 20.0);
    final unavailable =
        appearance.kind == RaftReferenceKind.permalinkUnavailable;
    final linkIcon =
        appearance.kind == RaftReferenceKind.permalink || unavailable;
    final foreground =
        t.colors[sticker
            ? 'sticker-ink'
            : unavailable
            ? 'foreground-hint'
            : 'foreground'];
    final style = TextStyle(
      fontFamily: fontFamily ?? t.bodyFont,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      height: line / size,
      fontWeight: source?.fontWeight ?? FontWeight.w600,
      color:
          source?.foreground(t.recipeTokens, inherited: foreground) ??
          foreground,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final scaledStyle = style.copyWith(
      fontSize: MediaQuery.textScalerOf(context).scale(size),
    );
    final labelBox = SizedBox(
      height: MediaQuery.textScalerOf(context).scale(size) * line / size,
      child: Baseline(
        baseline: raftCssBaseline(scaledStyle),
        baselineType: TextBaseline.alphabetic,
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: style,
          strutStyle: StrutStyle.fromTextStyle(
            style,
            leading: 0,
            leadingDistribution: TextLeadingDistribution.even,
            forceStrutHeight: true,
          ),
        ),
      ),
    );
    if (source != null) {
      return RaftRecipeBox(
        style: source,
        tokens: t.recipeTokens,
        applyText: false,
        child: labelBox,
      );
    }
    final ring = raftControlBorderPx(context, 1.5);
    return RaftCssBox(
      radius: t.size('radius.sticker', fallback: 4),
      minHeight: sticker ? null : 22,
      fill:
          t.colors[sticker
              ? 'brand-400'
              : unavailable
              ? 'inactive-soft'
              : appearance.kind == RaftReferenceKind.channel
              ? 'attention-soft'
              : 'info-soft'],
      insetRingWidth: sticker ? ring : 0,
      insetRingColor: t.colors['sticker-ink'],
      rings: sticker ? [RaftRing(ring, t.colors['sticker-edge']!)] : const [],
      padding: sticker
          // ignore: raft_lints/off_grid_spacing -- raft-ui 0.7.0 MessageReferenceText px-[3px].
          ? const EdgeInsets.symmetric(horizontal: 3)
          // ignore: raft_lints/off_grid_spacing -- raft-ui 0.7.0 MessageReferenceChip has-[>svg]:pl-[3px].
          : EdgeInsets.only(left: linkIcon ? 3 : 6, right: 6),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (linkIcon) ...[
            RaftIcon(
              RaftGlyph.link,
              size: 14,
              color: t.colors['foreground-muted'],
            ),
            const SizedBox(width: 2),
          ],
          Flexible(child: labelBox),
          if (appearance.kind == RaftReferenceKind.permalink) ...[
            const SizedBox(width: 2),
            Text(
              'msg',
              style: style.copyWith(
                fontSize: 10,
                height: 1,
                fontWeight: FontWeight.w400,
                color: t.colors['foreground-placeholder'],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgentReadMark extends StatelessWidget {
  const _AgentReadMark({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 10),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        PositionedDirectional(
          end: -12,
          top: 0,
          child: IgnorePointer(
            child: RaftIcon(
              RaftGlyph.check,
              key: const ValueKey('mention-read-read'),
              size: 10,
              strokeWidth: 2.5,
              color: RaftTokens.of(context).colors['read-mark'],
              semanticLabel: raftText(context, 'Read'),
            ),
          ),
        ),
      ],
    ),
  );
}
