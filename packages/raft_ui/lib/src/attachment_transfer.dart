import 'raft/list_row_action.dart';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'attachment_lightbox.dart' show RaftFileTypeBadge;
import 'design_primitives.dart';
import 'icons.dart';
import 'localization.dart';
import 'text_scaling.dart';
import 'space.dart';
import 'theme.dart';

@immutable
class RaftTransferProgress {
  const RaftTransferProgress({
    this.received = 0,
    this.total,
    this.percentOnly = false,
  });

  const RaftTransferProgress.percent(int percent)
    : received = percent < 0
          ? 0
          : percent > 100
          ? 100
          : percent,
      total = 100,
      percentOnly = true;

  static const connecting = RaftTransferProgress();
  final int received;

  final int? total;

  final bool percentOnly;

  RaftTransferProgress withFallbackTotal(int? fallback) =>
      total != null && total! > 0 || fallback == null || fallback <= 0
      ? this
      : RaftTransferProgress(received: received, total: fallback);

  bool get hasTotal => total != null && total! > 0;

  bool get waiting => received <= 0;

  double? get fraction => waiting || !hasTotal
      ? null
      : (received / total!).clamp(0.0, 1.0).toDouble();

  String get sizeLabel => percentOnly
      ? '$received%'
      : formatTransferSizes(received, hasTotal ? total : null);

  @override
  bool operator ==(Object other) =>
      other is RaftTransferProgress &&
      received == other.received &&
      total == other.total &&
      percentOnly == other.percentOnly;
  @override
  int get hashCode => Object.hash(received, total, percentOnly);
}

String formatTransferSizes(int received, int? total) {
  const kb = 1024, mb = 1024 * 1024;
  final reference = total ?? received;
  final (divisor, unit, digits) = reference >= mb
      ? (mb, 'MB', 1)
      : reference >= kb
      ? (kb, 'KB', reference >= 10 * kb ? 0 : 1)
      : (1, 'B', 0);
  String n(int v) => (v / divisor).toStringAsFixed(digits);
  return total == null
      ? '${n(received)} $unit'
      : '${n(math.min(received, total))} / ${n(total)} $unit';
}

class RaftTransferRecipe {
  RaftTransferRecipe(this.tokens);
  final RaftTokens tokens;

  double get edgeHeight => 4;

  double get inlineHeight => 6;
  double get rule => 2;
  Color get fill => tokens.accent;
  Color get danger => tokens.colors['danger']!;
  Color get dangerForeground => tokens.colors['danger-foreground']!;

  Color get dangerText => tokens.colors['danger-strong'] ?? danger;
  Color track({required bool onImage}) => (onImage
      ? Colors.black.withValues(alpha: .35)
      : tokens.muted.withValues(alpha: .18));
}

enum RaftTransferBarStyle { edge, inline }

class RaftTransferBar extends StatefulWidget {
  const RaftTransferBar({
    super.key,
    this.value,
    this.failed = false,
    this.style = RaftTransferBarStyle.edge,
  });
  final double? value;
  final bool failed;
  final RaftTransferBarStyle style;
  @override
  State<RaftTransferBar> createState() => _RaftTransferBarState();
}

class _RaftTransferBarState extends State<RaftTransferBar>
    with SingleTickerProviderStateMixin {
  late final sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  bool reduced = false;

  bool get indeterminate => widget.value == null && !widget.failed;

  void sync() {
    if (indeterminate && !reduced) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- Loop driven by an AnimationController whose vsync is this State, so TickerMode (hidden routes, offstage tabs, folded panels) mutes it, it is disposed with the widget, and reduced motion stops it.
      if (!sweep.isAnimating) sweep.repeat();
    } else {
      sweep.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    sync();
  }

  @override
  void didUpdateWidget(RaftTransferBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    sync();
  }

  @override
  void dispose() {
    sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = RaftTransferRecipe(RaftTokens.of(context));
    final edge = widget.style == RaftTransferBarStyle.edge;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: edge ? recipe.edgeHeight : recipe.inlineHeight,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarPainter(
              repaint: sweep,
              value: widget.failed ? 1 : widget.value,
              failed: widget.failed,
              edge: edge,
              fill: widget.failed ? recipe.danger : recipe.fill,
              track: recipe.track(onImage: edge),
              sweep: sweep,
              frozenSegment: reduced,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required Listenable repaint,
    required this.value,
    required this.failed,
    required this.edge,
    required this.fill,
    required this.track,
    required this.sweep,
    required this.frozenSegment,
  }) : super(repaint: repaint);
  final double? value;
  final bool failed, edge, frozenSegment;
  final Color fill, track;
  final Animation<double> sweep;
  static const segment = .3;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height, w = size.width;
    final bounds = Offset.zero & size;
    final pill = !edge;
    final trackShape = RRect.fromRectAndRadius(
      bounds,
      pill ? Radius.circular(h / 2) : Radius.zero,
    );
    canvas.drawRRect(trackShape, Paint()..color = track);
    final frac = value;
    final double left, width;
    if (frac == null) {
      final p = frozenSegment ? .35 : Curves.easeInOut.transform(sweep.value);
      width = w * segment;
      left = -width + (w + width) * p;
    } else {
      left = 0;
      width = w * frac;
    }
    final inner = bounds;
    final fillRect = Rect.fromLTRB(
      inner.left + left,
      inner.top,
      inner.left + left + width,
      inner.bottom,
    );
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        inner,
        pill ? Radius.circular(h / 2) : Radius.zero,
      ),
    );
    if (width > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect, Radius.circular(fillRect.height / 2)),
        Paint()..color = fill,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.value != value ||
      old.failed != failed ||
      old.fill != fill ||
      old.track != track ||
      old.edge != edge ||
      old.frozenSegment != frozenSegment;
}

class RaftTransferPlaceholder extends StatelessWidget {
  const RaftTransferPlaceholder({super.key, this.onDark = false});

  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (onDark) {
      return ColoredBox(
        color: Colors.white.withValues(alpha: .1),
        child: Center(
          child: RaftIcon(
            RaftGlyph.image,
            size: 30,
            color: Colors.white.withValues(alpha: .4),
          ),
        ),
      );
    }
    return ColoredBox(
      color: t.colors['fill-muted']!,
      child: Center(
        child: RaftIcon(
          RaftGlyph.image,
          size: 30,
          color: t.muted.withValues(alpha: .6),
        ),
      ),
    );
  }
}

class RaftTransferChip extends StatelessWidget {
  const RaftTransferChip({
    super.key,
    required this.label,
    this.leading,
    this.danger = false,
  });
  final String label;
  final RaftGlyph? leading;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftTransferRecipe(t);
    final foreground = danger
        ? recipe.dangerForeground
        : Colors.white.withValues(alpha: .95);
    final style = danger
        ? RaftTypography.body(t, size: 11, line: 14, color: foreground)
        : RaftTypography.mono(t, size: 11, line: 14, color: foreground);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: danger ? recipe.danger : Colors.black.withValues(alpha: .62),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x2,
          vertical: RaftSpace.x1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              RaftIcon(leading!, size: 12, color: foreground),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RaftImageTransferOverlay extends StatelessWidget {
  const RaftImageTransferOverlay({
    super.key,
    required ValueListenable<RaftTransferProgress?> this.progress,
    this.fallbackTotal,
    this.labelPrefix,
    this.inset = 8,
  }) : failed = false,
       onRetry = null;

  const RaftImageTransferOverlay.failed({
    super.key,
    this.inset = 8,
    this.onRetry,
  }) : progress = null,
       fallbackTotal = null,
       labelPrefix = null,
       failed = true;

  final ValueListenable<RaftTransferProgress?>? progress;

  final int? fallbackTotal;

  final String? labelPrefix;
  final bool failed;
  final double inset;
  final VoidCallback? onRetry;

  static const retryBand = 48.0;

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Stack(
        fit: StackFit.expand,
        children: [
          _frame(context, null, failed: true),
          if (onRetry != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: retryBand,
              child: RaftListRowAction(
                semanticLabel: raftText(
                  context,
                  'Download failed · tap to retry',
                ),
                key: const ValueKey('attachment-retry'),
                onPressed: onRetry,
                child: const SizedBox.expand(),
              ),
            ),
        ],
      );
    }
    return ValueListenableBuilder<RaftTransferProgress?>(
      valueListenable: progress!,
      builder: (context, value, _) => value == null
          ? const SizedBox.shrink()
          : _frame(context, value.withFallbackTotal(fallbackTotal)),
    );
  }

  Widget _frame(
    BuildContext context,
    RaftTransferProgress? value, {
    bool failed = false,
  }) {
    final recipe = RaftTransferRecipe(RaftTokens.of(context));
    final String label;
    if (failed) {
      label = raftText(context, 'Download failed · tap to retry');
    } else if (value!.waiting) {
      label = raftText(context, 'Connecting…');
    } else {
      label = labelPrefix == null
          ? value.sizeLabel
          : '$labelPrefix ${value.sizeLabel}';
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: inset,
              right: inset,
              bottom: recipe.edgeHeight + inset,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: RaftTransferChip(
                  label: label,
                  leading: failed ? RaftGlyph.refreshCw : null,
                  danger: failed,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RaftTransferBar(failed: failed, value: value?.fraction),
            ),
          ],
        ),
      ),
    );
  }
}

class RaftFileTransferPanel extends StatelessWidget {
  const RaftFileTransferPanel({
    super.key,
    required this.filename,
    required this.meta,
    required this.progress,
    this.fallbackTotal,
    this.failed = false,
    this.onCancel,
    this.onRetry,
  });
  final String filename;

  final String meta;
  final ValueListenable<RaftTransferProgress?> progress;
  final int? fallbackTotal;
  final bool failed;
  final VoidCallback? onCancel, onRetry;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftTransferRecipe(t);
    final nameStyle = RaftTypography.body(
      t,
      size: 15,
      line: 20,
      weight: FontWeight.w700,
      color: t.ink,
    );
    final metaStyle = RaftTypography.body(
      t,
      size: 12,
      line: 16,
      color: t.muted,
    );
    final mono = RaftTypography.mono(t, size: 12, line: 16, color: t.muted);
    final retryTap = failed ? onRetry : null;
    final grows = RaftScaled.grows(context);
    final Widget status = failed
        ? Text(
            raftText(context, 'Download failed · tap to retry'),
            style: metaStyle.copyWith(color: recipe.dangerText),
          )
        : ValueListenableBuilder<RaftTransferProgress?>(
            valueListenable: progress,
            builder: (context, value, _) {
              final resolved = (value ?? RaftTransferProgress.connecting)
                  .withFallbackTotal(fallbackTotal);
              final fraction = resolved.fraction;
              return Text(
                resolved.waiting
                    ? raftText(context, 'Connecting…')
                    : fraction == null || resolved.percentOnly
                    ? resolved.sizeLabel
                    : '${resolved.sizeLabel} · ${(fraction * 100).floor()}%',
                style: mono,
              );
            },
          );
    final Widget? action = failed && onRetry != null
        ? RaftTextButton(
            label: raftText(context, 'Retry'),
            glyph: RaftGlyph.refreshCw,
            onPressed: onRetry,
            visualHeight: 32,
          )
        : !failed && onCancel != null
        ? RaftTextButton(
            label: raftText(context, 'Cancel'),
            glyph: RaftGlyph.x,
            onPressed: onCancel,
            visualHeight: 32,
          )
        : null;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: retryTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  constraints: BoxConstraints(
                    minWidth: RaftScaled.extent(context, 72, fontSize: 9),
                    minHeight: RaftScaled.extent(context, 88, fontSize: 9),
                  ),
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(
                      color: t.colors['line-muted']!,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: RaftFileTypeBadge(
                      filename: filename,
                      size: const Size(40, 20),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  filename,
                  maxLines: grows ? null : 2,
                  overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: nameStyle,
                ),
                const SizedBox(height: 2),
                Text(
                  failed
                      ? '$meta · ${raftText(context, 'Download failed')}'
                      : meta,
                  style: metaStyle.copyWith(
                    color: failed ? recipe.dangerText : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (failed)
            const RaftTransferBar(
              failed: true,
              style: RaftTransferBarStyle.inline,
            )
          else
            ValueListenableBuilder<RaftTransferProgress?>(
              valueListenable: progress,
              builder: (context, value, _) => RaftTransferBar(
                style: RaftTransferBarStyle.inline,
                value: (value ?? RaftTransferProgress.connecting)
                    .withFallbackTotal(fallbackTotal)
                    .fraction,
              ),
            ),
          const SizedBox(height: 8),
          if (grows)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                status,
                if (action != null) ...[const SizedBox(height: 8), action],
              ],
            )
          else
            Row(
              children: [
                Expanded(child: status),
                if (action != null) action,
              ],
            ),
        ],
      ),
    );
  }
}

class RaftPreviewTransferStage extends StatelessWidget {
  const RaftPreviewTransferStage({
    super.key,
    required this.filename,
    required this.meta,
    required this.progress,
    this.onCancel,
  });
  final String filename, meta;
  final ValueListenable<RaftTransferProgress?> progress;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final panel = RaftFileTransferPanel(
      filename: filename,
      meta: meta,
      progress: progress,
      onCancel: onCancel,
    );
    return ColoredBox(
      color: t.panel,
      child: RaftScaled.grows(context)
          ? LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Center(child: panel),
                ),
              ),
            )
          : Center(child: panel),
    );
  }
}
