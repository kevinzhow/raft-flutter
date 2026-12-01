import 'hover_region.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dismiss_scope.dart';
import 'focus_visible.dart';
import 'hover_dismiss_scope.dart';
import 'pointer_intent.dart';
import 'recipe_surface.dart';
import 'recipes/preview_card.g.dart';
import 'theme.dart';

enum RaftHoverCardSide { bottom, top }

enum RaftHoverCardAlign { start, center, end }

class RaftHoverCardController extends ChangeNotifier {
  _RaftHoverCardState? _state;
  bool get isOpen => _state?.portal.isShowing ?? false;
  bool get pinned => _state?.pinned ?? false;

  void open({bool pinned = false}) => _state?._show(pin: pinned);
  void close() => _state?._hide(immediate: true);
  void _changed() => notifyListeners();
}

class RaftHoverCard extends StatefulWidget {
  const RaftHoverCard({
    super.key,
    required this.child,
    required this.card,
    this.controller,
    this.enabled = true,
    this.width = 300,
    this.delay = const Duration(milliseconds: 200),
    this.closeDelay = const Duration(milliseconds: 120),
    this.side = RaftHoverCardSide.bottom,
    this.align = RaftHoverCardAlign.start,
    this.sideOffset = 6,
    this.collisionPadding = 6,
    this.surface = true,
    this.interactive = true,
    this.openOnKeyboardFocus = true,
    this.closeOnTriggerPress = true,
    this.onOpenChanged,
  });

  final Widget child;

  final WidgetBuilder card;
  final RaftHoverCardController? controller;
  final bool enabled;

  final double? width;

  final Duration delay, closeDelay;
  final RaftHoverCardSide side;
  final RaftHoverCardAlign align;
  final double sideOffset, collisionPadding;

  final bool surface;

  final bool interactive;

  final bool openOnKeyboardFocus;
  final bool closeOnTriggerPress;
  final ValueChanged<bool>? onOpenChanged;

  static void dismiss(BuildContext context) => context
      .getInheritedWidgetOfExactType<_HoverCardScope>()
      ?.state
      ._hide(immediate: true);

  @override
  State<RaftHoverCard> createState() => _RaftHoverCardState();
}

class _HoverCardScope extends InheritedWidget {
  const _HoverCardScope({required this.state, required super.child});
  final _RaftHoverCardState state;
  @override
  bool updateShouldNotify(_HoverCardScope old) => state != old.state;
}

class _RaftHoverCardState extends State<RaftHoverCard>
    with SingleTickerProviderStateMixin {
  final anchor = GlobalKey();
  final portal = OverlayPortalController();
  AnimationController? _motion;
  AnimationController get motion => _motion ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    reverseDuration: const Duration(milliseconds: 150),
  );
  bool listeningKeys = false;
  Timer? openTimer, closeTimer;
  late final RaftScrollWatch watch = RaftScrollWatch(_scrolled);
  bool listeningSignal = false;
  Offset? pointer;
  bool triggerHovered = false, cardHovered = false, focused = false;
  bool pinned = false, closing = false, blocked = false, awaitingMove = false;
  bool tracking = false;
  int epoch = 0;
  int? dismissedFocusEpoch;
  RaftHoverDismissController? dismissController;
  bool listeningDismiss = false;

  bool get allowed => widget.enabled;
  bool get reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    RaftPointerIntent.install();
    RaftFocusVisible.shared.acquire();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    watch.sync(context);
    final next = RaftHoverDismissScope.maybeOf(context);
    if (dismissController != next) {
      if (listeningDismiss) {
        dismissController?.removeListener(_navigationChanged);
      }
      listeningDismiss = false;
      dismissController = next;
      _syncDismiss();
    }
  }

  @override
  void didUpdateWidget(RaftHoverCard old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller?._state == this) old.controller?._state = null;
      widget.controller?._state = this;
    }
    if (!allowed) _hide(immediate: true);
  }

  @override
  void dispose() {
    epoch++;
    openTimer?.cancel();
    closeTimer?.cancel();
    watch.dispose();
    RaftFocusVisible.shared.release();
    if (listeningDismiss) dismissController?.removeListener(_navigationChanged);
    if (listeningSignal) RaftPointerIntent.unlistenScroll(_wheel);
    if (listeningKeys) HardwareKeyboard.instance.removeHandler(_key);
    if (widget.controller?._state == this) widget.controller?._state = null;
    _motion?.dispose();
    super.dispose();
  }

  bool _pointer(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.mouse || kind == PointerDeviceKind.stylus;

  void _enter(PointerEnterEvent event) {
    if (!allowed || !_pointer(event.kind)) return;
    triggerHovered = true;
    pointer = event.position;
    watch.sync(context);
    _syncSignal();
    closeTimer?.cancel();
    if (portal.isShowing || blocked) return;
    awaitingMove = !RaftPointerIntent.movedSinceScroll;
    if (!awaitingMove) _scheduleOpen();
  }

  void _syncSignal() {
    _syncDismiss();
    final want = triggerHovered || portal.isShowing;
    if (want == listeningSignal) return;
    listeningSignal = want;
    if (want) {
      RaftPointerIntent.listenScroll(_wheel);
    } else {
      RaftPointerIntent.unlistenScroll(_wheel);
    }
  }

  void _syncDismiss() {
    final want =
        dismissController != null &&
        (triggerHovered || portal.isShowing || openTimer?.isActive == true);
    if (want == listeningDismiss) return;
    listeningDismiss = want;
    if (want) {
      dismissController!.addListener(_navigationChanged);
    } else {
      dismissController?.removeListener(_navigationChanged);
    }
  }

  void _navigationChanged() {
    dismissedFocusEpoch = RaftFocusVisible.shared.keyEpoch;
    blocked = false;
    awaitingMove = triggerHovered;
    _hide(immediate: true);
  }

  void _wheel() {
    if (openTimer?.isActive == true) {
      openTimer!.cancel();
      epoch++;
    }
    awaitingMove = triggerHovered;
    if (portal.isShowing && !pinned) _hide(immediate: true);
  }

  void _hover(PointerHoverEvent event) {
    final previous = pointer;
    pointer = event.position;
    if (!allowed || !triggerHovered || blocked || portal.isShowing) return;
    if (awaitingMove) {
      if (event.delta == Offset.zero) return;
      awaitingMove = false;
      _scheduleOpen();
      return;
    }
    if (previous != event.position) _scheduleOpen();
  }

  void _exit(PointerExitEvent event) {
    triggerHovered = false;
    blocked = false;
    awaitingMove = false;
    pointer = null;
    openTimer?.cancel();
    _syncSignal();
    _scheduleClose();
  }

  void _scheduleOpen() {
    openTimer?.cancel();
    final ticket = ++epoch;
    if (widget.delay == Duration.zero) {
      _show();
      return;
    }
    openTimer = Timer(widget.delay, () {
      if (mounted && ticket == epoch && triggerHovered && !blocked) _show();
    });
  }

  void _scheduleClose() {
    if (pinned || !portal.isShowing) return;
    if (focused && widget.openOnKeyboardFocus && _keyboardMode) return;
    closeTimer?.cancel();
    if (!widget.interactive || widget.closeDelay == Duration.zero) {
      if (!triggerHovered) _hide(immediate: !widget.interactive);
      return;
    }
    final ticket = epoch;
    closeTimer = Timer(widget.closeDelay, () {
      if (mounted && ticket == epoch && !triggerHovered && !cardHovered) {
        _hide();
      }
    });
  }

  bool get _keyboardMode => RaftFocusVisible.shared.keyboard;

  void _focusChanged(bool value) {
    focused = value;
    if (!widget.openOnKeyboardFocus || !allowed) return;
    if (value &&
        _keyboardMode &&
        dismissedFocusEpoch != RaftFocusVisible.shared.keyEpoch) {
      _show();
    } else if (!value && !triggerHovered && !cardHovered) {
      _scheduleClose();
    }
  }

  bool _key(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        portal.isShowing) {
      blocked = triggerHovered;
      _hide(immediate: true);
      return true;
    }
    return false;
  }

  void _show({bool pin = false}) {
    if (!mounted || !allowed || ModalRoute.isCurrentOf(context) == false)
      return;
    openTimer?.cancel();
    closeTimer?.cancel();
    epoch++;
    if (pin) pinned = true;
    if (portal.isShowing && !closing) {
      if (pin) setState(() {});
      return;
    }
    closing = false;
    final opening = !portal.isShowing;
    if (!listeningKeys) {
      listeningKeys = true;
      HardwareKeyboard.instance.addHandler(_key);
    }
    portal.show();
    _syncSignal();
    if (reduced) {
      motion.value = 1;
    } else {
      motion.forward();
    }
    if (opening) {
      widget.onOpenChanged?.call(true);
      widget.controller?._changed();
    }
  }

  void _hide({bool immediate = false}) {
    openTimer?.cancel();
    closeTimer?.cancel();
    final ticket = ++epoch;
    pinned = false;
    cardHovered = false;
    if (!portal.isShowing) {
      _syncDismiss();
      return;
    }
    void done() {
      portal.hide();
      _syncSignal();
      if (listeningKeys) {
        listeningKeys = false;
        HardwareKeyboard.instance.removeHandler(_key);
      }
      widget.onOpenChanged?.call(false);
      widget.controller?._changed();
    }

    closing = true;
    if (immediate || reduced || motion.value == 0) {
      motion.stop();
      motion.value = 0;
      done();
      return;
    }
    motion.reverse().then((_) {
      if (mounted && ticket == epoch && closing) done();
    });
  }

  void _scrolled() {
    RaftPointerIntent.scrolled();
    if (openTimer?.isActive == true) {
      openTimer!.cancel();
      epoch++;
      awaitingMove = triggerHovered;
    }
    if (!portal.isShowing) return;
    if (!pinned) {
      awaitingMove = triggerHovered;
      _hide(immediate: true);
      return;
    }
    if (tracking) return;
    tracking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      tracking = false;
      if (mounted && portal.isShowing) setState(() {});
    });
  }

  Rect? _anchorRect(RenderBox overlay) {
    final box = anchor.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  }

  Widget _overlay(BuildContext overlayContext) {
    final overlay = Overlay.of(context);
    final root = overlay.context.findRenderObject();
    if (root is! RenderBox || !root.hasSize) return const SizedBox.shrink();
    final rect = _anchorRect(root);
    if (rect == null) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    Widget card = Builder(builder: widget.card);
    if (widget.surface) {
      final style = RaftPreviewCardRecipe.resolve(
        states: t.recipeStates(),
        tokens: t.recipeTokens,
      ).popup;
      card = RaftRecipeBox(
        key: const ValueKey('raft-hover-card-surface'),
        style: style,
        tokens: t.recipeTokens,
        width: widget.width,
        clip: true,
        child: card,
      );
    } else if (widget.width != null) {
      card = SizedBox(width: widget.width, child: card);
    }
    final overlayMetrics = MediaQuery.of(overlay.context);
    final insets = overlayMetrics.padding.copyWith(
      bottom: math.max(
        overlayMetrics.padding.bottom,
        overlayMetrics.viewInsets.bottom,
      ),
    );
    final placement = _HoverCardPlacement(
      anchor: rect,
      side: widget.side,
      align: widget.align,
      sideOffset: widget.sideOffset,
      padding: widget.collisionPadding,
      insets: insets,
    );
    card = _HoverCardScope(
      state: this,
      child: TapRegion(
        groupId: this,
        onTapOutside: (_) => _hide(immediate: true),
        child: RaftHoverRegion(
          onEnter: (_) {
            cardHovered = true;
            closeTimer?.cancel();
          },
          onExit: (_) {
            cardHovered = false;
            _scheduleClose();
          },
          child: card,
        ),
      ),
    );
    if (!widget.interactive) card = IgnorePointer(child: card);
    final layer = Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: placement,
        child: AnimatedBuilder(
          animation: motion,
          builder: (context, child) {
            final value = const Cubic(.22, 1, .36, 1).transform(motion.value);
            return Opacity(
              opacity: value,
              child: Transform.scale(
                alignment: placement.origin,
                scale: closing ? .99 + .01 * value : .97 + .03 * value,
                child: child,
              ),
            );
          },
          child: card,
        ),
      ),
    );
    return pinned
        ? RaftBackDismiss(onDismiss: () => _hide(immediate: true), child: layer)
        : layer;
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: portal,
    overlayChildBuilder: _overlay,
    child: TapRegion(
      groupId: this,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: _focusChanged,
        child: RaftHoverRegion(
          onEnter: _enter,
          onHover: _hover,
          onExit: _exit,
          child: Listener(
            onPointerDown: (event) {
              if (!widget.closeOnTriggerPress || pinned) return;
              blocked = _pointer(event.kind);
              _hide(immediate: true);
            },
            child: KeyedSubtree(key: anchor, child: widget.child),
          ),
        ),
      ),
    ),
  );
}

class _HoverCardPlacement extends SingleChildLayoutDelegate {
  _HoverCardPlacement({
    required this.anchor,
    required this.side,
    required this.align,
    required this.sideOffset,
    required this.padding,
    required this.insets,
  });
  final Rect anchor;
  final RaftHoverCardSide side;
  final RaftHoverCardAlign align;
  final double sideOffset, padding;
  final EdgeInsets insets;
  bool below = true;

  Alignment get origin => switch ((below, align)) {
    (true, RaftHoverCardAlign.start) => Alignment.topLeft,
    (true, RaftHoverCardAlign.center) => Alignment.topCenter,
    (true, RaftHoverCardAlign.end) => Alignment.topRight,
    (false, RaftHoverCardAlign.start) => Alignment.bottomLeft,
    (false, RaftHoverCardAlign.center) => Alignment.bottomCenter,
    (false, RaftHoverCardAlign.end) => Alignment.bottomRight,
  };

  double _below(Size size) =>
      size.height - insets.bottom - padding - anchor.bottom - sideOffset;
  double _above() => anchor.top - sideOffset - insets.top - padding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    return BoxConstraints(
      maxWidth: math.max(0, size.width - insets.horizontal - padding * 2),
      maxHeight: math.max(0, size.height - insets.vertical - padding * 2),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final roomBelow = _below(size), roomAbove = _above();
    below = side == RaftHoverCardSide.bottom
        ? child.height <= roomBelow || roomBelow >= roomAbove
        : !(child.height <= roomAbove || roomAbove >= roomBelow);
    final minX = insets.left + padding;
    final minY = insets.top + padding;
    final maxX = math.max(
      minX,
      size.width - insets.right - padding - child.width,
    );
    final maxY = math.max(
      minY,
      size.height - insets.bottom - padding - child.height,
    );
    final x = switch (align) {
      RaftHoverCardAlign.start => anchor.left,
      RaftHoverCardAlign.center => anchor.center.dx - child.width / 2,
      RaftHoverCardAlign.end => anchor.right - child.width,
    };
    final y = below
        ? anchor.bottom + sideOffset
        : anchor.top - sideOffset - child.height;
    return Offset(x.clamp(minX, maxX), y.clamp(minY, maxY));
  }

  @override
  bool shouldRelayout(_HoverCardPlacement old) =>
      anchor != old.anchor ||
      side != old.side ||
      align != old.align ||
      sideOffset != old.sideOffset ||
      padding != old.padding ||
      insets != old.insets;
}
