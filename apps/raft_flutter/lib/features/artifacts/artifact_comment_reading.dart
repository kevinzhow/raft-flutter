// What in the comment list is new to the reader (Web v1.45
// useArtifactCommentReading.ts and the read mark of
// artifactCommentListOrder.ts).
import 'artifact_comment_models.dart';
import 'artifact_models.dart';

/// Where the reader had read the comments to: a comment by someone else
/// written after [through], or at or after [from], is new. [through] is the
/// newest comment loaded when the list was last looked at (the first load,
/// then each time the list closes); [from] the oldest comment that was new
/// to the reader when they opened the Artifact.
typedef ArtifactCommentReadMark = ({String through, String? from});

/// What was new before this open moved the read position (Web
/// `openerUnseen`): the viewer data's `unseenAtOpen`; from a server that
/// doesn't say it, the opener's card's `unseen`, or the comment the viewer was
/// opened on. The card wins where it says more is new.
ArtifactUnseen? artifactOpenerUnseen({
  required ({ArtifactUnseen? unseen})? atOpen,
  ArtifactUnseen? card,
  String? openedOn,
}) {
  // An outsider keeps no read position: nothing was new.
  if (atOpen case (unseen: null)) return null;
  final seed =
      card ??
      (openedOn == null
          ? null
          : ArtifactUnseen(newComments: 1, firstNewComment: openedOn));
  final said = atOpen?.unseen;
  if (said == null) return seed;
  return seed != null && seed.newComments > said.newComments ? seed : said;
}

String _newest(Iterable<ArtifactComment> comments) => comments.fold(
  '',
  (last, comment) =>
      comment.createdAt.compareTo(last) > 0 ? comment.createdAt : last,
);

bool _own(ArtifactComment comment, ArtifactViewerActor? viewer) =>
    viewer != null &&
    comment.author.type == viewer.type &&
    comment.author.id == viewer.id;

/// The mark once the comments first loaded (`readMarkAtLoad`): all of them
/// read, but what was new before the open, from its first new comment, else
/// from the newest `newComments` comments by others.
ArtifactCommentReadMark artifactReadMarkAtLoad(
  Iterable<ArtifactComment> comments,
  ArtifactViewerActor? viewer,
  ArtifactUnseen? opener,
) {
  final through = _newest(comments);
  if (opener == null || opener.newComments <= 0) {
    return (through: through, from: null);
  }
  final first = comments
      .where((comment) => comment.id == opener.firstNewComment)
      .firstOrNull;
  if (first != null) return (through: through, from: first.createdAt);
  final others = [
    for (final comment in comments)
      if (!comment.deleted && !_own(comment, viewer)) comment.createdAt,
  ]..sort((a, b) => b.compareTo(a));
  return (
    through: through,
    from: others.isEmpty
        ? null
        : others[(opener.newComments < others.length
                  ? opener.newComments
                  : others.length) -
              1],
  );
}

/// The mark once the list was looked at, when it closes: everything loaded
/// is read.
ArtifactCommentReadMark artifactReadMarkAfterLook(
  Iterable<ArtifactComment> comments,
) => (through: _newest(comments), from: null);

/// Whether [comment] is new to the reader: by someone else, not deleted, and
/// past [mark].
bool artifactCommentIsNew(
  ArtifactComment comment,
  ArtifactCommentReadMark? mark,
  ArtifactViewerActor? viewer,
) {
  if (mark == null || comment.deleted || _own(comment, viewer)) return false;
  return comment.createdAt.compareTo(mark.through) > 0 ||
      (mark.from != null && comment.createdAt.compareTo(mark.from!) >= 0);
}
