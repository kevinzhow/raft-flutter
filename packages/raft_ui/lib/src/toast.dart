import 'hover_region.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';

import 'design_primitives.dart'
    show RaftInteractive, RaftLayoutMetrics, RaftTouchTarget;
import 'interaction.dart';
import 'icons.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/ui_tokens.dart';
import 'localization.dart';
import 'recipe_surface.dart';
import 'recipes/toast_styles.g.dart';
import 'text_scaling.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

/// Tone of a toast (raft-ui `toastStyles` `tone`): picks the leading glyph.
enum RaftToastRecipeTone {
  info('info'),
  success('success'),
  warning('warning'),
  error('error');

  const RaftToastRecipeTone(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// The mounted Web selection toast: inline, title-only, without an icon or
/// dismiss button (ChatPanel/ThreadPanel SELECTION_TOAST_OPTIONS). Paint comes
/// from raft-ui toastStyles; LocalizedToastProvider overrides title to normal
/// weight and permits wrapping. This is not the stacked/action toast variant.
class RaftToast extends StatelessWidget {
  const RaftToast({
    super.key,
    required this.title,
    this.description,
    this.descriptionSpan,
    this.tone = RaftToastRecipeTone.success,
    this.icon = false,
    this.onClose,
    this.actionLabel,
    this.onAction,
    this.placement = RaftToastPlacement.bottom,
  }) : assert(description == null || descriptionSpan == null);
  final String title;

  /// `toast.success(..., { action: { label, onClick } })`: a trailing text
  /// action (the follower removal toast's "Undo").
  final String? actionLabel;
  final VoidCallback? onAction;
  final RaftToastPlacement placement;

  /// `ToastDescription` under the title (stacked in the same body column).
  final String? description;

  /// Styled description, in its own semantics node so updates are silent.
  final InlineSpan? descriptionSpan;
  final RaftToastRecipeTone tone;

  /// LocalizedToastProvider default (`hasIcon !== false`): the tone glyph in a
  /// 20px `ToastIcon` cell before the body.
  final bool icon;

  /// `ToastClose` (default on toasts that keep their dismiss button): a 32px
  /// button in the trailing grid cell.
  final VoidCallback? onClose;

  /// raft-ui 0.95.3 `toastStyles` (`layout: inline`) as the Web wraps it
  /// (LocalizedToastProvider): the neutral HUD. Root, content, icon, title and
  /// description read the recipe slots; the leading mark is the tone's Lucide
  /// glyph (16px) in a 20px cell, and the dismiss control is a bare 16px `X`
  /// the caller opts into (`hasClose === true`).
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui, rt = t.recipeTokens;
    final hasClose = onClose != null;
    final hasAction = actionLabel != null;
    final hasDescription = description != null || descriptionSpan != null;
    final top = placement == RaftToastPlacement.top;
    final s = RaftToastRecipe.resolve(
      layout: RaftToastRecipeLayout.inline,
      states: t.recipeStates(
        extra: [
          icon ? 'data-has-icon' : 'not:data-has-icon',
          hasClose || hasAction ? 'data-has-actions' : 'not:data-has-actions',
          hasDescription ? 'data-has-description' : 'not:data-has-description',
        ],
      ),
      tokens: rt,
    );
    final onHud = ui['foreground-on-hud'];
    // `text-callout font-normal text-foreground-on-hud` (`s.title`).
    final title = t.scale(
      RaftTypeScale.callout,
      weight: s.title.fontWeight ?? FontWeight.w400,
      color: onHud,
    );
    final glyph = switch (tone) {
      RaftToastRecipeTone.success => RaftGlyph.checkCircle2,
      RaftToastRecipeTone.info => RaftGlyph.info,
      _ => RaftGlyph.alertTriangle,
    };
    final descriptionStyle = s.description
        .text(rt)
        .copyWith(height: title.height, color: onHud.withValues(alpha: .7));
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(this.title, style: title),
        if (descriptionSpan != null)
          Semantics(
            container: true,
            child: RaftCssText.rich(descriptionSpan!, style: descriptionStyle),
          ),
        if (description != null) Text(description!, style: descriptionStyle),
      ],
    );
    final close = hasClose
        ? Semantics(
            button: true,
            label: raftText(context, 'Close'),
            child: _ToastPaintSnap(
              child: RaftTouchTarget(
                child: GestureDetector(
                  key: const Key('toast-close'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: SizedBox.square(
                    dimension: 16,
                    child: RaftIcon(RaftGlyph.x, size: 16, color: onHud),
                  ),
                ),
              ),
            ),
          )
        : null;
    final action = hasAction
        ? _ToastAction(
            label: actionLabel!,
            style: title,
            color: onHud,
            onPressed: onAction,
          )
        : null;
    // `[&[data-has-description]_[data-slot=toast-icon]]:self-start`: the mark
    // and the body start at the first line when a description is present.
    final cross = hasDescription
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center;
    final cell = s.icon.width ?? 20;
    final titleOnly = !icon && !hasAction && !hasClose && !hasDescription;
    final padding = s.content.padding;
    final columnGap = s.content.columnGap ?? 12;
    final bodyToActionsGap = top
        ? s.actions.columnGap ?? 16
        : columnGap * (icon ? 1 : 2);
    final copy = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: cross,
      children: [
        if (icon) ...[
          SizedBox(
            width: cell,
            height: cell,
            child: Center(
              child: RaftIcon(
                glyph,
                size: s.icon.target('& svg')?.width ?? 16,
                color: onHud,
              ),
            ),
          ),
          SizedBox(width: columnGap),
        ],
        Flexible(child: body),
      ],
    );
    final trailing = [
      if (close != null) close,
      if (close != null && action != null)
        SizedBox(width: s.actions.columnGap ?? 16),
      if (action != null) action,
    ];
    // Above the default text size an action or close beside the text would
    // squeeze it below its own mark: they go under it instead, and wrap onto
    // another line when a narrow phone has no room for both.
    final Widget row = trailing.isNotEmpty && RaftScaled.grows(context)
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              copy,
              SizedBox(height: columnGap),
              Wrap(
                spacing: s.actions.columnGap ?? 16,
                runSpacing: columnGap,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [?close, ?action],
              ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(fit: top ? FlexFit.tight : FlexFit.loose, child: copy),
              SizedBox(width: bodyToActionsGap),
              ...trailing,
            ],
          );
    Widget root = RaftRecipeBox(
      style: s.root,
      tokens: rt,
      child: RaftRecipeBox(
        style: s.content,
        tokens: rt,
        child: ConstrainedBox(
          // `--toast-title-only-min-w` (7rem, a border-box minimum).
          constraints: BoxConstraints(
            minWidth: titleOnly
                ? math.max(0, (s.content.minWidth ?? 112) - padding.horizontal)
                : 0,
          ),
          child: _ToastSnapWidth(child: row),
        ),
      ),
    );
    return DefaultTextStyle(
      style: title.copyWith(decoration: TextDecoration.none),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: _ToastPaintSnap(child: root),
      ),
    );
  }
}

/// `toastAction` / `hudTextAction`: a bold `text-callout` link in the on-HUD
/// ink, underlined only on hover or press, a 15% on-HUD wash behind it while
/// pressed (`after:-inset-x-2 -inset-y-3 rounded-control`), and a 2px
/// keyboard focus outline.
class _ToastAction extends StatelessWidget {
  const _ToastAction({
    required this.label,
    required this.style,
    required this.color,
    required this.onPressed,
  });
  final String label;
  final TextStyle style;
  final Color color;
  final VoidCallback? onPressed;

  /// The keyboard focus outline drawn around the action label.
  static const _focusRingWidth = 2.0;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final controlRadius = t.size('radius.control', fallback: 8);
    final radius = BorderRadius.circular(controlRadius);
    return RaftInteractive(
      key: const Key('toast-action'),
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, state) => Stack(
        clipBehavior: Clip.none,
        children: [
          if (state.pressed)
            Positioned(
              left: -8,
              right: -8,
              top: -12,
              bottom: -12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .15),
                  borderRadius: radius,
                ),
              ),
            ),
          if (state.focusVisible)
            Positioned(
              left: -4,
              right: -4,
              top: -4,
              bottom: -4,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: color, width: _focusRingWidth),
                  ),
                ),
              ),
            ),
          Text(
            label,
            style: style.copyWith(
              fontWeight: FontWeight.w700,
              decoration: state.hovered || state.pressed
                  ? TextDecoration.underline
                  : TextDecoration.none,
              decorationThickness: 1.5,
              decorationColor: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Blink lays a `w-max` box out at its fractional width but snaps the painted
/// edges (and so every border) to whole device pixels: the content width
/// rounds up to a whole pixel here so the root and the close button borders stay
/// crisp like Web.
class _ToastSnapWidth extends SingleChildRenderObjectWidget {
  const _ToastSnapWidth({required Widget super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderToastSnapWidth();
}

class _RenderToastSnapWidth extends RenderProxyBox {
  @override
  void performLayout() {
    final c = child!;
    c.layout(constraints, parentUsesSize: true);
    final width = c.size.width;
    final snapped = width.ceilToDouble();
    if (snapped != width && constraints.isTight == false) {
      c.layout(
        constraints.copyWith(
          minWidth: constraints.constrainWidth(snapped),
          maxWidth: constraints.constrainWidth(snapped),
        ),
        parentUsesSize: true,
      );
    }
    size = c.size;
  }
}

/// Paints its child at the whole CSS pixel (round half up) of its global
/// origin, like Blink's pixel-snapped box painting.
class _ToastPaintSnap extends SingleChildRenderObjectWidget {
  const _ToastPaintSnap({required Widget super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderToastPaintSnap();
}

class _RenderToastPaintSnap extends RenderProxyBox {
  Offset _delta = Offset.zero;

  Offset _snap() {
    if (!attached) return Offset.zero;
    final origin = localToGlobal(Offset.zero);
    double round(double v) => (v + .5).floorToDouble() - v;
    return Offset(round(origin.dx), round(origin.dy));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _delta = _snap();
    super.paint(context, offset + _delta);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(_delta.dx, _delta.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _delta,
        position: position,
        hitTest: (result, transformed) =>
            super.hitTestChildren(result, position: transformed),
      );
}

/// Why a toast closed (the argument of `onClose`).
enum RaftToastCloseReason {
  /// The person pressed the toast's action (Undo). `onClose` runs before
  /// `onAction`.
  action,

  /// Its time ran out.
  timeout,

  /// Swiped away, the close button, Escape, `clear()` or [RaftToastHandle.dismiss].
  dismissed,

  /// A newer toast took the place.
  replaced,
}

/// A shown toast: lets its owner close it early (the same row acted on again,
/// the page left). A handle whose toast is gone does nothing.
class RaftToastHandle {
  RaftToastHandle._(this._controller, this._serial);
  final RaftToastController _controller;
  final int _serial;

  /// Whether this toast is still the one on screen.
  bool get isShown =>
      _controller._serial == _serial && _controller._title != null;

  /// Updates the details of a countdown without replacing its focused action.
  void updateDescription(String description) {
    if (isShown) _controller._setDescription(text: description);
  }

  /// Updates a styled description without replacing its focused action.
  void updateDescriptionSpan(InlineSpan description) {
    if (isShown) _controller._setDescription(span: description);
  }

  /// Closes this toast as [RaftToastCloseReason.dismissed]; a newer toast is
  /// left alone.
  void dismiss() {
    if (isShown) _controller._finish(RaftToastCloseReason.dismissed);
  }
}

/// UI-owned transient feedback. No payload persistence or app/API dependency.
/// A new notice replaces this owner's old notice and restarts its timeout.
class RaftToastController extends ChangeNotifier {
  /// Web toast `timeout: 0` (the desktop download toasts): the notice stays
  /// until it is closed, replaced or its handle dismisses it.
  static const untilClosed = Duration(days: 1);

  Timer? _timer;
  int _serial = 0;
  void Function(RaftToastCloseReason)? _onClose;
  DateTime? _started;
  Duration _remaining = Duration.zero;
  bool _paused = false;
  String? _title;
  String? get title => _title;
  String? _description;
  String? get description => _description;
  InlineSpan? _descriptionSpan;
  String? _actionLabel;
  VoidCallback? _onAction;
  String? get actionLabel => _actionLabel;
  VoidCallback? get onAction => _onAction;
  RaftToastRecipeTone _tone = RaftToastRecipeTone.success;
  RaftToastRecipeTone get tone => _tone;
  bool? _dismissible;
  bool? _icon;

  /// Web v1.24 `hasClose === true`: the close `X` is shown only
  /// when the caller opted in with `dismissible: true`.
  bool get hasClose => _dismissible == true;

  /// Web `hasIcon !== false`: the tone glyph. An explicit
  /// `dismissible: false` (the selection toast, which predates the separate
  /// flag) also drops it unless [icon] says otherwise.
  bool get hasIcon => _icon ?? _dismissible != false;

  // Surfaces a narrow-layout toast must clear (the composer). Registered by
  // the surface, read by the portal each build.
  final Map<GlobalKey, bool Function()> _avoided = {};

  /// Keeps a narrow-layout toast above the box [key] is attached to while
  /// [active] is true (a covered route's composer does not count).
  void avoid(GlobalKey key, bool Function() active) {
    _avoided[key] = active;
  }

  void unavoid(GlobalKey key) {
    _avoided.remove(key);
  }

  /// Top edge, in [overlay]'s coordinates, of the highest avoided surface, or
  /// null when none is on screen.
  ///
  /// With [reachesBottom] only a surface whose bottom edge lies within that
  /// many px of the overlay's bottom counts (Web toastViewportBottom.ts: a
  /// floor must reach the page's bottom).
  double? avoidedTop(RenderBox overlay, {double? reachesBottom}) {
    double? top;
    for (final entry in _avoided.entries) {
      final box = entry.key.currentContext?.findRenderObject();
      if (!entry.value() ||
          box is! RenderBox ||
          !box.attached ||
          !box.hasSize ||
          !overlay.attached) {
        continue;
      }
      final y = overlay.globalToLocal(box.localToGlobal(Offset.zero)).dy;
      if (reachesBottom != null &&
          y + box.size.height < overlay.size.height - reachesBottom) {
        continue;
      }
      if (y < overlay.size.height && (top == null || y < top)) top = y;
    }
    return top;
  }

  /// raft-ui toast manager timing (Web toastBridge.ts): 5s, or 8s when the
  /// toast has an action or is an error, unless [duration] is given.
  ///
  /// [onClose] runs once when this toast closes, with the reason; it does not
  /// run again if the owner is disposed first. Returns a handle to close it early.
  RaftToastHandle show(
    String title, {
    Duration? duration,
    String? description,
    InlineSpan? descriptionSpan,
    String? actionLabel,
    VoidCallback? onAction,
    RaftToastRecipeTone tone = RaftToastRecipeTone.success,

    /// Web `hasClose`: the close `X` shows only with `true` (default off). An
    /// explicit `false` also hides the mark unless [icon] says otherwise, so
    /// the selection toasts stay bare.
    bool? dismissible,

    /// Web `hasIcon !== false`: the tone glyph before the text.
    /// Null follows [dismissible].
    bool? icon,
    void Function(RaftToastCloseReason reason)? onClose,
  }) {
    assert(description == null || descriptionSpan == null);
    _timer?.cancel();
    final replacedClose = _title == null ? null : _onClose;
    final serial = ++_serial;
    _onClose = onClose;
    _dismissible = dismissible;
    _icon = icon;
    _title = title;
    _description = description;
    _descriptionSpan = descriptionSpan;
    _actionLabel = actionLabel;
    _onAction = onAction;
    _tone = tone;
    _remaining =
        duration ??
        (actionLabel != null || tone == RaftToastRecipeTone.error
            ? const Duration(seconds: 8)
            : const Duration(seconds: 5));
    if (!_paused) _start();
    notifyListeners();
    replacedClose?.call(RaftToastCloseReason.replaced);
    return RaftToastHandle._(this, serial);
  }

  void _setDescription({String? text, InlineSpan? span}) {
    if (_description == text && _descriptionSpan == span) return;
    _description = text;
    _descriptionSpan = span;
    notifyListeners();
  }

  void _start() {
    _started = DateTime.now();
    _timer = Timer(_remaining, () => _finish(RaftToastCloseReason.timeout));
  }

  void pause(bool value) {
    if (_paused == value) return;
    _paused = value;
    if (_title == null) return;
    if (value) {
      _timer?.cancel();
      final elapsed = DateTime.now().difference(_started!);
      _remaining = _remaining - elapsed;
      if (_remaining.isNegative) _remaining = Duration.zero;
    } else {
      _start();
    }
  }

  void clear() => _finish(RaftToastCloseReason.dismissed);

  /// The toast's action was pressed: closes it as
  /// [RaftToastCloseReason.action], then runs the action.
  void activate() {
    final action = _onAction;
    _finish(RaftToastCloseReason.action);
    action?.call();
  }

  void _finish(RaftToastCloseReason reason) {
    _timer?.cancel();
    if (_title == null) return;
    final onClose = _onClose;
    _title = null;
    _description = null;
    _descriptionSpan = null;
    _actionLabel = null;
    _onAction = null;
    _onClose = null;
    _paused = false;
    notifyListeners();
    onClose?.call(reason);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _title = null;
    super.dispose();
  }
}

/// Scoped portal: inherits the owner's theme and disappears with its widget.
/// Matches the bottom-center viewport: min(24rem, viewport - 2rem), bottom 16.
/// Safe-area/keyboard insets protect native system chrome without moving the
/// underlying layout or capturing focus. Hover/focus pauses the timeout.
class RaftToastPortal extends StatefulWidget {
  const RaftToastPortal({
    super.key,
    required this.controller,
    this.child = const SizedBox.shrink(),
    this.placement = RaftToastPlacement.bottom,
  });
  final RaftToastController controller;
  final Widget child;
  final RaftToastPlacement placement;
  @override
  State<RaftToastPortal> createState() => _RaftToastPortalState();
}

enum RaftToastPlacement { bottom, top }

/// What the portal paints; kept past `controller.clear()` so the exit motion
/// has something to fade.
class _ToastContent {
  const _ToastContent({
    required this.title,
    required this.description,
    required this.descriptionSpan,
    required this.tone,
    required this.icon,
    required this.close,
    required this.actionLabel,
  });
  final String title;
  final String? description;
  final InlineSpan? descriptionSpan;
  final RaftToastRecipeTone tone;
  final bool icon, close;
  final String? actionLabel;
}

class _RaftToastPortalState extends State<RaftToastPortal>
    with SingleTickerProviderStateMixin {
  final portal = OverlayPortalController();
  bool hovered = false, focused = false;

  /// The toast's focus subtree: a pressed action keeps focus while the toast
  /// fades out, so closing hands it back and resumes the timer.
  final FocusNode _focus = FocusNode(debugLabel: 'RaftToast');

  /// True until a newly shown toast has drawn its first frame: focus that
  /// lands before then is the pressed action's late request on the toast it
  /// replaced (Web mounts a new element, so focus does not carry over).
  bool _fresh = false;

  /// Enter and exit: `opacity` and `scale` over 220ms on
  /// `cubic-bezier(.22,1,.36,1)` (toast.mjs inline root).
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final CurvedAnimation curved = CurvedAnimation(
    parent: _motion,
    curve: const Cubic(.22, 1, .36, 1),
  );
  _ToastContent? _content;
  bool _exiting = false;

  /// Swipe-to-dismiss offset (touch): down and right only.
  Offset _drag = Offset.zero;

  /// The tallest floor seen while this toast is up (toastViewportBottom.ts).
  double _held = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(changed);
    if (widget.controller.title != null) {
      _snapshot();
      _motion.value = 1;
      portal.show();
    }
  }

  void _snapshot() {
    final c = widget.controller;
    _content = _ToastContent(
      title: c.title!,
      description: c.description,
      descriptionSpan: c._descriptionSpan,
      tone: c.tone,
      icon: c.hasIcon,
      close: c.hasClose,
      actionLabel: c.actionLabel,
    );
  }

  void changed() {
    if (widget.controller.title == null) {
      hovered = focused = false;
      widget.controller.pause(false);
      if (_focus.hasFocus) _focus.unfocus();
      _held = 0;
      _drag = Offset.zero;
      if (_content != null &&
          !_exiting &&
          _motion.value > 0 &&
          !MediaQuery.disableAnimationsOf(context)) {
        _exiting = true;
        unawaited(
          _motion.reverse().whenComplete(() {
            if (!mounted || !_exiting) return;
            _exiting = false;
            _content = null;
            portal.hide();
            setState(() {});
          }),
        );
      } else if (!_exiting) {
        _content = null;
        portal.hide();
      }
    } else {
      final entering = _content == null || _exiting;
      _snapshot();
      _exiting = false;
      portal.show();
      if (entering) {
        _fresh = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _fresh = false);
        if (MediaQuery.disableAnimationsOf(context)) {
          _motion.value = 1;
        } else {
          _motion.value = 0;
          unawaited(_motion.forward());
        }
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(RaftToastPortal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(changed);
      oldWidget.controller.pause(false);
      widget.controller.addListener(changed);
      widget.controller.pause(hovered || focused);
      changed();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(changed);
    // Only this owner's controller is affected, never another toast host.
    widget.controller.pause(false);
    _focus.dispose();
    curved.dispose();
    _motion.dispose();
    super.dispose();
  }

  /// Lifts the toast above the composer (Web `--toast-viewport-bottom`: the
  /// top edge of the lowest page floor, 1rem below the toast), at every width.
  /// A wide layout only counts a floor that reaches the overlay's bottom (the
  /// composer, not a side panel); a narrow layout keeps every registered
  /// surface. Measured from the last layout, then re-measured once the frame
  /// settles (keyboard, a new attachment strip), and held at the tallest value
  /// seen while the toast stays up.
  double composerClearance(BuildContext context) {
    double measure() {
      final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
      if (overlay is! RenderBox || !overlay.hasSize) return 0;
      final m = MediaQuery.of(context);
      final wide = m.size.width >= RaftLayoutMetrics.desktopBreakpoint;
      final top = widget.controller.avoidedTop(
        overlay,
        reachesBottom: wide
            ? math.max(m.padding.bottom, m.viewInsets.bottom) + 1
            : null,
      );
      return top == null ? 0 : overlay.size.height - top + 16;
    }

    final clearance = math.max(_held, measure());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.mounted) return;
      final live = measure();
      if (MediaQuery.viewInsetsOf(context).bottom == 0) {
        _held = math.max(_held, live);
      }
      if ((math.max(_held, live) - clearance).abs() > .5) setState(() {});
    });
    return clearance;
  }

  void _swipeEnd(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond;
    final direction = widget.placement == RaftToastPlacement.top ? -1 : 1;
    final done =
        math.max(_drag.dx, direction * _drag.dy) >= 40 ||
        math.max(v.dx, direction * v.dy) >= 700;
    if (done) {
      widget.controller.clear();
    } else {
      setState(() => _drag = Offset.zero);
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        widget.controller.title != null) {
      widget.controller.clear();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: portal,
    overlayChildBuilder: (context) {
      final m = MediaQuery.of(context);
      final content = _content;
      if (content == null) return const SizedBox.shrink();
      final touch = RaftInteraction.of(context).touch;
      final top = widget.placement == RaftToastPlacement.top;
      Widget toast = RaftToast(
        key: ValueKey('raft-toast-${widget.placement.name}'),
        placement: widget.placement,
        title: content.title,
        description: content.description,
        descriptionSpan: content.descriptionSpan,
        tone: content.tone,
        // LocalizedToastProvider: the mark is on unless `hasIcon === false`;
        // the close button only when the caller asked for it.
        icon: content.icon,
        onClose: content.close ? widget.controller.clear : null,
        actionLabel: content.actionLabel,
        onAction: () {
          widget.controller.activate();
        },
      );
      if (touch) {
        toast = GestureDetector(
          onPanUpdate: (d) => setState(
            () => _drag = Offset(
              math.max(0, _drag.dx + d.delta.dx),
              top
                  ? math.min(0, _drag.dy + d.delta.dy)
                  : math.max(0, _drag.dy + d.delta.dy),
            ),
          ),
          onPanEnd: _swipeEnd,
          onPanCancel: () => setState(() => _drag = Offset.zero),
          child: toast,
        );
      }
      return Positioned(
        top: top ? 16 + m.padding.top : null,
        bottom: top
            ? null
            : math.max(
                16 + math.max(m.padding.bottom, m.viewInsets.bottom),
                composerClearance(context),
              ),
        left: (top ? 8 : 16) + m.padding.left,
        right: (top ? 8 : 16) + m.padding.right,
        child: Align(
          alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: top ? 384 : 0, maxWidth: 384),
            child: IgnorePointer(
              ignoring: _exiting,
              child: Focus(
                focusNode: _focus,
                onKeyEvent: _key,
                onFocusChange: (value) {
                  // Focus landing on a closing or replaced toast (the pressed
                  // action's request arrives a microtask late) is handed back.
                  if (value &&
                      (_exiting || _fresh || widget.controller.title == null)) {
                    _focus.unfocus();
                    return;
                  }
                  focused = value;
                  widget.controller.pause(hovered || focused);
                },
                child: RaftHoverRegion(
                  onEnter: (_) {
                    hovered = true;
                    widget.controller.pause(true);
                  },
                  onExit: (_) {
                    hovered = false;
                    widget.controller.pause(focused);
                  },
                  child: AnimatedBuilder(
                    animation: curved,
                    builder: (context, child) => FadeTransition(
                      opacity: curved,
                      child: FractionalTranslation(
                        translation: Offset(
                          0,
                          top ? (curved.value - 1) * 1.2 : 0,
                        ),
                        child: Transform.translate(
                          offset: _drag,
                          child: Transform.scale(
                            alignment: top
                                ? Alignment.topCenter
                                : Alignment.center,
                            scale: _exiting
                                ? .99 + .01 * curved.value
                                : .97 + .03 * curved.value,
                            child: child,
                          ),
                        ),
                      ),
                    ),
                    child: toast,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    child: widget.child,
  );
}
