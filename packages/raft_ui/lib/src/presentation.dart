import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'dismiss_scope.dart';
import 'overlays/dialog.dart' show RaftDialogBarrier;
import 'sheet.dart';
import 'settings_layout.dart' show RaftSpace;
import 'text_scaling.dart';
import 'theme.dart';
import 'tokens/raft_tokens.g.dart' show RaftEase;

enum RaftLayoutClass { compact, medium, wide }

RaftLayoutClass raftLayoutClassForWidth(double width) =>
    width < RaftLayoutMetrics.desktopBreakpoint
    ? RaftLayoutClass.compact
    : width < RaftLayoutMetrics.threadOverlayBreakpoint
    ? RaftLayoutClass.medium
    : RaftLayoutClass.wide;

RaftLayoutClass raftLayoutClassOf(BuildContext context) =>
    raftLayoutClassForWidth(MediaQuery.sizeOf(context).width);

enum RaftSurfaceForm { sheet, dialog, side, page, popover }

@immutable
class RaftPresentationPolicy {
  const RaftPresentationPolicy({
    required this.compact,
    required this.medium,
    required this.wide,
  });

  final RaftSurfaceForm compact, medium, wide;

  RaftSurfaceForm formFor(RaftLayoutClass layout) => switch (layout) {
    RaftLayoutClass.compact => compact,
    RaftLayoutClass.medium => medium,
    RaftLayoutClass.wide => wide,
  };

  static const confirm = RaftPresentationPolicy(
    compact: RaftSurfaceForm.dialog,
    medium: RaftSurfaceForm.dialog,
    wide: RaftSurfaceForm.dialog,
  );

  static const form = RaftPresentationPolicy(
    compact: RaftSurfaceForm.sheet,
    medium: RaftSurfaceForm.dialog,
    wide: RaftSurfaceForm.dialog,
  );

  static const editor = RaftPresentationPolicy(
    compact: RaftSurfaceForm.sheet,
    medium: RaftSurfaceForm.dialog,
    wide: RaftSurfaceForm.dialog,
  );

  static const detail = RaftPresentationPolicy(
    compact: RaftSurfaceForm.page,
    medium: RaftSurfaceForm.side,
    wide: RaftSurfaceForm.side,
  );

  static const picker = RaftPresentationPolicy(
    compact: RaftSurfaceForm.sheet,
    medium: RaftSurfaceForm.popover,
    wide: RaftSurfaceForm.popover,
  );

  static const menu = RaftPresentationPolicy(
    compact: RaftSurfaceForm.popover,
    medium: RaftSurfaceForm.popover,
    wide: RaftSurfaceForm.popover,
  );

  static const viewer = RaftPresentationPolicy(
    compact: RaftSurfaceForm.page,
    medium: RaftSurfaceForm.dialog,
    wide: RaftSurfaceForm.dialog,
  );
}

// ignore: raft_lints/avoid_raw_bottom_sheet -- the one place a framework sheet route is built on: raft_ui's presentation primitive
class RaftPresentedRoute<T> extends ModalBottomSheetRoute<T> {
  RaftPresentedRoute({
    required RaftPresentationPolicy policy,
    required Widget Function(BuildContext context, RaftSurfaceForm form)
    content,
    required CapturedThemes capturedThemes,
    required RaftSurfaceForm initialForm,
    String? label,
    RouteSettings? settings,
    bool dismissible = true,
    bool dragDismissible = true,
    double dialogMaxWidth = 560,
    double? dialogMaxHeight,
    bool dialogFillsHeight = false,
    bool scrollDialogSurface = false,
    bool sheetFillsHeight = false,
    double Function(BuildContext)? sheetFixedHeight,
    double sheetInitialSize = RaftSheetMetrics.largeDetent,
    double? drawerMaxSize,
    double sideWidth = 420,
    bool reduceMotion = false,
  }) : this._(
         _SheetBuilder(),
         policy: policy,
         content: content,
         capturedThemes: capturedThemes,
         initialForm: initialForm,
         label: label,
         settings: settings,
         dismissible: dismissible,
         dragDismissible: dragDismissible,
         dialogMaxWidth: dialogMaxWidth,
         dialogMaxHeight: dialogMaxHeight,
         dialogFillsHeight: dialogFillsHeight,
         scrollDialogSurface: scrollDialogSurface,
         sheetFillsHeight: sheetFillsHeight,
         sheetFixedHeight: sheetFixedHeight,
         sheetInitialSize: sheetInitialSize,
         drawerMaxSize: drawerMaxSize,
         sideWidth: sideWidth,
         reduceMotion: reduceMotion,
       );

  RaftPresentedRoute._(
    this._sheetBuilder, {
    required this.policy,
    required this.content,
    required CapturedThemes capturedThemes,
    required RaftSurfaceForm initialForm,
    String? label,
    super.settings,
    required bool dismissible,
    required this.dragDismissible,
    required this.dialogMaxWidth,
    required this.dialogMaxHeight,
    required this.dialogFillsHeight,
    required this.scrollDialogSurface,
    required this.sheetFillsHeight,
    required this.sheetFixedHeight,
    required this.sheetInitialSize,
    required this.drawerMaxSize,
    required this.sideWidth,
    required bool reduceMotion,
  }) : assert(drawerMaxSize == null || drawerMaxSize > sheetInitialSize),
       super(
         builder: _sheetBuilder.call,
         capturedThemes: capturedThemes,
         barrierLabel: label ?? 'Dismiss',
         isDismissible: dismissible,
         isScrollControlled: true,
         useSafeArea: true,
         enableDrag: sheetFillsHeight && dragDismissible,
         showDragHandle: false,
         backgroundColor: Colors.transparent,
         shape: null,
         elevation: 0,
         clipBehavior: Clip.none,
         constraints: const BoxConstraints(maxWidth: RaftSheetMetrics.maxWidth),
         sheetAnimationStyle: _animationStyle(
           initialForm,
           reduceMotion: reduceMotion,
         ),
       ) {
    _sheetBuilder.target = _buildSheet;
  }

  static const _instant = AnimationStyle(
    duration: Duration(milliseconds: 1),
    reverseDuration: Duration(milliseconds: 1),
  );

  static AnimationStyle? _animationStyle(
    RaftSurfaceForm initialForm, {
    required bool reduceMotion,
  }) {
    final centered =
        initialForm == RaftSurfaceForm.dialog ||
        initialForm == RaftSurfaceForm.popover;
    if (reduceMotion || centered) return _instant;
    if (initialForm == RaftSurfaceForm.sheet) {
      return const AnimationStyle(
        duration: Duration(milliseconds: 240),
        reverseDuration: Duration(milliseconds: 180),
        curve: RaftEase.slide,
        reverseCurve: RaftEase.slide,
      );
    }
    return null;
  }

  final _SheetBuilder _sheetBuilder;
  final RaftPresentationPolicy policy;

  final Widget Function(BuildContext context, RaftSurfaceForm form) content;
  final double dialogMaxWidth, sideWidth;
  final double? dialogMaxHeight;

  final bool dragDismissible;

  final bool dialogFillsHeight;

  final bool scrollDialogSurface;

  final bool sheetFillsHeight;
  final double Function(BuildContext)? sheetFixedHeight;
  final double sheetInitialSize;

  final double? drawerMaxSize;
  late final _drawerExtent = ValueNotifier(sheetInitialSize);

  final contentKey = GlobalKey(debugLabel: 'presented content');

  RaftSurfaceForm formOf(BuildContext context) {
    final form = policy.formFor(raftLayoutClassOf(context));
    return form == RaftSurfaceForm.popover ? RaftSurfaceForm.dialog : form;
  }

  Widget _buildSheet(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final body = KeyedSubtree(
      key: contentKey,
      child: Builder(
        builder: (context) => content(context, RaftSurfaceForm.sheet),
      ),
    );
    Widget surface(Widget child) => RaftSheetPanel(child: child);
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: sheetFillsHeight
          ? LayoutBuilder(
              builder: (context, box) => SizedBox(
                height: math.min(
                  sheetFixedHeight?.call(context) ??
                      media.size.height * RaftSheetMetrics.largeDetent,
                  box.maxHeight,
                ),
                child: surface(
                  RaftSheetScope(scrollController: null, child: body),
                ),
              ),
            )
          : _DetentSheet(
              initialSize: sheetInitialSize,
              maxSize: drawerMaxSize ?? RaftSheetMetrics.largeDetent,
              closesOnDrag: dragDismissible,
              onExtent: drawerMaxSize == null
                  ? null
                  : (size) => _drawerExtent.value = size,
              builder: (controller, drag) => surface(
                RaftSheetScope(
                  scrollController: controller,
                  pointerDrag: drag,
                  child: body,
                ),
              ),
            ),
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final form = formOf(context);
    final frame = capturedThemes!.wrap(
      _PresentedFrame(route: this, form: form),
    );
    return RaftDismissScope(
      child: switch (form) {
        RaftSurfaceForm.sheet => super.buildPage(
          context,
          animation,
          secondaryAnimation,
        ),
        RaftSurfaceForm.dialog => DisplayFeatureSubScreen(child: frame),
        _ => frame,
      },
    );
  }

  @override
  Widget buildModalBarrier() {
    final barrier = RaftDialogBarrier(
      animation: animation!,
      dismissible: barrierDismissible,
      label: barrierLabel,
      capturedThemes: capturedThemes!,
    );
    return Builder(
      builder: (context) {
        final form = formOf(context);
        if (form == RaftSurfaceForm.page) return const SizedBox.shrink();
        final maxSize = drawerMaxSize;
        if (form != RaftSurfaceForm.sheet || maxSize == null) return barrier;
        final minimum = RaftSheetMetrics.snapOverlayOpacity(
          RaftTokens.of(context),
        );
        return ValueListenableBuilder<double>(
          valueListenable: _drawerExtent,
          child: barrier,
          builder: (context, extent, child) => Opacity(
            opacity:
                (minimum +
                        (1 - minimum) *
                            (extent - sheetInitialSize) /
                            (maxSize - sheetInitialSize))
                    .clamp(minimum, 1),
            child: child,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    if (drawerMaxSize != null) _drawerExtent.dispose();
    super.dispose();
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => switch (formOf(context)) {
    RaftSurfaceForm.sheet => child,
    RaftSurfaceForm.dialog || RaftSurfaceForm.popover => child,
    RaftSurfaceForm.page => SlideTransition(
      position: animation.drive(
        Tween(begin: const Offset(0, 1), end: Offset.zero),
      ),
      child: child,
    ),
    RaftSurfaceForm.side => SlideTransition(
      position: animation.drive(
        Tween(begin: const Offset(1, 0), end: Offset.zero),
      ),
      child: child,
    ),
  };
}

class _DetentSheet extends StatefulWidget {
  const _DetentSheet({
    required this.initialSize,
    required this.maxSize,
    required this.builder,
    this.closesOnDrag = true,
    this.onExtent,
  });
  final double initialSize, maxSize;
  final ValueChanged<double>? onExtent;
  final bool closesOnDrag;
  final Widget Function(ScrollController controller, RaftSheetPointerDrag drag)
  builder;

  @override
  State<_DetentSheet> createState() => _DetentSheetState();
}

class _DetentSheetState extends State<_DetentSheet>
    implements RaftSheetPointerDrag {
  final controller = DraggableScrollableController();
  bool asking = false;

  double extentHeight = 0;
  static const _minSize = .25;

  double get minSize => widget.closesOnDrag ? _minSize : widget.initialSize;

  List<double> get snapSizes => [
    if (widget.initialSize < widget.maxSize) widget.initialSize,
    widget.maxSize,
  ];

  @override
  void update(double dy) {
    if (!controller.isAttached || extentHeight <= 0) return;
    controller.jumpTo(
      (controller.size - dy / extentHeight).clamp(
        widget.closesOnDrag ? _minSize + .01 : minSize,
        widget.maxSize,
      ),
    );
  }

  @override
  void end(double velocityDy) {
    if (!controller.isAttached) return;
    final size = controller.size;
    if (widget.closesOnDrag &&
        (velocityDy > 700 || size < widget.initialSize / 2)) {
      unawaited(
        controller.animateTo(
          _minSize,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
        ),
      );
      return;
    }
    final target = velocityDy < -700
        ? widget.maxSize
        : snapSizes.reduce(
            (a, b) => (a - size).abs() <= (b - size).abs() ? a : b,
          );
    unawaited(
      controller.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  bool onExtent(DraggableScrollableNotification n) {
    final onExtent = widget.onExtent;
    if (onExtent != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onExtent(n.extent);
      });
    }
    if (!widget.closesOnDrag || n.extent > n.minExtent + .001) return false;
    close();
    return false;
  }

  void close() {
    if (asking || !mounted) return;
    final route = ModalRoute.of(context);
    if (route?.isCurrent != true) return;
    asking = true;
    Navigator.of(context).maybePop().then((_) {
      asking = false;
      if (mounted && route?.isCurrent == true && controller.isAttached) {
        unawaited(
          controller.animateTo(
            widget.initialSize,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      extentHeight = box.maxHeight;
      return NotificationListener<DraggableScrollableNotification>(
        onNotification: onExtent,
        // ignore: raft_lints/avoid_raw_bottom_sheet -- the sheet's detents and nested-scroll coordination come from the framework
        child: DraggableScrollableSheet(
          controller: controller,
          expand: false,
          initialChildSize: widget.initialSize,
          minChildSize: minSize,
          maxChildSize: widget.maxSize,
          snap: true,
          snapSizes: snapSizes,
          shouldCloseOnMinExtent: false,
          builder: (context, scroll) => widget.builder(scroll, this),
        ),
      );
    },
  );
}

class _SheetBuilder {
  Widget Function(BuildContext)? target;
  Widget call(BuildContext context) => target!(context);
}

Future<T?> showRaftPresented<T>(
  BuildContext context, {
  required RaftPresentationPolicy policy,
  required Widget Function(BuildContext context, RaftSurfaceForm form) content,
  String? label,
  RouteSettings? routeSettings,
  bool dismissible = true,
  bool dragDismissible = true,
  double dialogMaxWidth = 560,
  double? dialogMaxHeight,
  bool dialogFillsHeight = false,
  bool sheetFillsHeight = false,
  double sheetInitialSize = RaftSheetMetrics.largeDetent,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    raftPresentedRoute<T>(
      context,
      policy: policy,
      content: content,
      label: label,
      routeSettings: routeSettings,
      dismissible: dismissible,
      dragDismissible: dragDismissible,
      dialogMaxWidth: dialogMaxWidth,
      dialogMaxHeight: dialogMaxHeight,
      dialogFillsHeight: dialogFillsHeight,
      sheetFillsHeight: sheetFillsHeight,
      sheetInitialSize: sheetInitialSize,
    ),
  );
}

RaftPresentedRoute<T> raftPresentedRoute<T>(
  BuildContext context, {
  required RaftPresentationPolicy policy,
  required Widget Function(BuildContext context, RaftSurfaceForm form) content,
  String? label,
  RouteSettings? routeSettings,
  bool dismissible = true,
  bool dragDismissible = true,
  double dialogMaxWidth = 560,
  double? dialogMaxHeight,
  bool dialogFillsHeight = false,
  bool scrollDialogSurface = false,
  bool sheetFillsHeight = false,
  double Function(BuildContext)? sheetFixedHeight,
  double sheetInitialSize = RaftSheetMetrics.largeDetent,
  double? drawerMaxSize,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return RaftPresentedRoute<T>(
    policy: policy,
    content: content,
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: navigator.context,
    ),
    initialForm: policy.formFor(raftLayoutClassOf(context)),
    reduceMotion: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
    label: label,
    settings: routeSettings,
    dismissible: dismissible,
    dragDismissible: dragDismissible,
    dialogMaxWidth: dialogMaxWidth,
    dialogMaxHeight: dialogMaxHeight,
    dialogFillsHeight: dialogFillsHeight,
    scrollDialogSurface: scrollDialogSurface,
    sheetFillsHeight: sheetFillsHeight,
    sheetFixedHeight: sheetFixedHeight,
    sheetInitialSize: sheetInitialSize,
    drawerMaxSize: drawerMaxSize,
  );
}

class _PresentedFrame extends StatelessWidget {
  const _PresentedFrame({required this.route, required this.form});
  final RaftPresentedRoute<dynamic> route;
  final RaftSurfaceForm form;

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(
      key: route.contentKey,
      child: Builder(builder: (context) => route.content(context, form)),
    );
    switch (form) {
      case RaftSurfaceForm.page:
        return RaftPageFrame(child: content);
      case RaftSurfaceForm.side:
        return RaftSideFrame(width: route.sideWidth, child: content);
      case RaftSurfaceForm.dialog:
      case RaftSurfaceForm.popover:
      case RaftSurfaceForm.sheet:
        return RaftDialogFrame(
          maxWidth: route.dialogMaxWidth,
          maxHeight: route.dialogMaxHeight,
          fillsHeight: route.dialogFillsHeight,
          scrollSurface: route.scrollDialogSurface,
          child: content,
        );
    }
  }
}

class RaftDialogFrame extends StatelessWidget {
  const RaftDialogFrame({
    super.key,
    required this.child,
    required this.maxWidth,
    this.maxHeight,
    this.fillsHeight = false,
    this.scrollSurface = false,
  });
  final Widget child;
  final double maxWidth;
  final double? maxHeight;
  final bool fillsHeight;

  final bool scrollSurface;

  static const inset = RaftSpace.x4;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (scrollSurface &&
        !RaftScaled.grows(context) &&
        !fillsHeight &&
        maxHeight == null) {
      return SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final keyboard = MediaQuery.viewInsetsOf(context).bottom;
            final available = math.max(0.0, box.maxHeight - keyboard);
            return Padding(
              padding: EdgeInsets.only(bottom: keyboard),
              child: SingleChildScrollView(
                hitTestBehavior: HitTestBehavior.translucent,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: available),
                  child: Padding(
                    padding: const EdgeInsets.all(inset),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    }
    final fixed = fillsHeight
        ? SizedBox(height: size.height - inset * 2, child: child)
        : child;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(inset),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: maxHeight ?? double.infinity,
            ),
            child: fixed,
          ),
        ),
      ),
    );
  }
}

class RaftPageFrame extends StatelessWidget {
  const RaftPageFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return BlockSemantics(
      child: ColoredBox(
        color: t.panel,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: SafeArea(child: child),
          ),
        ),
      ),
    );
  }
}

class RaftSideFrame extends StatelessWidget {
  const RaftSideFrame({super.key, required this.child, required this.width});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final line = t.colors['line-muted']!;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.panel,
            border: BorderDirectional(start: BorderSide(color: line, width: 1)),
          ),
          child: SafeArea(child: child),
        ),
      ),
    );
  }
}
