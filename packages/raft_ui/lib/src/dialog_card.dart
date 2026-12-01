// generated `buttonVariants` recipe with the call-site class overrides those
import 'form_controls.dart' show RaftField, RaftTextInput, RaftTextarea;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'form_presentation.dart';
import 'overlays/dialog.dart' show RaftDialog, showRaftDialog;
import 'dialog_surface.dart';
import 'presentation.dart' show RaftSurfaceForm;
import 'system_inset.dart';

import 'package:flutter/rendering.dart';

import 'dismiss_scope.dart';
import 'icons.dart';
import 'localization.dart';
import 'raft/ui_tokens.dart' show raftChromeBlend;
import 'recipes/button_variants.g.dart';
import 'raft/button.dart' show RaftButton;
import 'tokens/tokens.dart' show RaftDesktopMetrics;
import 'recipes/recipe_runtime.dart';
import 'status_bar.dart';
import 'theme.dart';

abstract final class RaftTextSteps {
  static const xs = (12.0, 16.0);
  static const sm = (14.0, 20.0);
  static const base = (16.0, 24.0);
  static const lg = (18.0, 28.0);
  static const xl = (20.0, 28.0);
}

TextStyle raftCssTextStyle({
  required String family,
  required (double, double) step,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double trackingEm = 0,
}) => TextStyle(
  fontFamily: family,
  fontSize: step.$1,
  height: step.$2 / step.$1,
  fontWeight: weight,
  color: color,
  letterSpacing: trackingEm * step.$1,
  leadingDistribution: TextLeadingDistribution.even,
);

class RaftRecipeButton extends StatelessWidget {
  const RaftRecipeButton({
    super.key,
    this.label,
    this.glyph,
    this.glyphSize,
    this.child,
    this.onPressed,
    this.variant = RaftButtonRecipeVariant.default_,
    this.size = RaftButtonRecipeSize.md,
    this.padding,
    this.textStep,
    this.expand = false,
    this.disabled = false,
    this.tooltip,
    this.foreground,
    this.gap,
    this.fontWeight,
    this.focusNode,
    this.glyphTrailing = false,
    this.focusRing = false,
    this.disabledOpacity,
    this.underline = false,
    this.autoHeight = false,
    this.squareExtent,
    this.metricsKey,
  });

  final double? squareExtent;

  final String? metricsKey;

  final bool underline;

  final bool autoHeight;

  final double? disabledOpacity;

  final bool focusRing;

  final FocusNode? focusNode;

  final bool glyphTrailing;

  final FontWeight? fontWeight;
  final String? label;
  final RaftGlyph? glyph;
  final double? glyphSize;
  final Widget? child;
  final VoidCallback? onPressed;
  final RaftButtonRecipeVariant variant;
  final RaftButtonRecipeSize size;
  final EdgeInsets? padding;
  final (double, double)? textStep;
  final bool expand, disabled;
  final String? tooltip;
  final Color? foreground;

  final double? gap;
  @override
  Widget build(BuildContext context) => RaftButton(
    label: label ?? '',
    child: child,
    glyph: glyph,
    onPressed: onPressed,
    disabled: disabled,
    tone: variant,
    size: size,
    padding: padding,
    textStep: textStep,
    expand: expand,
    semanticLabel: tooltip,
    foreground: foreground,
    gap: gap,
    fontWeight: fontWeight,
    focusNode: focusNode,
    iconInlineStart: false,
    iconInlineEnd: glyphTrailing,
    focusRing: focusRing,
    disabledOpacity: disabledOpacity,
    underline: underline,
    autoHeight: autoHeight,
    physicalHeight: squareExtent,
    visualWidth: squareExtent,
    metricsKey: metricsKey,
  );
}

class RaftCloseButton extends StatelessWidget {
  const RaftCloseButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Close',
  });
  final VoidCallback? onPressed;
  final String tooltip;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (t.desktop) {
      const bar = RaftDesktopMetrics.barButtonSize;
      return RaftButton(
        tone: RaftButtonRecipeVariant.ghost,
        size: RaftButtonRecipeSize.iconMd,
        glyph: RaftGlyph.x,
        semanticLabel: raftText(context, tooltip),
        onPressed: onPressed,
        foreground: t.colors['foreground-muted'],
        physicalHeight: bar,
        visualWidth: bar,
        styleBuilder: (context, state, style) => style.copyWith(
          properties: {
            ...style.properties,
            for (final corner in [
              'top-left',
              'top-right',
              'bottom-left',
              'bottom-right',
            ])
              'border-$corner-radius': const CssNum(
                RaftDesktopMetrics.barButtonRadius,
                'px',
              ),
          },
        ),
      );
    }
    return RaftRecipeButton(
      variant: RaftButtonRecipeVariant.ghost,
      size: RaftButtonRecipeSize.iconMd,
      glyph: RaftGlyph.x,
      tooltip: raftText(context, tooltip),
      onPressed: onPressed,
      foreground: t.colors['foreground-muted'],
    );
  }
}

class RaftThreadViewButton extends StatelessWidget {
  const RaftThreadViewButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'View in thread',
  });
  final VoidCallback? onPressed;
  final String tooltip;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final color = t.colors['foreground-muted']!;
    return RaftRecipeButton(
      variant: RaftButtonRecipeVariant.ghost,
      size: RaftButtonRecipeSize.iconSm,
      tooltip: raftText(context, tooltip),
      onPressed: onPressed,
      foreground: color,
      child: RaftThreadIcon(size: 14, color: color),
    );
  }
}

class RaftModalBackdrop extends StatefulWidget {
  const RaftModalBackdrop({super.key, required this.child, this.onBackdrop});
  final Widget child;

  final VoidCallback? onBackdrop;

  @override
  State<RaftModalBackdrop> createState() => _RaftModalBackdropState();
}

class _RaftModalBackdropState extends State<RaftModalBackdrop> {
  final _slot = GlobalKey(debugLabel: 'modal backdrop child');

  @override
  Widget build(BuildContext context) {
    final form = RaftFormFrame.maybeOf(context);
    if (form != null) {
      final content = KeyedSubtree(key: _slot, child: widget.child);
      return form == RaftSurfaceForm.sheet
          ? content
          : LayoutBuilder(
              builder: (context, box) => box.hasBoundedHeight
                  ? SingleChildScrollView(child: content)
                  : content,
            );
    }
    final child = widget.child, onBackdrop = widget.onBackdrop;
    final t = RaftTokens.of(context);
    final blur = t.size('blur.modalBackdrop', fallback: 2);
    final scrim = RaftDialogNested.of(context)
        ? t.colors['layer-backdrop-nested']!
        : t.colors['layer-backdrop']!;
    return RaftStatusBarSource(
      color: scrim,
      overlay: true,
      child: BackdropFilter(
        enabled: blur > 0,
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: RaftDialogBackdrop(
          child: _FoldAvoiding(
            child: LayoutBuilder(
              builder: (context, box) {
                Widget content = _PixelCenter(child: child);
                if (onBackdrop != null) {
                  content = GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onBackdrop,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _PixelCenter(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {},
                          excludeFromSemantics: true,
                          child: child,
                        ),
                      ),
                    ),
                  );
                } else {
                  content = Padding(
                    padding: const EdgeInsets.all(16),
                    child: content,
                  );
                }
                final inset = raftBottomInset(context);
                final cap = box.hasBoundedHeight
                    ? math.max(0.0, box.maxHeight - inset - 32)
                    : null;
                return SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: inset),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: box.hasBoundedHeight
                          ? math.max(0, box.maxHeight - inset)
                          : 0,
                    ),
                    child: RaftModalCardCap(maxHeight: cap, child: content),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class RaftModalCardCap extends InheritedWidget {
  const RaftModalCardCap({
    super.key,
    required this.maxHeight,
    required super.child,
  });
  final double? maxHeight;

  static double? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftModalCardCap>()?.maxHeight;

  @override
  bool updateShouldNotify(RaftModalCardCap oldWidget) =>
      maxHeight != oldWidget.maxHeight;
}

class _FoldAvoiding extends StatelessWidget {
  const _FoldAvoiding({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DisplayFeatureSubScreen(child: child);
}

class _PixelCenter extends SingleChildRenderObjectWidget {
  const _PixelCenter({required Widget child}) : super(child: child);
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPixelCenter();
}

class _RenderPixelCenter extends RenderShiftedBox {
  _RenderPixelCenter() : super(null);
  Offset _snap = Offset.zero;
  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(
      Size(
        constraints.hasBoundedWidth ? constraints.maxWidth : child.size.width,
        constraints.hasBoundedHeight
            ? constraints.maxHeight
            : child.size.height,
      ),
    );
    final at = Offset(
      (size.width - child.size.width) / 2,
      (size.height - child.size.height) / 2,
    );
    (child.parentData! as BoxParentData).offset = at;
    double up(double v) => v - v.floorToDouble() == .5 ? .5 : 0;
    _snap = Offset(up(at.dx), up(at.dy));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    final at = (child.parentData! as BoxParentData).offset;
    context.paintChild(child, offset + at + _snap);
  }
}

Future<T?> showRaftModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showRaftDialog<T>(context: context, modal: true, builder: builder);

RawDialogRoute<T> raftModalRoute<T>({
  required WidgetBuilder builder,
  RouteSettings? settings,
}) => RawDialogRoute<T>(
  barrierDismissible: false,
  barrierColor: Colors.transparent,
  transitionDuration: Duration.zero,
  settings: settings,
  pageBuilder: (context, _, _) => RaftDismissScope(
    child: Material(type: MaterialType.transparency, child: builder(context)),
  ),
);

class RaftDialogCard extends StatelessWidget {
  const RaftDialogCard({
    super.key,
    required this.title,
    required this.onClose,
    required this.child,
    this.maxWidth = 448,
    this.titleGlyph,
    this.actions,
    this.footer,
    this.footerGap = 16,
    this.description,
  });
  final String title;
  final VoidCallback onClose;
  final Widget child;
  final double maxWidth, footerGap;

  final String? description;
  final RaftGlyph? titleGlyph;
  final Widget? actions, footer;
  @override
  Widget build(BuildContext context) => RaftDialog.card(
    title: title,
    onClose: onClose,
    maxWidth: maxWidth,
    titleGlyph: titleGlyph,
    actions: actions,
    footer: footer,
    footerGap: footerGap,
    description: description,
    child: child,
  );
}

class RaftProductFormField extends StatelessWidget {
  const RaftProductFormField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.optional = false,
    this.labelWeight,
    this.hint,
    this.error,
    this.family,
  });
  final String label;
  final Widget child;
  final bool required, optional;
  final FontWeight? labelWeight;
  final String? hint, error;

  final String? family;
  @override
  Widget build(BuildContext context) => RaftField(
    label: label,
    required: required,
    optional: optional,
    hint: hint,
    error: error,
    child: child,
  );
}

class RaftDialogSectionEyebrow extends StatelessWidget {
  const RaftDialogSectionEyebrow(
    this.text, {
    super.key,
    this.padding = EdgeInsets.zero,
    this.background,
    this.color,
  });
  final String text;
  final EdgeInsets padding;
  final Color? background, color;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final label = raftText(context, text);
    return Container(
      width: double.infinity,
      padding: padding,
      color: background,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: raftCssTextStyle(
          family: t.headingFont,
          step: RaftTextSteps.xs,
          weight: FontWeight.w700,
          color: color ?? t.colors['foreground-muted'],
        ),
      ),
    );
  }
}

class RaftDialogTextInput extends StatelessWidget {
  const RaftDialogTextInput({
    super.key,
    required this.controller,
    this.placeholder,
    this.multiline = false,
    this.autofocus = false,
    this.enabled = true,
    this.leadingGlyph,
    this.onChanged,
    this.onSubmitted,
    this.fieldKey,
    this.semanticLabel,
    this.obscure = false,
    this.readOnly = false,
    this.mono = false,
    this.focusRingFollowsInputModality = false,
  });
  final TextEditingController controller;
  final String? placeholder, semanticLabel;

  final bool multiline, autofocus, enabled, obscure, readOnly, mono;

  final bool focusRingFollowsInputModality;
  final RaftGlyph? leadingGlyph;
  final ValueChanged<String>? onChanged, onSubmitted;
  final Key? fieldKey;
  @override
  Widget build(BuildContext context) {
    final hint = placeholder == null ? null : raftText(context, placeholder!);
    final label = semanticLabel == null
        ? null
        : raftText(context, semanticLabel!);
    final tokens = RaftTokens.of(context);
    final selection = tokens.colors['selection'];
    final input = multiline
        ? RaftTextarea(
            controller: controller,
            hintText: hint,
            semanticLabel: label,
            fieldKey: fieldKey,
            autofocus: autofocus,
            enabled: enabled,
            readOnly: readOnly,
            onChanged: onChanged,
            mono: mono,
            textStep: mono ? RaftTextSteps.xs : null,
            growsWithScale: true,
          )
        : RaftTextInput(
            controller: controller,
            hintText: hint,
            semanticLabel: label,
            fieldKey: fieldKey,
            autofocus: autofocus,
            enabled: enabled,
            readOnly: readOnly,
            obscureText: obscure,
            leadingGlyph: leadingGlyph,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            mono: mono,
            focusRingFollowsInputModality: focusRingFollowsInputModality,
            textStep: mono ? RaftTextSteps.xs : null,
          );
    return TextSelectionTheme(
      data: TextSelectionTheme.of(context).copyWith(
        selectionColor: selection != null && !multiline && tokens.card.a == 1
            ? raftChromeBlend(selection, tokens.card)
            : selection,
      ),
      child: input,
    );
  }
}
