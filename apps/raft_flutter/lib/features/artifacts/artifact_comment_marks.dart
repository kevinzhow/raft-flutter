// The comments a framed page draws as marks on itself, and what it says back (#406).
//
// Source: Raft v1.45.0-source.1, packages/web/src/apps/artifacts/
// artifactCommentMarks.ts (`commentMarks`, `shownCount`, `annotationOn`, MAX_MARKS),
// ArtifactCommentsContext.tsx (`marks`, `openThreadFromFrame`, `focusedMark`) and
// artifactAnchorStatus.ts (`useAnchorFound`). The page draws every mark itself
// (Porthole 0.23.0 `annotations.show`, P104/P107): a posted thread is its passage
// highlighted with a numbered bubble after it, the reader's own draft a dashed
// highlight with a hollow one, and `annotations.focus` scrolls to a mark and draws it
// active. Nothing here draws anything.
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../../data/resource_row_reconcile.dart' show rowDeepEquals;
import 'artifact_comment_models.dart';
import 'artifact_review_store.dart';

/// The most marks one `show` carries (Porthole `ANNOTATION_LIMITS.marks`).
const artifactMaxPageMarks = 500;

/// The largest count a mark may carry (`ANNOTATION_LIMITS.count`); the page draws
/// "99+" above 99 itself.
const artifactMaxMarkCount = 999;

/// One mark the page draws (Porthole's `AnnotationMark`).
@immutable
final class ArtifactCommentMark {
  const ArtifactCommentMark({
    required this.id,
    required this.anchor,
    this.count,
    this.draft = false,
  });

  /// The thread's root comment id, or the draft's.
  final String id;

  /// The page place as Raft stored it (`anchor.data` of an `annotation` anchor):
  /// given back to the page unchanged, as Web gives it.
  final Map<String, Object?> anchor;

  /// The thread's comments, for the bubble's number; null for a draft, which has none.
  final int? count;

  /// A draft of the reader's: a dashed highlight and a hollow bubble.
  final bool draft;

  Map<String, Object?> toJson() => {
    'id': id,
    'anchor': anchor,
    if (draft) 'kind': 'draft',
    if (count != null) 'count': count,
  };

  /// By value, so the page is only told again when what it draws would differ: the
  /// store hands out new comment objects on every refresh, so the anchors are read
  /// through ([rowDeepEquals]), not by identity.
  @override
  bool operator ==(Object other) =>
      other is ArtifactCommentMark &&
      other.id == id &&
      other.count == count &&
      other.draft == draft &&
      rowDeepEquals(other.anchor, anchor);

  @override
  int get hashCode => Object.hash(id, count, draft);
}

/// The page place of a comment or draft on [path], if it is one the page draws
/// (Web `annotationOn`); null for the whole Artifact, another file, a line or row
/// anchor, or a place the page named itself, which all stay in the list alone.
Map<String, Object?>? artifactPageAnchorData(
  ArtifactCommentPlace place,
  String? path,
) {
  if (path == null || place.path != path) return null;
  final anchor = place.anchor;
  if (anchor == null || anchor['type'] != 'annotation') return null;
  final data = anchor['data'];
  return data is Map ? Map<String, Object?>.from(data) : null;
}

/// The marks for the file shown (Web `commentMarks`): one per posted thread with a
/// page place there, carrying its comments' count, and one per draft of the reader's
/// there. A resolved thread is marked no more (#249), nor is a thread with nothing
/// left to read.
List<ArtifactCommentMark> artifactCommentMarks({
  required Iterable<ArtifactCommentThread> threads,
  required Iterable<ArtifactReviewDraft> drafts,
  required String? path,
}) {
  final marks = <ArtifactCommentMark>[];
  for (final thread in threads) {
    final root = thread.root;
    if (root == null || thread.resolved) continue;
    final anchor = artifactPageAnchorData(root.place, path);
    if (anchor == null) continue;
    final count = [root, ...thread.replies].where((row) => !row.deleted).length;
    if (count == 0) continue;
    marks.add(
      ArtifactCommentMark(
        id: thread.id,
        anchor: anchor,
        count: count < artifactMaxMarkCount ? count : artifactMaxMarkCount,
      ),
    );
  }
  for (final draft in drafts) {
    final anchor = artifactPageAnchorData(draft.place, path);
    if (anchor == null) continue;
    marks.add(ArtifactCommentMark(id: draft.id, anchor: anchor, draft: true));
  }
  return marks.length <= artifactMaxPageMarks
      ? marks
      : marks.sublist(0, artifactMaxPageMarks);
}

/// What the page said about the marks it was shown, checked here (the page's word:
/// a hint for where Raft puts its own UI, never a permission). A report of another
/// kind reads as null; the selection's own reports are read by
/// [ArtifactAnnotationReport] (#403).
sealed class ArtifactMarkReport {
  const ArtifactMarkReport();

  static ArtifactMarkReport? parse(Map<String, Object?> detail) =>
      switch (detail['type']) {
        'activated' => ArtifactMarkActivated._parse(detail),
        'anchored' => ArtifactMarkPlaces._parse(detail),
        _ => null,
      };
}

/// A mark's bubble was clicked in the page (Porthole `activated`).
final class ArtifactMarkActivated extends ArtifactMarkReport {
  const ArtifactMarkActivated({required this.id, required this.rect});

  static ArtifactMarkActivated? _parse(Map<String, Object?> detail) {
    final id = detail['id'], rect = _rect(detail['rect']);
    if (id is! String || id.isEmpty || rect == null) return null;
    return ArtifactMarkActivated(id: id, rect: rect);
  }

  final String id;

  /// The bubble's box in the frame's viewport, CSS px.
  final Rect rect;
}

/// Where the page found the marks it was shown (Porthole `anchored`): true where the
/// passage is there, false where it is gone (`orphaned`).
///
/// A report names only the marks it has something to say about: Porthole answers a
/// `focus` with that one mark alone and the rest in a second report, so what a report
/// leaves out keeps what it said before ([artifactFrameLost]).
final class ArtifactMarkPlaces extends ArtifactMarkReport {
  const ArtifactMarkPlaces(this.found);

  static ArtifactMarkPlaces? _parse(Map<String, Object?> detail) {
    final results = detail['results'];
    if (results is! List) return null;
    final found = <String, bool>{};
    for (final result in results) {
      if (result is! Map) continue;
      final id = result['id'], state = result['state'];
      if (id is! String || id.isEmpty) continue;
      if (state == 'attached') found[id] = true;
      if (state == 'orphaned') found[id] = false;
    }
    return ArtifactMarkPlaces(found);
  }

  final Map<String, bool> found;
}

/// The comments whose page place the page could not find, for the list's "position
/// not found" (Web `useAnchorFound`, #404): what [was] lost and is still shown, with
/// what this report said. A mark no longer shown (another file, a resolved thread) is
/// forgotten.
Set<String> artifactFrameLost({
  required Set<String> was,
  required Iterable<String> markIds,
  required Map<String, bool> found,
}) {
  final shown = markIds.toSet();
  return {
    for (final id in was)
      if (shown.contains(id) && found[id] != true) id,
    for (final MapEntry(key: id, value: here) in found.entries)
      if (!here && shown.contains(id)) id,
  };
}

Rect? _rect(Object? value) {
  if (value is! Map) return null;
  final x = value['x'], y = value['y'];
  final width = value['width'], height = value['height'];
  if (x is! num || y is! num || width is! num || height is! num) return null;
  return Rect.fromLTWH(
    x.toDouble(),
    y.toDouble(),
    width.toDouble(),
    height.toDouble(),
  );
}
