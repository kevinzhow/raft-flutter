// Create-agent / runtime-form dialog building blocks, composed from the
// generated raft-ui recipes the same way the Web client composes them:
//
//   DialogCard          packages/web/src/components/ui/DialogCard.tsx (Modal +
//                       Card p-6 + CardHeader mb-4 + CardTitle text-lg bold
//                       + CloseButton)
//   StableField         packages/web/src/components/agent/StableField.tsx
//                       (Field gap + label + control + reserved
//                       one-line message row with optional counter)
//   Input / Textarea    raft-ui `input` / `textarea` recipes
//   Select trigger      raft-ui SelectTrigger = Button(outline, md) merged with
//                       `select` trigger (chrome=field)
//   Banner              raft-ui `banner` recipe
//   MORE disclosure     RuntimeConfigFields.tsx advanced toggle
//
// Values come from the recipes; the few Tailwind classes written directly in
// Web JSX are cited next to the number that resolves them.

import 'form_controls.dart' show RaftTextInput, RaftTextarea, RaftField;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'banner.dart' show RaftBanner;
import 'select_field.dart';

import 'components.dart';
import 'design_primitives.dart';
import 'form_presentation.dart';
import 'dialog_card.dart' show RaftModalBackdrop;
import 'env_vars_copy.dart';
import 'overlays/dialog.dart' show RaftDialog, RaftDialogSlots, showRaftDialog;
import 'icons.dart';
import 'raft/checkbox.dart' show RaftCheckbox;
import 'raft/css_box.dart' show raftSnapBorder;
import 'raft/ui_tokens.dart';
import 'list_items.dart' show RaftSectionEyebrow;
import 'localization.dart';
import 'recipe_surface.dart';
import 'panel_layout.dart' show RaftCssText;
import 'recipes/recipe_runtime.dart';
import 'recipes/token_binding.dart';
import 'recipes/banner.g.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/card.g.dart';
import 'recipes/combobox.g.dart';
import 'recipes/select.g.dart';
import 'recipes/spinner.g.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

RaftRecipeStates _states(RaftTokens t, [Set<String> flags = const {}]) =>
    RaftRecipeStates({...flags, if (t.dark) RaftRecipeStates.dark});

/// Tailwind spacing scale step (`--spacing: 0.25rem`): `gap-1` = 4px.
const double _tw = 4;

/// Modal.tsx backdrop: `bg-layer-backdrop`.
Color raftAgentModalBarrier(RaftTokens t) => t.colors['layer-backdrop']!;

/// Opens [builder] like Web `Modal`: full-window backdrop that does not close
/// on tap (closeOnBackdrop=false), Escape closes, content scrolls inside a
/// `p-4` frame and centres with `m-auto`.
Future<T?> showRaftAgentModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showRaftDialog<T>(
    context: context,
    builder: builder,
    modal: true,
    barrierDismissible: false,
  );
}

/// Web DialogCard: Card (`w-full max-w-md p-6`) with header row
/// (`mb-4 flex items-center justify-between`), title (`text-lg font-bold`)
/// and a CloseButton (ghost icon-sm).
///
/// In a presented form window on a phone ([showRaftForm], below 768) the card
/// is the sheet: the title and close button pin to the top, [children] scroll
/// and [footer] pins to the bottom, above the keyboard.
class RaftAgentDialogCard extends StatefulWidget {
  const RaftAgentDialogCard({
    super.key,
    required this.title,
    required this.children,
    this.onClose,
    this.onBackdrop,
    this.maxWidth,
    this.surfaceKey,
    this.bare = false,
    this.plainCard = false,
    this.footer,
    this.footerGap,
    this.sheetCommit,
  });

  /// The commit action when the card is a phone sheet (Web `DialogCommit`).
  final Widget? sheetCommit;

  /// The submit row of a form. In a dialog it follows [children] after
  /// [footerGap]; in a bottom sheet it pins to the bottom while [children]
  /// scroll.
  final Widget? footer;
  final double? footerGap;

  /// The `card-brutal` utility instead of the raft-ui Card (the agent runtime
  /// config modal). The Raft Dialog card paints it, so this has no effect.
  final bool plainCard;

  /// Only the card, for a host that already provides the `Modal` frame
  /// (backdrop, `p-4` padding, centring and scrolling): see
  /// [RaftModalBackdrop].
  final bool bare;

  /// Key of the card surface itself (`dialog-content`).
  final Key? surfaceKey;
  final String title;
  final List<Widget> children;
  final VoidCallback? onClose;

  /// `Modal closeOnBackdrop`: a press on the backdrop (outside the card).
  final VoidCallback? onBackdrop;
  final double? maxWidth;

  @override
  State<RaftAgentDialogCard> createState() => _RaftAgentDialogCardState();
}

class _RaftAgentDialogCardState extends State<RaftAgentDialogCard> {
  final _body = GlobalKey(debugLabel: 'agent card body');
  final _footer = GlobalKey(debugLabel: 'agent card footer');

  @override
  Widget build(BuildContext context) {
    final title = widget.title,
        onClose = widget.onClose,
        onBackdrop = widget.onBackdrop;
    final children = [...widget.children];
    var footerRow = widget.footer;
    // Some agent dialogs put their footer row at the end of `children`
    // instead of `footer`; it is still the card footer (and a sheet head
    // commit), never part of the scrolling body.
    if (footerRow == null &&
        children.isNotEmpty &&
        children.last is RaftAgentDialogFooter) {
      footerRow = children.removeLast();
    }
    final body = KeyedSubtree(
      key: _body,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    final footer = footerRow == null
        ? null
        : KeyedSubtree(key: _footer, child: footerRow);
    final card = RaftDialog.card(
      title: title,
      onClose: onClose ?? () {},
      closeEnabled: onClose != null,
      showClose: onClose != null,
      maxWidth: widget.maxWidth,
      contentKey: widget.surfaceKey,
      footer: footer,
      footerGap: widget.footerGap,
      sheetCommit: widget.sheetCommit,
      child: body,
    );
    return widget.bare || RaftFormFrame.framedOf(context)
        ? card
        : RaftModalBackdrop(onBackdrop: onBackdrop, child: card);
  }
}

/// Web CloseButton: `Button variant=ghost size=icon-sm` with `X size={20}`.
class RaftAgentCloseButton extends StatelessWidget {
  const RaftAgentCloseButton({super.key, this.onPressed});
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final size = RaftButtonRecipe.resolve(
      variant: RaftButtonRecipeVariant.ghost,
      size: RaftButtonRecipeSize.iconSm,
      tokens: RaftRecipeTokens(t),
    ).root;
    // `X size={20}` is overridden by the button's `[&_svg:not([class*='size-'])]`
    // size rule (CSS beats the SVG attribute).
    final glyph = size.target("& svg:not([class*='size-'])")?.width ?? 16;
    return RaftIconButton(
      glyph: RaftGlyph.x,
      tooltip: 'Close',
      visualSize: size.width ?? 28,
      // Web hit area is the 28px button itself.
      minimumTargetSize: size.width ?? 28,
      glyphSize: glyph,
      variant: RaftControlVariant.ghost,
      onPressed: onPressed,
    );
  }
}

/// StableField: label / control / belowControl / reserved message row, the agent forms' [RaftField] with a
/// held-open message row. A required field's label carries no mark (Web v1.45 StableField.tsx:17-21, DS Forms:
/// only optional fields are marked), so the field takes no `required` flag.
class RaftStableField extends StatelessWidget {
  const RaftStableField({
    super.key,
    this.label,
    required this.child,
    this.optional = false,
    this.hint,
    this.error,
    this.counter,
    this.labelAccessory,
    this.belowControl = const [],
    this.belowDescription,
    this.hintBuilder,
    this.reserveMessage = true,
    this.labelGap,
  });
  final String? label;
  final Widget child;
  final bool optional;

  final bool reserveMessage;
  final String? hint, error, counter;
  final Widget? labelAccessory;
  final List<Widget> belowControl;

  /// See [RaftField.belowDescription].
  final Widget? belowDescription;

  /// See [RaftField.labelGap].
  final double? labelGap;

  /// A hint with inline links: see [RaftField.hintBuilder].
  final Widget Function(BuildContext context, TextStyle style)? hintBuilder;

  @override
  Widget build(BuildContext context) => RaftField(
    label: label,
    optional: optional,
    hint: hint,
    error: error,
    counter: counter,
    labelAccessory: labelAccessory,
    belowControl: belowControl,
    belowDescription: belowDescription,
    hintBuilder: hintBuilder,
    labelGap: labelGap,
    reserveMessage: reserveMessage,
    stableLabelAccessory: true,
    child: child,
  );
}

/// raft-ui Input (or Textarea when [multiline]) in the agent forms: the shared [RaftTextInput] /
/// [RaftTextarea] with this form's call shape.
class RaftAgentTextInput extends StatelessWidget {
  const RaftAgentTextInput({
    super.key,
    required this.controller,
    this.placeholder,
    this.invalid = false,
    this.readOnly = false,
    this.enabled = true,
    this.obscure = false,
    this.multiline = false,
    this.focusRingFollowsInputModality = false,
    this.rows = 3,
    this.maxLength,
    this.onChanged,
    this.semanticLabel,
    this.focusNode,
    this.leading,
    this.trailing,
    this.onTap,
    this.onKeyEvent,
  });
  final TextEditingController controller;
  final String? placeholder, semanticLabel;
  final bool invalid,
      readOnly,
      enabled,
      obscure,
      multiline,
      focusRingFollowsInputModality;
  final int rows;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  /// The host's focus node (a combobox input); its owner disposes it.
  final FocusNode? focusNode;

  /// A widget at the start of the box inside the border (a combobox's leading mark).
  final Widget? leading;

  /// A glyph at the end of the box (a combobox chevron), inside the border.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Keys the input receives before it handles them itself.
  final KeyEventResult Function(FocusNode node, KeyEvent event)? onKeyEvent;

  @override
  Widget build(BuildContext context) {
    final hint = placeholder == null ? null : raftText(context, placeholder!);
    return multiline
        ? RaftTextarea(
            controller: controller,
            hintText: hint,
            invalid: invalid,
            readOnly: readOnly,
            enabled: enabled,
            rows: rows,
            maxLength: maxLength,
            onChanged: onChanged,
            semanticLabel: semanticLabel,
            focusNode: focusNode,
          )
        : RaftTextInput(
            controller: controller,
            hintText: hint,
            invalid: invalid,
            readOnly: readOnly,
            enabled: enabled,
            obscureText: obscure,
            focusRingFollowsInputModality: focusRingFollowsInputModality,
            maxLength: maxLength,
            onChanged: onChanged,
            semanticLabel: semanticLabel,
            focusNode: focusNode,
            leading: leading,
            trailing: trailing,
            onTap: onTap,
            onKeyEvent: onKeyEvent,
          );
  }
}

/// CSS outer `box-shadow`s are clipped to outside the border box, so a
/// translucent background (e.g. the invalid input tint) never shows the
/// shadow through it. Flutter's BoxShadow fills underneath; this paints the
/// non-inset shadows of [decoration] with the box itself cut out.
class RaftCssOuterShadow extends StatelessWidget {
  const RaftCssOuterShadow({
    super.key,
    required this.decoration,
    required this.child,
  });
  final BoxDecoration decoration;
  final Widget child;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CssOuterShadowPainter(
      decoration.boxShadow ?? const [],
      decoration.borderRadius?.resolve(Directionality.maybeOf(context)),
    ),
    child: child,
  );
}

class _CssOuterShadowPainter extends CustomPainter {
  _CssOuterShadowPainter(this.shadows, this.radius);
  final List<BoxShadow> shadows;
  final BorderRadius? radius;
  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty) return;
    final box = (radius ?? BorderRadius.zero).toRRect(Offset.zero & size);
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(1e4))
        ..addRRect(box),
    );
    for (final s in shadows) {
      final shape = box.shift(s.offset).inflate(s.spreadRadius);
      canvas.drawRRect(shape, s.toPaint());
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CssOuterShadowPainter old) =>
      old.shadows != shadows || old.radius != radius;
}

/// One option of [RaftAgentSelect].
class RaftAgentSelectOption<T> {
  const RaftAgentSelectOption(
    this.value,
    this.label, {
    this.enabled = true,
    this.group,
    this.description,
    this.badge,
    this.badgeKind = RaftSelectBadgeKind.experimental,
    this.badgeInField = true,
    this.leading,
    this.suffix,
    this.suffixInList = true,
    this.onAction,
  });

  /// The non-value action row at the end of the list ("Show all supported"):
  /// it is never selected and leaves the list open ([RaftSelectItem.action]).
  /// [value] only identifies the row.
  const RaftAgentSelectOption.action(
    this.value,
    this.label, {
    required VoidCallback this.onAction,
  }) : enabled = true,
       group = null,
       description = null,
       badge = null,
       badgeKind = RaftSelectBadgeKind.experimental,
       badgeInField = true,
       leading = null,
       suffix = null,
       suffixInList = true;
  final T value;
  final String label;
  final bool enabled;

  /// Group heading, second line, inline badge and trailing suffix; see
  /// [RaftSelectItem]. All opt-in: an option without them renders as before.
  final String? group, description, badge, suffix;

  /// How [badge] is drawn, and whether the closed field shows it too; see
  /// [RaftSelectItem.badgeKind] and [RaftSelectItem.badgeInField].
  final RaftSelectBadgeKind badgeKind;
  final bool badgeInField;
  final Widget? leading;
  final bool suffixInList;
  final VoidCallback? onAction;
}

/// raft-ui Select with `chrome="field"`: trigger = Button(outline, md) merged
/// with the select trigger slot; options open in the raft menu panel.
class RaftAgentSelect<T> extends StatelessWidget {
  const RaftAgentSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.placeholder = 'Select...',
    this.invalid = false,
    this.semanticLabel,
    this.unmatchedLabel,
  });

  /// Shown for a [value] that no option carries (Base UI renders the raw
  /// value when its `items` do not include it); the placeholder otherwise.
  final String? unmatchedLabel;
  final T? value;
  final List<RaftAgentSelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final String placeholder;
  final bool invalid;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) => RaftSelectField<T>(
    value: value,
    chrome: RaftSelectRecipeChrome.field,
    items: [
      for (final option in options)
        if (option.onAction case final action?)
          RaftSelectItem<T>.action(
            value: option.value,
            label: option.label,
            onAction: action,
          )
        else
          RaftSelectItem<T>(
            value: option.value,
            enabled: option.enabled,
            label: option.label,
            group: option.group,
            description: option.description,
            badge: option.badge,
            badgeKind: option.badgeKind,
            badgeInField: option.badgeInField,
            leading: option.leading,
            suffix: option.suffix,
            suffixInList: option.suffixInList,
          ),
    ],
    onChanged: onChanged == null
        ? null
        : (value) {
            if (value != null) onChanged!(value);
          },
    label: semanticLabel,
    placeholder: placeholder,
    unmatchedLabel: unmatchedLabel,
    invalid: invalid,
  );
}

/// Banner `status` axis.
enum RaftAgentBannerStatus { warning, info, destructive, success }

/// raft-ui Banner (status + optional title, description with an inline
/// action): the agent dialogs' call shape over [RaftBanner].
class RaftAgentBanner extends StatelessWidget {
  const RaftAgentBanner({
    super.key,
    required this.status,
    required this.description,
    this.title,
    this.action,
    this.onAction,
    this.actionSeparator = ' ',
    this.backgroundColor,
    this.foregroundColor,
    this.actionForeground,
  });
  final RaftAgentBannerStatus status;

  /// Explicit product caller classes (for example the capacity warning’s
  /// dark:bg-warning-soft and dark:!text-warning-strong). Null keeps the recipe.
  final Color? backgroundColor, foregroundColor, actionForeground;
  final String? title, action;
  final String description, actionSeparator;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => RaftBanner(
    status: switch (status) {
      RaftAgentBannerStatus.warning => RaftBannerRecipeStatus.warning,
      RaftAgentBannerStatus.info => RaftBannerRecipeStatus.info,
      RaftAgentBannerStatus.destructive => RaftBannerRecipeStatus.destructive,
      RaftAgentBannerStatus.success => RaftBannerRecipeStatus.success,
    },
    live: false,
    title: title,
    description: description,
    linkAction: (label: action, onPressed: onAction),
    linkSeparator: actionSeparator,
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    actionForeground: actionForeground,
  );
}

/// A sentence ending in an inline action — `Button variant="link"
/// size="inline"` (`h-auto p-0 align-baseline leading-[inherit]`, bold,
/// foreground): a word in the line that happens to be clickable.
class RaftAgentInlineText extends StatefulWidget {
  const RaftAgentInlineText(
    this.text, {
    super.key,
    this.action,
    this.onAction,
    this.actionSeparator = ' ',
    this.style,
    this.actionForeground,
  });
  final String text, actionSeparator;
  final String? action;
  final VoidCallback? onAction;
  final TextStyle? style;
  final Color? actionForeground;
  @override
  State<RaftAgentInlineText> createState() => _RaftAgentInlineTextState();
}

class _RaftAgentInlineTextState extends State<RaftAgentInlineText> {
  final tap = TapGestureRecognizer();
  @override
  void dispose() {
    tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = RaftRecipeTokens(t);
    final link = RaftButtonRecipe.resolve(
      states: _states(t, {
        if (widget.onAction == null) RaftRecipeStates.disabled,
      }),
      tokens: tokens,
    ).root;
    tap.onTap = widget.onAction;
    final color =
        widget.actionForeground ??
        t.colors['foreground-button-link'] ??
        link.color?.resolve(tokens);
    return RaftCssText.rich(
      TextSpan(
        text: raftText(context, widget.text),
        children: [
          if (widget.action != null) ...[
            TextSpan(text: widget.actionSeparator),
            TextSpan(
              text: raftText(context, widget.action!),
              recognizer: widget.onAction == null ? null : tap,
              mouseCursor: widget.onAction == null
                  ? null
                  : SystemMouseCursors.click,
              style: TextStyle(
                fontWeight: link.fontWeight,
                decoration:
                    t.option('button.linkDecoration', or: 'none') == 'underline'
                    ? TextDecoration.underline
                    : TextDecoration.none,
                color: color?.withValues(alpha: color.a * (link.opacity ?? 1)),
              ),
            ),
          ],
        ],
      ),
      style: widget.style,
    );
  }
}

/// Web `RuntimeFormV2SourceStatusLine`: `mt-1.5 text-caption
/// text-foreground-muted` (or `text-danger-strong`) with an inline strong
/// TextLink Retry or an inline xs Spinner + "Retrying…" while retrying.
class RaftAgentSourceStatus extends StatefulWidget {
  const RaftAgentSourceStatus({
    super.key,
    required this.message,
    this.retryLabel,
    this.onRetry,
    this.retrying = false,
    this.retryingLabel = 'Retrying…',
    this.danger = false,
  });
  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final bool retrying;
  final String retryingLabel;
  final bool danger;

  @override
  State<RaftAgentSourceStatus> createState() => _RaftAgentSourceStatusState();
}

class _RaftAgentSourceStatusState extends State<RaftAgentSourceStatus> {
  final tap = TapGestureRecognizer();

  @override
  void dispose() {
    tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tone = widget.danger
        ? (t.colors['danger-strong'] ?? t.ui.danger)
        : t.muted;
    final style = t.scale(RaftTypeScale.caption, color: tone);
    tap.onTap = widget.retrying ? null : widget.onRetry;
    final showRetry = widget.retryLabel != null && widget.onRetry != null;
    final message = raftText(context, widget.message).trimRight();
    // Web `withInlineActionTail`: the sentence's last grapheme shares a nowrap
    // span with the action, so the action never wraps onto a line alone.
    final lastRune = message.isEmpty
        ? ''
        : String.fromCharCode(message.runes.last);
    final separator = const {'。', '！', '？', '：'}.contains(lastRune)
        ? '\u2060'
        : '\u00a0';
    return Padding(
      padding: const EdgeInsets.only(top: 1.5 * _tw), // mt-1.5
      child: RaftCssText.rich(
        TextSpan(
          text: message,
          children: [
            if (widget.retrying) ...[
              TextSpan(text: separator),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1.5 * _tw, // gap-1.5
                  children: [
                    const ExcludeSemantics(
                      child: RaftSpinner(recipeSize: RaftSpinnerRecipeSize.xs),
                    ),
                    Text(raftText(context, widget.retryingLabel), style: style),
                  ],
                ),
              ),
            ] else if (showRetry) ...[
              TextSpan(text: separator),
              TextSpan(
                text: raftText(context, widget.retryLabel!),
                recognizer: tap,
                mouseCursor: SystemMouseCursors.click,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: t.colors['foreground'],
                ),
              ),
            ],
          ],
        ),
        style: style,
      ),
    );
  }
}

/// Helper paragraph below a control (`mt-1.5 text-caption text-foreground-muted`,
/// or `mt-1 text-caption text-foreground-hint` for an unlisted combobox value).
class RaftAgentFieldNote extends StatelessWidget {
  const RaftAgentFieldNote(
    this.text, {
    super.key,
    this.top = 1.5 * _tw,
    this.hintColor = false,
  });
  final String text;
  final double top;
  final bool hintColor;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Text(
        raftText(context, text),
        style: t.scale(
          RaftTypeScale.caption,
          color: hintColor ? (t.colors['foreground-hint'] ?? t.muted) : t.muted,
        ),
      ),
    );
  }
}

/// CreateAgentDialog `autoJoinChannelName` line: `rounded-container
/// bg-info-soft px-3 py-2 text-footnote font-semibold text-foreground`, a plain
/// persistent context line (not a Banner) that stays until submit. [text] is
/// already localized.
class RaftAgentContextLine extends StatelessWidget {
  const RaftAgentContextLine(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 3 * _tw,
        vertical: 2 * _tw,
      ),
      decoration: BoxDecoration(
        color: t.colors['info-soft'],
        borderRadius: BorderRadius.circular(t.radius),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13, // text-footnote
          height: 18 / 13,
          fontWeight: FontWeight.w600,
          color: t.colors['foreground'],
        ),
      ),
    );
  }
}

/// CreateAgentDialog `prefilledNameNote`: `text-caption text-foreground-hint`
/// paragraph under the name field. [text] is already localized.
class RaftAgentHintNote extends StatelessWidget {
  const RaftAgentHintNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Text(
      text,
      style: TextStyle(
        fontSize: 12, // text-caption
        height: 16 / 12,
        color: t.colors['foreground-hint'] ?? t.muted,
      ),
    );
  }
}

/// RuntimeConfigFields "More" toggle: SectionEyebrow with a 14px chevron
/// and 8px gap; open content sits `mt-3 space-y-3` below.
class RaftAgentMoreDisclosure extends StatelessWidget {
  const RaftAgentMoreDisclosure({
    super.key,
    required this.open,
    required this.onToggle,
    required this.children,
    this.label = 'More',
  });
  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    Widget row({bool hovered = false}) {
      final color = t.colors[hovered ? 'foreground' : 'foreground-hint'];
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RaftIcon(
            open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
            size: 14,
            color: color,
          ),
          const SizedBox(width: _tw * 2),
          RaftSectionEyebrow(raftText(context, label), color: color),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: RaftInteractive(
            onPressed: onToggle,
            builder: (context, state) => Semantics(
              expanded: open,
              child: RaftCssOuterShadow(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(t.radius),
                  boxShadow: state.focusVisible ? t.focusShadows : null,
                ),
                child: row(hovered: state.hovered),
              ),
            ),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.only(top: 3 * _tw), // mt-3
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: t.colors['line-hairline'] ?? t.ui.lineHairline,
                  ),
                ),
              ),
              padding: const EdgeInsets.only(left: 3 * _tw), // pl-3
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 3 * _tw, // stack-y-3
                children: children,
              ),
            ),
          ),
      ],
    );
  }
}

/// Agent DialogCard actions use the shared Dialog footer's `gap-2`.
class RaftAgentDialogFooter extends StatelessWidget {
  const RaftAgentDialogFooter({
    super.key,
    required this.children,
    this.alignment = MainAxisAlignment.end,
  });
  final List<Widget> children;
  final MainAxisAlignment alignment;
  @override
  Widget build(BuildContext context) {
    final footer = RaftDialogSlots.of(context).footer;
    final gap = footer.columnGap ?? 3 * _tw;
    return Wrap(
      alignment: alignment == MainAxisAlignment.end
          ? WrapAlignment.end
          : WrapAlignment.start,
      spacing: gap,
      runSpacing: footer.rowGap ?? gap,
      children: children,
    );
  }
}

/// Height of a `size="lg"` button from the button recipe.
double raftAgentLgButtonHeight(BuildContext context) {
  final t = RaftTokens.of(context);
  return RaftButtonRecipe.resolve(
        variant: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.lg,
        tokens: RaftRecipeTokens(t),
      ).root.height ??
      40;
}

/// Footer action button (`size="lg"`): outline for Cancel, accent for the
/// primary action. Uses the shared raft control.
class RaftAgentDialogButton extends StatelessWidget {
  const RaftAgentDialogButton({
    super.key,
    required this.label,
    this.onPressed,
    this.primary = false,
    this.busy = false,
    this.expand = false,
    this.foreground,
    this.size = RaftButtonRecipeSize.lg,
    this.accent = true,
  });
  final String label;

  /// `size="md"` for the runtime config editor, `lg` for the create dialogs.
  final RaftButtonRecipeSize size;

  /// The primary action uses the `accent` variant (false: `primary`).
  final bool accent;

  /// Explicit caller color; null keeps the shared button default.
  final Color? foreground;
  final VoidCallback? onPressed;
  final bool primary, busy, expand;
  @override
  Widget build(BuildContext context) {
    // `<Button size="lg">`: the recipe-exact shared button (touch target is
    // an overlay, not layout).
    return RaftButton(
      label: label,
      foreground: foreground,
      busy: busy,
      tone: primary
          ? (accent
                ? RaftButtonRecipeVariant.accent
                : RaftButtonRecipeVariant.primary)
          : (RaftTokens.of(context)
                        .option('dialog.cancelSurface', or: 'outline') ==
                    'ghost'
                ? RaftButtonRecipeVariant.ghost
                : RaftButtonRecipeVariant.outline),
      size: size,
      expand: expand,
      onPressed: onPressed,
    );
  }
}

/// Reads a field's column gap so callers can stack fields with the Web form
/// rhythm (`space-y-1`).
const double raftAgentFormGap = _tw; // form `space-y-1`

/// `gap-2` between inline choice chips.
const double raftAgentChipGap = 2 * _tw;

/// `mt-4` between a notice and its footer (needs-computer card).
const double raftAgentSectionGap = 4 * _tw;

/// Web `<Card variant="option" render={<label />}>` holding a Checkbox leading
/// slot, a `CardTitle` and an optional `CardDescription`
/// (RuntimeConfigFields boolean fields).
class RaftAgentOptionCard extends StatelessWidget {
  const RaftAgentOptionCard({
    super.key,
    required this.checked,
    required this.title,
    required this.onChanged,
    this.description,
    this.descriptionWidget,
  });
  final bool checked;
  final String title;
  final String? description;
  final Widget? descriptionWidget;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final card = RaftCardRecipe.resolve(
      variant: RaftCardRecipeVariant.option,
      states: t.recipeStates(responsive: true),
      tokens: tokens,
    );
    final gap = card.header.columnGap ?? 12;
    final rowGap = card.header.rowGap ?? 4;
    final titleStyle = card.title.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final descStyle = card.description.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final leadingMinHeight =
        card.leading.minHeight ??
        (titleStyle.fontSize != null && titleStyle.height != null
            ? titleStyle.fontSize! * titleStyle.height!
            : 20);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null ? null : () => onChanged!(!checked),
      child: RaftRecipeBox(
        style: card.root.withCssUsedBorderWidths(),
        tokens: tokens,
        applyText: false,
        width: double.infinity,
        padding: card.header.padding,
        decorationOverride: (d) => raftSnapBorder(context, d),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: leadingMinHeight),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                alignment: Alignment.centerLeft,
                child: RaftCheckbox(
                  value: checked,
                  onChanged: onChanged,
                  semanticLabel: raftText(context, title),
                ),
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RaftCssText(raftText(context, title), style: titleStyle),
                  if (descriptionWidget != null) ...[
                    SizedBox(height: rowGap),
                    DefaultTextStyle.merge(
                      style: descStyle,
                      child: descriptionWidget!,
                    ),
                  ] else if (description != null) ...[
                    SizedBox(height: rowGap),
                    RaftCssText(
                      raftText(context, description!),
                      style: descStyle,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Web `RuntimeChoiceCombobox` refresh row pinned to the bottom of a live
/// option-source popup: `<ComboboxSeparator />` + `<div class="p-1">` +
/// full-width left-aligned ghost `md` button.
class RaftAgentComboboxRefreshFooter extends StatelessWidget {
  const RaftAgentComboboxRefreshFooter({
    super.key,
    required this.label,
    required this.runningLabel,
    required this.refreshing,
    required this.onRefresh,
    this.buttonKey,
  });
  final String label, runningLabel;
  final bool refreshing;
  final VoidCallback? onRefresh;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final r = RaftComboboxRecipe.resolve(
      inputOwner: RaftComboboxRecipeInputOwner.control,
      states: t.recipeStates(responsive: true),
      tokens: tokens,
    );
    final text = raftText(context, refreshing ? runningLabel : label);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftRecipeBox(style: r.separator, tokens: tokens),
        Padding(
          padding: const EdgeInsets.all(_tw), // p-1
          child: RaftButton(
            key: buttonKey,
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            expand: true,
            busy: refreshing,
            loadingLabel: runningLabel,
            onPressed: refreshing ? null : onRefresh,
            child: SizedBox(
              width: double.infinity,
              child: Text(
                text,
                textAlign: TextAlign.start,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Web `KeyValueInputRow` list + `KeyValueAddButton`: name input, `=`, value
/// input and a ghost icon button per row, then a ghost `md` "Add variable"
/// button. Keeps half-typed rows locally until they have a key.
class RaftAgentKeyValueRows extends StatefulWidget {
  const RaftAgentKeyValueRows({
    super.key,
    required this.entries,
    required this.onChanged,
    this.enabled = true,
    this.hint,
    this.hintWidget,
    this.copySource,
  });

  /// `mb-2 -mt-1 text-caption text-foreground-hint` line above the rows.
  final String? hint;
  final Widget? hintWidget;

  /// Web `RuntimeEnvVarsField`: same-Computer agents whose env vars can be
  /// appended beside "+ Add variable". Null hides the copy action.
  final RaftEnvVarsCopySource? copySource;

  /// The rows when mounted; external updates replace rows only when the
  /// non-empty-key map differs from what this editor holds.
  final List<MapEntry<String, String>> entries;
  final ValueChanged<List<MapEntry<String, String>>> onChanged;
  final bool enabled;
  @override
  State<RaftAgentKeyValueRows> createState() => _RaftAgentKeyValueRowsState();
}

class _EnvCopyFeedback {
  const _EnvCopyFeedback({
    required this.agentName,
    required this.addedCount,
    required this.keptKeys,
  });
  final String agentName;
  final int addedCount;
  final List<String> keptKeys;
}

class _RaftAgentKeyValueRowsState extends State<RaftAgentKeyValueRows> {
  final keys = <TextEditingController>[], values = <TextEditingController>[];
  _EnvCopyFeedback? _copyFeedback;

  Map<String, String> _asMap(Iterable<MapEntry<String, String>> rows) => {
    for (final e in rows)
      if (e.key.trim().isNotEmpty) e.key.trim(): e.value,
  };

  Map<String, String> _currentMap() => {
    for (var i = 0; i < keys.length; i++)
      if (keys[i].text.trim().isNotEmpty) keys[i].text.trim(): values[i].text,
  };

  bool _sameMap(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
    }
    return true;
  }

  void _load(List<MapEntry<String, String>> entries) {
    for (final c in [...keys, ...values]) {
      c.dispose();
    }
    keys.clear();
    values.clear();
    for (final e in entries) {
      keys.add(TextEditingController(text: e.key));
      values.add(TextEditingController(text: e.value));
    }
  }

  @override
  void initState() {
    super.initState();
    _load(widget.entries);
  }

  @override
  void didUpdateWidget(RaftAgentKeyValueRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Web clears the copy status when the target Computer or runtime changes.
    if (widget.copySource?.resetKey != oldWidget.copySource?.resetKey) {
      _copyFeedback = null;
    }
    if (!_sameMap(_asMap(widget.entries), _currentMap())) {
      _load(widget.entries);
    }
  }

  @override
  void dispose() {
    for (final c in [...keys, ...values]) {
      c.dispose();
    }
    super.dispose();
  }

  void report() => widget.onChanged([
    for (var i = 0; i < keys.length; i++)
      MapEntry(keys[i].text, values[i].text),
  ]);

  /// Web `handleCopyFromAgent`: append the candidate's variables without
  /// overwriting existing keys (case-insensitive) and say what happened.
  void _applyCopy(RaftEnvVarsCopyCandidate candidate) {
    final current = [
      for (var i = 0; i < keys.length; i++)
        MapEntry(keys[i].text, values[i].text),
    ];
    final merged = mergeRaftCopiedEnvVars(current, candidate.entries);
    setState(() {
      if (merged.addedCount > 0) _load(merged.next);
      _copyFeedback = _EnvCopyFeedback(
        agentName: candidate.name,
        addedCount: merged.addedCount,
        keptKeys: merged.keptKeys,
      );
    });
    if (merged.addedCount > 0) report();
  }

  String _feedbackText(BuildContext context, _EnvCopyFeedback f) {
    final names = f.keptKeys.join(', ');
    if (f.addedCount > 0) {
      return f.keptKeys.isEmpty
          ? raftFormat(context, 'Copied {count} from {agent}.', {
              'count': '${f.addedCount}',
              'agent': f.agentName,
            })
          : raftFormat(
              context,
              'Copied {count} from {agent}. Kept your {names}.',
              {
                'count': '${f.addedCount}',
                'agent': f.agentName,
                'names': names,
              },
            );
    }
    return f.keptKeys.isEmpty
        ? raftFormat(context, 'Nothing new to copy from {agent}.', {
            'agent': f.agentName,
          })
        : raftFormat(
            context,
            'Nothing new to copy from {agent}. Kept your {names}.',
            {'agent': f.agentName, 'names': names},
          );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2 * _tw, // space-y-2
      children: [
        for (var i = 0; i < keys.length; i++)
          LayoutBuilder(
            key: ValueKey('env-row-${keys[i].hashCode}'),
            builder: (context, constraints) => Row(
              spacing: 2 * _tw, // gap-2
              children: [
                SizedBox(
                  width: constraints.maxWidth.isFinite
                      ? constraints.maxWidth / 3
                      : 112,
                  child: RaftAgentTextInput(
                    key: ValueKey('env-key-$i'),
                    controller: keys[i],
                    semanticLabel: tr('Environment variable name'),
                    placeholder: tr('KEY'),
                    enabled: widget.enabled,
                    onChanged: (_) => report(),
                  ),
                ),
                RaftCssText(
                  '=',
                  style: t.scale(
                    RaftTypeScale.monoCode,
                    mono: true,
                    color: t.colors['foreground-hint'] ?? t.muted,
                  ),
                ),
                Expanded(
                  child: RaftAgentTextInput(
                    key: ValueKey('env-value-$i'),
                    controller: values[i],
                    semanticLabel: raftFormat(context, 'Value for {name}', {
                      'name': keys[i].text.isEmpty
                          ? tr('environment variable')
                          : keys[i].text,
                    }),
                    placeholder: tr('value'),
                    enabled: widget.enabled,
                    onChanged: (_) => report(),
                  ),
                ),
                RaftIconButton(
                  key: ValueKey('env-remove-$i'),
                  glyph: RaftGlyph.trash2,
                  tooltip: tr('Remove Environment Variable'),
                  visualSize: 32,
                  minimumTargetSize: 32,
                  glyphSize: 16,
                  variant: RaftControlVariant.ghost,
                  onPressed: widget.enabled
                      ? () {
                          setState(() {
                            keys.removeAt(i).dispose();
                            values.removeAt(i).dispose();
                          });
                          report();
                        }
                      : null,
                ),
              ],
            ),
          ),
        // Web: `flex flex-wrap items-center gap-2` around "+ Add variable"
        // and "Copy from an agent".
        Wrap(
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2 * _tw,
          runSpacing: 2 * _tw,
          children: [
            RaftButton(
              key: const ValueKey('env-add'),
              label: tr('Add variable'),
              glyph: RaftGlyph.plus,
              tone: RaftButtonRecipeVariant.ghost,
              size: RaftButtonRecipeSize.md,
              onPressed: widget.enabled
                  ? () {
                      setState(() {
                        keys.add(TextEditingController());
                        values.add(TextEditingController());
                      });
                      report();
                    }
                  : null,
            ),
            if (widget.copySource case final source?)
              RaftEnvVarsCopyMenu(
                source: source,
                enabled: widget.enabled,
                onPick: _applyCopy,
              ),
          ],
        ),
        if (_copyFeedback case final feedback?)
          () {
            final base = t.scale(
              RaftTypeScale.caption,
              color: t.colors['foreground-muted'] ?? t.muted,
            );
            final mono = t.scale(
              RaftTypeScale.caption,
              mono: true,
              color: t.colors['foreground-muted'] ?? t.muted,
            );
            return Semantics(
              liveRegion: true,
              child: raftEnvVarsCopyNamesSpan(
                _feedbackText(context, feedback),
                feedback.keptKeys.join(', '),
                base: base,
                mono: mono,
              ),
            );
          }(),
      ],
    );
    if (widget.hint == null && widget.hintWidget == null) return rows;
    final hintStyle = t.scale(
      RaftTypeScale.caption,
      color: t.colors['foreground-hint'] ?? t.muted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Web `RuntimeEnvVarsField`: the hint is a field child
        // `<p class="mb-2 -mt-1">` inside the field's `gap-1.5` column — 2px
        // below the label (the field's `labelGap: 2`) and 14px (6 + 8) above
        // the rows.
        Padding(
          padding: const EdgeInsets.only(bottom: 3.5 * _tw),
          child: widget.hintWidget != null
              ? DefaultTextStyle.merge(
                  style: hintStyle,
                  child: widget.hintWidget!,
                )
              : RaftCssText(raftText(context, widget.hint!), style: hintStyle),
        ),
        rows,
      ],
    );
  }
}

// Internal bridge for the canonical Dialog namespace. Hidden from raft_ui.dart;
// the old public widget remains a compatibility adapter, with one current paint.
Widget buildAgentDialog({
  Key? key,
  required String title,
  required List<Widget> children,
  VoidCallback? onClose,
  VoidCallback? onBackdrop,
  double? maxWidth,
  Key? surfaceKey,
  bool bare = false,
  bool plainCard = false,
  Widget? footer,
  double? footerGap,
  Widget? sheetCommit,
}) => RaftAgentDialogCard(
  key: key,
  title: title,
  onClose: onClose,
  onBackdrop: onBackdrop,
  maxWidth: maxWidth,
  surfaceKey: surfaceKey,
  bare: bare,
  plainCard: plainCard,
  footer: footer,
  footerGap: footerGap,
  sheetCommit: sheetCommit,
  children: children,
);
