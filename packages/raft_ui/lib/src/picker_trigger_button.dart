import 'package:flutter/material.dart';

import 'control_typography.dart';
import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'icons.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'tooltip.dart' show RaftTooltip;
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'recipes/picker_trigger_button.g.dart';
import 'recipes/recipe_runtime.dart' show RaftSlotStyle;
import 'text_scaling.dart';
import 'theme.dart';

class RaftPickerTriggerButton extends StatelessWidget {
  const RaftPickerTriggerButton({
    super.key,
    required this.label,
    this.onPressed,
    this.glyph,
    this.trailingGlyph = RaftGlyph.chevronDown,
    this.inlineIndicator = false,
    this.selected = false,
    this.invalid = false,
    this.enabled = true,
    this.tooltip,
    this.semanticLabel,
    this.focusNode,
    this.value,
    this.valueSlot,
    this.labelHidden = false,
    this.fitToolbar = false,
    this.snapToDevicePixels = false,
    this.restyle,
  });

  final String label;
  final VoidCallback? onPressed;

  final RaftGlyph? glyph, trailingGlyph;

  final bool inlineIndicator;

  final bool selected, invalid, enabled;
  final String? tooltip, semanticLabel;
  final FocusNode? focusNode;

  final bool fitToolbar;
  final bool snapToDevicePixels;

  final String? value;
  final RaftSlotStyle? valueSlot;
  final bool labelHidden;

  final RaftSlotStyle Function(RaftSlotStyle style)? restyle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    final canActivate = enabled && onPressed != null;
    final nativeLabel = RaftControlTypography.appliesIn(context);
    final exactLabelHeight =
        Theme.of(context).platform == TargetPlatform.android &&
        nativeLabel &&
        RaftScaled.grows(context);
    final snapLabel = snapToDevicePixels && !nativeLabel;
    final trigger = RaftInteractive(
      onPressed: canActivate ? onPressed : null,
      focusNode: focusNode,
      semanticLabel:
          semanticLabel ??
          [
            raftText(context, label),
            if (value != null && value!.isNotEmpty) value!,
          ].join(' '),
      builder: (context, st) {
        var style = RaftPickerTriggerButtonRecipe.resolve(
          states: t.recipeStates(
            responsive: true,
            hovered: st.hovered,
            pressed: st.pressed,
            focusVisible: st.focusVisible,
            disabled: !canActivate,
            extra: [
              if (selected) 'data-has-value',
              if (invalid) 'data-invalid',
            ],
          ),
          tokens: rt,
        ).base;
        if (restyle != null) style = restyle!(style);
        final glyphExtent = style.target("& svg:not([class*='size-'])")!.width!;
        final indicator = trailingGlyph == null
            ? null
            : RaftIcon(
                trailingGlyph!,
                size: inlineIndicator ? glyphExtent : 14,
                color: t.ui.foregroundHint,
              );
        return RaftRecipeBox(
          style: style,
          tokens: rt,
          controlLabel: true,
          child: Builder(
            builder: (context) => Row(
              mainAxisSize: MainAxisSize.min,
              spacing: style.columnGap ?? 0,
              children: [
                if (glyph != null)
                  RaftIcon(
                    glyph!,
                    size: glyphExtent,
                    color: DefaultTextStyle.of(context).style.color,
                  ),
                for (final (text, labelStyle) in [
                  if (!labelHidden) (raftText(context, label), null),
                  if (value != null && value!.isNotEmpty)
                    (
                      value!,
                      valueSlot?.text(
                        rt,
                        base: DefaultTextStyle.of(context).style,
                      ),
                    ),
                ])
                  if (snapLabel || exactLabelHeight)
                    RaftCssText(
                      text,
                      style: labelStyle,
                      maxLines: 1,
                      controlLabel: true,
                    )
                  else
                    Text(text, style: labelStyle, maxLines: 1),
                if (indicator != null)
                  inlineIndicator
                      ? indicator
                      : SizedBox.square(
                          dimension: fitToolbar ? 14 : 16,
                          child: Center(child: indicator),
                        ),
              ],
            ),
          ),
        );
      },
    );
    final button = snapLabel ? RaftCssPixelSnap(child: trigger) : trigger;
    return tooltip == null
        ? button
        : RaftTooltip(message: raftText(context, tooltip!), child: button);
  }
}
