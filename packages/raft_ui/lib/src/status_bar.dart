import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'window_chrome.dart';

class RaftStatusBarRegistry {
  final Set<_RenderStatusBarSource> _sources = {};
  final Set<_RenderStatusBarStrip> _strips = {};

  void _changed() {
    for (final strip in _strips) {
      strip.markNeedsPaint();
    }
  }
}

class RaftStatusBarScope extends StatefulWidget {
  const RaftStatusBarScope({super.key, required this.child});

  final Widget child;

  static RaftStatusBarRegistry? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StatusBarScope>()?.registry;

  @override
  State<RaftStatusBarScope> createState() => _RaftStatusBarScopeState();
}

class _RaftStatusBarScopeState extends State<RaftStatusBarScope> {
  final registry = RaftStatusBarRegistry();

  @override
  Widget build(BuildContext context) =>
      _StatusBarScope(registry: registry, child: widget.child);
}

class _StatusBarScope extends InheritedWidget {
  const _StatusBarScope({required this.registry, required super.child});

  final RaftStatusBarRegistry registry;

  @override
  bool updateShouldNotify(_StatusBarScope old) => old.registry != registry;
}

class RaftStatusBarHost extends StatelessWidget {
  const RaftStatusBarHost({
    super.key,
    required this.fallback,
    required this.child,
    this.expand = false,
    this.styleFor = RaftStatusBarStrip.defaultStyleFor,
  });

  const RaftStatusBarHost.overlay({
    super.key,
    required this.child,
    this.expand = true,
    this.styleFor = RaftStatusBarStrip.defaultStyleFor,
  }) : fallback = Colors.transparent;

  final Color fallback;
  final Widget child;
  final bool expand;
  final SystemUiOverlayStyle Function(Color color) styleFor;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    if (!_supported ||
        top <= 0 ||
        RaftStatusBarScope.maybeOf(context) != null) {
      return child;
    }
    return RaftStatusBarScope(
      child: Stack(
        fit: expand ? StackFit.expand : StackFit.passthrough,
        children: [
          child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top,
            child: RaftStatusBarStrip(fallback: fallback, styleFor: styleFor),
          ),
        ],
      ),
    );
  }
}

class RaftFullBleedDialogRoute<T> extends DialogRoute<T> {
  RaftFullBleedDialogRoute({
    required super.context,
    required WidgetBuilder builder,
    super.settings,
  }) : super(
         useSafeArea: false,
         builder: (context) => RaftStatusBarHost.overlay(
           child: RaftWindowChromePadding(
             child: SafeArea(bottom: false, child: builder(context)),
           ),
         ),
       );

  @override
  Widget buildModalBarrier() =>
      RaftWindowChromePadding(child: super.buildModalBarrier());
}

class RaftStatusBarSource extends SingleChildRenderObjectWidget {
  const RaftStatusBarSource({
    super.key,
    required this.color,
    this.border,
    this.overlay = false,
    required Widget super.child,
  });

  final Color color;

  final bool overlay;

  final Border? border;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStatusBarSource(
        color,
        border,
        overlay,
        RaftStatusBarScope.maybeOf(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderStatusBarSource renderObject,
  ) => renderObject
    ..color = color
    ..border = border
    ..overlay = overlay
    ..registry = RaftStatusBarScope.maybeOf(context);
}

class _RenderStatusBarSource extends RenderProxyBox {
  _RenderStatusBarSource(
    this._color,
    this._border,
    this._overlay,
    this._registry,
  );

  Color _color;
  Border? _border;
  bool _overlay;
  RaftStatusBarRegistry? _registry;

  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    _registry?._changed();
  }

  Border? get border => _border;
  set border(Border? value) {
    if (value == _border) return;
    _border = value;
    _registry?._changed();
  }

  bool get overlay => _overlay;
  set overlay(bool value) {
    if (value == _overlay) return;
    _overlay = value;
    _registry?._changed();
  }

  set registry(RaftStatusBarRegistry? value) {
    if (identical(value, _registry)) return;
    if (attached) _registry?._sources.remove(this);
    _registry = value;
    if (attached) _registry?._sources.add(this);
    _registry?._changed();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _registry?._sources.add(this);
    _registry?._changed();
  }

  @override
  void detach() {
    _registry?._sources.remove(this);
    _registry?._changed();
    super.detach();
  }

  @override
  void performLayout() {
    final before = hasSize ? size : null;
    super.performLayout();
    if (before != size) _registry?._changed();
  }
}

class RaftStatusBarStrip extends LeafRenderObjectWidget {
  const RaftStatusBarStrip({
    super.key,
    required this.fallback,
    this.styleFor = defaultStyleFor,
  });

  final Color fallback;

  final SystemUiOverlayStyle Function(Color color) styleFor;

  static SystemUiOverlayStyle defaultStyleFor(Color color) {
    final dark = color.computeLuminance() < .5;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemStatusBarContrastEnforced: false,
    );
  }

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStatusBarStrip(
        fallback,
        styleFor,
        RaftStatusBarScope.maybeOf(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderStatusBarStrip renderObject,
  ) => renderObject
    ..update(fallback, styleFor)
    ..registry = RaftStatusBarScope.maybeOf(context);
}

class _RenderStatusBarStrip extends RenderBox {
  _RenderStatusBarStrip(this._fallback, this._styleFor, this._registry);

  Color _fallback;
  SystemUiOverlayStyle Function(Color) _styleFor;
  RaftStatusBarRegistry? _registry;

  void update(Color fallback, SystemUiOverlayStyle Function(Color) styleFor) {
    if (fallback == _fallback && styleFor == _styleFor) return;
    _fallback = fallback;
    _styleFor = styleFor;
    markNeedsPaint();
  }

  set registry(RaftStatusBarRegistry? value) {
    if (identical(value, _registry)) return;
    if (attached) _registry?._strips.remove(this);
    _registry = value;
    if (attached) _registry?._strips.add(this);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _registry?._strips.add(this);
  }

  @override
  void detach() {
    _registry?._strips.remove(this);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.biggest.isFinite ? constraints.biggest : constraints.smallest;

  @override
  bool hitTestSelf(Offset position) => false;

  static bool _hidden(RenderObject box) {
    for (RenderObject? p = box.parent; p != null; p = p.parent) {
      if (p is RenderOffstage && p.offstage) return true;
    }
    return false;
  }

  List<({_RenderStatusBarSource source, double left, double right})> _flush() {
    final found =
        <({_RenderStatusBarSource source, double left, double right})>[];
    for (final source in _registry?._sources ?? const {}) {
      if (!source.attached || !source.hasSize || _hidden(source)) continue;
      final Offset topLeft;
      try {
        topLeft = source.localToGlobal(Offset.zero, ancestor: this);
      } catch (_) {
        continue;
      }
      final bottom = topLeft.dy + source.size.height;
      final left = topLeft.dx, right = topLeft.dx + source.size.width;
      if (topLeft.dy > size.height + 1 ||
          bottom <= size.height ||
          right <= 0 ||
          left >= size.width) {
        continue;
      }
      found.add((source: source, left: left, right: right));
    }
    found.sort((a, b) {
      if (a.source.overlay != b.source.overlay) {
        return a.source.overlay ? 1 : -1;
      }
      return _paintOrder(a.source, b.source);
    });
    return found;
  }

  static int _paintOrder(RenderObject a, RenderObject b) {
    if (identical(a, b)) return 0;
    List<RenderObject> chain(RenderObject node) {
      final out = <RenderObject>[];
      for (RenderObject? n = node; n != null; n = n.parent) {
        out.add(n);
      }
      return out.reversed.toList();
    }

    final ca = chain(a), cb = chain(b);
    var i = 0;
    while (i < ca.length && i < cb.length && identical(ca[i], cb[i])) {
      i++;
    }
    if (i == ca.length) return -1;
    if (i == cb.length) return 1;
    var indexA = -1, indexB = -1, index = 0;
    ca[i - 1].visitChildren((child) {
      if (identical(child, ca[i])) indexA = index;
      if (identical(child, cb[i])) indexB = index;
      index++;
    });
    return indexA.compareTo(indexB);
  }

  ({Color color, bool fromSource}) resolution() {
    var color = _fallback;
    var found = false;
    for (final f in _flush()) {
      if (f.left <= size.width / 2 && f.right >= size.width / 2) {
        color = Color.alphaBlend(f.source.color, color);
        found = true;
      }
    }
    return (color: color, fromSource: found);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final canvas = context.canvas;
    canvas.drawRect(offset & size, Paint()..color = _fallback);
    final flush = _flush();
    for (var i = 0; i < flush.length; i++) {
      final f = flush[i];
      if (f.source.border == null &&
          flush
              .skip(i + 1)
              .any(
                (g) =>
                    g.source.color.a == 1 &&
                    !g.source.overlay &&
                    g.left <= f.left &&
                    g.right >= f.right,
              )) {
        continue;
      }
      final rect = Rect.fromLTRB(
        offset.dx + f.left.clamp(0, size.width),
        offset.dy,
        offset.dx + f.right.clamp(0, size.width),
        offset.dy + size.height,
      );
      canvas.drawRect(rect, Paint()..color = f.source.color);
      final border = f.source.border;
      if (border != null) {
        if (border.left.width > 0) {
          canvas.drawRect(
            Rect.fromLTWH(rect.left, rect.top, border.left.width, rect.height),
            Paint()..color = border.left.color,
          );
        }
        if (border.right.width > 0) {
          canvas.drawRect(
            Rect.fromLTRB(
              rect.right - border.right.width,
              rect.top,
              rect.right,
              rect.bottom,
            ),
            Paint()..color = border.right.color,
          );
        }
      }
    }
    final resolved = resolution().color;
    if (resolved.a < 1) return;
    context.pushLayer(
      AnnotatedRegionLayer<SystemUiOverlayStyle>(
        _styleFor(resolved),
        size: size,
        offset: offset,
      ),
      (context, offset) {},
      offset,
    );
  }
}

@visibleForTesting
({Color color, bool fromSource}) raftStatusBarResolution(RenderObject strip) =>
    (strip as _RenderStatusBarStrip).resolution();

@visibleForTesting
Color raftStatusBarResolvedColor(RenderObject strip) =>
    raftStatusBarResolution(strip).color;
