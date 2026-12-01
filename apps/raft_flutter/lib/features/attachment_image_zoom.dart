import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const imageMinScale = 1.0;

const imageBaseMaxScale = 4.0;

const imageDynamicMaxScale = 16.0;

const imageDoubleTapScale = 2.0;

const imageZoomAnimation = Duration(milliseconds: 200);
const imageZoomCurve = Cubic(0.33, 1, 0.68, 1);

const imageDoubleTapWindow = kDoubleTapTimeout;
const imageDoubleClickWindow = Duration(milliseconds: 500);
const imageDoubleTapRadius = 24.0;

const imageWheelCoefficient = 0.005;
const imageWheelAcceleratedMultiplier = 7.0;
const imageWheelMaxExponent = 0.45;

double imageMaxScale({required Size? natural, required Size fitted}) {
  if (natural == null ||
      natural.width <= 0 ||
      natural.height <= 0 ||
      fitted.width <= 0 ||
      fitted.height <= 0) {
    return imageBaseMaxScale;
  }
  final ratio = math.max(
    natural.width / fitted.width,
    natural.height / fitted.height,
  );
  return ratio.clamp(imageBaseMaxScale, imageDynamicMaxScale).toDouble();
}

double imageWheelZoomFactor(double deltaY, {bool accelerated = true}) {
  final raw =
      -deltaY *
      imageWheelCoefficient *
      (accelerated ? imageWheelAcceleratedMultiplier : 1);
  return math
      .pow(2, raw.clamp(-imageWheelMaxExponent, imageWheelMaxExponent))
      .toDouble();
}

Size fittedImageSize(
  Size stage,
  Size? natural, {
  double verticalInset = 0,
  double? fillAspect,
}) {
  final available = Size(
    stage.width,
    math.max(0, stage.height - 2 * verticalInset),
  );
  if (natural == null || natural.width <= 0 || natural.height <= 0) {
    if (fillAspect == null || !fillAspect.isFinite || fillAspect <= 0) {
      return stage;
    }
    return available.width / fillAspect <= available.height
        ? Size(available.width, available.width / fillAspect)
        : Size(available.height * fillAspect, available.height);
  }
  final scale = math.min(
    1.0,
    math.min(
      available.width / natural.width,
      available.height / natural.height,
    ),
  );
  return Size(natural.width * scale, natural.height * scale);
}

typedef ImageZoomState = ({double scale, double tx, double ty});

ImageZoomState imageZoomStateOf(Matrix4 matrix) =>
    (scale: matrix.storage[0], tx: matrix.storage[12], ty: matrix.storage[13]);

Matrix4 imageZoomMatrix(ImageZoomState state) => Matrix4.identity()
  ..setEntry(0, 0, state.scale)
  ..setEntry(1, 1, state.scale)
  ..setEntry(0, 3, state.tx)
  ..setEntry(1, 3, state.ty);

ImageZoomState clampImageZoom(
  ImageZoomState state, {
  required Size stage,
  required Size fitted,
  required double maxScale,
}) {
  final scale = state.scale
      .clamp(imageMinScale, math.max(imageMinScale, maxScale))
      .toDouble();
  double axis(double t, double stageExtent, double fittedExtent) {
    final centre = stageExtent / 2;
    final scaled = fittedExtent * scale;
    if (scaled <= stageExtent) return centre - scale * centre;
    final low = stageExtent - scale * (centre + fittedExtent / 2);
    final high = -scale * (centre - fittedExtent / 2);
    return t.clamp(low, high);
  }

  return (
    scale: scale,
    tx: axis(state.tx, stage.width, fitted.width),
    ty: axis(state.ty, stage.height, fitted.height),
  );
}

ImageZoomState zoomImageAround(
  ImageZoomState state,
  double scale,
  Offset focal,
) {
  final ratio = scale / state.scale;
  return (
    scale: scale,
    tx: focal.dx - (focal.dx - state.tx) * ratio,
    ty: focal.dy - (focal.dy - state.ty) * ratio,
  );
}

class ImageZoomScaleRecognizer extends ScaleGestureRecognizer {
  ImageZoomScaleRecognizer({
    required this.isZoomed,
    super.debugOwner,
    super.supportedDevices,
  });
  final bool Function() isZoomed;

  @override
  bool isPointerPanZoomAllowed(PointerPanZoomStartEvent event) => false;

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerDownEvent && !isZoomed() && pointerCount >= 2) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void resolve(GestureDisposition disposition) {
    if (disposition == GestureDisposition.accepted &&
        !isZoomed() &&
        pointerCount < 2) {
      return;
    }
    super.resolve(disposition);
  }
}

class ImageZoomSurface extends StatefulWidget {
  const ImageZoomSurface({
    super.key,
    required this.controller,
    required this.natural,
    required this.child,
    this.verticalInset = 0,
    this.fillAspect,
    this.onTapOutside,
    this.onTap,
    this.onZoomGesture,
  });
  final TransformationController controller;

  final Size? natural;

  final double verticalInset;

  final double? fillAspect;
  final VoidCallback? onTapOutside;

  final VoidCallback? onTap;

  final VoidCallback? onZoomGesture;
  final Widget child;

  @override
  State<ImageZoomSurface> createState() => ImageZoomSurfaceState();
}

class ImageZoomSurfaceState extends State<ImageZoomSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: imageZoomAnimation,
  );
  ImageZoomState? _from, _to;
  ImageZoomState _gestureStart = (scale: 1, tx: 0, ty: 0);
  Offset _gestureFocal = Offset.zero;
  Offset? _lastTap;
  Timer? _lastTapExpiry;
  double _panZoomStartScale = 1;
  Offset _panZoomPan = Offset.zero;
  (Size, Size)? _laidOut;

  bool get zoomed => widget.controller.value.getMaxScaleOnAxis() > 1.001;

  Size get _stage => (context.findRenderObject() as RenderBox).size;
  Size get _fitted => fittedImageSize(
    _stage,
    widget.natural,
    verticalInset: widget.verticalInset,
    fillAspect: widget.fillAspect,
  );
  double get _maxScale =>
      imageMaxScale(natural: widget.natural, fitted: _fitted);

  @override
  void initState() {
    super.initState();
    _animation.addListener(_tick);
  }

  @override
  void dispose() {
    _lastTapExpiry?.cancel();
    _animation.dispose();
    super.dispose();
  }

  void _tick() {
    final from = _from, to = _to;
    if (from == null || to == null) return;
    final t = imageZoomCurve.transform(_animation.value);
    double lerp(double a, double b) => a + (b - a) * t;
    widget.controller.value = imageZoomMatrix((
      scale: lerp(from.scale, to.scale),
      tx: lerp(from.tx, to.tx),
      ty: lerp(from.ty, to.ty),
    ));
  }

  void _stopAnimation() {
    if (_animation.isAnimating) _animation.stop();
  }

  ImageZoomState _clamped(ImageZoomState state) => clampImageZoom(
    state,
    stage: _stage,
    fitted: _fitted,
    maxScale: _maxScale,
  );

  void _apply(ImageZoomState state) {
    widget.controller.value = imageZoomMatrix(_clamped(state));
  }

  void _animateTo(ImageZoomState target) {
    _from = imageZoomStateOf(widget.controller.value);
    _to = _clamped(target);
    // Web ImageZoom: reduced motion jumps to the zoom instead of animating.
    if (MediaQuery.disableAnimationsOf(context)) {
      _stopAnimation();
      widget.controller.value = imageZoomMatrix(_to!);
      return;
    }
    _animation.forward(from: 0);
  }

  void zoomStep(double factor) {
    final current = imageZoomStateOf(widget.controller.value);
    final next = (current.scale * factor).clamp(imageMinScale, _maxScale);
    if (next > current.scale) widget.onZoomGesture?.call();
    _animateTo(zoomImageAround(current, next, _stage.center(Offset.zero)));
  }

  void resetZoom() => _animateTo((scale: 1, tx: 0, ty: 0));

  void toggleZoomAt(Offset focal) {
    final current = imageZoomStateOf(widget.controller.value);
    if ((current.scale - imageMinScale).abs() > 0.001 ||
        current.tx != 0 ||
        current.ty != 0) {
      _animateTo((scale: 1, tx: 0, ty: 0));
    } else {
      final scale = math.min(imageDoubleTapScale, _maxScale);
      widget.onZoomGesture?.call();
      _animateTo(zoomImageAround(current, scale, focal));
    }
  }

  void toggleActualSizeAt(Offset focal) {
    final current = imageZoomStateOf(widget.controller.value);
    if ((current.scale - imageMinScale).abs() > 0.001 ||
        current.tx != 0 ||
        current.ty != 0) {
      _animateTo((scale: 1, tx: 0, ty: 0));
      return;
    }
    final natural = widget.natural, fitted = _fitted;
    final ratio =
        natural == null ||
            fitted.width <= 0 ||
            fitted.height <= 0 ||
            natural.width <= 0 ||
            natural.height <= 0
        ? imageDoubleTapScale
        : math.max(
            natural.width / fitted.width,
            natural.height / fitted.height,
          );
    final scale = math
        .max(imageDoubleTapScale, ratio)
        .clamp(imageMinScale, math.min(_maxScale, imageDynamicMaxScale));
    widget.onZoomGesture?.call();
    _animateTo(zoomImageAround(current, scale.toDouble(), focal));
  }

  void _tapUp(TapUpDetails details) {
    if (details.kind == PointerDeviceKind.mouse &&
        imageContains(details.localPosition)) {
      _forgetTap();
      toggleActualSizeAt(details.localPosition);
      return;
    }
    final last = _lastTap;
    if (last != null &&
        (details.localPosition - last).distance < imageDoubleTapRadius) {
      _forgetTap();
      toggleZoomAt(details.localPosition);
      return;
    }
    _lastTap = details.localPosition;
    _lastTapExpiry?.cancel();
    _lastTapExpiry = Timer(
      details.kind == PointerDeviceKind.mouse
          ? imageDoubleClickWindow
          : imageDoubleTapWindow,
      () {
        _lastTap = null;
        _lastTapExpiry = null;
        if (mounted) widget.onTap?.call();
      },
    );
    if (!imageContains(details.localPosition)) widget.onTapOutside?.call();
  }

  void _forgetTap() {
    _lastTap = null;
    _lastTapExpiry?.cancel();
    _lastTapExpiry = null;
  }

  bool _zoomAnnounced = false;

  void _scaleStart(ScaleStartDetails details) {
    _stopAnimation();
    _zoomAnnounced = false;
    _gestureStart = imageZoomStateOf(widget.controller.value);
    _gestureFocal = details.localFocalPoint;
  }

  void _scaleUpdate(ScaleUpdateDetails details) {
    if (!_zoomAnnounced &&
        details.pointerCount > 1 &&
        (details.scale - 1).abs() > 0.02) {
      _zoomAnnounced = true;
      widget.onZoomGesture?.call();
    }
    final scale = _gestureStart.scale * details.scale;
    final zoomedAround = zoomImageAround(
      _gestureStart,
      scale.clamp(imageMinScale, _maxScale),
      _gestureFocal,
    );
    _apply((
      scale: zoomedAround.scale,
      tx: zoomedAround.tx + details.localFocalPoint.dx - _gestureFocal.dx,
      ty: zoomedAround.ty + details.localFocalPoint.dy - _gestureFocal.dy,
    ));
  }

  bool get _zoomModifier =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed;

  void _zoomBy(double factor, Offset focal) {
    _stopAnimation();
    final current = imageZoomStateOf(widget.controller.value);
    final scale = (current.scale * factor).clamp(imageMinScale, _maxScale);
    _apply(zoomImageAround(current, scale, focal));
  }

  void _panBy(Offset delta) {
    _stopAnimation();
    final current = imageZoomStateOf(widget.controller.value);
    _apply((
      scale: current.scale,
      tx: current.tx + delta.dx,
      ty: current.ty + delta.dy,
    ));
  }

  void _signal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      if (_zoomModifier) {
        GestureBinding.instance.pointerSignalResolver.register(event, (e) {
          final scroll = e as PointerScrollEvent;
          _zoomBy(
            imageWheelZoomFactor(scroll.scrollDelta.dy),
            scroll.localPosition,
          );
        });
      } else if (zoomed) {
        GestureBinding.instance.pointerSignalResolver.register(event, (e) {
          final scroll = e as PointerScrollEvent;
          var delta = scroll.scrollDelta;
          if (HardwareKeyboard.instance.isShiftPressed && delta.dx == 0) {
            delta = Offset(delta.dy, 0);
          }
          _panBy(-delta);
        });
      }
    } else if (event is PointerScaleEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (e) {
        final scale = e as PointerScaleEvent;
        _zoomBy(scale.scale, scale.localPosition);
      });
    }
  }

  void _panZoomStart(PointerPanZoomStartEvent event) {
    _stopAnimation();
    _panZoomStartScale = imageZoomStateOf(widget.controller.value).scale;
    _panZoomPan = Offset.zero;
  }

  void _panZoomUpdate(PointerPanZoomUpdateEvent event) {
    final currentScale = imageZoomStateOf(widget.controller.value).scale;
    final targetScale = (_panZoomStartScale * event.scale).clamp(
      imageMinScale,
      _maxScale,
    );
    final pan = event.pan - _panZoomPan;
    _panZoomPan = event.pan;
    if ((targetScale - currentScale).abs() > 1e-6) {
      _zoomBy(targetScale / currentScale, event.localPosition);
    }
    if (zoomed && pan != Offset.zero) _panBy(pan);
  }

  @visibleForTesting
  bool imageContains(Offset point) {
    final natural = widget.natural;
    if (natural == null || natural.isEmpty) return true;
    final stage = _stage;
    final box = Rect.fromCenter(
      center: stage.center(Offset.zero),
      width: _fitted.width,
      height: _fitted.height,
    );
    final inverse = Matrix4.tryInvert(widget.controller.value);
    if (inverse == null) return true;
    return box.contains(MatrixUtils.transformPoint(inverse, point));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stage = constraints.biggest;
        final fitted = fittedImageSize(
          stage,
          widget.natural,
          verticalInset: widget.verticalInset,
          fillAspect: widget.fillAspect,
        );
        final layout = (stage, fitted);
        if (_laidOut != layout) {
          final first = _laidOut == null;
          _laidOut = layout;
          if (!first) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && zoomed) {
                _apply(imageZoomStateOf(widget.controller.value));
              }
            });
          }
        }
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _stopAnimation(),
          onPointerSignal: _signal,
          onPointerPanZoomStart: _panZoomStart,
          onPointerPanZoomUpdate: _panZoomUpdate,
          child: RawGestureDetector(
            key: const ValueKey('lightbox-stage'),
            behavior: HitTestBehavior.translucent,
            gestures: {
              TapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    TapGestureRecognizer.new,
                    (recognizer) => recognizer.onTapUp = _tapUp,
                  ),
              ImageZoomScaleRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    ImageZoomScaleRecognizer
                  >(
                    () => ImageZoomScaleRecognizer(isZoomed: () => zoomed),
                    (recognizer) => recognizer
                      ..onStart = _scaleStart
                      ..onUpdate = _scaleUpdate,
                  ),
            },
            child: ClipRect(
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, child) =>
                    Transform(transform: widget.controller.value, child: child),
                child: SizedBox.expand(
                  child: Center(
                    child: SizedBox(
                      width: fitted.width,
                      height: fitted.height,
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
