// Settled (#334): someone who may comment on an Artifact marked it done, no
// longer a draft under discussion; Working is everything else. The words and
// the tag.
//
// Source: packages/web/src/apps/artifacts/{artifactSettled.ts,
// ArtifactSettledParts.tsx} at v1.45.0 (8a89bcc6).
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_models.dart';
import 'artifact_text.dart';

/// Web `settleRefusal`: what a refused settle or unsettle says.
String artifactSettleRefusal(String? code) => code == 'FORBIDDEN'
    ? 'Only people who can comment on it can settle or unsettle it.'
    : "Couldn't change whether it's settled. Try again.";

/// Web `artifactAuthorText`'s name, for the one line that needs it: the
/// reader's own as "You", anyone else by the name they are shown under.
String artifactSettledBy(
  BuildContext context,
  ArtifactActor by,
  String? readerId,
) => by.type == 'user' && by.id != null && by.id == readerId && by.gone == null
    ? raftText(context, 'You')
    : artifactActorName(context, by);

/// Web `shortDateTime`: "Nov 20, 9:30 AM" in the reader's locale. Web asks
/// for a short month, the day, and a two-digit time, leaving the clock to the
/// locale; `add_jm` makes the same choice, as this app's other date lines do.
String _settledTime(BuildContext context, DateTime? at) => at == null
    ? ''
    : DateFormat.MMMd(Localizations.maybeLocaleOf(context)?.toLanguageTag())
          .add_jm()
          .format(at.toLocal());

/// Web `artifactSettledLine`: who settled it, when and at which version, in
/// words. The tag's own words say it, and so would the details' Status.
String artifactSettledLine(
  BuildContext context,
  ArtifactSettled settled,
  String? readerId,
) => raftFormat(context, '{name} settled it on {time} (v{version})', {
  'name': artifactSettledBy(context, settled.by, readerId),
  'time': _settledTime(context, settled.at),
  'version': settled.version,
});

/// Web `artifacts.settled.reopened`: a settled Artifact that a new version
/// took back to Working, and the settle that version ended. The details'
/// Status says it where there is no settle to report.
String artifactReopenedLine(
  BuildContext context,
  ArtifactReopened reopened,
  String? readerId,
) => raftFormat(
  context,
  'Working again since v{version}, a new version since it was settled. Before that, {was}.',
  {
    'version': reopened.version,
    'was': artifactSettledLine(context, reopened.was, readerId),
  },
);

/// Web `ArtifactSettledTag`: one small tag, the same on every surface —
/// beside the version in the viewer's head, on a chat card, on a dashboard
/// row. Soft success, so it reads as done and stays quieter than the one
/// "something is new for you" sticker. Its words say who settled it, when and
/// at which version: a tooltip for the eye, and the tag's own name for a
/// screen reader, so no settled row grows a tab stop of its own.
class ArtifactSettledTag extends StatelessWidget {
  const ArtifactSettledTag({super.key, required this.settled, this.readerId});

  final ArtifactSettled settled;

  /// Who is reading, for naming their own settle "You".
  final String? readerId;

  @override
  Widget build(BuildContext context) {
    final line = artifactSettledLine(context, settled, readerId);
    final label = raftText(context, 'Settled');
    return RaftTooltip(
      message: line,
      // Web's tag reads as "Settled: who, when, which version": the word is
      // the name's beginning, not a second reading after it (its detail is
      // `sr-only`). So the tag is named once and its own parts are not read.
      child: Semantics(
        key: const ValueKey('artifact-settled-tag'),
        label: '$label${raftFormat(context, ': {line}', {'line': line})}',
        child: ExcludeSemantics(
          child: RaftBadge(
            label: label,
            glyph: RaftGlyph.check,
            appearance: RaftBadgeRecipeAppearance.soft,
            variant: RaftBadgeRecipeVariant.success,
          ),
        ),
      ),
    );
  }
}

/// The tag where [card] is settled, nothing where it is Working or says
/// nothing of Settled at all.
Widget? artifactSettledTag(
  BuildContext context,
  ArtifactCard card, {
  String? readerId,
}) {
  final settled = card.settlement?.settled;
  return settled == null
      ? null
      : ArtifactSettledTag(settled: settled, readerId: readerId);
}
