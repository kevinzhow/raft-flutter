// Web components/billing/ProOffer.tsx ProOfferPanel: the Pro offer the
// onboarding Pro step and every paywall's upgrade dialog share, so the two
// never quote Pro differently. Presentation only: the app passes the price
// it read from the server's pricing and the highlights in its words.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../raft_ui.dart';

/// One of Pro's highlights (Web PRO_HIGHLIGHTS): what Pro has, what Free has
/// (struck through), and whether it is the limit just met ([hit], first and
/// marked).
@immutable
class RaftProHighlight {
  const RaftProHighlight(this.pro, this.free, {this.hit = false});
  final String pro, free;
  final bool hit;
}

/// ProOfferPanel: the price as a tilted sticker on dotted paper, then what
/// Pro adds over Free. A null [price] is not known yet: a skeleton, never a
/// guess. The price is per seat a month, billed yearly.
class RaftProOfferPanel extends StatelessWidget {
  const RaftProOfferPanel({
    super.key,
    required this.price,
    required this.highlights,
    this.border,
  });

  /// "$8.80": the server's pricing, per seat a month on the yearly plan.
  final String? price;
  final List<RaftProHighlight> highlights;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final muted = t.scale(RaftTypeScale.footnote, color: ui.foregroundMuted);
    final sticker = Container(
      width: 144,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: ui.layerCanvas,
        borderRadius: BorderRadius.all(
          Radius.circular(
            t.size('radius.container', fallback: RaftRadius.container),
          ),
        ),
        border: Border.all(
          color: ui.lineStrong,
          width: raftControlBorderPx(
            context,
            t.size('border.sticker', fallback: 1.5),
          ),
        ),
        boxShadow:
            (t.dark ? RaftDark.elevationSticker : RaftLight.elevationSticker)
                .outer,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (price == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: RaftSkeleton(
                key: ValueKey('pro-offer-price-pending'),
                width: 80,
                height: 36,
              ),
            )
          else
            Text(
              price!,
              key: const ValueKey('pro-offer-price'),
              style: t
                  .scale(RaftTypeScale.display, color: ui.foreground)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          Text(raftText(context, 'per seat / month'), style: muted),
          if (price != null)
            Text(raftText(context, 'billed yearly'), style: muted),
        ],
      ),
    );
    return RaftSetupPaper(
      border: border,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Transform.rotate(
                angle: -1.5 * math.pi / 180,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    sticker,
                    PositionedDirectional(
                      end: -12,
                      top: -12,
                      child: Transform.rotate(
                        angle: 6 * math.pi / 180,
                        child: RaftBadge(
                          label: raftText(context, 'Pro'),
                          variant: RaftBadgeRecipeVariant.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final (i, h) in [
              ...highlights.where((h) => h.hit),
              ...highlights.where((h) => !h.hit),
            ].indexed) ...[if (i > 0) const SizedBox(height: 8), _Highlight(h)],
          ],
        ),
      ),
    );
  }
}

/// `flex items-start gap-2.5`: a check, the Pro line, and under it the Free
/// line struck through; the limit just met in bold on attention-soft.
class _Highlight extends StatelessWidget {
  const _Highlight(this.highlight);
  final RaftProHighlight highlight;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final hit = highlight.hit;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: RaftIcon(RaftGlyph.check, size: 16, color: ui.foreground),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                highlight.pro,
                style: t.scale(
                  RaftTypeScale.callout,
                  weight: hit ? FontWeight.w700 : FontWeight.w500,
                  color: ui.foreground,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                highlight.free,
                style: t
                    .scale(RaftTypeScale.footnote, color: ui.foregroundHint)
                    .copyWith(
                      decoration: TextDecoration.lineThrough,
                      decorationColor: ui.lineSeam,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
    if (!hit) return row;
    return Container(
      key: const ValueKey('pro-offer-hit'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ui['attention-soft'],
        borderRadius: BorderRadius.all(
          Radius.circular(t.size('radius.control', fallback: 8)),
        ),
      ),
      child: row,
    );
  }
}
