// Web 1.45 features/apps/AppCard.tsx: one App as a card on the Apps page.
// The logo, the name (with Official for Raft's own), two lines of
// description, one line that says where it came from, and at most one
// button. The whole card opens the App's detail. Presentational: the caller
// hands in the words of the source and state lines and every press; a
// button without its callback is not drawn (a member's view), and without
// [RaftAppCard.onOpen] the card is not a button at all.
import 'package:flutter/material.dart';

import 'card.dart' show RaftCard;
import 'card_parts.dart' show RaftCardContent, RaftCardTitle;
import 'recipes/card.g.dart' show RaftCardRecipe;
import 'icons.dart';
import 'indicators.dart' show RaftSkeleton, RaftSkeletonVariant;
import 'localization.dart';
import 'raft/badge.dart';
import 'raft/button.dart';
import 'raft/status.dart' show RaftStatus, RaftStatusSize, RaftStatusVariant;
import 'raft/ui_tokens.dart';
import 'recipe_min_height.dart' show RaftMinHeightBox;
import 'recipe_surface.dart';
import 'recipes/badge.g.dart' show RaftBadgeRecipeAppearance;
import 'recipes/sans.g.dart';
import 'save_status.dart' show RaftSaveStatus;
import 'settings_applications.dart' show RaftAppLogo, RaftAppLogoSize;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftDesktopMetrics;

/// `yours`: an App this Server has; a state that needs someone puts the
/// attention dot on the logo, says the state in place of the source line and
/// offers its step. `discover`: a listing; Add, Adding… or Added.
enum RaftAppCardVariant { yours, discover }

/// Under this width of card the button takes a line of its own under the
/// text (`@[360px]/app-card`), so the name keeps the card's width on a phone.
const _inlineButtonWidth = 360.0;
const _logoGap = 12.0;

TextStyle _sans(
  BuildContext context,
  RaftSansRecipeSize size, {
  RaftSansRecipeVariant? variant,
}) {
  final t = RaftTokens.of(context);
  return RaftSansRecipe.resolve(
    size: size,
    variant: variant,
    states: t.recipeStates(),
    tokens: t.recipeTokens,
  ).base.text(t.recipeTokens);
}

class RaftAppCard extends StatelessWidget {
  const RaftAppCard({
    super.key,
    required this.name,
    required this.initials,
    this.variant = RaftAppCardVariant.yours,
    this.logoUrl,
    this.description,
    this.official = false,
    this.source,
    this.status,
    this.actionLabel,
    this.onAction,
    this.added = false,
    this.onAdd,
    this.adding = false,
    this.addDisabled = false,
    this.addError,
    this.onOpen,
  });

  final RaftAppCardVariant variant;
  final String name, initials;
  final String? logoUrl, description;
  final bool official;

  /// Where it came from and how widely it is used, joined with ` · `.
  final String? source;

  /// Yours: the words of a state that needs someone ("Signed out"). It puts
  /// the attention dot on the logo and takes the source line's place.
  final String? status;

  /// Yours: the state's step ("Sign in"); drawn only with [onAction].
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Discover: this Server has it.
  final bool added;

  /// Discover's Add; leave it out for a viewer who can't add Apps.
  final VoidCallback? onAdd;

  /// This card's Add is running: it says Adding… and takes no press.
  final bool adding;

  /// Another card's Add is running: this one waits.
  final bool addDisabled;

  /// Why this card's last Add failed, under its text until the next Add.
  final String? addError;

  /// Opens the App's detail; null when nothing opens for this viewer.
  final VoidCallback? onOpen;

  bool get _attention => variant == RaftAppCardVariant.yours && status != null;

  Widget? _trailing(BuildContext context) {
    String tr(String text) => raftText(context, text);
    if (_attention && actionLabel != null && onAction != null) {
      return RaftButton(
        key: const ValueKey('app-card-action'),
        label: actionLabel!,
        semanticLabel: '${actionLabel!} $name',
        glyph: RaftGlyph.triangleAlert,
        glyphSize: 14,
        uiVariant: RaftButtonVariant.standard,
        uiSize: RaftButtonSize.md,
        onPressed: onAction,
      );
    }
    if (variant != RaftAppCardVariant.discover) return null;
    if (added) {
      final style = _sans(
        context,
        RaftSansRecipeSize.caption,
        variant: RaftSansRecipeVariant.note,
      );
      return Row(
        key: const ValueKey('app-card-added'),
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          RaftIcon(RaftGlyph.check, size: 14, color: style.color),
          Text(tr('Added'), style: style),
        ],
      );
    }
    if (onAdd == null) return null;
    return RaftButton(
      key: const ValueKey('app-card-add'),
      label: adding ? tr('Adding…') : tr('Add'),
      semanticLabel: '${adding ? tr('Adding…') : tr('Add')} $name',
      uiVariant: RaftButtonVariant.standard,
      uiSize: RaftButtonSize.md,
      disabled: adding || addDisabled,
      onPressed: adding || addDisabled ? null : onAdd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final small = _sans(context, RaftSansRecipeSize.small);
    final caption = _sans(context, RaftSansRecipeSize.caption);
    final descriptionText = description?.trim() ?? '';
    final logo = Stack(
      clipBehavior: Clip.none,
      children: [
        RaftAppLogo(
          initials: initials,
          logoUrl: logoUrl,
          size: RaftAppLogoSize.sm,
        ),
        if (_attention)
          Positioned(
            key: const ValueKey('app-card-attention-dot'),
            top: -RaftStatusSize.sm.px / 2,
            right: -RaftStatusSize.sm.px / 2,
            // Decorative: the status line says the state in words.
            child: const RaftStatus(
              size: RaftStatusSize.sm,
              variant: RaftStatusVariant.accent,
            ),
          ),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          spacing: 8,
          children: [
            Flexible(
              child: RaftCardTitle(
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            if (official)
              RaftBadge(
                key: const ValueKey('app-card-official'),
                label: raftText(context, 'Official'),
                appearance: RaftBadgeRecipeAppearance.outline,
              ),
          ],
        ),
        // Two lines, always: a short description keeps the card's height.
        SizedBox(
          height: 2 * (small.fontSize! * small.height!),
          child: descriptionText.isEmpty
              ? null
              : Text(
                  descriptionText,
                  key: const ValueKey('app-card-description'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
        ),
        RaftMinHeightBox(
          height: caption.fontSize! * caption.height!,
          child: _attention
              ? Text(
                  status!,
                  key: const ValueKey('app-card-status'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: t.ui['warning-strong'],
                  ),
                )
              : source == null || source!.isEmpty
              ? const SizedBox.shrink()
              : Text(
                  source!,
                  key: const ValueKey('app-card-source'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption,
                ),
        ),
        if (variant == RaftAppCardVariant.discover &&
            onAdd != null &&
            addError != null)
          RaftSaveStatus(addError!, key: const ValueKey('app-card-add-status')),
      ],
    );
    final trailing = _trailing(context);
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final inline = constraints.maxWidth >= _inlineButtonWidth;
        final text = IgnorePointer(ignoring: onOpen != null, child: body);
        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _logoGap,
          children: [
            IgnorePointer(ignoring: onOpen != null, child: logo),
            Expanded(
              child: trailing == null || inline
                  ? text
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [text, trailing],
                    ),
            ),
            if (trailing != null && inline) trailing,
          ],
        );
        // The content slot's padding (`CardContent`), drawn bare so a press
        // on the text reaches the card under it.
        final t = RaftTokens.of(context);
        return Padding(
          padding: RaftCardRecipe.resolve(
            states: t.recipeStates(responsive: true),
            tokens: t.recipeTokens,
          ).content.padding,
          child: row,
        );
      },
    );
    if (onOpen == null) return RaftCard(child: content);
    // A button can't hold a button: the card under the text opens the App,
    // and the card's own button sits above it.
    return Stack(
      children: [
        Positioned.fill(
          child: RaftCard(
            onTap: onOpen,
            semanticLabel: name,
            child: const SizedBox.expand(),
          ),
        ),
        content,
      ],
    );
  }
}

/// A card while its list loads: the logo's square, a bar in the name, two in
/// the description and one in the source line, and a button's box where the
/// caller's cards will have one.
class RaftAppCardSkeleton extends StatelessWidget {
  const RaftAppCardSkeleton({super.key, this.button = false});
  final bool button;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final small = _sans(context, RaftSansRecipeSize.small);
    final caption = _sans(context, RaftSansRecipeSize.caption);
    Widget bar(double width, TextStyle style) => RaftMinHeightBox(
      height: style.fontSize! * style.height!,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: RaftSkeleton(
          fromRecipe: true,
          variant: RaftSkeletonVariant.line,
          width: width,
          height: style.fontSize! * .75,
        ),
      ),
    );
    return ExcludeSemantics(
      child: RaftCard(
        child: RaftCardContent(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _logoGap,
            children: [
              RaftSkeleton(
                fromRecipe: true,
                width: RaftAppLogoSize.sm.box + 3,
                height: RaftAppLogoSize.sm.box + 3,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    bar(128, small),
                    bar(192, small),
                    bar(128, small),
                    bar(96, caption),
                  ],
                ),
              ),
              if (button)
                RaftSkeleton(
                  fromRecipe: true,
                  width: 64,
                  height: t.desktop ? RaftDesktopMetrics.controlHeight : 32,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
