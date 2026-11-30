import 'package:flutter/material.dart';

import 'css_pixel_snap.dart';
import 'raft/css_box.dart' show RaftBorderSnap, raftControlBorderPx;
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'recipes/progress.g.dart';
import 'recipes/recipe_router.dart' show resolveRecipeClasses;
import 'recipes/recipe_runtime.dart';
import 'recipes/skeleton.g.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

export 'raft/badge.dart' show RaftBadge;
export 'raft/status.dart'
    show RaftActivityTone, RaftAttentionDot, RaftStatusDot, RaftStatusDotSize;
export 'recipes/badge.g.dart'
    show RaftBadgeRecipeAppearance, RaftBadgeRecipeVariant;
export 'recipes/progress.g.dart'
    show RaftProgressRecipeVariant, RaftProgressRecipeSize;

abstract final class RaftWebPalette {
  static const gray50 = Color(0xFFF9FAFB);
  static const gray300 = Color(0xFFD1D5DC);
  static const gray400 = Color(0xFF99A1AF);
  static const green700 = Color(0xFF008236);
  static const neutral500 = Color(0xFF737373);
}

class RaftProgressBar extends StatelessWidget {
  const RaftProgressBar({
    super.key,
    this.value,
    this.tone = RaftProgressRecipeVariant.accent,
    this.label,
    this.showPercent = false,
    this.size = RaftProgressRecipeSize.md,
    this.holdToneWhenFull = false,
  });

  final double? value;
  final RaftProgressRecipeVariant tone;
  final String? label;
  final bool showPercent;
  final RaftProgressRecipeSize size;
  final bool holdToneWhenFull;

  Widget _buildRaft(BuildContext context, RaftTokens t) {
    final ui = t.ui;
    final indeterminate = value == null || value!.isNaN;
    final pct = indeterminate ? 0.0 : value!.clamp(0, 100).toDouble();
    final radius = BorderRadius.circular(t.size('radius.sticker', fallback: 4));
    final complete = !indeterminate && pct >= 100 && !holdToneWhenFull;
    final fill = complete
        ? ui.success
        : switch (tone) {
            RaftProgressRecipeVariant.success => ui.success,
            RaftProgressRecipeVariant.warning => ui.warning,
            RaftProgressRecipeVariant.danger => ui.danger,
            _ => ui.info,
          };
    final height = switch (size) {
      RaftProgressRecipeSize.sm => 6.0,
      RaftProgressRecipeSize.lg => 10.0,
      _ => 8.0,
    };
    final ring = raftControlBorderPx(context, 1.5);
    final track = Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(color: ui.fillMuted, borderRadius: radius),
      child: ClipRRect(
        borderRadius: radius,
        child: Align(
          alignment: Alignment.centerLeft,
          child: _wrapSweep(
            indeterminate,
            FractionallySizedBox(
              widthFactor: indeterminate ? .5 : pct / 100,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: fill, borderRadius: radius),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: ui.stickerInk, width: ring),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final bar = Semantics(
      label: label,
      value: indeterminate ? null : '${pct.round()}%',
      child: track,
    );
    if (label == null && !(showPercent && !indeterminate)) return bar;
    final header = Row(
      children: [
        Expanded(
          child: label == null
              ? const SizedBox.shrink()
              : Text(
                  label!,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: t.scale(
                    RaftTypeScale.footnote,
                    weight: FontWeight.w600,
                    color: ui.foreground,
                  ),
                ),
        ),
        if (showPercent && !indeterminate)
          Text(
            '${pct.round()}%',
            style: t.scale(
              RaftTypeScale.monoMeta,
              mono: true,
              color: ui.foregroundHint,
            ),
          ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, const SizedBox(height: 6), bar],
    );
  }

  static Widget _wrapSweep(bool indeterminate, Widget stripe) =>
      indeterminate ? _IndeterminateSweep(child: stripe) : stripe;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    // Bare tracks keep the recipe box so usage cards size around it.
    if (label != null || showPercent) return _buildRaft(context, t);
    final rt = t.recipeTokens;
    final indeterminate = value == null || value!.isNaN;
    final pct = indeterminate ? 0.0 : value!.clamp(0, 100).toDouble();
    final states = t.recipeStates(
      extra: [
        'group/progress:data-size=${size.css}',
        if (pct >= 100 && !holdToneWhenFull) 'group/progress:data-complete',
      ],
    );
    final s = RaftProgressRecipe.resolve(
      variant: tone,
      size: size,
      states: states,
      tokens: rt,
    );
    // Resolve indicator/track with root classes to inherit --progress-color.
    RaftSlotStyle inheritRoot(RaftSlotStyle slot) =>
        resolveRecipeClasses({...s.root.classes, ...slot.classes}, states, rt);
    final indicator = RaftRecipeBox(
      style: inheritRoot(s.indicator),
      tokens: rt,
    );
    return Semantics(
      label: label,
      value: indeterminate ? null : '${pct.round()}%',
      child: RaftRecipeBox(
        style: inheritRoot(s.track),
        tokens: rt,
        width: double.infinity,
        growWithText: false,
        clip: !(t.dark && !indeterminate),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _wrapSweep(
            indeterminate,
            FractionallySizedBox(
              widthFactor: indeterminate ? .5 : pct / 100,
              heightFactor: 1,
              child: indicator,
            ),
          ),
        ),
      ),
    );
  }
}

class _IndeterminateSweep extends StatefulWidget {
  const _IndeterminateSweep({required this.child});
  final Widget child;

  @override
  State<_IndeterminateSweep> createState() => _IndeterminateSweepState();
}

class _IndeterminateSweepState extends State<_IndeterminateSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this);
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _loop.stop();
      return;
    }
    if (_loop.isAnimating) return;
    _loop.duration = const Duration(milliseconds: 1400);
    // ignore: raft_lints/avoid_unreviewed_idle_work -- Loop driven by an AnimationController whose vsync is this State, so TickerMode (hidden routes, offstage tabs, folded panels) mutes it, it is disposed with the widget, and reduced motion stops it.
    _loop.repeat();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  static const _ease = Curves.easeInOut;

  @override
  Widget build(BuildContext context) =>
      _reduced ? widget.child : RepaintBoundary(child: _sweep());

  Widget _sweep() => AnimatedBuilder(
    animation: _loop,
    child: widget.child,
    builder: (context, child) {
      final v = _loop.value;
      final leg = v < .5;
      final k = _ease.transform(leg ? v * 2 : (v - .5) * 2);
      final from = leg ? -.65 : .70, to = leg ? .70 : 1.85;
      final scaleFrom = leg ? .35 : .6, scaleTo = leg ? .6 : .35;
      return FractionalTranslation(
        key: const ValueKey('progress-indeterminate-shift'),
        translation: Offset(from + (to - from) * k, 0),
        child: Transform(
          key: const ValueKey('progress-indeterminate-sweep'),
          alignment: Alignment.centerLeft,
          transform: Matrix4.diagonal3Values(
            scaleFrom + (scaleTo - scaleFrom) * k,
            1,
            1,
          ),
          child: child,
        ),
      );
    },
  );
}

enum RaftSkeletonVariant { line, block, circle }

class RaftSkeleton extends StatefulWidget {
  const RaftSkeleton({
    super.key,
    this.variant = RaftSkeletonVariant.block,
    this.width,
    this.height,
    this.themed = false,
    this.fromRecipe = false,
    this.snapRecipeBounds = false,
  });

  final RaftSkeletonVariant variant;
  final bool fromRecipe;
  final bool snapRecipeBounds;
  final bool themed;
  final double? width, height;

  @override
  State<RaftSkeleton> createState() => _RaftSkeletonState();
}

class _RaftSkeletonState extends State<RaftSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.fromRecipe || MediaQuery.disableAnimationsOf(context)) {
      pulse.stop();
      pulse.value = 0;
    } else if (!pulse.isAnimating) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- Loop driven by an AnimationController whose vsync is this State, so TickerMode (hidden routes, offstage tabs, folded panels) mutes it, it is disposed with the widget, and reduced motion stops it.
      pulse.repeat();
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  static const _curve = Cubic(.4, 0, .6, 1);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (widget.fromRecipe) {
      final rt = t.recipeTokens;
      final variant = switch (widget.variant) {
        RaftSkeletonVariant.line => RaftSkeletonRecipeVariant.line,
        RaftSkeletonVariant.block => RaftSkeletonRecipeVariant.block,
        RaftSkeletonVariant.circle => RaftSkeletonRecipeVariant.circle,
      };
      final style = RaftSkeletonRecipe.resolve(
        variant: variant,
        states: t.recipeStates(extra: ['data-variant=${variant.css}']),
        tokens: rt,
      ).root;
      if (widget.snapRecipeBounds) {
        final fill = style.backgroundColor?.resolve(rt) ?? Colors.transparent;
        final bounds = SizedBox(
          width: widget.width ?? style.width,
          height: widget.height ?? style.height,
          child: RaftCssSnappedBox(
            color: fill,
            borderColor: Colors.transparent,
            borderWidth: 0,
            radius: style.borderRadius?.topLeft.x ?? 0,
          ),
        );
        return ExcludeSemantics(
          child: RaftBorderSnap.emulatedDeviceScaleFactor
              ? MediaQuery(
                  data: MediaQuery.of(context).copyWith(devicePixelRatio: 1),
                  child: bounds,
                )
              : bounds,
        );
      }
      return ExcludeSemantics(
        child: RaftRecipeBox(
          style: style,
          tokens: rt,
          width: widget.width,
          height: widget.height,
          applyOpacity: false,
        ),
      );
    }
    final avatar = widget.variant == RaftSkeletonVariant.circle;
    final themed = widget.themed && !avatar;
    final fill = t.colors[themed ? 'layer-skeleton-themed' : 'layer-skeleton']!;
    final opacity = t.size(
      themed
          ? 'opacity.skeletonThemed'
          : avatar
          ? 'opacity.skeletonAvatar'
          : 'opacity.skeleton',
      fallback: 1,
    );
    final radius = t.size(
      avatar
          ? 'radius.skeletonAvatar'
          : themed
          ? widget.variant == RaftSkeletonVariant.line
                ? 'radius.skeletonThemedLine'
                : 'radius.skeletonThemedBlock'
          : widget.variant == RaftSkeletonVariant.line
          ? 'radius.skeletonLine'
          : 'radius.skeletonBlock',
      fallback: 0,
    );
    final stroke = avatar ? t.size('stroke.skeletonAvatar', fallback: 2) : 0.0;
    final box = Container(
      width: widget.width,
      height:
          widget.height ??
          (widget.variant == RaftSkeletonVariant.line ? 12 : null),
      decoration: BoxDecoration(
        color: fill.withValues(alpha: fill.a * opacity),
        borderRadius: BorderRadius.circular(radius),
        border: stroke > 0
            ? Border.all(
                color: t.colors['line-skeleton-avatar']!,
                width: stroke,
              )
            : null,
      ),
    );
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: pulse,
        builder: (context, child) {
          final v = pulse.value;
          final half = v < .5 ? v * 2 : (1 - v) * 2;
          return Opacity(
            opacity: 1 - .5 * _curve.transform(half),
            child: child,
          );
        },
        child: box,
      ),
    );
  }
}

class RaftSkeletonRow extends StatelessWidget {
  const RaftSkeletonRow({
    super.key,
    this.avatar = false,
    this.avatarSize = 18,
    this.gap = 0,
    this.lineWidths = const [null, null],
    this.lineFractions,
  });

  final bool avatar;
  final double avatarSize;
  final double gap;
  final List<double?> lineWidths;
  final List<double>? lineFractions;

  @override
  Widget build(BuildContext context) {
    final lines = <Widget>[
      if (lineFractions != null)
        for (final f in lineFractions!)
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: f,
            child: const RaftSkeleton(variant: RaftSkeletonVariant.line),
          )
      else
        for (final w in lineWidths)
          Align(
            alignment: Alignment.centerLeft,
            child: RaftSkeleton(variant: RaftSkeletonVariant.line, width: w),
          ),
    ];
    return Row(
      children: [
        if (avatar) ...[
          RaftSkeleton(
            variant: RaftSkeletonVariant.circle,
            width: avatarSize,
            height: avatarSize,
          ),
          SizedBox(width: gap),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                lines[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
