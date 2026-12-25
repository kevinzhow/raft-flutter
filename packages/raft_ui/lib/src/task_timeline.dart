import 'package:flutter/material.dart';

import 'tap_slop.dart' show RaftTapTarget;
import 'design_primitives.dart';
import 'icons.dart';
import 'panel_layout.dart' show RaftCssText;
import 'mounted_task_chip.dart';
import 'theme.dart';

/// The meta line's text (12/16 muted), and a facts line's.
TextStyle _metaStyle(RaftTokens t) =>
    RaftTypography.body(t, size: 12, line: 16, color: t.muted);

/// raft-ui `TimelineItem variant`: the marker's colour when the item has no
/// task status (`.r-timeline-item--information` and the others).
enum RaftTimelineVariant { neutral, information, success, warning }

/// One history row: marker status, title, meta line and optional detail.
class RaftTimelineEntry {
  const RaftTimelineEntry({
    required this.status,
    required this.title,
    required this.meta,
    this.detail,
    this.variant = RaftTimelineVariant.neutral,
    this.warning = false,
    this.key,
  });

  /// raft-ui `TimelineItem taskStatus`: the marker paints with this status's
  /// `task-status-*` token, the same one every other task surface reads. Null
  /// is the neutral marker (an event with no status).
  final RaftMessageTaskStatus? status;
  final String title, meta;

  /// Rendered under the meta line with `mt-0.5`.
  final Widget? detail;

  /// The marker of an item without a [status].
  final RaftTimelineVariant variant;

  /// The title in warning ink with its icon (Web 1.45 a Worker's stall, a
  /// person left waiting).
  final bool warning;
  final Key? key;
}

/// raft-ui `Timeline size="sm"` (`style.css` `.r-timeline`): 12px marker on a
/// 2px rail, 12px/16px text, 16px between items, 12px axis gap. Elegant draws
/// hollow markers (`--r-timeline-marker-fill: 0%`) on a `line-muted` rail,
/// brutal filled markers on `line-strong`.
class RaftTimelineSm extends StatelessWidget {
  const RaftTimelineSm({super.key, required this.entries});
  final List<RaftTimelineEntry> entries;

  static const double marker = 12, axisOffset = 2, itemGap = 16, gap = 12;

  /// `--r-timeline-item-color` / `--r-timeline-item-fill`: both are
  /// `var(--task-status-<status>)` for a status marker (`taskStatusMarkerColor`).
  static (Color color, Color fill) _tones(
    RaftTokens t,
    RaftMessageTaskStatus? status,
    RaftTimelineVariant variant,
  ) {
    if (status == null) {
      final strong = switch (variant) {
        RaftTimelineVariant.neutral => null,
        RaftTimelineVariant.information => t.colors['info-strong'],
        RaftTimelineVariant.success => t.colors['success-strong'],
        RaftTimelineVariant.warning => t.colors['warning-strong'],
      };
      return (strong ?? t.colors['foreground-hint']!, t.colors['layer-panel']!);
    }
    final token = t.colors[RaftMessageTaskChipRecipe.tokenOf(status)]!;
    return (token, token);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rail = t.colors['line-muted']!;
    return Column(
      key: const ValueKey('timeline'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < entries.length; i++)
          _item(context, t, entries[i], rail, last: i == entries.length - 1),
      ],
    );
  }

  static Widget _item(
    BuildContext context,
    RaftTokens t,
    RaftTimelineEntry e,
    Color rail, {
    required bool last,
  }) {
    final (color, _) = _tones(t, e.status, e.variant);
    final title = RaftTypography.body(
      t,
      size: 12,
      line: 16,
      weight: FontWeight.w500,
    );
    // The body sets the height; the axis is stretched alongside it (the CSS
    // flex row, without an intrinsic pass: the body may contain a LayoutBuilder).
    return Stack(
      key: e.key,
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: marker + gap,
            bottom: last ? 0 : itemGap,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: e.warning
                    ? Text.rich(
                        TextSpan(
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                // `me-1 size-3.5`
                                padding: const EdgeInsetsDirectional.only(
                                  end: 4,
                                ),
                                child: RaftIcon(
                                  RaftGlyph.triangleAlert,
                                  size: 14,
                                  color: t.colors['warning-strong'],
                                ),
                              ),
                            ),
                            TextSpan(text: e.title),
                          ],
                        ),
                        style: title.copyWith(
                          color: t.colors['warning-strong'],
                        ),
                      )
                    : RaftCssText(
                        e.title,
                        style: title.copyWith(color: t.strong),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: RaftCssText(e.meta, style: _metaStyle(t)),
              ),
              if (e.detail != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: e.detail,
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: last ? 0 : -axisOffset,
          width: marker,
          child: Column(
            children: [
              const SizedBox(height: axisOffset),
              Container(
                width: marker,
                height: marker,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.transparent,
                  border: Border.all(color: color, width: 2),
                ),
              ),
              Expanded(
                child: last
                    ? const SizedBox.shrink()
                    : Container(width: 2, color: rail),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [RaftTimelineSm] as a lazy sliver for a scroll view: a Worker launch's
/// timeline can hold thousands of events, so only the visible items are
/// built and laid out.
class RaftTimelineSliver extends StatelessWidget {
  const RaftTimelineSliver({
    super.key,
    required this.count,
    required this.entryAt,
  });
  final int count;
  final RaftTimelineEntry Function(BuildContext context, int index) entryAt;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rail = t.colors['line-muted']!;
    return SliverList.builder(
      itemCount: count,
      itemBuilder: (context, i) => RaftTimelineSm._item(
        context,
        t,
        entryAt(context, i),
        rail,
        last: i == count - 1,
      ),
    );
  }
}

/// One part of a [RaftTimelineFacts] line: words, or a link (Web 1.45
/// "View message").
class RaftTimelineFact {
  const RaftTimelineFact(this.text) : onPressed = null, key = null;
  const RaftTimelineFact.link(this.text, {required this.onPressed, this.key});
  final String text;
  final VoidCallback? onPressed;
  final Key? key;
}

/// raft-ui `TimelineContent` as one line of facts joined with ` · `, in the
/// timeline's meta text; a link part is a muted [RaftTextLink].
class RaftTimelineFacts extends StatelessWidget {
  const RaftTimelineFacts({super.key, required this.parts});
  final List<RaftTimelineFact> parts;

  @override
  Widget build(BuildContext context) {
    final style = _metaStyle(RaftTokens.of(context));
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) RaftCssText(' · ', style: style),
          if (parts[i].onPressed case final onPressed?)
            RaftTextLink(
              key: parts[i].key,
              label: parts[i].text,
              variant: RaftTextLinkVariant.muted,
              typeStyle: style,
              onPressed: onPressed,
            )
          else
            RaftCssText(parts[i].text, style: style),
        ],
      ],
    );
  }
}

/// Clamped-to-one-line history text (`TimelineText`): when the text needs more
/// than a line it is clamped and a 12px chevron toggles the full text.
class RaftTimelineText extends StatefulWidget {
  const RaftTimelineText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;
  @override
  State<RaftTimelineText> createState() => _RaftTimelineTextState();
}

class _RaftTimelineTextState extends State<RaftTimelineText> {
  bool open = false;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final probe = TextPainter(
        text: TextSpan(text: widget.text, style: widget.style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: box.maxWidth);
      final long = probe.computeLineMetrics().length > 1;
      probe.dispose();
      final text = RaftCssText(
        widget.text,
        style: widget.style,
        maxLines: long && !open ? 1 : null,
        overflow: long && !open ? TextOverflow.ellipsis : TextOverflow.clip,
      );
      if (!long) return text;
      return RaftTapTarget(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => open = !open),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: text),
              const SizedBox(width: 4),
              RaftIcon(
                open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                size: 12,
                color: widget.style.color,
              ),
            ],
          ),
        ),
      );
    },
  );
}
