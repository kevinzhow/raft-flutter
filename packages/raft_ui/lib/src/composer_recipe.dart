import 'dart:async';
import 'dart:math' as math;

import 'token_geometry.dart';
import 'anchored_popup.dart';
import 'popover_surface.dart';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import 'css_recipe_decoration.dart' show RaftRecipeDecoration;
import 'design_primitives.dart';
import 'tap_slop.dart';
import 'icons.dart';
import 'localization.dart';
import 'recipe_surface.dart';
import 'space.dart';
import 'recipes/composer.g.dart' as generated;
import 'recipes/composer_suggestion_list.g.dart';
import 'recipes/recipe_runtime.dart' show RaftSlotStyle;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'raft/css_box.dart';
import 'raft/ui_tokens.dart';
import 'raft/button.dart';

/// `--control-embedded-inset`; the Raft shell's bottom padding is this minus
/// the border (`pb-[calc(var(--control-embedded-inset)-1px)]`).
const _embeddedInset = 6.0;

/// MessageInput normal/compact host, distinct from the generic RUI Composer.
enum RaftComposerVariant { normal, compact }

/// Mounted MessageInput + Composer slots; values come from the selected pack.
/// The caller owns overlay positioning, loading and whether SafeArea was consumed.
@immutable
class RaftComposerRecipe {
  const RaftComposerRecipe(
    this.tokens, {
    required this.desktop,
    this.variant = RaftComposerVariant.normal,
    this.quoteBlocks = false,
    this.bottomSafeInset = 0,
    this.devicePixelRatio = 1,
  }) : assert(bottomSafeInset >= 0);

  /// The generic Composer slots used by the compact Artifact comment box.
  static generated.RaftComposerRecipeStyle compactSlots(
    RaftTokens tokens, {
    required bool focusVisible,
  }) => generated.RaftComposerRecipe.resolve(
    states: tokens.recipeStates(extra: [if (focusVisible) 'has:focus-visible']),
    tokens: tokens.recipeTokens,
  );

  final RaftTokens tokens;
  final bool desktop, quoteBlocks;
  final RaftComposerVariant variant;
  final double bottomSafeInset, devicePixelRatio;
  bool get compact => variant == RaftComposerVariant.compact;

  // MessageInput2490; index.css755. The recipe stays pure: RaftComposer passes
  // raftBottomInset (MediaQuery.paddingOf, 0 while the keyboard is up).
  // Web quote blocks use 16px inline host padding with a fine pointer.
  double get _hostInline => quoteBlocks && desktop
      ? RaftSpace.x4
      : tokens.size('space.composerHostInline', fallback: 12);

  EdgeInsets get hostInset => compact
      ? EdgeInsets.zero
      : EdgeInsets.fromLTRB(
          _hostInline,
          tokens.size('space.composerHostTop', fallback: 12),
          _hostInline,
          16 + bottomSafeInset,
        );
  BoxDecoration get hostDecoration => BoxDecoration(
    color: tokens.colors['layer-composer-host'] ?? tokens.panel,
    // `ConversationPanelFooter` hosts the composer with `!border-0` in v1.21.23.
    border: compact || tokens.size('stroke.channelFooter', fallback: 1) <= 0
        ? null
        : Border(
            top: BorderSide(
              color: tokens.colors['line-muted']!,
              width: tokens.size('stroke.channelFooter', fallback: 1),
            ),
          ),
  );
  // The Raft look is the raft-ui 0.95.3 composer (`pb-[embedded-inset-1px]`,
  // `gap-embedded-inset`, `size-8` / `md:pointer-fine:size-(--bar-button-size)`).
  // Pointer-fine is the desktop token variant, never the width alone.
  EdgeInsets get shellInset => EdgeInsets.fromLTRB(
    tokens.size('space.composerShellInline', fallback: 12),
    tokens.size('space.composerShellTop', fallback: 12),
    tokens.size('space.composerShellInline', fallback: 12),
    _embeddedInset - 1,
  );
  double get shellGap => 8;
  double get shellRadius => tokens.size('radius.container', fallback: 8);
  bool get bordered => shellStroke > 0;
  double get shellStroke {
    final width = tokens.size('stroke.composerShell', fallback: 1.5);
    return RaftBorderSnap.emulatedDeviceScaleFactor
        ? width.floorToDouble()
        : (width * devicePixelRatio).floorToDouble() / devicePixelRatio;
  }

  /// The shell paints a [RaftRecipeDecoration]: its focus ring (`0 0 0 2px gap,
  /// 0 0 0 4px ink`) grows the corner radius with each spread (`radius + spread`,
  /// concentric with the border). A plain [BoxDecoration] inflates only the rect
  /// and keeps the radius, which pinches the gap at the corners.
  BoxDecoration shellDecoration({required bool focused}) {
    final decoration = BoxDecoration(
      color: tokens.colors['layer-composer-shell'] ?? tokens.panel,
      borderRadius: BorderRadius.circular(shellRadius),
      border: bordered
          ? Border.all(
              color: tokens.colors['line-composer']!,
              width: shellStroke,
            )
          : null,
      // Named pack layers are CSS top-first; BoxDecoration paints bottom-first.
      boxShadow: [
        for (final layer
            in tokens
                .shadowLayers(
                  focused ? 'shadow.composerFocus' : 'shadow.composerIdle',
                )
                .reversed)
          if (!layer.inset) layer.toBoxShadow(),
      ],
    );
    return RaftRecipeDecoration.from(decoration, cssGeometry: true);
  }

  double get editorMinimum => desktop
      ? tokens.size('size.composerEditorMinimumDesktop', fallback: 24)
      : tokens.size('type.composerInput.line', fallback: 24);
  double get editorMaximum => 128;
  EdgeInsets get editorInset => EdgeInsets.fromLTRB(
    quoteBlocks ? 0 : tokens.size('space.composerEditorInline', fallback: 2),
    tokens.size('space.composerEditorTop', fallback: 0),
    quoteBlocks ? 0 : tokens.size('space.composerEditorInline', fallback: 2),
    0,
  );
  TextStyle get editorText => RaftTypography.heading(
    tokens,
    size: desktop && quoteBlocks
        ? RaftTypeScale.callout.fontSize
        : desktop
        ? tokens.size('type.composerInputDesktop.size', fallback: 14)
        : 16,
    line: desktop && quoteBlocks
        ? RaftTypeScale.callout.fontSize * 1.5
        : tokens.size('type.composerInput.line', fallback: 20),
    weight: FontWeight.w400,
  ).copyWith(color: tokens.strong);
  TextStyle get placeholder =>
      editorText.copyWith(color: tokens.colors['foreground-placeholder']);
  EdgeInsets get toolbarInset => EdgeInsets.fromLTRB(
    tokens.size('space.composerToolbarInline', fallback: 0),
    tokens.size('space.composerToolbarTop', fallback: 0),
    tokens.size('space.composerToolbarInline', fallback: 0),
    tokens.size('space.composerToolbarBottom', fallback: 0),
  );
  Offset get toolbarPaintOffset =>
      Offset(0, tokens.size('space.composerToolbarShiftY', fallback: 0));
  // Toolbar `mx`: (18 - 28) / 2 with a fine pointer, 6 - 12 - 1 otherwise.
  double get firstActionOffset => tokens.desktop ? -5 : -7;

  /// The toolbar's negative margin also pulls Send past the shell's right
  /// padding.
  double get lastActionOffset => !compact ? firstActionOffset : 0;

  /// Shell padding with the toolbar's bleed taken out of both ends.
  EdgeInsets shellPadding(double firstOffset) => shellInset.copyWith(
    left: shellInset.left + firstOffset,
    right: shellInset.right + lastActionOffset,
  );

  /// The editor keeps its own inset: it gives back what [shellPadding] took.
  EdgeInsets editorInsetFor(double firstOffset) => editorInset.copyWith(
    left: editorInset.left - firstOffset,
    right: editorInset.right - lastActionOffset,
  );
  double get toolbarGap => 6;
  double get actionGap => 6;
  // MessageInput uses gap-2 for the controls next to Send.
  double get metaGap => 8;
  double get _barButton => tokens.desktop ? 28 : 32;
  double get actionFace => _barButton;
  double get submitFace => _barButton;
  double get glyphSize => tokens.size('size.composerGlyph', fallback: 18);

  // composer-suggestion.recipe.ts / index.mjs13809–13910.
  double get suggestionMaximum => 240;
  double get suggestionBottomGap => 8;
  EdgeInsets get suggestionInset => EdgeInsets.all(4);
  RaftSlotStyle get suggestionSurface =>
      RaftComposerSuggestionListRecipe.resolve(
        states: tokens.recipeStates(),
        tokens: tokens.recipeTokens,
      ).root;
  BoxDecoration get suggestionDecoration =>
      suggestionSurface.decoration(tokens.recipeTokens);
  EdgeInsets get suggestionGroupInset =>
      const EdgeInsets.fromLTRB(10, 8, 10, 4);
  // `text-caption font-bold text-foreground-hint`.
  TextStyle get suggestionGroupLabel => tokens.scale(
    tokens.typeSlot('caption'),
    weight: FontWeight.w700,
    color: tokens.ui.foregroundHint,
  );
  RaftSlotStyle suggestionOption({
    required bool highlighted,
    required bool hovered,
  }) => RaftComposerSuggestionListRecipe.resolve(
    states: tokens.recipeStates(
      hovered: hovered,
      extra: [if (highlighted) 'data-highlighted=true'],
    ),
    tokens: tokens.recipeTokens,
  ).item;
  TextStyle suggestionTitle({
    required bool highlighted,
    bool hovered = false,
  }) =>
      // `text-callout font-medium text-foreground`, whatever the highlight.
      tokens.scale(
        tokens.typeSlot('callout'),
        weight: FontWeight.w500,
        color: tokens.ui.foreground,
      );

  /// `ComposerSuggestionIcon variant="auxiliary"`.
  Color get suggestionAuxiliary => tokens.ui.foregroundHint;

  /// `ComposerSuggestionMeta variant="code"` inherits the option's weight.
  TextStyle get suggestionCode => tokens.scale(
    tokens.typeSlot('mono-meta'),
    mono: true,
    weight: FontWeight.w500,
    color: tokens.ui.foregroundHint,
  );

  TextStyle get suggestionMeta => suggestionMetaFor();

  /// Meta sets no weight: it inherits the option's `font-medium`.
  TextStyle suggestionMetaFor({bool highlighted = false}) =>
      tokens.scale(tokens.typeSlot('caption'), color: tokens.ui.foregroundHint);
}

/// ComposerIconButton uses Button's interaction machinery but its own surface.
class _ComposerAttachRecipe extends RaftControlRecipe {
  const _ComposerAttachRecipe(RaftTokens tokens, {required this.dictating})
    : super(tokens, variant: RaftControlVariant.ghost);
  final bool dictating;
  @override
  bool get transformsOnInteraction => !dictating;
  @override
  Color get background => Colors.transparent;
  @override
  Color backgroundForInteraction({
    bool hovered = false,
    bool pressed = false,
  }) => !dictating && (hovered || pressed)
      ? tokens.colors['fill-strong']!.withValues(alpha: .8)
      : Colors.transparent;
  @override
  Color foregroundFor({bool hovered = false}) =>
      hovered ? tokens.strong : tokens.colors['foreground-muted']!;
  @override
  Color get foreground => foregroundFor();
  @override
  BorderSide side({bool hovered = false}) => BorderSide.none;
  @override
  BorderRadius get radius => BorderRadius.circular(6);
  @override
  // ds-allow: Web raft-ui/composer.recipe.ts iconButton `p-[7px]`
  EdgeInsets get padding => EdgeInsets.all(7);
  @override
  Gradient? get overlayGradient => null;
  @override
  double get insetHighlightAlpha => 0;
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) => [if (focused) BoxShadow(color: focusRing, spreadRadius: 2)];
}

/// Pointer activation preserves editor focus; keyboard traversal remains enabled.
/// A picker may deliberately blur the editor in its app-owned callback.
class RaftComposerAction extends StatefulWidget {
  const RaftComposerAction({
    super.key,
    required this.glyph,
    required this.tooltip,
    required this.onPressed,
    this.pointerActivation,
    this.dictation,
    this.submit = false,
    this.busy = false,
    this.spinner = false,
  });
  final RaftGlyph glyph;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool submit, busy;

  /// An action that handles the entire press, such as push-to-talk, takes over
  /// pointer activation. [onPressed] still handles keyboard and accessibility.
  final ({
    PointerDownEventListener down,
    PointerUpEventListener up,
    PointerCancelEventListener cancel,
  })?
  pointerActivation;

  /// Keeps the microphone action mounted while its recording face changes.
  /// The level is a smoothed, normalized signal in 0–1.
  /// `heldFor` measures from pointer down, including time waiting for permission.
  final ({
    bool active,
    ValueListenable<double> level,
    Duration Function()? heldFor,
  })?
  dictation;

  /// Spinner glyph on an otherwise plain (disabled) action, Web `Send` while
  /// files are checked or uploaded.
  final bool spinner;
  @override
  State<RaftComposerAction> createState() => _RaftComposerActionState();
}

class _RaftComposerActionState extends State<RaftComposerAction> {
  final focus = FocusNode();
  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftComposerRecipe(t, desktop: false);
    final size = widget.submit ? recipe.submitFace : recipe.actionFace;
    // Web uses 32px. Android's
    // 48dp guideline is met by routing nearby touches to them instead
    // (RaftTapSlopHost in the composer). Desktop keeps the exact box.
    final touch = RaftDensityScope.of(context) == RaftDensity.touch;
    final pointer = widget.pointerActivation;
    final dictation = widget.dictation;
    final dictating = dictation?.active == true;
    final heldFor = dictating ? dictation?.heldFor : null;
    final button = RaftTapSlopAnchor(
      minSize: touch ? const Size.square(RaftMetrics.touchTarget) : Size.zero,
      child: RaftControl(
        focusNode: focus,
        focusOnPointer: false,
        visualWidth: size,
        visualHeight: size,
        minimumTargetSize: size,
        padding: EdgeInsets.zero,
        variant: widget.submit
            ? RaftControlVariant.accent
            : RaftControlVariant.ghost,
        recipe: widget.submit
            ? t.option('sticker.ring', or: 'none') == 'dieCut'
                  ? _ComposerSubmitRecipe(
                      t,
                      disabled: widget.onPressed == null || widget.busy,
                      stroke: raftControlBorderPx(
                        context,
                        t.size('stroke.control', fallback: 1.5),
                      ),
                    )
                  : null
            : _ComposerAttachRecipe(t, dictating: dictating),
        busy: widget.busy,
        semanticLabel: raftText(context, widget.tooltip),
        // An empty message disables the tooltip without detaching the
        // pressed control and letting its parent handle the release.
        tooltip: heldFor == null ? raftText(context, widget.tooltip) : '',
        onPressed: widget.onPressed,
        activateOnPointerTap: pointer == null,
        child: widget.busy || widget.spinner
            ? const RaftSpinner()
            : RaftIcon(
                widget.glyph,
                size: recipe.glyphSize,
                color: dictating ? t.ui.stickerInk : null,
              ),
      ),
    );
    return Listener(
      onPointerDown: widget.onPressed != null && !widget.busy
          ? pointer?.down ?? (_) {}
          : (_) {},
      onPointerUp: (event) {
        focus.canRequestFocus = true;
        pointer?.up(event);
      },
      onPointerCancel: (event) {
        focus.canRequestFocus = true;
        pointer?.cancel(event);
      },
      child: dictation == null
          ? button
          : Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (dictating)
                  Positioned(
                    width: _ComposerDictationHalo.diameter,
                    height: _ComposerDictationHalo.diameter,
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          size: const Size.square(
                            _ComposerDictationHalo.diameter,
                          ),
                          painter: _ComposerDictationHalo(
                            dictation.level,
                            selected: t.colors['selected']!,
                            reducedMotion: MediaQuery.disableAnimationsOf(
                              context,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (dictating)
                  Positioned.fill(
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      label: raftText(
                        context,
                        heldFor == null ? 'Listening' : 'Release to stop',
                      ),
                      child: heldFor == null
                          ? const SizedBox.expand()
                          : _DictationHold(heldFor),
                    ),
                  ),
                // Keep the unkeyed action last across every phase so that
                // the original gesture recognizer consumes the release.
                button,
              ],
            ),
    );
  }
}

// ComposerVoiceDictationControls applies rounded-chip over PopoverContent.
class _DictationHoldRecipe extends RaftPopoverSurfaceRecipe {
  const _DictationHoldRecipe(super.tokens);
  @override
  double get radius => tokens.size('radius.chip', fallback: 6);
}

// The press owns this portal. Tick at visible second boundaries only while
// held, leaving the mic, its pointer path and the live region untouched.
class _DictationHold extends StatefulWidget {
  const _DictationHold(this.elapsed);
  final Duration Function() elapsed;

  @override
  State<_DictationHold> createState() => _DictationHoldState();
}

class _DictationHoldState extends State<_DictationHold> {
  final _portal = OverlayPortalController()..show();
  final _anchor = GlobalKey();
  late Timer _tick;
  late int _seconds;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  void _sync() {
    final elapsed = widget.elapsed();
    _seconds = math.max(0, elapsed.inSeconds);
    final next = Duration(seconds: _seconds + 1);
    _tick = Timer(
      next - (elapsed.isNegative ? Duration.zero : elapsed),
      () => setState(_sync),
    );
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final caption = t.scale(
      RaftTypeScale.caption,
      color: t.ui.foreground,
      weight: FontWeight.w600,
    );
    final clock =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    final body = RaftPopoverSurface(
      key: const ValueKey('composer-voice-dictation-hold-popover'),
      recipe: _DictationHoldRecipe(t),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            SizedBox.square(
              dimension: 8,
              child: ClipOval(child: ColoredBox(color: t.ui.danger)),
            ),
            Flexible(
              child: Text(raftText(context, 'Release to stop'), style: caption),
            ),
            Text(
              clock,
              softWrap: false,
              style: caption.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
    final seam = BorderSide(color: t.colors['line-seam']!);
    final arrow = Transform.rotate(
      angle: math.pi / 4,
      child: SizedBox.square(
        dimension: 8,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.popover,
            border: Border(right: seam, bottom: seam),
          ),
        ),
      ),
    );
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      child: SizedBox.expand(key: _anchor),
      overlayChildBuilder: (context, info) {
        final mic = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        const gutter = 5.0;
        final minLeft =
            MediaQuery.paddingOf(Overlay.of(context).context).left + gutter;
        return IgnorePointer(
          child: ExcludeSemantics(
            child: RaftAnchoredPopup(
              collisionPadding: gutter,
              anchorKey: _anchor,
              anchorRect: mic,
              above: true,
              alignRight: true,
              gap: 10,
              scrollChild: false,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  body,
                  Positioned(
                    left: 0,
                    right: mic.width / 2 - 4,
                    bottom: -4,
                    child: Row(
                      children: [
                        // Let the arrow slide left if the body was pushed
                        // right by RaftAnchoredPopup's collision gutter.
                        Flexible(
                          child: SizedBox(
                            width: math.max(0, mic.center.dx - minLeft - 4),
                          ),
                        ),
                        arrow,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Web ComposerVoiceDictationControls and voiceDictationPresentation: the
// painted disc and overflow halo never contribute to the action's bounds.
final class _ComposerDictationHalo extends CustomPainter {
  _ComposerDictationHalo(
    this.level, {
    required this.selected,
    required this.reducedMotion,
  }) : super(repaint: reducedMotion ? null : level);

  static const diameter = 44.0;
  final ValueListenable<double> level;
  final Color selected;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = reducedMotion ? 17.0 : 16.0 + 6.0 * level.value;
    final opacity = reducedMotion ? .35 : .25 + .35 * level.value;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = selected.withValues(alpha: opacity),
    );
    canvas.drawCircle(center, 14, Paint()..color = selected);
  }

  @override
  bool shouldRepaint(covariant _ComposerDictationHalo oldDelegate) =>
      oldDelegate.level != level ||
      oldDelegate.selected != selected ||
      oldDelegate.reducedMotion != reducedMotion;
}

// Shared native Button colors, with the composer's pointer-focus policy kept
// by RaftControl. A disabled Send is fully opaque and uses the disabled fill.
class _ComposerSubmitRecipe extends RaftControlRecipe {
  const _ComposerSubmitRecipe(
    super.tokens, {
    required this.disabled,
    required this.stroke,
  }) : super(variant: RaftControlVariant.accent);
  final bool disabled;
  final double stroke;
  RaftButtonColors colors({bool overlay = false}) => RaftButtonColors.resolve(
    tokens.ui,
    RaftButtonVariant.accent,
    disabled: disabled,
    overlay: overlay,
    iconSize: true,
  );
  @override
  bool get transformsOnInteraction => false;
  @override
  double get disabledOpacity => 1;
  @override
  Color get background => colors().fill;
  @override
  Color backgroundForInteraction({
    bool hovered = false,
    bool pressed = false,
  }) => colors(overlay: hovered || pressed).fill;
  @override
  Color get foreground => colors().foreground;
  @override
  Color foregroundFor({bool hovered = false}) => foreground;
  @override
  BorderSide side({bool hovered = false}) =>
      BorderSide(color: colors().border, width: stroke);
  @override
  BorderRadius get radius => tokens.corner('radius.control', fallback: 8);
  @override
  EdgeInsets get padding => EdgeInsets.zero;
  @override
  Gradient? get overlayGradient => null;
  @override
  double get insetHighlightAlpha => 0;
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) => [
    if (colors().ringEdge case final edge?)
      BoxShadow(color: edge, spreadRadius: stroke),
    if (focused) ...tokens.focusShadows,
  ];
}
