import 'package:flutter/material.dart';

import 'raft_underline.dart';
import 'design_primitives.dart';
import 'flex_shrink_row.dart';
import 'hover_card.dart';
import 'icons.dart';
import 'indicators.dart';
import 'localization.dart';
import 'recipe_surface.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'tooltip.dart';

@immutable
class RaftProfilePreviewFact {
  const RaftProfilePreviewFact(
    this.label,
    this.value, {
    this.capitalize = false,
  });
  final String label, value;

  final bool capitalize;
}

@immutable
class RaftProfilePreviewActivity {
  const RaftProfilePreviewActivity({
    required this.time,
    required this.activity,
    required this.text,
  });
  final String time, text;
  final RaftActivityTone activity;
}

@immutable
class RaftProfilePreviewStatus {
  const RaftProfilePreviewStatus({
    required this.activity,
    required this.text,
    this.external = false,
  });
  final RaftActivityTone activity;
  final String text;
  final bool external;
}

class RaftProfilePreviewCard extends StatelessWidget {
  const RaftProfilePreviewCard({
    super.key,
    required this.avatar,
    required this.name,
    this.subtitle,
    this.status,
    this.facts,
    this.description,
    this.notes = const [],
    this.activity = const [],
    this.onOpenActivity,
    this.avatarTopInset,
  });

  final double? avatarTopInset;

  final Widget avatar;
  final String name;

  final String? subtitle;
  final RaftProfilePreviewStatus? status;

  final List<RaftProfilePreviewFact>? facts;
  final String? description;

  final List<String> notes;

  final List<RaftProfilePreviewActivity> activity;
  final VoidCallback? onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final muted = t.colors['foreground-muted']!;
    TextStyle sans(double size, double line, Color color, [FontWeight? w]) =>
        raftCssText.merge(
          RaftTypography.body(
            t,
            size: size,
            line: line,
            color: color,
            weight: w ?? FontWeight.w400,
          ),
        );
    Widget line(
      String text,
      TextStyle style, {
      bool tooltip = false,
      int maxLines = 1,
    }) {
      final label = Text(
        text,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        softWrap: maxLines > 1,
        style: style,
      );
      return tooltip
          ? RaftTooltip(
              message: text,
              onlyWhenTruncated: true,
              excludeFromSemantics: true,
              child: label,
            )
          : label;
    }

    final hint = t.colors['foreground-hint']!;
    final nameStyle = t.scale(
      RaftTypeScale.headline,
      color: t.colors['foreground'],
    );
    final monoMeta = t.scale(RaftTypeScale.monoMeta, mono: true, color: muted);
    final statusStyle = t.scale(RaftTypeScale.callout, color: hint);
    final bodyStyle = t.scale(RaftTypeScale.callout, color: muted);
    final rule = t.colors['line-hairline']!;
    final factStyle = monoMeta;
    final factLabel = t.scale(RaftTypeScale.caption, color: hint);
    final factMinHeight = factLabel.height! * factLabel.fontSize!;
    final last =
        (description == null || description!.isEmpty) && activity.isEmpty;
    final header = Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, last ? 16 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: avatarTopInset ?? (facts == null ? 0 : 2),
            ),
            child: avatar,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status == null)
                  line(name, nameStyle)
                else
                  RaftFlexShrinkRow(
                    gap: 6,
                    truncating: true,
                    fixed: const {1},
                    children: [
                      line(name, nameStyle),
                      RaftStatusDot(
                        activity: status!.activity,
                        external: status!.external,
                        size: RaftStatusDotSize.sm,
                      ),
                      line(status!.text, statusStyle),
                    ],
                  ),
                if (subtitle != null) line(subtitle!, monoMeta),
                for (final note in notes)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: line(
                      note,
                      sans(12, 16, t.colors['foreground-hint']!),
                    ),
                  ),
                if (facts != null)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: rule)),
                    ),
                    child: Table(
                      key: const ValueKey('profile-preview-facts'),
                      columnWidths: const {
                        0: IntrinsicColumnWidth(),
                        1: FlexColumnWidth(),
                      },
                      children: [
                        for (final (i, fact) in facts!.indexed)
                          TableRow(
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  right: 12,
                                  top: i == 0 ? 0 : 4,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: factMinHeight,
                                  ),
                                  child: Text(fact.label, style: factLabel),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: factMinHeight,
                                  ),
                                  child: line(
                                    fact.capitalize && fact.value.isNotEmpty
                                        ? fact.value[0].toUpperCase() +
                                              fact.value.substring(1)
                                        : fact.value,
                                    factStyle,
                                    tooltip: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    final section = BorderSide(color: rule);
    return Column(
      key: const ValueKey('profile-preview-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        if (description != null && description!.isNotEmpty)
          Container(
            key: const ValueKey('profile-preview-description'),
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              activity.isEmpty ? 16 : 12,
            ),
            decoration: BoxDecoration(border: Border(top: section)),
            child: line(
              description!.replaceAll('\n', ' '),
              bodyStyle,
              tooltip: true,
              maxLines: 2,
            ),
          ),
        if (activity.isNotEmpty)
          Container(
            key: const ValueKey('profile-preview-activity'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(border: Border(top: section)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActivityHeading(onPressed: onOpenActivity),
                const SizedBox(height: 8),
                for (final (i, row) in activity.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
                    child: Row(
                      key: const ValueKey('profile-preview-activity-row'),
                      children: [
                        Text(row.time, style: monoMeta.copyWith(color: hint)),
                        const SizedBox(width: 8),
                        RaftStatusDot(
                          activity: row.activity,
                          size: RaftStatusDotSize.sm,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: line(row.text, monoMeta, tooltip: true),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ActivityHeading extends StatelessWidget {
  const _ActivityHeading({this.onPressed});
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final label = raftText(context, 'Recent activity');
    TextStyle style(bool hovered) => t.scale(
      RaftTypeScale.footnote,
      weight: FontWeight.w700,
      color: hovered
          ? t.colors['foreground-strong']!
          : t.colors['foreground-hint']!,
    );

    if (onPressed == null) {
      return Text(label, style: style(false));
    }
    return RaftInteractive(
      key: const ValueKey('profile-preview-open-activity'),
      semanticLabel: label,
      onPressed: () {
        RaftHoverCard.dismiss(context);
        onPressed!();
      },
      builder: (context, state) {
        final s = style(state.hovered || state.focusVisible);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RaftUnderlinedText(
              label,
              style: s,
              underline: state.hovered || state.focusVisible,
            ),
            const SizedBox(width: 2),
            RaftIcon(RaftGlyph.chevronRight, size: 14, color: s.color),
          ],
        );
      },
    );
  }
}
