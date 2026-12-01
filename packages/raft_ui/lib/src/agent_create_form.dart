// generated raft-ui recipes the same way the Web client composes them:

import 'form_controls.dart' show RaftTextInput, RaftTextarea, RaftField;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'banner.dart' show RaftBanner;
import 'select_field.dart';

import 'components.dart';
import 'design_primitives.dart';
import 'form_presentation.dart';
import 'dialog_card.dart' show RaftModalBackdrop;
import 'overlays/dialog.dart' show RaftDialog, RaftDialogSlots, showRaftDialog;
import 'icons.dart';
import 'list_items.dart' show RaftSectionEyebrow;
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'recipes/recipe_runtime.dart';
import 'recipes/token_binding.dart';
import 'recipes/banner.g.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/select.g.dart';
import 'theme.dart';

RaftRecipeStates _states(RaftTokens t, [Set<String> flags = const {}]) =>
    RaftRecipeStates({...flags, if (t.dark) RaftRecipeStates.dark});

const double _tw = 4;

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
  });

  final Widget? footer;
  final double? footerGap;

  final bool plainCard;

  final bool bare;

  final Key? surfaceKey;
  final String title;
  final List<Widget> children;
  final VoidCallback? onClose;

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
    final footerRow = widget.footer;
    final body = KeyedSubtree(
      key: _body,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.children,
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
      child: body,
    );
    return widget.bare || RaftFormFrame.framedOf(context)
        ? card
        : RaftModalBackdrop(onBackdrop: onBackdrop, child: card);
  }
}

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
    final glyph = size.target("& svg:not([class*='size-'])")?.width ?? 16;
    return RaftIconButton(
      glyph: RaftGlyph.x,
      tooltip: 'Close',
      visualSize: size.width ?? 28,
      minimumTargetSize: size.width ?? 28,
      glyphSize: glyph,
      variant: RaftControlVariant.ghost,
      onPressed: onPressed,
    );
  }
}

class RaftStableField extends StatelessWidget {
  const RaftStableField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.hint,
    this.error,
    this.counter,
    this.labelAccessory,
    this.belowControl = const [],
    this.belowDescription,
    this.hintBuilder,
  });
  final String label;
  final Widget child;
  final bool required;
  final String? hint, error, counter;
  final Widget? labelAccessory;
  final List<Widget> belowControl;

  final Widget? belowDescription;

  final Widget Function(BuildContext context, TextStyle style)? hintBuilder;

  @override
  Widget build(BuildContext context) => RaftField(
    label: label,
    required: required,
    hint: hint,
    error: error,
    counter: counter,
    labelAccessory: labelAccessory,
    belowControl: belowControl,
    belowDescription: belowDescription,
    hintBuilder: hintBuilder,
    reserveMessage: true,
    child: child,
  );
}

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
    this.rows = 3,
    this.maxLength,
    this.onChanged,
    this.semanticLabel,
    this.focusNode,
    this.trailing,
    this.onTap,
    this.onKeyEvent,
  });
  final TextEditingController controller;
  final String? placeholder, semanticLabel;
  final bool invalid, readOnly, enabled, obscure, multiline;
  final int rows;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  final FocusNode? focusNode;

  final Widget? trailing;
  final VoidCallback? onTap;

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
            maxLength: maxLength,
            onChanged: onChanged,
            semanticLabel: semanticLabel,
            focusNode: focusNode,
            trailing: trailing,
            onTap: onTap,
            onKeyEvent: onKeyEvent,
          );
  }
}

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

class RaftAgentSelectOption<T> {
  const RaftAgentSelectOption(
    this.value,
    this.label, {
    this.enabled = true,
    this.group,
    this.description,
    this.badge,
    this.suffix,
    this.suffixInList = true,
    this.onAction,
  });

  const RaftAgentSelectOption.action(
    this.value,
    this.label, {
    required VoidCallback this.onAction,
  }) : enabled = true,
       group = null,
       description = null,
       badge = null,
       suffix = null,
       suffixInList = true;
  final T value;
  final String label;
  final bool enabled;

  final String? group, description, badge, suffix;
  final bool suffixInList;
  final VoidCallback? onAction;
}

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
    height: RaftTokens.of(context).size('size.fieldSelect', fallback: 36),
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

enum RaftAgentBannerStatus { warning, info, destructive, success }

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
                decoration: TextDecoration.underline,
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

class RaftAgentSourceStatus extends StatelessWidget {
  const RaftAgentSourceStatus({
    super.key,
    required this.message,
    this.retryLabel,
    this.onRetry,
  });
  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftAgentInlineText(
      message,
      action: retryLabel,
      onAction: onRetry,
      style: TextStyle(fontSize: 12, height: 16 / 12, color: t.muted),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 2 * _tw), // mt-2
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: t.colors['line-muted']!, width: 2),
          ),
        ),
        padding: const EdgeInsets.only(left: 2 * _tw), // pl-2
        child: text,
      ),
    );
  }
}

class RaftAgentFieldNote extends StatelessWidget {
  const RaftAgentFieldNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 1.5 * _tw),
      child: Text(
        raftText(context, text),
        style: TextStyle(fontSize: 12, height: 16 / 12, color: t.muted),
      ),
    );
  }
}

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
          for (final child in children) ...[
            const SizedBox(height: 3 * _tw), // mt-3 / space-y-3
            child,
          ],
      ],
    );
  }
}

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

  final RaftButtonRecipeSize size;

  final bool accent;

  final Color? foreground;
  final VoidCallback? onPressed;
  final bool primary, busy, expand;
  @override
  Widget build(BuildContext context) {
    return RaftButton(
      label: label,
      foreground: foreground,
      busy: busy,
      tone: primary
          ? (accent
                ? RaftButtonRecipeVariant.accent
                : RaftButtonRecipeVariant.primary)
          : RaftButtonRecipeVariant.ghost,
      size: size,
      expand: expand,
      onPressed: onPressed,
    );
  }
}

const double raftAgentFormGap = _tw; // form `space-y-1`

const double raftAgentSectionGap = 4 * _tw;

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
  children: children,
);
