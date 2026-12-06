// The Artifacts home's section heads and settled strip (Web v1.45 #362,
// packages/web/src/apps/artifacts/ArtifactHomeGroupHeads.tsx).
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../icu_message.dart';
import 'artifact_home_groups.dart';

/// The status filter's words (`artifacts.dashboard.status.*`).
String artifactHomeStatusLabel(
  BuildContext context,
  ArtifactHomeStatus status,
) => switch (status) {
  ArtifactHomeStatus.unsettled => raftText(context, 'Unsettled'),
  ArtifactHomeStatus.all => raftText(context, 'All'),
  ArtifactHomeStatus.settled => raftText(context, 'Settled'),
};

/// A date group's heading: a named one, or the weekday and short date in the
/// reader's language (Web: `weekday: short, month: short, day: numeric`).
String artifactHomeGroupLabel(
  BuildContext context,
  ArtifactHomeGroupName name,
) => switch (name) {
  ArtifactHomeNamedGroup.today => raftText(context, 'Today'),
  ArtifactHomeNamedGroup.yesterday => raftText(context, 'Yesterday'),
  ArtifactHomeNamedGroup.thisWeek => raftText(context, 'This week'),
  ArtifactHomeNamedGroup.lastWeek => raftText(context, 'Last week'),
  ArtifactHomeNamedGroup.earlier => raftText(context, 'Earlier'),
  ArtifactHomeWeekday(:final day) => _weekday(context, day),
};

String _weekday(BuildContext context, DateTime day) {
  final tag = Localizations.maybeLocaleOf(context)?.toLanguageTag() ?? 'en';
  final locale = DateFormat.localeExists(tag)
      ? tag
      : DateFormat.localeExists(tag.split('-').first)
      ? tag.split('-').first
      : 'en';
  try {
    return DateFormat.MMMEd(locale).format(day);
  } on Object {
    // The locale's date symbols aren't loaded yet.
    return DateFormat.MMMEd('en').format(day);
  }
}

TextStyle _headStyle(RaftTokens t, {Color? color}) => t.scale(
  RaftTypeScale.footnote,
  weight: FontWeight.w700,
  color: color ?? t.ui.foregroundHint,
);

const _headPadding = EdgeInsetsDirectional.only(
  start: RaftArtifactCollectionLayout.columnMargin,
  end: RaftArtifactCollectionLayout.columnMargin,
  top: RaftSpace.x3,
);

/// "For you", its count and a chevron: pressing it folds the section.
class ArtifactForYouHead extends StatelessWidget {
  const ArtifactForYouHead({
    super.key,
    required this.count,
    required this.open,
    required this.onToggle,
  });

  final int count;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final label = raftText(context, 'For you');
    return Padding(
      padding: _headPadding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          header: true,
          expanded: open,
          child: RaftInteractive(
            key: const Key('artifacts-group-foryou'),
            semanticLabel: label,
            onPressed: onToggle,
            builder: (context, state) {
              final color = state.hovered ? t.ui.foreground : null;
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: RaftSpace.x6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: RaftSpace.x1_5,
                  children: [
                    Flexible(
                      child: Text(label, style: _headStyle(t, color: color)),
                    ),
                    RaftBadge(
                      label: count > 99 ? '99+' : '$count',
                      variant: RaftBadgeRecipeVariant.accent,
                    ),
                    RaftIcon(
                      open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                      size: 14,
                      color: color ?? t.ui.foregroundHint,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A date group's heading.
class ArtifactDateGroupHead extends StatelessWidget {
  const ArtifactDateGroupHead({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _headPadding,
    child: Semantics(
      header: true,
      child: Text(label, style: _headStyle(RaftTokens.of(context))),
    ),
  );
}

/// Web's `<action>` tag in the strip's message.
final _actionTag = RegExp('</?action>');

/// "N settled hidden · Show" under Unsettled, "N settled shown dimmed · Hide"
/// under All; nothing under Settled or with none to tell.
class ArtifactSettledStrip extends StatelessWidget {
  const ArtifactSettledStrip({
    super.key,
    required this.groups,
    required this.onStatus,
  });

  final ArtifactHomeGroups groups;
  final ValueChanged<ArtifactHomeStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final (source, count, next) = switch (groups.status) {
      ArtifactHomeStatus.unsettled when groups.hiddenSettled > 0 => (
        '{count, number} settled hidden · <action>Show</action>',
        groups.hiddenSettled,
        ArtifactHomeStatus.all,
      ),
      ArtifactHomeStatus.all when groups.dimmedSettled > 0 => (
        '{count, number} settled shown dimmed · <action>Hide</action>',
        groups.dimmedSettled,
        ArtifactHomeStatus.unsettled,
      ),
      _ => (null, 0, ArtifactHomeStatus.all),
    };
    if (source == null) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final style = t.scale(RaftTypeScale.caption, color: t.ui.foregroundHint);
    return Padding(
      key: const Key('artifacts-settled-strip'),
      padding: const EdgeInsetsDirectional.only(
        start: RaftArtifactCollectionLayout.columnMargin,
        end: RaftArtifactCollectionLayout.columnMargin,
        top: RaftSpace.x2,
      ),
      child: Text.rich(
        TextSpan(
          children: [
            // `{count, number}` and the `<action>` tag of Web's message.
            for (final (index, part) in icuText(context, source, {
              'count': count,
            }).split(_actionTag).indexed)
              if (index == 1)
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: RaftTextLink(
                    key: const Key('artifacts-settled-strip-action'),
                    label: part,
                    variant: RaftTextLinkVariant.strong,
                    scale: RaftTypeScale.caption,
                    onPressed: () => onStatus(next),
                  ),
                )
              else
                TextSpan(text: part),
          ],
        ),
        style: style,
      ),
    );
  }
}
