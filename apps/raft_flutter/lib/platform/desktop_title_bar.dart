import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'app_services.dart';
import 'desktop_object_windows.dart';
import 'window_title.dart';
import 'desktop_caption_controls.dart';

/// Who paints the desktop title bar.
enum DesktopTitleBarMode {
  /// Not a desktop window with a title bar the app can colour.
  none,

  /// macOS: the content view runs under a transparent title bar, so the app
  /// draws the strip itself in the space the native bar leaves and reports.
  strip,

  /// Linux: GTK draws both the bar and its rule in the supplied colours.
  native,

  /// Windows: DWM draws the caption; Flutter supplies its missing bottom rule
  /// at the top of the client area, using the same strip recipe as macOS.
  nativeWithRule,
}

/// What the native window reports about its title bar.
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

  /// The title bar's height in logical pixels; zero when the window has none.
  final double height;

  /// Whether the window is fullscreen. macOS hides its title bar then.
  final bool fullscreen;

  /// Space reserved for the native traffic lights in an integrated row.
  final double leadingInset;

  /// The native host owns the shared frame even during a zero-height layout.
  final bool integrated;

  /// Capability flag: older runners retain their system decoration.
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

/// The colours the title bar wears, from the rail recipe of the current theme.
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
    // The system paints the rule opaque: resolve a translucent divider
    // over the strip, the way the Flutter strip shows it.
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

/// The Dart side of the runner's `app.raft/titlebar` channel.
///
/// Dart to native: `status` (reads the state), `setStyle` (colours), and on
/// macOS `startDragging` / `doubleClick`. Native to Dart: `state`, whenever the
/// title bar's height or the window's fullscreen state changes, and
/// `cancelHeaderPointer`, before the runner retires an interrupted mouse stream.
class DesktopTitleBarController {
  DesktopTitleBarController({
    MethodChannel? channel,
    TargetPlatform? platform,
    bool? web,
  }) : _channel = channel ?? const MethodChannel(channelName),
       mode = _modeFor(platform ?? defaultTargetPlatform, web ?? kIsWeb);

  static const channelName = 'app.raft/titlebar';

  /// macOS's standard title bar, until the window says otherwise. The first
  /// frame is drawn before the runner's answer arrives.
  static const macosDefaultHeight = 48.0;

  /// Reference desktop traffic lights end at x=76; content starts at x=80.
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
    // A platform message can reach Dart before its pointer packet. Keep the
    // request until this Listener observes that down, rather than acknowledging
    // a pointer that has not entered the gesture binding yet.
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
    // A queued cancel can remain pending while the binding locks input. The
    // global route runs after this pointer's recognizers and acknowledges its
    // actual cancellation, rather than merely waiting one microtask.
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

  /// Listen for the runner's reports and read the first one. Safe to call
  /// again; an older bundle without the channel keeps the defaults.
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

  void _receive(Object? value) {
    if (value is! Map) return;
    final height = value['height'];
    final fullscreen = value['fullscreen'];
    final inset = value['leadingInset'];
    final integrated = value['integrated'] == true;
    final keepControls =
        mode == DesktopTitleBarMode.strip && integrated && fullscreen != true;
    final measuredInset = inset is num && inset.isFinite && inset >= 0
        ? inset.toDouble()
        : 0.0;
    state.value = DesktopTitleBarState(
      height:
          mode == DesktopTitleBarMode.strip &&
              height is num &&
              height.isFinite &&
              height >= 0
          ? height.toDouble()
          : 0,
      fullscreen: fullscreen == true,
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

  /// Let the shared global row occupy the native titlebar's content area.
  /// Window controls remain native; the row reserves [state]'s leading inset.
  Future<void> setIntegrated(bool enabled, {double height = 48}) async {
    await start();
    if (mode == DesktopTitleBarMode.none || _integrated == (enabled, height)) {
      return;
    }
    _integrated = (enabled, height);
    try {
      _receive(
        await _channel.invokeMethod<Object?>('setIntegrated', {
          'enabled': enabled,
          'height': height,
        }),
      );
    } on MissingPluginException {
      // Older runners keep their original native window controls.
    }
  }

  /// Tell the runner the colours; repeated identical styles are dropped.
  Future<void> setStyle(DesktopTitleBarStyle style) async {
    if (mode == DesktopTitleBarMode.none || style == _sent) return;
    _sent = style;
    try {
      await _channel.invokeMethod<void>('setStyle', style.toArguments());
    } on MissingPluginException {
      // An older bundle: the window keeps its own title bar.
    }
  }

  String? _title;

  /// Names the OS window (task switcher, window list, screen readers). The
  /// strip itself stays text-free; repeated identical titles are dropped.
  Future<void> setTitle(String title) async {
    if (mode == DesktopTitleBarMode.none || title == _title) return;
    _title = title;
    try {
      await _channel.invokeMethod<void>('setTitle', {'title': title});
    } on MissingPluginException {
      // An older bundle: the window keeps the title it was created with.
    }
  }

  Future<void> startDragging() {
    final stamp = _primaryMouseDown?.downTimestampMicros;
    return _fire(
      'startDragging',
      stamp == null ? null : {'downTimestampMicros': stamp},
    );
  }

  Future<void> doubleClick() => _fire('doubleClick');

  /// macOS moves the window from the title strip by itself, even for a press
  /// that went only to Flutter. While a text field is open over the strip
  /// (the quick switcher), the window is held still so a drag selects text
  /// (#402); `false` gives the system its window moves back.
  Future<void> setHeaderTextEntry(bool active) =>
      mode == DesktopTitleBarMode.strip
      ? _fire('setHeaderTextEntry', {'active': active})
      : Future.value();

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
    try {
      await _channel.invokeMethod<void>('setCaptionButtonRects', rects);
    } on MissingPluginException {
      // Older runners keep native hit testing.
    }
  }

  Future<void> _fire(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // An older bundle: the traffic lights still move the window.
    }
  }
}

/// Gives macOS its title strip, Linux its native bar colours, and Windows its
/// native caption colours plus a Flutter rule above [child]. Sits below the
/// theme so it follows every theme change.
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

  /// The open workspace: the window is titled after its conversation (Web
  /// `useBrowserDocumentTitle`), and plainly "Raft" without one.
  final WorkspaceController? workspace;

  /// True while the shared global toolbar occupies the top of the window.
  /// It replaces the macOS empty strip, including in fullscreen.
  final bool integrated;
  final double? _integratedHeight;
  double get integratedHeight =>
      _integratedHeight ?? DesktopTitleBarController.macosDefaultHeight;
  final Widget child;

  @override
  State<DesktopTitleBar> createState() => _DesktopTitleBarState();
}

class _DesktopTitleBarState extends State<DesktopTitleBar> {
  // Native chrome changes the wrappers above the router. Keep its state and
  // accepted workspace page when entering integrated mode or fullscreen.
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
    final windows = AppServicesScope.maybeReadOf(context)?.desktopWindows;
    unawaited(
      _controller.setTitle(
        workspaceWindowTitle(
          widget.workspace,
          object: switch (windows) {
            DesktopObjectWindow(:final object) => object,
            _ => null,
          },
          text: (source, [values = const {}]) =>
              raftFormat(context, source, values),
        ),
      ),
    );
  }

  void _syncLayout() {
    final mac = _controller.mode == DesktopTitleBarMode.strip;
    // The workspace row owns the Mac hit band. Preview clearance and the
    // standalone strip still use the configured chrome height.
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
    // Runs again whenever the theme changes, so a live switch is sent at once.
    unawaited(
      _controller.setStyle(DesktopTitleBarStyle.of(RaftTokens.of(context))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller.mode == DesktopTitleBarMode.none) return widget.child;
    final nativeCaption = controller.mode == DesktopTitleBarMode.nativeWithRule;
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
                (controller.mode == DesktopTitleBarMode.strip ||
                    controller.mode == DesktopTitleBarMode.native));
        final content = DesktopTitleBarScope(
          leadingInset: custom
              ? leading
              : widget.integrated && !state.fullscreen
              ? state.leadingInset
              : 0,
          trailingInset: trailing,
          onDragStart: draggable
              ? () => unawaited(controller.startDragging())
              : null,
          onDoubleTap: draggable
              ? () => unawaited(controller.doubleClick())
              : null,
          onHeaderTextEntry: (active) =>
              unawaited(controller.setHeaderTextEntry(active)),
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
                  title: Padding(
                    // ds-allow: native caption content inset measured from Desktop 1.21.33.
                    padding: EdgeInsets.only(left: leading + 32),
                    child: const Align(
                      alignment: Alignment.centerLeft,
                      child: RaftBrandMark(RaftBrandMarkKind.logo, height: 20),
                    ),
                  ),
                  onDragStart: () => unawaited(controller.startDragging()),
                  onDoubleTap: () => unawaited(controller.doubleClick()),
                  child: content,
                );
          return Stack(
            fit: StackFit.expand,
            children: [
              body,
              Positioned.fill(
                // The title bar sits above the Router, so its tooltips need
                // their own full-window overlay. Only caption targets hit-test;
                // empty space continues through to the toolbar and body.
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
          // A strip only as tall as its border paints just the rule. DWM keeps
          // the actual caption height and all native window interactions.
          height: nativeCaption
              ? RaftTitleBarRecipe(RaftTokens.of(context)).ruleWidth
              : widget.integratedHeight,
          // Non-workspace Mac pages retain the same branded row in fullscreen.
          fullscreen: nativeCaption && state.fullscreen,
          title: nativeCaption
              ? null
              : Padding(
                  // ds-allow: measured native traffic-light geometry, not theme spacing.
                  padding: const EdgeInsets.only(
                    left: DesktopTitleBarController.macosControlsInset + 2,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: const RaftBrandMark(
                      RaftBrandMarkKind.logo,
                      height: 20,
                    ),
                  ),
                ),
          onDragStart: nativeCaption
              ? null
              : () => unawaited(controller.startDragging()),
          onDoubleTap: nativeCaption
              ? null
              : () => unawaited(controller.doubleClick()),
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

/// Native window geometry and actions for the shared global toolbar. Only its
/// empty areas use these callbacks; buttons keep their own gesture handling.
class DesktopTitleBarScope extends InheritedWidget {
  const DesktopTitleBarScope({
    super.key,
    required this.leadingInset,
    this.trailingInset = 0,
    this.onDragStart,
    this.onDoubleTap,
    this.onHeaderTextEntry,
    required super.child,
  });

  final double leadingInset, trailingInset;
  final VoidCallback? onDragStart;
  final VoidCallback? onDoubleTap;

  /// [DesktopTitleBarController.setHeaderTextEntry] for this window.
  final ValueChanged<bool>? onHeaderTextEntry;

  static DesktopTitleBarScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DesktopTitleBarScope>();

  @override
  bool updateShouldNotify(DesktopTitleBarScope oldWidget) =>
      leadingInset != oldWidget.leadingInset ||
      trailingInset != oldWidget.trailingInset ||
      onDragStart != oldWidget.onDragStart ||
      onDoubleTap != oldWidget.onDoubleTap;
}
