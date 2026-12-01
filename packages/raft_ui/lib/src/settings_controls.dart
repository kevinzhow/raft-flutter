import 'form_controls.dart' show RaftField;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'banner.dart';
import 'raft/button.dart';
import 'raft/ui_tokens.dart';

import 'design_primitives.dart' hide RaftPanelHeaderRecipe;
import 'error_presentation.dart';
import 'form_controls.dart'
    show RaftTextInput, RaftTextarea, RaftInputGroup, RaftInputGroupAddon;
import 'dialog_card.dart' show RaftTextSteps;
import 'hover_region.dart';
import 'icons.dart';
import 'localization.dart';
import 'overlays/dialog.dart'
    show
        RaftDialog,
        RaftDialogKind,
        RaftDialogSize,
        RaftDialogSlots,
        showRaftDialog;
import 'tokens/tokens.dart' show RaftTypeScale;
import 'panel_layout.dart' show RaftCssText;
import 'recipes/recipe_runtime.dart';
import 'recipes/recipes.g.dart';
import 'recipes/token_binding.dart';
import 'settings_layout.dart';
import 'sized_image.dart';
import 'theme.dart' hide RaftFieldRecipe;
import 'agent_profile.dart' show RaftAvatarSlot, RaftAvatarSlotContext;
import 'token_geometry.dart';
import 'tooltip.dart' show RaftTooltip;

TextStyle _slotText(RaftTokens t, RaftSlotStyle s, {TextStyle? base}) {
  final tokens = RaftRecipeTokens(t);
  final style = s.textStyle(tokens);
  return (base ??
          RaftTypography.heading(
            t,
            size: 14,
            line: 20,
            weight: FontWeight.w400,
          ))
      .merge(style)
      .copyWith(fontVariations: const [], fontFamilyFallback: t.fontFallback);
}

class RaftSettingsRecipeButton extends StatefulWidget {
  const RaftSettingsRecipeButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = RaftButtonRecipeVariant.outline,
    this.size = RaftButtonRecipeSize.md,
    this.glyph,
    this.glyphSize,
    this.expand = false,
    this.disabledOpacity,
    this.restColor,
    this.trailingGlyph,
    this.semanticLabel,
  });

  final String? semanticLabel;

  final RaftGlyph? trailingGlyph;
  final String label;
  final VoidCallback? onPressed;
  final RaftButtonRecipeVariant variant;
  final RaftButtonRecipeSize size;
  final RaftGlyph? glyph;

  final double? glyphSize;

  final bool expand;

  final double? disabledOpacity;

  final Color? restColor;
  @override
  State<RaftSettingsRecipeButton> createState() =>
      _RaftSettingsRecipeButtonState();
}

class _RaftSettingsRecipeButtonState extends State<RaftSettingsRecipeButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final both = widget.glyph != null && widget.trailingGlyph != null;
    final rest = widget.restColor != null && !_hovered
        ? widget.restColor
        : null;
    Widget draw(bool expand) => RaftButton(
      label: widget.label,
      onPressed: widget.onPressed,
      uiVariant: RaftButtonVariant.fromRecipe(widget.variant),
      uiSize: RaftButtonSize.fromRecipe(widget.size),
      glyph: widget.trailingGlyph ?? widget.glyph,
      iconInlineEnd: widget.trailingGlyph != null,
      leading: both
          ? RaftIcon(widget.glyph!, size: widget.glyphSize ?? 16)
          : null,
      glyphSize: widget.glyphSize,
      expand: expand,
      disabledOpacity: widget.disabledOpacity,
      semanticLabel: widget.semanticLabel,
      foreground: rest,
    );
    final button = widget.expand
        ? LayoutBuilder(builder: (context, box) => draw(box.hasBoundedWidth))
        : draw(false);
    if (widget.restColor == null) return button;
    return RaftHoverRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: button,
    );
  }
}

class RaftSettingsField extends StatelessWidget {
  const RaftSettingsField({
    super.key,
    required this.label,
    required this.child,
  });
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      RaftField(label: label, compact: true, child: child);
}

class RaftRecipeInput extends StatelessWidget {
  const RaftRecipeInput({
    super.key,
    this.fieldKey,
    this.controller,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.mono = false,
    this.padding,
    this.autofocus = false,
    this.focusNode,
    this.enabled = true,
    this.numeric = false,
    this.upperCase = false,
    this.height,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.recipeText = false,
    this.obscure = false,
    this.readOnly = false,
  });

  final bool readOnly;

  final bool obscure;

  final bool recipeText;

  final double? height;

  final FocusNode? focusNode;

  final bool enabled;

  final bool numeric;

  final bool upperCase;

  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  final int? maxLength;

  final Key? fieldKey;
  final TextEditingController? controller;
  final String? placeholder;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool mono;

  final bool autofocus;

  final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => RaftTextInput(
    fieldKey: fieldKey,
    controller: controller,
    hintText: placeholder,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    mono: mono,
    padding: padding,
    focusNode: focusNode,
    enabled: enabled,
    numeric: numeric,
    upperCase: upperCase,
    height: height,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    maxLength: maxLength,
    obscureText: obscure,
    readOnly: readOnly,
    autofocus: autofocus,
  );
}

class RaftRecipeTextarea extends StatelessWidget {
  const RaftRecipeTextarea({
    super.key,
    this.fieldKey,
    this.controller,
    this.placeholder,
    this.onChanged,
    this.minHeight = 64,
    this.maxLength,
    this.autofocus = false,
    this.lineHeight = 1.625,
    this.recipeText = false,
  });

  final bool recipeText;

  final double lineHeight;
  final Key? fieldKey;
  final TextEditingController? controller;
  final String? placeholder;
  final ValueChanged<String>? onChanged;
  final double minHeight;
  final int? maxLength;
  final bool autofocus;
  @override
  Widget build(BuildContext context) => RaftTextarea(
    fieldKey: fieldKey,
    controller: controller,
    hintText: placeholder,
    onChanged: onChanged,
    maxLength: maxLength,
    autofocus: autofocus,
    minHeight: minHeight,
    textStep: recipeText ? null : RaftTextSteps.sm,
    lineHeight: recipeText ? null : lineHeight,
  );
}

class RaftSettingsPrefixedInput extends StatefulWidget {
  const RaftSettingsPrefixedInput({
    super.key,
    required this.prefix,
    this.controller,
    this.value,
    this.placeholder,
    this.readOnly = false,
    this.autofocus = false,
    this.mono = false,
    this.onChanged,
    this.rootColor,
    this.rootBorderColor,
    this.flat = false,
    this.textColor,
  });
  final String prefix;
  final TextEditingController? controller;

  final String? value;
  final String? placeholder;
  final bool readOnly, mono;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  final Color? rootColor, rootBorderColor, textColor;
  final bool flat;
  @override
  State<RaftSettingsPrefixedInput> createState() =>
      _RaftSettingsPrefixedInputState();
}

class _RaftSettingsPrefixedInputState extends State<RaftSettingsPrefixedInput> {
  final focus = FocusNode();
  late final TextEditingController own = TextEditingController(
    text: widget.value ?? '',
  );
  TextEditingController get controller => widget.controller ?? own;
  @override
  void initState() {
    super.initState();
    focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(covariant RaftSettingsPrefixedInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && widget.value != oldWidget.value) {
      own.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    focus.dispose();
    own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RaftInputGroup(
    leading: RaftInputGroupAddon.text(widget.prefix),
    variant: RaftInputGroupRecipeVariant.container,
    controller: controller,
    focusNode: focus,
    hintText: widget.placeholder,
    readOnly: widget.readOnly,
    autofocus: widget.autofocus,
    mono: widget.mono,
    onChanged: widget.onChanged,
    backgroundColor: widget.rootColor,
    borderColor: widget.rootBorderColor,
    textColor: widget.textColor,
    flat: widget.flat,
  );
}

class RaftConfirmSlug extends StatelessWidget {
  const RaftConfirmSlug({super.key, required this.text, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.colors['layer-confirm-slug'] ?? t.colors['fill-muted'],
        borderRadius: BorderRadius.circular(
          t.size('radius.sticker', fallback: 4),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: t.size('space.confirmSlugInline', fallback: 4),
        ),
        child: RaftCssText(text, style: style),
      ),
    );
  }
}

class RaftConfirmDialog extends StatefulWidget {
  const RaftConfirmDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
    this.confirmVariant = RaftButtonRecipeVariant.danger,
    this.confirmEnabled,
    this.confirmKey,
    this.maxWidth = 384,
    this.surfaceKey,
    this.showCancel = true,
    this.onConfirm,
    this.loadingLabel,
    this.confirmGlyph,
    this.actionSize,
    this.plainMessage = false,
    this.size,
    this.initialFocusCancel = false,
    this.confirmTrailingGlyph,
    this.cssTitle = false,
    this.kind = RaftDialogKind.dialog,
  });

  final RaftDialogKind kind;

  final bool cssTitle;

  final RaftDialogSize? size;

  final bool initialFocusCancel;

  final RaftGlyph? confirmTrailingGlyph;

  final RaftButtonRecipeSize? actionSize;

  final bool plainMessage;

  final RaftGlyph? confirmGlyph;

  final Future<void> Function()? onConfirm;

  final String? loadingLabel;

  final Key? surfaceKey;

  final bool showCancel;
  final String title;

  final String? message;

  final Widget? content;
  final String confirmLabel, cancelLabel;
  final RaftButtonRecipeVariant confirmVariant;

  final ValueListenable<bool>? confirmEnabled;
  final Key? confirmKey;
  final double maxWidth;

  static Future<bool?> show(
    BuildContext context,
    RaftConfirmDialog dialog, {
    bool overModal = false,
    bool? nestedBackdrop,
  }) => showRaftDialog<bool>(
    context: context,
    barrierDismissible: false,
    overModal: overModal,
    nestedBackdrop: nestedBackdrop,
    builder: (_) => dialog,
  );

  static TextStyle messageStyle(RaftTokens t) => t
      .scale(RaftTypeScale.subhead, color: t.muted)
      .copyWith(fontFamilyFallback: t.fontFallback);

  @override
  State<RaftConfirmDialog> createState() => _RaftConfirmDialogState();
}

class _RaftConfirmDialogState extends State<RaftConfirmDialog> {
  bool loading = false;
  final _cancelFocus = FocusNode(debugLabel: 'confirm cancel');
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next confirm starts; the dialog state is dropped when it closes.
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.initialFocusCancel && widget.showCancel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _cancelFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _cancelFocus.dispose();
    super.dispose();
  }

  Future<void> confirm() async {
    final run = widget.onConfirm;
    if (run == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    final route = ModalRoute.of(context);
    try {
      await run();
      if (mounted && route?.isActive == true) {
        final navigator = route!.navigator;
        if (route.isCurrent) {
          navigator?.pop(true);
        } else {
          navigator?.removeRoute(route, true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = raftErrorMessage(context, e);
        });
      }
    }
  }

  void cancel() {
    if (!loading) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final widget = this.widget;
    final title = widget.title, message = widget.message;
    final content = widget.content;
    final t = RaftTokens.of(context);
    final maxWidth = widget.size == null
        ? widget.maxWidth
        : RaftDialogSlots.of(context, size: widget.size!).content.maxWidth ??
              widget.maxWidth;
    final actionHeight = t.size('size.confirmAction', fallback: 44);
    final actionSize = widget.actionSize == null
        ? actionHeight <= t.size('size.control.sm', fallback: 32)
              ? RaftButtonSize.sm
              : RaftButtonSize.lg
        : RaftButtonSize.fromRecipe(widget.actionSize!);
    Widget body = DefaultTextStyle.merge(
      style: RaftConfirmDialog.messageStyle(t),
      child: content ?? RaftCssText(raftText(context, message ?? '')),
    );
    if (!widget.plainMessage &&
        widget.confirmVariant == RaftButtonRecipeVariant.danger) {
      final fill = t.colors['layer-banner-destructive'];
      final dialogFill = t.themeOverrides?.colors['layer-dialog'] ?? t.popover;
      final background = fill != null && fill.a < 1 && dialogFill.a == 1
          ? raftChromeBlend(fill, dialogFill)
          : null;
      body = RaftBanner(
        status: RaftBannerRecipeStatus.destructive,
        glyph: RaftGlyph.octagonAlert,
        live: false,
        backgroundColor: background,
        descriptionBuilder: (style) => DefaultTextStyle.merge(
          style: style,
          child: content ?? RaftCssText(raftText(context, message ?? '')),
        ),
      );
    }
    final bare = message == null && content == null && error == null;
    if (error case final error?) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          body,
          const SizedBox(height: RaftSpace.x3),
          RaftErrorBanner(error),
        ],
      );
    }
    final footer = <Widget>[
      if (widget.showCancel)
        RaftButton(
          label: widget.cancelLabel,
          focusNode: widget.initialFocusCancel ? _cancelFocus : null,
          uiSize: actionSize,
          uiVariant: RaftButtonVariant.ghost,
          onPressed: loading ? null : cancel,
        ),
      ValueListenableBuilder<bool>(
        valueListenable:
            widget.confirmEnabled ?? const AlwaysStoppedAnimation(true),
        builder: (context, enabled, _) => RaftButton(
          key: widget.confirmKey,
          label: loading
              ? widget.loadingLabel ?? 'Working…'
              : widget.confirmLabel,
          glyph: loading ? null : widget.confirmGlyph,
          trailingGlyph: loading ? null : widget.confirmTrailingGlyph,
          iconInlineStart: false,
          leading: loading
              ? const RaftSpinner(recipeSize: RaftSpinnerRecipeSize.xs)
              : null,
          tone: widget.confirmVariant,
          uiSize: actionSize,
          onPressed: enabled && !loading ? confirm : null,
        ),
      ),
    ];
    return PopScope(
      canPop: !loading,
      child: widget.kind == RaftDialogKind.alert
          ? RaftDialog(
              kind: RaftDialogKind.alert,
              contentKey: widget.surfaceKey,
              title: title,
              maxWidth: maxWidth,
              content: bare ? null : body,
              actions: footer,
            )
          : RaftDialog.shell(
              surfaceKey: widget.surfaceKey,
              title: title,
              cssTitle: widget.cssTitle,
              maxWidth: maxWidth,
              onClose: loading ? null : cancel,
              body: bare ? null : body,
              footer: footer,
            ),
    );
  }
}

class RaftDialogShell extends StatelessWidget {
  const RaftDialogShell({
    super.key,
    required this.title,
    required this.body,
    required this.footer,
    this.onClose,
    this.maxWidth = 384,
    this.surfaceKey,
    this.outlineClose = false,
  });
  final String title;
  final Widget body;
  final List<Widget> footer;
  final VoidCallback? onClose;
  final double maxWidth;
  final Key? surfaceKey;
  final bool outlineClose;
  @override
  Widget build(BuildContext context) => RaftDialog.shell(
    title: title,
    body: body,
    footer: footer,
    onClose: onClose,
    maxWidth: maxWidth,
    surfaceKey: surfaceKey,
    outlineClose: outlineClose,
  );
}

class RaftSettingsActionCard extends StatelessWidget {
  const RaftSettingsActionCard({
    super.key,
    required this.title,
    required this.description,
    required this.action,
    this.stacked = false,
  });
  final String title, description;
  final Widget action;
  final bool stacked;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          raftText(context, title),
          style: RaftTypography.body(
            t,
            size: 14,
            line: 20,
            weight: FontWeight.w700,
            color: t.strong,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          raftText(context, description),
          style: RaftTypography.body(t, size: 12, line: 16, color: t.muted),
        ),
      ],
    );
    final wide = MediaQuery.sizeOf(context).width >= 640;
    return RaftSettingsCard(
      child: stacked && !wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [text, const SizedBox(height: 12), action],
            )
          : Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 16),
                action,
              ],
            ),
    );
  }
}

class RaftSettingsRecipeBadge extends StatelessWidget {
  const RaftSettingsRecipeBadge({
    super.key,
    required this.label,
    this.variant,
    this.appearance,
    this.glyph,
  });
  final String label;
  final RaftBadgeRecipeVariant? variant;
  final RaftBadgeRecipeAppearance? appearance;

  final RaftGlyph? glyph;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = RaftRecipeTokens(t);
    final s = RaftBadgeRecipe.resolve(
      variant: variant,
      appearance: appearance,
      states: RaftRecipeStates({
        if (glyph != null) 'has:svg',
        if (t.dark) RaftRecipeStates.dark,
      }),
      tokens: tokens,
    ).root;
    final text =
        _slotText(
          t,
          s,
          base: RaftTypography.body(t, size: 10, line: 10),
        ).copyWith(
          fontFamily: RaftInheritedFontScope.active(context)
              ? t.headingFont
              : null,
        );
    final value = raftText(context, label);
    return Container(
      constraints: BoxConstraints(minHeight: s.height ?? 0),
      padding: s.padding,
      decoration: s.decoration(tokens),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (glyph != null) ...[
            RaftIcon(
              glyph!,
              size: s.target('& svg')?.width ?? 10,
              color: text.color,
            ),
            SizedBox(width: s.columnGap ?? 4),
          ],
          Text(value, maxLines: 1, softWrap: false, style: text),
        ],
      ),
    );
  }
}

class RaftSettingsReadonlyValue extends StatelessWidget {
  const RaftSettingsReadonlyValue({super.key, required this.value});
  final String value;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), text = RaftSettingsText(t);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: text.insetFill,
        border: Border.all(color: text.softEdge, width: 1),
      ),
      child: Text(value, style: text.mono.copyWith(color: text.muted)),
    );
  }
}

class RaftServerProfileTile extends StatelessWidget {
  const RaftServerProfileTile({
    super.key,
    required this.initial,
    this.imageUrl,
    this.onUpload,
    this.busy = false,
    this.uploadLabel = 'Upload image',
    this.busyLabel = 'Uploading avatar',
  });
  final String initial;

  final String? imageUrl;
  final VoidCallback? onUpload;
  final bool busy;
  final String uploadLabel, busyLabel;
  @override
  Widget build(BuildContext context) {
    if (onUpload == null) return _tile(context);
    final t = RaftTokens.of(context);
    final tile = ExcludeSemantics(child: _tile(context));
    final label = raftText(context, busy ? busyLabel : uploadLabel);
    return RaftTooltip(
      message: label,
      child: Opacity(
        opacity: busy ? .7 : 1,
        child: RaftInteractive(
          semanticLabel: label,
          onPressed: busy ? null : onUpload,
          builder: (context, state) {
            final active = state.hovered || state.focusVisible;
            return Stack(
              fit: StackFit.passthrough,
              children: [
                tile,
                if (active && !busy)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x66000000),
                        borderRadius: t.corner('radius.sticker', fallback: 4),
                      ),
                      child: const Center(
                        child: RaftIcon(
                          RaftGlyph.upload,
                          size: 18,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tile(BuildContext context) {
    final t = RaftTokens.of(context);
    final initialText = Center(
      child: Text(
        initial,
        style: RaftTypography.heading(
          t,
          size: 22,
          line: 28,
          weight: FontWeight.w700,
          color: t.colors['foreground-avatar-server'] ?? t.strong,
        ),
      ),
    );
    return RaftAvatarSlot(
      name: initial,
      slot: RaftAvatarSlotContext.mentionCard,
      agent: false,
      server: true,
      sizeOverride: _extent,
      content: imageUrl == null
          ? initialText
          : RaftSizedImage.avatar(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => initialText,
            ),
    );
  }

  static const double _extent = 51;
}

class RaftSettingsPreference extends StatelessWidget {
  const RaftSettingsPreference({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.notice,
    this.error,
    this.gapBefore = 0,
    this.semanticTypography = false,
  });
  final String title;
  final String? description, notice, error;
  final Widget child;

  final double gapBefore;

  final bool semanticTypography;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context),
        text = RaftSettingsText(t, semanticTypography: semanticTypography);
    return Padding(
      padding: EdgeInsets.only(top: gapBefore),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(raftText(context, title), style: text.title),
          if (description case final description?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                raftText(context, description),
                style: text.description,
              ),
            ),
          if (notice case final notice?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                raftText(context, notice),
                style: text.description.copyWith(
                  fontWeight: FontWeight.w700,
                  color: t.colors['warning-strong'],
                ),
              ),
            ),
          const SizedBox(height: 12),
          child,
          if (error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(raftText(context, error), style: text.alert),
              ),
            ),
        ],
      ),
    );
  }
}

class RaftSettingsSavedNote extends StatelessWidget {
  const RaftSettingsSavedNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          t.product.brutalLime.withValues(alpha: .3),
          t.panel,
        ),
        border: Border.all(color: t.semantic.lineMuted, width: 1),
      ),
      child: Text(text, style: RaftTypography.heading(t, size: 12, line: 16)),
    );
  }
}
