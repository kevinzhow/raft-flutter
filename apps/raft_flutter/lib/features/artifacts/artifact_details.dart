// The Artifact's Details (#334): what the viewer's head cannot hold — its
// Status, and the sections that follow it — on a surface of its own. A
// bottom sheet below 768 and a dialog card from 768, in one route, so crossing
// the breakpoint keeps it open and where it was scrolled to.
//
// Web draws the same sections in a 320px popover under the head's title
// (`ArtifactDetailsTitle`'s `PanelTitleTrigger`), which raft_ui has no part
// for. The sections, their order and their words are Web's; the placement is
// this app's, for a phone.
//
// Source: packages/web/src/apps/artifacts/{ArtifactDetailsTitle.tsx,
// ArtifactSettledParts.tsx} at v1.45.0 (8a89bcc6).
import 'package:flutter/foundation.dart' show ValueListenable, immutable;
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_backlinks.dart';
import 'artifact_models.dart';
import 'artifact_presence.dart';
import 'artifact_recent.dart';
import 'artifact_settled.dart';

/// One section of the Details: its heading (null for a lone row) and its
/// body. Web `ArtifactDetailsTitle`'s `sections`.
@immutable
class ArtifactDetailsSection {
  const ArtifactDetailsSection({
    required this.id,
    this.title,
    required this.body,
  });

  /// The section's identity, and its key on the surface
  /// (`artifact-details-<id>`).
  final String id;
  final String? title;
  final Widget body;
}

/// The sections in a column, a rule above every one but the first (Web's
/// `{index > 0 ? <Separator /> : null}`), each heading an eyebrow.
class ArtifactDetailsSections extends StatelessWidget {
  const ArtifactDetailsSections({super.key, required this.sections});

  final List<ArtifactDetailsSection> sections;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, section) in sections.indexed)
        // A detail panel's own section owns the panel's insets; here the
        // dialog card pads the body already, so the rule and the rhythm are
        // all that is wanted: Web's `gap-2.5` between sections and `gap-1.5`
        // inside one, over its hairline `Separator`.
        RaftPanelSection(
          key: ValueKey('artifact-details-${section.id}'),
          topBorder: index > 0,
          hairline: true,
          horizontal: 0,
          vertical: RaftSpace.x2_5,
          gap: RaftSpace.x1_5,
          children: [
            if (section.title case final title?) RaftSectionEyebrow(title),
            section.body,
          ],
        ),
    ],
  );
}

/// Everything the open Details shows, in one value.
///
/// Web hands the whole viewer down through the surface context, and its
/// popover re-renders with it. This surface is a route of its own, so the
/// viewer pushes this to it instead ([artifactDetailsRoute]'s `details`): one
/// value for the whole surface, so a version that lands while it is open
/// changes every section at once.
@immutable
class ArtifactDetails {
  const ArtifactDetails({
    this.status,
    this.presence,
    this.backlinks,
    this.recent,
  });

  /// Null where the card says nothing of Settled at all: then there is no
  /// Status section (Web `settledShown`).
  final ArtifactStatus? status;

  /// What links to the Artifact. Null while the read is out, where it failed
  /// or was refused, where nothing links it, and where the reader's own
  /// channel list can name none of the discussions: in every one of those the
  /// section is absent (R2, Web `backlinksShown`).
  final ArtifactBacklinksShown? backlinks;

  /// Who is here now and who has read it. Null while the read is out, where
  /// it failed or was refused, and where the reader is alone: in every one of
  /// those the section is absent, with no heading of its own (R2, R4).
  final ArtifactPresenceModel? presence;

  /// The Artifacts opened lately beside this conversation, the one in front
  /// among them. Null with fewer than two entries and where the viewer is not
  /// beside a conversation: in both the section is absent (R5).
  final ArtifactRecentShown? recent;
}

/// What the Details' Status shows: the Artifact's Settled state, and the
/// settle this reader may start on it.
@immutable
class ArtifactStatus {
  const ArtifactStatus({
    required this.settlement,
    this.onToggle,
    this.busy = false,
    this.readerId,
  });

  final ArtifactSettlement settlement;

  /// Settle it, or take it back to Working. Null for a reader who may not
  /// comment on it: then the pill is a plain label and presses nothing.
  final VoidCallback? onToggle;

  /// A settle is in flight: the pill is disabled, so a second press starts
  /// nothing (Web `ArtifactSettle.busy`).
  final bool busy;

  /// Who is reading, for naming their own settle "You".
  final String? readerId;
}

/// Web `ArtifactStatusSection`: one status pill — Working, or Settled in
/// success green — and under it who settled it, or the note that a new
/// version took it back to Working, or nothing at all.
///
/// Web's pill swaps its words to the action while it is hovered or focused.
/// Nothing hovers on the surface this is drawn for, so the pill keeps the
/// status as its words; the action is its tooltip and the name a screen
/// reader reads, which is the name Web's pill has too (its status words are
/// `aria-hidden`). ⋯ still names the action in words at every width.
class ArtifactStatusSection extends StatelessWidget {
  const ArtifactStatusSection({super.key, required this.status});

  final ArtifactStatus status;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final settled = status.settlement.settled;
    // Zero filler copy: Working with nothing to report says nothing.
    final reopened = settled == null ? status.settlement.reopened : null;
    final line = settled != null
        ? artifactSettledLine(context, settled, status.readerId)
        : reopened != null
        ? artifactReopenedLine(context, reopened, status.readerId)
        : null;
    final action = raftText(context, settled == null ? 'Settle' : 'Unsettle');
    final pill = RaftBadge(
      key: status.onToggle == null
          ? null
          : const ValueKey('artifact-details-settle'),
      label: raftText(context, settled == null ? 'Working' : 'Settled'),
      glyph: settled == null ? RaftGlyph.circleDashed : RaftGlyph.check,
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: settled == null
          ? RaftBadgeRecipeVariant.default_
          : RaftBadgeRecipeVariant.success,
      onPressed: status.onToggle,
      disabled: status.busy,
      semanticLabel: status.onToggle == null ? null : action,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x1_5,
      children: [
        if (status.onToggle == null)
          pill
        else
          RaftTooltip(message: action, child: pill),
        if (line != null)
          // `text-caption text-foreground-muted`.
          Text(
            line,
            key: reopened == null
                ? null
                : const ValueKey('artifact-details-reopened'),
            style: t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted),
          ),
      ],
    );
  }
}

/// The Details' route over the viewer: a sheet below 768, a dialog card from
/// 768. Esc, Back, the scrim, a drag down and the × all close it, from the
/// route, and closing it leaves the viewer behind it as it was.
///
/// The route, not a `show…` future, because the host has to keep it
/// ([raftFormRoute] is "for hosts that keep it"): the sections press the
/// host's state, so a surface that outlived the host would press a disposed
/// one. The host pushes it and takes it away with itself.
///
/// [sections] is asked for the sections every time [details] changes, with
/// the surface's own context: the bodies are inside the sheet's
/// [RaftFormFrame] and some read it.
RaftPresentedRoute<void> artifactDetailsRoute(
  BuildContext context, {
  required ValueListenable<ArtifactDetails> details,
  required List<ArtifactDetailsSection> Function(BuildContext, ArtifactDetails)
  sections,
}) {
  final title = raftText(context, 'Details');
  return raftFormRoute<void>(
    context,
    label: title,
    // Nothing on it is typed into, so there is nothing to discard.
    guardUnsaved: false,
    dialogMaxWidth: 420,
    builder: (context) => RaftDialog.card(
      title: title,
      onClose: () => Navigator.of(context).pop(),
      child: ValueListenableBuilder(
        valueListenable: details,
        builder: (context, details, _) =>
            ArtifactDetailsSections(sections: sections(context, details)),
      ),
    ),
  );
}
