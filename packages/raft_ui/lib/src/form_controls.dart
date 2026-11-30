import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'focus_visible.dart';
import 'hover_region.dart';
import 'icons.dart';
import 'input_group_size.dart';
import 'kbd.dart';
import 'label.dart';
import 'localization.dart' show raftText;
import 'panel_layout.dart' show RaftCssLineBox;
import 'raft/blink_snap.dart';
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;
import 'raft/css_box.dart';
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'recipes/field.g.dart' as gen;
import 'recipes/input.g.dart';
import 'recipes/input_group.g.dart';
import 'recipes/label.g.dart';
import 'recipes/recipe_router.dart' show resolveAuthoredClasses;
import 'recipes/recipe_runtime.dart';
import 'recipes/textarea.g.dart';
import 'recipes/textarea_counter.g.dart';
import 'tap_slop.dart';
import 'text_scaling.dart' show RaftScaled;
import 'text_selection_toolbar.dart';
import 'theme.dart';

const double _tw = 4;

class RaftField extends StatelessWidget {
  const RaftField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.optional = false,
    this.optionalLabel = '(optional)',
    this.hint,
    this.error,
    this.compact = false,
    this.labelAccessory,
    this.labelAction,
    this.counter,
    this.reserveMessage = false,
    this.belowControl = const [],
    this.belowDescription,
    this.hintBuilder,
  });

  final String label, optionalLabel;
  final String? hint, error, counter;
  final Widget child;
  final Widget? labelAccessory, labelAction, belowDescription;
  final List<Widget> belowControl;
  final bool required, optional, compact, reserveMessage;
  final Widget Function(BuildContext context, TextStyle style)? hintBuilder;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final states = t.recipeStates(
      responsive: true,
      extra: [if (error != null) 'group/field:data-invalid'],
    );
    final f = gen.RaftFieldRecipe.resolve(
      size: compact ? gen.RaftFieldRecipeSize.sm : gen.RaftFieldRecipeSize.md,
      states: states,
      tokens: rt,
    );
    final l = RaftLabelRecipe.resolve(
      size: compact ? RaftLabelRecipeSize.sm : RaftLabelRecipeSize.md,
      states: states,
      tokens: rt,
    );
    final base = DefaultTextStyle.of(context).style;
    final labelStyle = f.label.text(rt, base: base);
    final labelText = Text.rich(
      style: labelStyle,
      raftLabelSpan(
        context,
        text: label,
        style: labelStyle,
        recipe: l,
        tokens: rt,
        required: required,
        optional: optional,
        optionalLabel: optionalLabel,
      ),
    );
    final message = error ?? hint;
    final descStyle = f.description.text(rt, base: base);
    final messageText = message == null
        ? null
        : error == null && hintBuilder != null
        ? hintBuilder!(context, descStyle)
        : Text(
            raftText(context, message),
            style: error != null ? f.error.text(rt, base: base) : descStyle,
          );
    final counterText = counter == null
        ? null
        : Text(
            counter!,
            style: RaftTextareaCounterRecipe.resolve(
              states: states,
              tokens: rt,
            ).root.text(rt, base: base),
          );
    final messageRow = reserveMessage || counterText != null
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _tw * 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child:
                      messageText ??
                      ExcludeSemantics(child: Text('\u00a0', style: descStyle)),
                ),
                if (counterText != null) ...[
                  const SizedBox(width: _tw * 2),
                  counterText,
                ],
              ],
            ),
          )
        : messageText;
    final gap = f.root.rowGap ?? 0;
    final labelRow = labelAccessory == null && labelAction == null
        ? labelText
        : reserveMessage && labelAccessory != null
        ? Row(
            spacing: _tw * 2,
            children: [
              Expanded(child: labelText),
              SizedBox(
                height:
                    (_tw * 8 -
                            2 *
                                t.size(
                                  'space.fieldLabelAccessoryOutset',
                                  fallback: 0,
                                ))
                        .clamp(0, double.infinity),
                child: OverflowBox(
                  fit: OverflowBoxFit.deferToChild,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: labelAccessory!,
                ),
              ),
            ],
          )
        : Row(
            spacing: labelAction == null ? _tw : _tw * 2,
            children: [
              Expanded(
                child: Row(
                  spacing: _tw,
                  children: [
                    Flexible(child: labelText),
                    ?labelAccessory,
                  ],
                ),
              ),
              if (labelAction != null)
                // Reached after the control in focus order.
                FocusTraversalOrder(
                  order: const NumericFocusOrder(2),
                  child: labelAction!,
                ),
            ],
          );
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        labelRow,
        if (labelAction == null)
          child
        else
          FocusTraversalOrder(order: const NumericFocusOrder(1), child: child),
        ...belowControl,
        if (messageRow != null)
          Semantics(liveRegion: error != null, child: messageRow),
      ],
    );
    final field = labelAction == null
        ? column
        : FocusTraversalGroup(policy: OrderedTraversalPolicy(), child: column);
    final below = belowDescription;
    if (below == null) return field;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field,
        _RaftEmptyHidden(
          key: const ValueKey('field-below-description'),
          top: gap,
          bottom: _tw * 4,
          child: below,
        ),
      ],
    );
  }
}

class _RaftEmptyHidden extends SingleChildRenderObjectWidget {
  const _RaftEmptyHidden({
    super.key,
    required this.top,
    required this.bottom,
    required super.child,
  });
  final double top, bottom;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEmptyHidden(top, bottom);

  @override
  void updateRenderObject(BuildContext context, _RenderEmptyHidden r) => r
    ..top = top
    ..bottom = bottom;
}

class _RenderEmptyHidden extends RenderShiftedBox {
  _RenderEmptyHidden(this._top, this._bottom) : super(null);
  double _top, _bottom;
  set top(double v) {
    if (v != _top) {
      _top = v;
      markNeedsLayout();
    }
  }

  set bottom(double v) {
    if (v != _bottom) {
      _bottom = v;
      markNeedsLayout();
    }
  }

  Size _sizeFor(BoxConstraints c, Size childSize) => c.constrain(
    Size(
      c.hasBoundedWidth ? c.maxWidth : childSize.width,
      childSize.height == 0 ? 0 : childSize.height + _top + _bottom,
    ),
  );

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.constrain(Size.zero);
      return;
    }
    c.layout(constraints.loosen(), parentUsesSize: true);
    size = _sizeFor(constraints, c.size);
    (c.parentData! as BoxParentData).offset = Offset(
      0,
      c.size.height == 0 ? 0 : _top,
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final h = child?.getMinIntrinsicHeight(width) ?? 0;
    return h == 0 ? 0 : h + _top + _bottom;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final h = child?.getMaxIntrinsicHeight(width) ?? 0;
    return h == 0 ? 0 : h + _top + _bottom;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => child == null
      ? constraints.constrain(Size.zero)
      : _sizeFor(constraints, child!.getDryLayout(constraints.loosen()));
}

enum RaftInputChrome { recipe, legacy }

class RaftTextInput extends StatefulWidget {
  const RaftTextInput({
    super.key,
    this.controller,
    this.initialValue,
    this.hintText,
    this.readOnly = false,
    this.enabled = true,
    this.invalid = false,
    this.chrome = RaftInputChrome.recipe,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.autofocus = false,
    this.autofillHints,
    this.autocorrect = true,
    this.inputFormatters,
    this.maxLength,
    this.semanticLabel,
    this.padding,
    this.style,
    this.fieldKey,
    this.leadingGlyph,
    this.trailing,
    this.onTap,
    this.onKeyEvent,
    this.height,
    this.textStep,
    this.mono = false,
    this.numeric = false,
    this.upperCase = false,
    this.focusRingFollowsInputModality = false,
  });

  final TextEditingController? controller;
  final String? initialValue, hintText, semanticLabel;
  final bool readOnly, enabled, invalid, obscureText, autofocus, autocorrect;
  final bool mono, numeric, upperCase, focusRingFollowsInputModality;
  final Key? fieldKey;
  final RaftGlyph? leadingGlyph;
  final Widget? trailing;
  final VoidCallback? onTap;
  final KeyEventResult Function(FocusNode node, KeyEvent event)? onKeyEvent;
  final double? height;
  final (double, double)? textStep;
  final EdgeInsets? padding;
  final TextStyle? style;
  final RaftInputChrome chrome;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged, onSubmitted;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;

  @override
  State<RaftTextInput> createState() => _RaftTextInputState();
}

mixin _FieldInteraction<T extends StatefulWidget> on State<T> {
  FocusNode? _ownedFocus;
  TextEditingController? _ownedController;
  FocusNode? get externalFocus;
  TextEditingController? get externalController;
  String? get initialText;
  FocusNode get focus => externalFocus ?? (_ownedFocus ??= FocusNode());
  TextEditingController get controller =>
      externalController ??
      (_ownedController ??= TextEditingController(text: initialText));
  bool hovered = false;

  @override
  void initState() {
    super.initState();
    focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    focus.removeListener(_changed);
    _ownedFocus?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  Widget hoverRegion(Widget child) => RaftHoverRegion(
    cursor: SystemMouseCursors.text,
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: child,
  );
}

TextStyle _fieldTextStyle(
  BuildContext context,
  RaftTokens t,
  RaftSlotStyle slot, {
  (double, double)? textStep,
  double? lineHeight,
  bool mono = false,
  FontWeight? weight,
  Color? color,
  TextStyle? extra,
}) {
  var s = slot.text(t.recipeTokens, base: DefaultTextStyle.of(context).style);
  if (textStep != null) {
    s = s.copyWith(fontSize: textStep.$1, height: textStep.$2 / textStep.$1);
  }
  if (lineHeight != null || mono || weight != null || color != null) {
    s = s.copyWith(
      height: lineHeight,
      fontFamily: mono ? t.monoFont : null,
      fontWeight: weight,
      color: color,
    );
  }
  return extra == null ? s : s.merge(extra);
}

Color _placeholderColor(RaftTokens t, RaftSlotStyle slot) =>
    slot.target('::placeholder')?.color?.resolve(t.recipeTokens) ??
    t.semantic.foregroundPlaceholder;

class _RaftTextInputState extends State<RaftTextInput>
    with _FieldInteraction<RaftTextInput> {
  @override
  FocusNode? get externalFocus => widget.focusNode;
  @override
  TextEditingController? get externalController => widget.controller;
  @override
  String? get initialText => widget.initialValue;
  bool _keyboardRing = true;

  @override
  void initState() {
    super.initState();
    if (widget.focusRingFollowsInputModality) _observeModality(true);
    void caretToEnd() {
      if (!controller.selection.isValid) {
        controller.selection = TextSelection.collapsed(
          offset: controller.text.length,
        );
      }
    }

    if (widget.controller == null) {
      caretToEnd();
    } else {
      // Avoid notifying caller's controller listeners during build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) caretToEnd();
      });
    }
  }

  @override
  void didUpdateWidget(RaftTextInput old) {
    super.didUpdateWidget(old);
    if (old.focusRingFollowsInputModality !=
        widget.focusRingFollowsInputModality) {
      _observeModality(widget.focusRingFollowsInputModality);
    }
  }

  void _observeModality(bool observe) {
    final m = RaftFocusVisible.shared;
    if (observe) {
      _keyboardRing = m.keyboard;
      m
        ..acquire()
        ..addListener(_modalityChanged);
    } else {
      m
        ..removeListener(_modalityChanged)
        ..release();
    }
  }

  @override
  void _changed() {
    _keyboardRing = RaftFocusVisible.shared.keyboard;
    super._changed();
  }

  void _modalityChanged() {
    if (focus.hasFocus && _keyboardRing && !RaftFocusVisible.shared.keyboard) {
      setState(() => _keyboardRing = false);
    }
  }

  @override
  void dispose() {
    if (widget.focusRingFollowsInputModality) _observeModality(false);
    super.dispose();
  }

  Widget _editable(TextStyle style, Color placeholder) => TextField(
    contextMenuBuilder: RaftTextSelectionToolbar.editableText,
    key: widget.fieldKey,
    controller: controller,
    focusNode: focus,
    readOnly: widget.readOnly,
    enabled: widget.enabled,
    obscureText: widget.obscureText,
    enableSuggestions: widget.autocorrect && !widget.obscureText,
    autocorrect: widget.autocorrect && !widget.obscureText,
    keyboardType:
        widget.keyboardType ?? (widget.numeric ? TextInputType.number : null),
    textInputAction: widget.textInputAction,
    textCapitalization: widget.upperCase
        ? TextCapitalization.characters
        : TextCapitalization.none,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted,
    onTap: widget.onTap,
    autofocus: widget.autofocus,
    autofillHints: widget.autofillHints,
    inputFormatters: [
      if (widget.numeric) FilteringTextInputFormatter.digitsOnly,
      ...?widget.inputFormatters,
      if (widget.maxLength != null)
        LengthLimitingTextInputFormatter(widget.maxLength),
    ],
    style: style,
    strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    cursorColor: style.color,
    decoration: _bare(
      hintText: widget.hintText,
      hintStyle: style.copyWith(color: placeholder),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final focused = focus.hasFocus;
    if (widget.chrome == RaftInputChrome.legacy) {
      final s = resolveAuthoredClasses(
        [
          'border',
          focused ? 'border-line-strong' : 'border-line-field',
          'bg-layer-panel',
          focused ? 'shadow-raft-sm' : 'shadow-raft-xs',
        ],
        t.recipeStates(responsive: true),
        rt,
      );
      final red = t.product.brutalRed;
      final style = raftCssText
          .merge(DefaultTextStyle.of(context).style)
          .copyWith(
            fontFamily: t.headingFont,
            color: t.semantic.foregroundStrong,
          )
          .merge(widget.style);
      final shadow = focused ? t.themeShadows.sm : t.themeShadows.xs;
      final legacyDecoration = BoxDecoration(
        color: t.semantic.layerPanel,
        border: Border.all(
          width: 1,
          color: widget.invalid
              ? red
              : focused
              ? t.semantic.lineStrong
              : t.semantic.lineField,
        ),
        boxShadow: [
          for (final l in shadow.layers.reversed)
            if (!l.inset)
              BoxShadow(
                color: l.color,
                offset: l.offset,
                blurRadius: raftCssBlurRadius(l.blur),
                spreadRadius: l.spread,
              ),
          if (widget.invalid)
            BoxShadow(color: red.withValues(alpha: .6), spreadRadius: 2),
        ],
      );
      return Semantics(
        label: widget.semanticLabel,
        child: hoverRegion(
          RaftRecipeBox(
            style: s,
            tokens: rt,
            padding:
                widget.padding ??
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            applyText: false,
            decorationOverride: (_) => legacyDecoration,
            child: RaftCssOverflowY(
              child: _editable(style, t.semantic.foregroundPlaceholder),
            ),
          ),
        ),
      );
    }
    if (widget.leadingGlyph case final glyph?) {
      return RaftInputGroup(
        leading: RaftInputGroupAddon.icon(glyph),
        controller: controller,
        hintText: widget.hintText,
        readOnly: widget.readOnly,
        enabled: widget.enabled,
        invalid: widget.invalid,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        focusNode: focus,
        inputFormatters: widget.inputFormatters,
        semanticLabel: widget.semanticLabel,
        autofocus: widget.autofocus,
        maxLength: widget.maxLength,
        mono: widget.mono,
        fieldKey: widget.fieldKey,
      );
    }
    final s = RaftInputRecipe.resolve(
      states: t.recipeStates(
        responsive: true,
        hovered: hovered,
        disabled: !widget.enabled,
        extra: [
          if (focused) RaftRecipeStates.focus,
          if (focused &&
              (!widget.focusRingFollowsInputModality || _keyboardRing))
            RaftRecipeStates.focusVisible,
          if (widget.invalid) 'data-invalid',
        ],
      ),
      tokens: rt,
    ).root;
    final style = _fieldTextStyle(
      context,
      t,
      s,
      textStep: widget.textStep,
      mono: widget.mono,
      extra: widget.style,
    );
    Widget field = _editable(style, _placeholderColor(t, s));
    if (widget.onKeyEvent != null) {
      field = Focus(
        canRequestFocus: false,
        onKeyEvent: widget.onKeyEvent,
        child: field,
      );
    }
    if (widget.trailing case final trailing?) {
      field = Row(
        children: [
          Expanded(child: field),
          const SizedBox(width: _tw * 2),
          trailing,
        ],
      );
    }
    return Semantics(
      label: widget.semanticLabel,
      child: hoverRegion(
        RaftTapSlopGuard(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: widget.enabled
                ? () {
                    focus.requestFocus();
                    widget.onTap?.call();
                  }
                : null,
            child: RaftRecipeBox(
              style: widget.padding == null
                  ? s
                  : s.copyWith(properties: {...s.properties}..remove('height')),
              tokens: rt,
              applyText: false,
              growWithText: true,
              applyOpacity: false,
              height: widget.height,
              padding: widget.padding,
              decorationOverride: (d) => raftSnapBorder(context, d),
              child: Align(
                alignment: Alignment.centerLeft,
                heightFactor: 1,
                child: SizedBox(width: double.infinity, child: field),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftTextarea extends StatefulWidget {
  const RaftTextarea({
    super.key,
    this.controller,
    this.initialValue,
    this.hintText,
    this.rows = 2,
    this.readOnly = false,
    this.enabled = true,
    this.invalid = false,
    this.onChanged,
    this.focusNode,
    this.maxLength,
    this.semanticLabel,
    this.textStyle,
    this.fieldKey,
    this.autofocus = false,
    this.mono = false,
    this.textStep,
    this.lineHeight,
    this.minHeight,
    this.growsWithScale = false,
  });

  final TextStyle? textStyle;
  final Key? fieldKey;
  final TextEditingController? controller;
  final String? initialValue, hintText, semanticLabel;
  final int rows;
  final int? maxLength;
  final bool readOnly, enabled, invalid, autofocus, mono, growsWithScale;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final (double, double)? textStep;
  final double? lineHeight, minHeight;

  @override
  State<RaftTextarea> createState() => _RaftTextareaState();
}

class _RaftTextareaState extends State<RaftTextarea>
    with _FieldInteraction<RaftTextarea> {
  @override
  FocusNode? get externalFocus => widget.focusNode;
  @override
  TextEditingController? get externalController => widget.controller;
  @override
  String? get initialText => widget.initialValue;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    var s = RaftTextareaRecipe.resolve(
      states: t.recipeStates(
        responsive: true,
        hovered: hovered,
        disabled: !widget.enabled,
        extra: [
          if (focus.hasFocus) RaftRecipeStates.focus,
          if (widget.invalid) 'data-invalid',
        ],
      ),
      tokens: rt,
    ).root;
    final scaled = widget.growsWithScale && RaftScaled.grows(context);
    final grows = widget.minHeight != null || scaled;
    if (widget.minHeight != null) {
      s = s.copyWith(
        properties: {
          ...s.properties,
          'min-height': CssNum(widget.minHeight!, 'px'),
        },
      );
    }
    final style = _fieldTextStyle(
      context,
      t,
      s,
      textStep: widget.textStep,
      lineHeight: widget.lineHeight,
      mono: widget.mono,
      extra: widget.textStyle,
    );
    final line =
        (style.height ?? 1.5) *
        MediaQuery.textScalerOf(context).scale(style.fontSize ?? 14);
    final chrome = s.padding.vertical + s.borderWidth.vertical;
    final minH = s.minHeight ?? 0, rowH = widget.rows * line + chrome;
    return Semantics(
      label: widget.semanticLabel,
      child: hoverRegion(
        RaftRecipeBox(
          style: s,
          tokens: rt,
          height: grows ? null : (minH > rowH ? minH : rowH),
          applyText: false,
          decorationOverride: (d) => raftSnapBorder(context, d),
          child: TextField(
            contextMenuBuilder: RaftTextSelectionToolbar.editableText,
            key: widget.fieldKey,
            autofillHints: null,
            controller: controller,
            focusNode: focus,
            readOnly: widget.readOnly,
            enabled: widget.enabled,
            autofocus: widget.autofocus,
            onChanged: widget.onChanged,
            minLines: widget.minHeight != null
                ? 1
                : (scaled ? widget.rows : null),
            maxLines: null,
            expands: !grows,
            textAlignVertical: TextAlignVertical.top,
            keyboardType: TextInputType.multiline,
            inputFormatters: [
              if (widget.maxLength != null && !widget.readOnly)
                LengthLimitingTextInputFormatter(widget.maxLength),
            ],
            style: style,
            strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
            cursorColor: style.color,
            decoration: _bare(
              hintText: widget.hintText,
              hintStyle: style.copyWith(color: _placeholderColor(t, s)),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftTextareaCounter extends StatelessWidget {
  const RaftTextareaCounter({
    super.key,
    required this.length,
    required this.limit,
    this.fieldInvalid = false,
  });

  final int length, limit;
  final bool fieldInvalid;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final s = RaftTextareaCounterRecipe.resolve(
      overLimit: length > limit,
      states: t.recipeStates(
        responsive: true,
        extra: [if (fieldInvalid) 'group/field:data-invalid'],
      ),
      tokens: rt,
    ).root;
    return Text(
      '$length/$limit',
      style: s
          .text(rt, base: DefaultTextStyle.of(context).style)
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}

class RaftInputGroupAddon {
  const RaftInputGroupAddon.text(String this.text) : glyph = null, child = null;
  const RaftInputGroupAddon.icon(RaftGlyph this.glyph)
    : text = null,
      child = null;
  const RaftInputGroupAddon.custom(Widget this.child)
    : text = null,
      glyph = null;
  final String? text;
  final RaftGlyph? glyph;
  final Widget? child;
}

class RaftInputGroup extends StatefulWidget {
  const RaftInputGroup({
    super.key,
    this.leading,
    this.trailing,
    this.variant = RaftInputGroupRecipeVariant.default_,
    this.controller,
    this.initialValue,
    this.hintText,
    this.readOnly = false,
    this.enabled = true,
    this.invalid = false,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.inputFormatters,
    this.semanticLabel,
    this.autofocus = false,
    this.maxLength,
    this.controlWeight,
    this.mono = false,
    this.textColor,
    this.backgroundColor,
    this.borderColor,
    this.flat = false,
    this.clearLabel,
    this.onClear,
    this.clearOnEscape = false,
    this.kbd,
    this.fieldKey,
    this.clearKey,
    this.size,
    this.snapBorderToDevicePixels = false,
    this.useEmbeddedControlRecipe = false,
    this.snapLikeBlink = false,
    this.fitHint = false,
  });

  final Key? fieldKey, clearKey;
  final RaftInputGroupRecipeSize? size;
  final bool snapBorderToDevicePixels, useEmbeddedControlRecipe, snapLikeBlink;
  final bool fitHint, readOnly, enabled, invalid, autofocus, mono, flat;
  final bool clearOnEscape;
  final RaftInputGroupAddon? leading, trailing;
  final RaftInputGroupRecipeVariant variant;
  final TextEditingController? controller;
  final String? initialValue, hintText, semanticLabel, clearLabel, kbd;
  final ValueChanged<String>? onChanged, onSubmitted;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final FontWeight? controlWeight;
  final Color? textColor, backgroundColor, borderColor;
  final VoidCallback? onClear;

  @override
  State<RaftInputGroup> createState() => _RaftInputGroupState();
}

class _RaftInputGroupState extends State<RaftInputGroup>
    with _FieldInteraction<RaftInputGroup> {
  @override
  FocusNode? get externalFocus => widget.focusNode;
  @override
  TextEditingController? get externalController => widget.controller;
  @override
  String? get initialText => widget.initialValue;

  bool get _usesEmbeddedControls =>
      widget.useEmbeddedControlRecipe || widget.snapBorderToDevicePixels;

  void _textChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    if (widget.onClear != null) controller.addListener(_textChanged);
  }

  @override
  void didUpdateWidget(covariant RaftInputGroup old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownedController)?.removeListener(_textChanged);
      if (widget.onClear != null) controller.addListener(_textChanged);
    }
  }

  @override
  void dispose() {
    controller.removeListener(_textChanged);
    super.dispose();
  }

  Widget _buildRecipe(BuildContext context, RaftTokens t) {
    final rt = t.recipeTokens;
    final focused = focus.hasFocus, disabled = !widget.enabled;
    final states = t.recipeStates(
      responsive: true,
      hovered: hovered,
      disabled: disabled,
      extra: [
        if (focused) RaftRecipeStates.focusWithin,
        if (_usesEmbeddedControls && focused && !disabled) 'has:focus-visible',
        if (widget.invalid) 'has:data-slot=input-group-control+data-invalid',
        if (disabled) 'has:data-slot=input-group-control+disabled',
      ],
    );
    RaftInputGroupRecipeStyle resolve(RaftInputGroupRecipeAlign align) =>
        widget.size == null
        ? RaftInputGroupRecipe.resolve(
            align: align,
            variant: widget.variant,
            states: states,
            tokens: rt,
          )
        : resolveSizedInputGroup(
            size: widget.size!,
            align: align,
            variant: widget.variant,
            states: states,
            tokens: rt,
          );

    final start = resolve(RaftInputGroupRecipeAlign.inlineStart);
    final end = resolve(RaftInputGroupRecipeAlign.inlineEnd);
    final container = widget.variant == RaftInputGroupRecipeVariant.container;
    final addonInk = disabled ? t.colors['foreground-disabled'] : null;
    Widget box(RaftSlotStyle slot, Widget child, {EdgeInsets? padding}) =>
        RaftRecipeBox(
          style: slot,
          tokens: rt,
          alignment: Alignment.center,
          padding: padding,
          decorationOverride: (d) => raftSnapBorder(context, d),
          child: child,
        );
    Widget addon(RaftInputGroupAddon a, RaftInputGroupRecipeStyle g) {
      if (a.child case final c?)
        return box(g.addon, c, padding: EdgeInsets.zero);
      if (a.text case final txt?) {
        final s = g.text.text(rt, base: DefaultTextStyle.of(context).style);
        return ExcludeSemantics(
          child: box(g.text, Text(txt, style: s.copyWith(color: addonInk))),
        );
      }
      final svg = g.addon.target("& > svg:not([class*='size-'])");
      return ExcludeSemantics(
        child: box(
          g.addon,
          RaftIcon(
            a.glyph!,
            size: svg?.width ?? 18,
            color: addonInk ?? g.addon.color?.resolve(rt),
          ),
        ),
      );
    }

    final hasClear = widget.onClear != null && controller.text.isNotEmpty;
    final embeddedClear = hasClear && _usesEmbeddedControls;
    final embeddedButton = embeddedClear
        ? end.addon.target(':is(& > *)[data-slot="button"]')
        : null;
    final clearGlyph = embeddedClear
        ? end.addon.target("& > [data-slot=button] svg:not([class*='size-'])")
        : null;
    final clearMargin = embeddedClear
        ? end.addon.target('& > [data-slot=button]:last-child')?.margin.right ??
              0
        : 0.0;
    final actions = <Widget>[
      if (hasClear && !embeddedClear) _clearButton(null, null),
      if (widget.kbd != null) RaftKbd(widget.kbd!),
      if (embeddedClear) _clearButton(embeddedButton, clearGlyph),
    ];
    final trailing = widget.trailing, control = start.control;
    var padding = control.padding;
    if (widget.leading != null && !container) {
      padding = padding.copyWith(left: 0);
    }
    if ((trailing != null || actions.isNotEmpty) && !container) {
      padding = padding.copyWith(right: 0);
    }
    final style = _fieldTextStyle(
      context,
      t,
      control,
      mono: widget.mono,
      weight: widget.controlWeight,
      color: widget.textColor,
    );
    final placeholder = _placeholderColor(t, control);
    Widget field(String? hint) => TextField(
      contextMenuBuilder: RaftTextSelectionToolbar.editableText,
      autofillHints: null,
      key: widget.fieldKey,
      autofocus: widget.autofocus,
      controller: controller,
      focusNode: focus,
      readOnly: widget.readOnly,
      enabled: widget.enabled,
      enableInteractiveSelection: !widget.readOnly,
      showCursor: !widget.readOnly,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      inputFormatters: [
        ...?widget.inputFormatters,
        if (widget.maxLength != null)
          LengthLimitingTextInputFormatter(widget.maxLength),
      ],
      style: style,
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
      cursorColor: style.color,
      decoration: _bare(
        hintText: hint,
        hintStyle: style.copyWith(
          color: placeholder,
          height: widget.snapLikeBlink ? kTextHeightNone : null,
        ),
      ),
    );
    final hint = widget.hintText;
    final fitHintActive = widget.fitHint && hint != null;
    final controlField = fitHintActive
        ? LayoutBuilder(
            builder: (context, c) =>
                field(_fitInputHint(context, hint, style, c.maxWidth)),
          )
        : field(hint);
    Widget fieldColumn = Align(
      alignment: Alignment.centerLeft,
      child: widget.snapBorderToDevicePixels || widget.snapLikeBlink
          ? RaftCssLineBox(
              style: style,
              textScaler: MediaQuery.textScalerOf(context),
              snapBaseline: !widget.snapLikeBlink,
              child: controlField,
            )
          : controlField,
    );
    if (widget.snapLikeBlink && widget.enabled) {
      fieldColumn = TextFieldTapRegion(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTap: focus.requestFocus,
          child: fieldColumn,
        ),
      );
    }
    final row = Row(
      crossAxisAlignment: fitHintActive
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.stretch,
      children: [
        if (widget.leading != null) addon(widget.leading!, start),
        Expanded(
          child: Padding(padding: padding, child: fieldColumn),
        ),
        if (trailing != null || actions.isNotEmpty)
          box(
            end.addon,
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: end.addon.columnGap ?? 0,
              children: [?trailing?.child, ...actions],
            ),
            padding: embeddedClear && !container
                ? end.addon.padding.copyWith(
                    right: end.addon.padding.right + clearMargin,
                  )
                : null,
          ),
      ],
    );
    return Semantics(
      label: widget.semanticLabel,
      child: hoverRegion(
        RaftRecipeBox(
          style: start.root,
          tokens: rt,
          width: double.infinity,
          clip: true,
          decorationOverride: (d) {
            d = raftSnapBorder(
              context,
              d,
              snapToDevicePixels: widget.snapBorderToDevicePixels,
            );
            final border = d.border;
            return d.copyWith(
              color: widget.backgroundColor ?? d.color,
              border: widget.borderColor == null || border is! Border
                  ? border
                  : Border.all(
                      color: t.ui.lineHairline,
                      width: border.top.width,
                    ),
              boxShadow: widget.flat ? const [] : d.boxShadow,
            );
          },
          child: fitHintActive ? row : IntrinsicHeight(child: row),
        ),
      ),
    );
  }

  Widget _clearButton(RaftSlotStyle? button, RaftSlotStyle? glyph) =>
      RaftButton(
        key: widget.clearKey,
        label: '',
        glyph: RaftGlyph.x,
        uiVariant: RaftButtonVariant.ghost,
        uiSize: _usesEmbeddedControls
            ? RaftButtonSize.iconMd
            : RaftButtonSize.iconSm,
        visualWidth: button?.width,
        physicalHeight: button?.height,
        glyphSize: glyph?.width,
        styleBuilder: button == null
            ? null
            : (_, _, style) => style.copyWith(
                properties: {
                  ...style.properties,
                  for (final e in button.properties.entries)
                    if (e.key.endsWith('-radius')) e.key: e.value,
                },
              ),
        tooltip: widget.clearLabel,
        semanticLabel: widget.clearLabel,
        onPressed: widget.onClear,
      );

  KeyEventResult _escapeClears(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        controller.value.composing.isValid ||
        controller.text.isEmpty ||
        widget.onClear == null) {
      return KeyEventResult.ignored;
    }
    widget.onClear!();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => widget.snapLikeBlink
      ? RaftBlinkSnap(child: Builder(builder: _buildControl))
      : _buildControl(context);

  Widget _buildControl(BuildContext context) {
    final group = _buildRecipe(context, RaftTokens.of(context));
    return widget.clearOnEscape
        ? Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _escapeClears,
            child: group,
          )
        : group;
  }
}

final _hintWords = RegExp(r'[\p{L}\p{N}\p{M}]+', unicode: true);
final _unspacedHintScript = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
  unicode: true,
);

String _fitInputHint(
  BuildContext context,
  String hint,
  TextStyle style,
  double width,
) {
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
    maxLines: 1,
  );
  bool fits(String text) {
    painter
      ..text = TextSpan(text: text, style: style)
      ..layout();
    return painter.width <= width;
  }

  try {
    if (fits(hint)) return hint;
    final wordEnds = _hintWords.allMatches(hint).map((m) => m.end).toSet();
    final graphemes = hint.characters.toList();
    var cut = hint.length;
    String? fallback;
    for (var i = graphemes.length - 1; i > 0; i--) {
      cut -= graphemes[i].length;
      final candidate = '${hint.substring(0, cut).trimRight()}…';
      if (!fits(candidate)) continue;
      if (wordEnds.contains(cut) ||
          (_unspacedHintScript.hasMatch(graphemes[i - 1]) &&
              _unspacedHintScript.hasMatch(graphemes[i]))) {
        return candidate;
      }
      fallback ??= candidate;
    }
    return fallback ?? (fits('…') ? '…' : '');
  } finally {
    painter.dispose();
  }
}

class RaftPrefixedInput extends StatelessWidget {
  const RaftPrefixedInput({
    super.key,
    required this.prefix,
    this.controller,
    this.initialValue,
    this.hintText,
    this.readOnly = false,
    this.enabled = true,
    this.invalid = false,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.inputFormatters,
    this.semanticLabel,
    this.leading,
    this.leadingIcon,
    this.controlWeight,
    this.autofocus = false,
    this.variant = RaftInputGroupRecipeVariant.container,
    this.maxLength,
  });

  final RaftGlyph? leadingIcon;
  final FontWeight? controlWeight;
  final Widget? leading;
  final RaftInputGroupRecipeVariant variant;
  final int? maxLength;
  final String prefix;
  final TextEditingController? controller;
  final String? initialValue, hintText, semanticLabel;
  final bool readOnly, enabled, invalid, autofocus;
  final ValueChanged<String>? onChanged, onSubmitted;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) => RaftInputGroup(
    leading: leading != null
        ? RaftInputGroupAddon.custom(leading!)
        : leadingIcon != null
        ? RaftInputGroupAddon.icon(leadingIcon!)
        : RaftInputGroupAddon.text(prefix),
    variant: variant,
    controller: controller,
    initialValue: initialValue,
    hintText: hintText,
    readOnly: readOnly,
    enabled: enabled,
    invalid: invalid,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    focusNode: focusNode,
    inputFormatters: inputFormatters,
    semanticLabel: semanticLabel,
    autofocus: autofocus,
    maxLength: maxLength,
    controlWeight: controlWeight,
  );
}

class RaftSlugInput extends StatelessWidget {
  const RaftSlugInput({
    super.key,
    this.controller,
    this.initialValue,
    this.readOnly = false,
    this.enabled = true,
    this.invalid = false,
    this.onChanged,
    this.onSubmitted,
    this.hintText,
    this.semanticLabel,
  });
  final TextEditingController? controller;
  final String? initialValue, hintText, semanticLabel;
  final bool readOnly, enabled, invalid;
  final ValueChanged<String>? onChanged, onSubmitted;

  @override
  Widget build(BuildContext context) => RaftPrefixedInput(
    prefix: '/',
    controller: controller,
    initialValue: initialValue,
    hintText: hintText,
    readOnly: readOnly,
    enabled: enabled,
    invalid: invalid,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    semanticLabel: semanticLabel,
  );
}

class RaftBareInput extends StatelessWidget {
  const RaftBareInput({
    super.key,
    required this.style,
    required this.hintStyle,
    this.fieldKey,
    this.controller,
    this.focusNode,
    this.hintText,
    this.cursorColor,
    this.autofocus = false,
    this.enabled = true,
    this.multiline = false,
    this.textAlignVertical,
    this.onChanged,
    this.onSubmitted,
    this.onTapOutside,
  });

  final Key? fieldKey;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final TextStyle style, hintStyle;
  final Color? cursorColor;
  final bool autofocus, enabled, multiline;
  final TextAlignVertical? textAlignVertical;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onTapOutside;

  @override
  Widget build(BuildContext context) => TextField(
    contextMenuBuilder: RaftTextSelectionToolbar.editableText,
    autofillHints: null,
    key: fieldKey,
    controller: controller,
    focusNode: focusNode,
    autofocus: autofocus,
    enabled: enabled,
    minLines: multiline ? 1 : null,
    maxLines: multiline ? null : 1,
    keyboardType: multiline ? TextInputType.multiline : null,
    textAlignVertical: textAlignVertical,
    style: style,
    strutStyle: multiline
        ? StrutStyle.fromTextStyle(style, forceStrutHeight: true)
        : null,
    cursorColor: cursorColor,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onTapOutside: onTapOutside == null ? null : (_) => onTapOutside!(),
    decoration: _bare(hintText: hintText, hintStyle: hintStyle),
  );
}

InputDecoration _bare({String? hintText, TextStyle? hintStyle}) =>
    InputDecoration(
      isCollapsed: true,
      isDense: true,
      filled: false,
      contentPadding: EdgeInsets.zero,
      hintText: hintText,
      hintStyle: hintStyle,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
