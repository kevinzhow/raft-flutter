import 'package:flutter/material.dart';
import 'package:raft_theme/recipes/spinner.g.dart' as source;

import '../recipes/recipe_runtime.dart' show RaftTokenResolver;

import '../theme.dart';
import '../recipe_surface.dart' show RaftRecipeBinding;

enum RaftPixelSpinnerSize {
  xs,
  sm,
  md,
  lg;

  source.RaftSpinnerRecipeStyle resolve(
    RaftTokenResolver? tokens, {
    bool inverse = false,
  }) => source.RaftSpinnerRecipe.resolve(
    size: source.RaftSpinnerRecipeSize.values.byName(name),
    variant: inverse
        ? source.RaftSpinnerRecipeVariant.inverse
        : source.RaftSpinnerRecipeVariant.default_,
    tokens: tokens,
  );

  double get pixel => resolve(null).root.length('--spinner-pixel')!;
  double get gap => resolve(null).root.length('--spinner-gap')!;

  double get extent => pixel * 2 + gap;
}

class RaftPixelSpinner extends StatefulWidget {
  const RaftPixelSpinner({
    super.key,
    this.size = RaftPixelSpinnerSize.sm,
    this.color,
    this.semanticLabel = 'Loading',
    this.progress,
  });
  final RaftPixelSpinnerSize size;

  final Color? color;
  final String semanticLabel;

  final double? progress;

  @override
  State<RaftPixelSpinner> createState() => _RaftPixelSpinnerState();
}

class _RaftPixelSpinnerState extends State<RaftPixelSpinner>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  void _sync(bool animate, Duration period) {
    if (!animate) {
      _controller?.dispose();
      _controller = null;
      return;
    }
    final changed = _controller?.duration != period;
    _controller ??= AnimationController(vsync: this, duration: period);
    if (changed) _controller!.duration = period;
    if (changed || !_controller!.isAnimating) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- State vsync and TickerMode bound the loop; reduced motion disposes the controller, as does unmount.
      _controller!.repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final period = Duration(
      milliseconds: RaftTokens.of(context)
          .size('duration.spinnerTurn', fallback: 1000)
          .round(),
    );
    _sync(
      widget.progress == null && !MediaQuery.disableAnimationsOf(context),
      period,
    );
    final color =
        widget.color ??
        DefaultTextStyle.of(context).style.color ??
        Colors.black;
    final recipe = widget.size.resolve(RaftTokens.of(context).recipeTokens);
    final pixel = recipe.root.length('--spinner-pixel')!;
    final gap = recipe.root.length('--spinner-gap')!;
    final radius = recipe.pixel.borderRadius!;
    final dimOpacity = recipe.pixel.opacity!;
    final extent = pixel * 2 + gap;
    final painter = (double? phase) =>
        _PixelPainter(pixel, gap, radius, dimOpacity, color, phase);
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: SizedBox.square(
        dimension: extent,
        child: _controller == null
            ? CustomPaint(painter: painter(widget.progress))
            : AnimatedBuilder(
                animation: _controller!,
                builder: (context, _) =>
                    CustomPaint(painter: painter(_controller!.value)),
              ),
      ),
    );
  }
}

class _PixelPainter extends CustomPainter {
  _PixelPainter(
    this.pixel,
    this.gap,
    this.radius,
    this.dimOpacity,
    this.color,
    this.phase,
  );
  final double pixel, gap, dimOpacity;
  final BorderRadius radius;
  final Color color;

  final double? phase;

  static const _cells = [(0, 0), (1, 0), (1, 1), (0, 1)];

  @override
  void paint(Canvas canvas, Size _) {
    final lit = phase == null ? 0 : (phase! * 4).floor().clamp(0, 3);
    for (var i = 0; i < 4; i++) {
      final (col, row) = _cells[i];
      final rect = Rect.fromLTWH(
        col * (pixel + gap),
        row * (pixel + gap),
        pixel,
        pixel,
      );
      final paint = Paint()
        ..color = color.withValues(
          alpha: color.a * (i == lit ? 1 : dimOpacity),
        );
      canvas.drawRRect(radius.toRRect(rect), paint);
    }
  }

  @override
  bool shouldRepaint(_PixelPainter old) =>
      old.pixel != pixel ||
      old.gap != gap ||
      old.radius != radius ||
      old.dimOpacity != dimOpacity ||
      old.color != color ||
      old.phase != phase;
}
