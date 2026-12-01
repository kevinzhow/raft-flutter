import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'window_title.dart';
import 'desktop_caption_controls.dart';

enum DesktopTitleBarMode { none, strip, native, nativeWithRule }

@immutable
class DesktopTitleBarState {
  const DesktopTitleBarState({
    this.height = 0,
    this.fullscreen = false,
    this.leadingInset = 0,
    this.integrated = false,
    this.customControls = false,
    this.maximized = false,
    this.active = true,
    this.maximizeHovered = false,
    this.buttonLayout = ':minimize,maximize,close',
  });

  final double height;

  final bool fullscreen;

  final double leadingInset;

  final bool integrated;

  final bool customControls, maximized, active;
  final bool maximizeHovered;
  final String buttonLayout;

  @override
  bool operator ==(Object other) =>
      other is DesktopTitleBarState &&
      other.height == height &&
      other.fullscreen == fullscreen &&
      other.leadingInset == leadingInset &&
      other.integrated == integrated &&
      other.customControls == customControls &&
      other.maximized == maximized &&
      other.active == active &&
      other.maximizeHovered == maximizeHovered &&
      other.buttonLayout == buttonLayout;

  @override
  int get hashCode => Object.hash(
    height,
    fullscreen,
    leadingInset,
    integrated,
    customControls,
    maximized,
    active,
    maximizeHovered,
    buttonLayout,
  );
}

@immutable
class DesktopTitleBarStyle {
  const DesktopTitleBarStyle({
    required this.background,
    required this.foreground,
    required this.rule,
    required this.ruleWidth,
  });

  factory DesktopTitleBarStyle.of(RaftTokens tokens) {
    final recipe = RaftTitleBarRecipe(tokens);
    return DesktopTitleBarStyle(
      background: recipe.background,
      foreground: recipe.foreground,
      rule: recipe.rule,
      ruleWidth: recipe.ruleWidth,
    );
  }

  final Color background, foreground, rule;
  final double ruleWidth;

  Map<String, Object> toArguments() => {
    'background': background.toARGB32(),
    'foreground': foreground.toARGB32(),
    'rule': Color.alphaBlend(rule, background).toARGB32(),
    'ruleWidth': ruleWidth,
    'dark': background.computeLuminance() < .5,
  };

  @override
  bool operator ==(Object other) =>
      other is DesktopTitleBarStyle &&
      other.background == background &&
      other.foreground == foreground &&
      other.rule == rule &&
      other.ruleWidth == ruleWidth;

  @override
  int get hashCode => Object.hash(background, foreground, rule, ruleWidth);
}

class _HeaderPointerCancellation {
  final completion = Completer<bool>();
  PointerRoute? route;
}

class DesktopTitleBarController {
  DesktopTitleBarController({
    MethodChannel? channel,
    TargetPlatform? platform,
    bool? web,
  }) : _channel = channel ?? const MethodChannel(channelName),
       mode = _modeFor(platform ?? defaultTargetPlatform, web ?? kIsWeb);

  static const channelName = 'app.raft/titlebar';

  static const macosDefaultHeight = 48.0;

  static const macosControlsInset = 80.0;

  static final DesktopTitleBarController platform = DesktopTitleBarController();

  static DesktopTitleBarMode _modeFor(TargetPlatform platform, bool web) {
    if (web) return DesktopTitleBarMode.none;
    return switch (platform) {
      TargetPlatform.macOS => DesktopTitleBarMode.strip,
      TargetPlatform.linux => DesktopTitleBarMode.native,
      TargetPlatform.windows => DesktopTitleBarMode.nativeWithRule,
      _ => DesktopTitleBarMode.none,
    };
  }

  final MethodChannel _channel;
  final DesktopTitleBarMode mode;
  // ignore: raft_lints/avoid_unreleased_resource -- Process-wide singleton, never torn down.
  late final ValueNotifier<DesktopTitleBarState> state = ValueNotifier(
    DesktopTitleBarState(
      height: mode == DesktopTitleBarMode.strip ? macosDefaultHeight : 0,
      leadingInset: mode == DesktopTitleBarMode.strip ? macosControlsInset : 0,
      integrated: mode == DesktopTitleBarMode.strip,
    ),
  );
  Future<void>? _starting;
  DesktopTitleBarStyle? _sent;
  ({int pointer, int downTimestampMicros})? _primaryMouseDown;
  int? _latestPrimaryDownStamp;
  int _pointerListeners = 0;
  final _pointerCancellations = <int, _HeaderPointerCancellation>{};

  void _attachPointerListener() => _pointerListeners++;

  void _detachPointerListener() {
    assert(_pointerListeners > 0);
    if (--_pointerListeners == 0) {
      for (final stamp in _pointerCancellations.keys.toList()) {
        _completePointerCancellation(stamp, false);
      }
    }
  }

  void _observeMouseDown(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons & kPrimaryMouseButton != 0) {
      _primaryMouseDown = (
        pointer: event.pointer,
        downTimestampMicros: event.timeStamp.inMicroseconds,
      );
      _latestPrimaryDownStamp = event.timeStamp.inMicroseconds;
      for (final stamp in _pointerCancellations.keys.toList()) {
        if (stamp == event.timeStamp.inMicroseconds) {
          _cancelObservedPointer(stamp, event.pointer);
        } else if (stamp < event.timeStamp.inMicroseconds &&
            _pointerCancellations[stamp]?.route == null) {
          _completePointerCancellation(stamp, true);
        }
      }
    }
  }

  void _finishMousePointer(PointerEvent event) {
    if (_primaryMouseDown?.pointer == event.pointer) _primaryMouseDown = null;
  }

  Future<bool> _cancelHeaderPointer(Object? arguments) {
    final stamp = arguments is Map ? arguments['downTimestampMicros'] : null;
    if (stamp is! int || _pointerListeners == 0) return Future.value(false);
    final existing = _pointerCancellations[stamp];
    if (existing != null) return existing.completion.future;
    final down = _primaryMouseDown;
    if (down?.downTimestampMicros != stamp &&
        _latestPrimaryDownStamp != null &&
        _latestPrimaryDownStamp! >= stamp) {
      return Future.value(true);
    }
    final pending = _HeaderPointerCancellation();
    _pointerCancellations[stamp] = pending;
    if (down?.downTimestampMicros == stamp) {
      _cancelObservedPointer(stamp, down!.pointer);
    }
    return pending.completion.future;
  }

  void _cancelObservedPointer(int stamp, int pointer) {
    final pending = _pointerCancellations[stamp];
    if (pending == null || pending.route != null) return;
    void observed(PointerEvent event) {
      if (event is PointerCancelEvent && event.pointer == pointer) {
        _completePointerCancellation(stamp, true);
      }
    }

    pending.route = observed;
    GestureBinding.instance.pointerRouter.addGlobalRoute(observed);
    if (_primaryMouseDown?.pointer == pointer) _primaryMouseDown = null;
    GestureBinding.instance.cancelPointer(pointer);
  }

  void _completePointerCancellation(int stamp, bool cancelled) {
    final pending = _pointerCancellations.remove(stamp);
    if (pending == null) return;
    final route = pending.route;
    if (route != null) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(route);
    }
    pending.completion.complete(cancelled);
  }

  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    if (mode == DesktopTitleBarMode.none) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'cancelHeaderPointer') {
        return _cancelHeaderPointer(call.arguments);
      }
      if (call.method == 'state') _receive(call.arguments);
      return null;
    });
    try {
      _receive(await _channel.invokeMethod<Object?>('status'));
    } on MissingPluginException {
      if (mode == DesktopTitleBarMode.strip) {
        state.value = const DesktopTitleBarState();
      }
    }
  }

  static double _nonNegative(Object? raw) =>
      raw is num && raw.isFinite && raw >= 0 ? raw.toDouble() : 0.0;

  void _receive(Object? value) {
    if (value is! Map) return;
    final fullscreen = value['fullscreen'] == true;
    final integrated = value['integrated'] == true;
    final keepControls =
        mode == DesktopTitleBarMode.strip && integrated && !fullscreen;
    final measuredInset = _nonNegative(value['leadingInset']);
    state.value = DesktopTitleBarState(
      height: mode == DesktopTitleBarMode.strip
          ? _nonNegative(value['height'])
          : 0,
      fullscreen: fullscreen,
      integrated: integrated,
      leadingInset: keepControls && measuredInset == 0
          ? (state.value.leadingInset > 0
                ? state.value.leadingInset
                : macosControlsInset)
          : measuredInset,
      customControls: value['customControls'] == true,
      maximized: value['maximized'] == true,
      active: value['active'] != false,
      maximizeHovered: value['maximizeHovered'] == true,
      buttonLayout: value['buttonLayout'] is String
          ? value['buttonLayout'] as String
          : ':minimize,maximize,close',
    );
  }

  (bool, double)? _integrated;

  Future<void> setIntegrated(bool enabled, {double height = 48}) async {
    await start();
    if (mode == DesktopTitleBarMode.none || _integrated == (enabled, height)) {
      return;
    }
    _integrated = (enabled, height);
    _receive(
      await _invoke<Object?>('setIntegrated', {
        'enabled': enabled,
        'height': height,
      }),
    );
  }

  Future<void> setStyle(DesktopTitleBarStyle style) async {
    if (mode == DesktopTitleBarMode.none || style == _sent) return;
    _sent = style;
    await _fire('setStyle', style.toArguments());
  }

  String? _title;

  Future<void> setTitle(String title) async {
    if (mode == DesktopTitleBarMode.none || title == _title) return;
    _title = title;
    await _fire('setTitle', {'title': title});
  }

  Future<void> startDragging() {
    final stamp = _primaryMouseDown?.downTimestampMicros;
    return _fire(
      'startDragging',
      stamp == null ? null : {'downTimestampMicros': stamp},
    );
  }

  Future<void> doubleClick() => _fire('doubleClick');

  Future<void> captionAction(String action) => _fire(action);
  Map<String, Object>? _captionRects;
  Future<void> setCaptionButtonRects(Map<String, Object> rects) async {
    final old = _captionRects;
    if (old != null &&
        old.length == rects.length &&
        rects.entries.every(
          (entry) => mapEquals(old[entry.key] as Map?, entry.value as Map),
        )) {
      return;
    }
    _captionRects = rects;
    await _fire('setCaptionButtonRects', rects);
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> _fire(String method, [Object? arguments]) =>
      _invoke<void>(method, arguments);
}

class DesktopTitleBar extends StatefulWidget {
  const DesktopTitleBar({
    super.key,
    this.controller,
    this.workspace,
    this.integrated = false,
    this._integratedHeight,
    required this.child,
  });

  final DesktopTitleBarController? controller;

  final WorkspaceController? workspace;

  final bool integrated;
  final double? _integratedHeight;
  double get integratedHeight =>
      _integratedHeight ?? DesktopTitleBarController.macosDefaultHeight;
  final Widget child;

  @override
  State<DesktopTitleBar> createState() => _DesktopTitleBarState();
}

class _DesktopTitleBarState extends State<DesktopTitleBar> {
  final _contentKey = GlobalKey();

  DesktopTitleBarController get _controller =>
      widget.controller ?? DesktopTitleBarController.platform;

  @override
  void initState() {
    super.initState();
    _controller._attachPointerListener();
    unawaited(_controller.start());
    widget.workspace?.addListener(_syncTitle);
    _syncTitle();
  }

  @override
  void didUpdateWidget(DesktopTitleBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldController =
        oldWidget.controller ?? DesktopTitleBarController.platform;
    if (!identical(oldController, _controller)) {
      oldController._detachPointerListener();
      _controller._attachPointerListener();
    }
    if (!identical(oldWidget.workspace, widget.workspace)) {
      oldWidget.workspace?.removeListener(_syncTitle);
      widget.workspace?.addListener(_syncTitle);
    }
    _syncTitle();
    _syncLayout();
  }

  @override
  void dispose() {
    _controller._detachPointerListener();
    widget.workspace?.removeListener(_syncTitle);
    super.dispose();
  }

  void _syncTitle() {
    if (_controller.mode == DesktopTitleBarMode.none) return;
    unawaited(_controller.setTitle(workspaceWindowTitle(widget.workspace)));
  }

  void _syncLayout() {
    final mac = _controller.mode == DesktopTitleBarMode.strip;
    final height =
        widget._integratedHeight ??
        (mac && widget.integrated
            ? RaftWorkspaceTopBar.heightFor(RaftTokens.of(context))
            : widget.integratedHeight);
    unawaited(
      _controller.setIntegrated(mac || widget.integrated, height: height),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLayout();
    unawaited(
      _controller.setStyle(DesktopTitleBarStyle.of(RaftTokens.of(context))),
    );
  }

  Widget _brandTitle(double leftInset) => Padding(
    // ds-allow: native window-control inset measured from Desktop/macOS chrome, not theme spacing.
    padding: EdgeInsets.only(left: leftInset),
    child: const Align(
      alignment: Alignment.centerLeft,
      child: RaftBrandMark(RaftBrandMarkKind.logo, height: 20),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller.mode == DesktopTitleBarMode.none) return widget.child;
    final nativeCaption = controller.mode == DesktopTitleBarMode.nativeWithRule;
    void dragStart() => unawaited(controller.startDragging());
    void doubleTap() => unawaited(controller.doubleClick());
    final titleBar = ValueListenableBuilder<DesktopTitleBarState>(
      valueListenable: controller.state,
      child: KeyedSubtree(key: _contentKey, child: widget.child),
      builder: (context, state, child) {
        final macFrame =
            controller.mode == DesktopTitleBarMode.strip &&
            (state.integrated || state.height > 0 || state.fullscreen);
        final custom = state.customControls;
        final windows = controller.mode == DesktopTitleBarMode.nativeWithRule;
        final layout = DesktopCaptionLayout.parse(state.buttonLayout);
        final showButtons = custom && !state.fullscreen;
        final leading = showButtons
            ? layout.inset(layout.leading, windows: windows)
            : 0.0;
        final trailing = showButtons
            ? layout.inset(layout.trailing, windows: windows)
            : 0.0;
        final draggable =
            widget.integrated &&
            (custom ||
                controller.mode == DesktopTitleBarMode.strip ||
                controller.mode == DesktopTitleBarMode.native);
        final content = DesktopTitleBarScope(
          leadingInset: custom
              ? leading
              : widget.integrated && !state.fullscreen
              ? state.leadingInset
              : 0,
          trailingInset: trailing,
          onDragStart: draggable ? dragStart : null,
          onDoubleTap: draggable ? doubleTap : null,
          child: RaftWindowChromeScope(
            // ds-allow: native window-control bounds, independent of theme spacing.
            overlayInsets: EdgeInsets.only(
              top:
                  (macFrame || custom) && widget.integrated && !state.fullscreen
                  ? widget.integratedHeight
                  : 0,
            ),
            child: RaftAuthHeaderScope(
              external: (macFrame || custom) && !widget.integrated,
              child: child!,
            ),
          ),
        );
        if (controller.mode == DesktopTitleBarMode.strip && !macFrame) {
          return content;
        }
        if (custom) {
          final body = widget.integrated
              ? content
              : RaftDesktopTitleBar(
                  height: widget.integratedHeight,
                  title: _brandTitle(leading + 32),
                  onDragStart: dragStart,
                  onDoubleTap: doubleTap,
                  child: content,
                );
          return Stack(
            fit: StackFit.expand,
            children: [
              body,
              Positioned.fill(
                child: Overlay.wrap(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      height: widget.integratedHeight,
                      child: DesktopCaptionControls(
                        layout: layout,
                        windows: windows,
                        visible: showButtons,
                        maximized: state.maximized,
                        active: state.active,
                        nativeMaximizeHovered: windows && state.maximizeHovered,
                        onAction: (action) =>
                            unawaited(controller.captionAction(action)),
                        onRects: (rects) =>
                            unawaited(controller.setCaptionButtonRects(rects)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        if (controller.mode == DesktopTitleBarMode.native ||
            (widget.integrated && !nativeCaption)) {
          return content;
        }
        return RaftDesktopTitleBar(
          height: nativeCaption
              ? RaftTitleBarRecipe(RaftTokens.of(context)).ruleWidth
              : widget.integratedHeight,
          fullscreen: nativeCaption && state.fullscreen,
          title: nativeCaption
              ? null
              : _brandTitle(DesktopTitleBarController.macosControlsInset + 2),
          onDragStart: nativeCaption ? null : dragStart,
          onDoubleTap: nativeCaption ? null : doubleTap,
          child: content,
        );
      },
    );
    return Listener(
      onPointerDown: controller._observeMouseDown,
      onPointerUp: controller._finishMousePointer,
      onPointerCancel: controller._finishMousePointer,
      child: titleBar,
    );
  }
}

class DesktopTitleBarScope extends InheritedWidget {
  const DesktopTitleBarScope({
    super.key,
    required this.leadingInset,
    this.trailingInset = 0,
    this.onDragStart,
    this.onDoubleTap,
    required super.child,
  });

  final double leadingInset, trailingInset;
  final VoidCallback? onDragStart;
  final VoidCallback? onDoubleTap;

  static DesktopTitleBarScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DesktopTitleBarScope>();

  @override
  bool updateShouldNotify(DesktopTitleBarScope oldWidget) =>
      leadingInset != oldWidget.leadingInset ||
      trailingInset != oldWidget.trailingInset ||
      onDragStart != oldWidget.onDragStart ||
      onDoubleTap != oldWidget.onDoubleTap;
}
