import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'agent_profile.dart' show RaftAvatarSlotContext;
import 'design_primitives.dart'
    show RaftInteractionState, RaftInteractive, RaftLayoutMetrics, RaftMetrics;
import 'icons.dart';
import 'interaction.dart';
import 'kbd.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/button.dart';
import 'raft/ui_tokens.dart';
import 'space.dart';
import 'tap_slop.dart';
import 'theme.dart';
import 'token_geometry.dart';
import 'tokens/tokens.dart' show RaftRadius, RaftTypeScale;
import 'viewport_breakpoints.dart';

/// An inline authoring quote. The caller owns the quote and text-field state.
class RaftComposerQuoteChip extends StatelessWidget {
  const RaftComposerQuoteChip({
    super.key,
    required this.excerpt,
    this.author,
    this.avatar,
    this.partial = false,
    this.armedForRemoval = false,
    this.onRemove,
    this.onFocusBelow,
    this.onOpen,
  });

  final String excerpt;
  final String? author;
  final Widget? avatar;
  final bool partial, armedForRemoval;
  final VoidCallback? onRemove, onFocusBelow, onOpen;

  // Web 1.45 quoteChipModel.ts, QuoteChipContent and ComposerQuoteBlocks.
  static const _desktopWidth = 360.0;
  static const _authorWidth = 144.0;
  static const _desktopHeight = 26.0;
  static const _compactHeight = 30.0;
  static const _desktopAction = 22.0;
  static const _touchActionHeight = 44.0;
  static final _spaces = RegExp(r'\s+');

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final touch = RaftInteraction.of(context).touch;
    final desktop =
        !touch &&
        raftBreakpointWidth(context) >= RaftLayoutMetrics.desktopBreakpoint;
    final actionSize = desktop ? _desktopAction : RaftMetrics.buttonSm;
    final title = author?.trim() ?? '';
    final summary = excerpt.replaceAll(_spaces, ' ').trim();
    final text = summary.isEmpty
        ? raftText(context, 'Quoted message')
        : partial && !summary.startsWith('…')
        ? '…$summary'
        : summary;
    final label = title.isEmpty
        ? text
        : raftFormat(context, 'Quote from {author}: {excerpt}', {
            'author': title,
            'excerpt': text.characters.take(120).toString(),
          });
    final style = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    final authorStyle = style.copyWith(
      fontWeight: raftFontWeight(RaftTypeScale.label.fontWeight!.toDouble()),
    );
    final avatarSize = RaftAvatarSlotContext.previewMini.size;

    Widget action(RaftGlyph glyph, String source, VoidCallback onPressed) {
      final button = RaftButton(
        glyph: glyph,
        glyphSize: desktop ? RaftMetrics.iconSm : RaftMetrics.iconMd,
        uiVariant: RaftButtonVariant.ghost,
        uiSize: desktop ? RaftButtonSize.iconXs : RaftButtonSize.iconSm,
        physicalHeight: actionSize,
        visualWidth: actionSize,
        padding: EdgeInsets.zero,
        foreground: armedForRemoval && glyph == RaftGlyph.x
            ? t.ui.dangerStrong
            : t.ui.foregroundHint,
        focusOnPointer: false,
        focusRing: true,
        expandTouchTarget: false,
        tooltip: raftText(context, source),
        onPressed: onPressed,
      );
      return touch
          ? RaftTapSlopAnchor(
              minSize: Size(actionSize, _touchActionHeight),
              includePointerRelease: true,
              child: button,
            )
          : button;
    }

    return TextFieldTapRegion(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = math.min(
            constraints.maxWidth,
            desktop ? _desktopWidth : MediaQuery.sizeOf(context).width,
          );
          final controls =
              (onRemove == null ? 0 : 1) + (onFocusBelow == null ? 0 : 1);
          final controlsWidth = actionSize * controls;
          final inlineSpace =
              3 * RaftSpace.x1_5 + (controls == 0 ? 0 : RaftSpace.half);
          final avatarWidth = avatar == null
              ? 0.0
              : avatarSize + RaftSpace.x1_5;
          final authorWidth = math.min(
            _authorWidth,
            math.max(0.0, maxWidth - controlsWidth - inlineSpace - avatarWidth),
          );
          Widget frame(RaftInteractionState state) => ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              minHeight: desktop ? _desktopHeight : _compactHeight,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: armedForRemoval
                    ? t.ui['danger-soft']
                    : state.hovered
                    ? t.ui['fill-strong']
                    : t.ui.fillMuted,
                border: armedForRemoval
                    ? Border.all(color: t.ui.dangerStrong)
                    : state.focusVisible
                    ? Border.all(color: t.ink, width: RaftSpace.half)
                    : null,
                borderRadius: t.corner(
                  'radius.chip',
                  fallback: RaftRadius.chip,
                ),
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: RaftSpace.x1_5,
                  end: controls == 0 ? RaftSpace.x1_5 : RaftSpace.half,
                ),
                child: Row(
                  mainAxisSize: desktop ? MainAxisSize.min : MainAxisSize.max,
                  children: [
                    if (avatar case final leading?) ...[
                      ExcludeSemantics(
                        child: SizedBox.square(
                          dimension: avatarSize,
                          child: leading,
                        ),
                      ),
                      const SizedBox(width: RaftSpace.x1_5),
                    ],
                    if (title.isNotEmpty) ...[
                      ExcludeSemantics(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: authorWidth),
                          child: RaftCssText(
                            title,
                            style: authorStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: RaftSpace.x1_5),
                    ],
                    Flexible(
                      fit: desktop ? FlexFit.loose : FlexFit.tight,
                      child: ExcludeSemantics(
                        child: RaftCssText(
                          text,
                          style: style,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (controls > 0) const SizedBox(width: RaftSpace.x1_5),
                    if (onFocusBelow case final insert?)
                      action(
                        RaftGlyph.messageSquarePlus,
                        'Insert reply below',
                        insert,
                      ),
                    if (onRemove case final remove?)
                      action(RaftGlyph.x, 'Remove quote', remove),
                  ],
                ),
              ),
            ),
          );
          final chip = Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            child: onOpen == null
                ? Semantics(
                    container: true,
                    explicitChildNodes: true,
                    label: label,
                    child: frame(const RaftInteractionState()),
                  )
                : RaftInteractive(
                    onPressed: onOpen,
                    semanticLabel: raftFormat(
                      context,
                      'Quote from {author}: {excerpt}. Go to the quoted message',
                      {
                        'author': title,
                        'excerpt': text.characters.take(120).toString(),
                      },
                    ),
                    expandTouchTarget: false,
                    cancelOutsideRelease: true,
                    builder: (_, state) => frame(state),
                  ),
          );
          if (!armedForRemoval) return chip;

          const warning = 'Press {key} again to remove';
          return Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: RaftSpace.x2,
            runSpacing: RaftSpace.x1,
            children: [
              chip,
              Semantics(
                container: true,
                liveRegion: true,
                excludeSemantics: true,
                label: raftFormat(context, warning, {'key': 'Backspace'}),
                child: Text.rich(
                  TextSpan(
                    children: raftRichText(
                      context,
                      'Press {key} again to remove',
                      {
                        'key': (_) => const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: RaftKbd('Backspace'),
                        ),
                      },
                      values: {'key': '<key>Backspace</key>'},
                    ),
                  ),
                  style: t.scale(
                    RaftTypeScale.caption,
                    weight: FontWeight.w500,
                    color: t.ui.dangerStrong,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
