import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_marks.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_review_store.dart';

// #406: the marks the framed page draws for the comments on it, as Web v1.45
// builds them (packages/web/src/apps/artifacts/artifactCommentMarks.ts
// `commentMarks`), and what the page says back about them (Porthole 0.23.0's
// `activated` and `anchored` reports, as the frame host sent them in headless
// Chromium, tool/artifact-porthole-host/check.mjs).

Map<String, Object?> _annotation(String quote, {String? css}) => {
  'type': 'annotation',
  'data': {
    'kind': css == null ? 'text' : 'element',
    'label': quote,
    'selectors': [
      {'type': 'TextQuoteSelector', 'exact': quote},
      if (css != null) {'type': 'CssSelector', 'value': css},
    ],
    'context': {
      'headings': ['Pricing'],
    },
  },
};

ArtifactComment _comment(
  String id, {
  String? path = 'report.html',
  Map<String, Object?>? anchor,
  String? replyTo,
  String? resolvedAt,
  bool deleted = false,
  String createdAt = '2026-12-01T00:00:00Z',
}) => ArtifactComment.fromJson({
  'id': id,
  'author': {'type': 'user', 'id': 'u1', 'name': 'Ada'},
  'body': [
    {'type': 'text', 'text': 'word'},
  ],
  'target': path == null
      ? {'scope': 'artifact'}
      : {'scope': 'file', 'path': path, 'anchor': anchor},
  'version': 3,
  'replyTo': replyTo,
  'createdAt': createdAt,
  'deletedAt': deleted ? createdAt : null,
  'resolvedAt': resolvedAt,
  'resolvedBy': resolvedAt == null
      ? null
      : {'type': 'user', 'id': 'u1', 'name': 'Ada'},
});

ArtifactReviewDraft _draft(
  String id, {
  String? path = 'report.html',
  Map<String, Object?>? anchor,
  String? replyTo,
}) => ArtifactReviewDraft.fromJson({
  'id': id,
  'version': 3,
  'replyTo': replyTo,
  'target': path == null
      ? {'scope': 'artifact'}
      : {'scope': 'file', 'path': path, 'anchor': anchor},
  'body': [
    {'type': 'text', 'text': 'later'},
  ],
});

List<ArtifactCommentMark> _marks(
  List<ArtifactComment> comments, {
  List<ArtifactReviewDraft> drafts = const [],
  String? path = 'report.html',
}) => artifactCommentMarks(
  threads: artifactCommentThreads(comments),
  drafts: drafts,
  path: path,
);

void main() {
  group('the marks a page is shown', () {
    test('a posted thread on the shown file is one mark counting its '
        'comments, the anchor as it was stored', () {
      final anchor = _annotation('First passage');
      final marks = _marks([
        _comment('c1', anchor: anchor),
        _comment('c2', anchor: anchor, replyTo: 'c1'),
      ]);
      expect(marks.map((mark) => mark.id), ['c1']);
      expect(marks.single.count, 2);
      expect(marks.single.draft, isFalse);
      expect(marks.single.toJson(), {
        'id': 'c1',
        'anchor': anchor['data'],
        'count': 2,
      });
    });

    test('a deleted comment is not counted, and a thread with nothing left '
        'is not marked', () {
      final anchor = _annotation('First passage');
      expect(
        _marks([
          _comment('c1', anchor: anchor),
          _comment('c2', anchor: anchor, replyTo: 'c1', deleted: true),
        ]).single.count,
        1,
      );
      expect(
        _marks([_comment('c1', anchor: anchor, deleted: true)]),
        isEmpty,
        reason: 'nothing of it is shown, so no bubble (Web `shownCount`)',
      );
    });

    test('a resolved thread is not marked, and a reopened one is again', () {
      final anchor = _annotation('First passage');
      expect(
        _marks([
          _comment('c1', anchor: anchor, resolvedAt: '2026-12-02T00:00:00Z'),
          _comment('c2', anchor: anchor, replyTo: 'c1'),
        ]),
        isEmpty,
      );
      expect(_marks([_comment('c1', anchor: anchor)]).map((m) => m.id), ['c1']);
    });

    test('only an annotation anchor on the file shown is marked', () {
      final anchor = _annotation('First passage');
      expect(
        _marks([
          _comment('whole-artifact', path: null),
          _comment('whole-file'),
          _comment('other-file', path: 'other.html', anchor: anchor),
          _comment(
            'lines',
            anchor: {
              'type': 'lines',
              'data': {'start': 2, 'end': 4},
            },
          ),
          _comment(
            'page',
            anchor: {
              'type': 'page',
              'data': {'name': 'chart'},
            },
          ),
          _comment('here', anchor: anchor),
        ]).map((mark) => mark.id),
        ['here'],
      );
    });

    test('no file is shown: nothing is marked', () {
      expect(
        _marks([_comment('c1', anchor: _annotation('x'))], path: null),
        isEmpty,
      );
    });

    test('a thread whose root is not loaded has no mark', () {
      expect(
        _marks([_comment('c2', anchor: _annotation('x'), replyTo: 'missing')]),
        isEmpty,
      );
    });

    test("the reader's own drafts are dashed marks with no count", () {
      final anchor = _annotation('Third passage');
      final marks = _marks([], drafts: [_draft('d1', anchor: anchor)]);
      expect(marks.single.toJson(), {
        'id': 'd1',
        'anchor': anchor['data'],
        'kind': 'draft',
      });
    });

    test('a reply draft, which is on the Artifact, is not marked', () {
      expect(
        _marks([], drafts: [_draft('d1', path: null, replyTo: 'c1')]),
        isEmpty,
      );
    });

    test('a count above what the page takes is capped, and the marks are '
        "capped at Porthole's limit", () {
      final anchor = _annotation('First passage');
      final many = [
        _comment('c1', anchor: anchor),
        for (var i = 0; i < 1200; i++)
          _comment('r$i', anchor: anchor, replyTo: 'c1'),
      ];
      expect(_marks(many).single.count, artifactMaxMarkCount);
      expect(
        _marks([
          for (var i = 0; i < 600; i++)
            _comment('c$i', anchor: _annotation('passage $i')),
        ]).length,
        artifactMaxPageMarks,
      );
    });
  });

  group('what the page says back', () {
    test('a mark clicked', () {
      final report = ArtifactMarkReport.parse({
        'type': 'activated',
        'id': 'c1',
        'rect': {'x': 220.3, 'y': 78.3, 'width': 32.3, 'height': 18},
      });
      expect(report, isA<ArtifactMarkActivated>());
      expect((report! as ArtifactMarkActivated).id, 'c1');
      expect((report as ArtifactMarkActivated).rect.left, 220.3);
    });

    test('where the marks are, and which passages are gone', () {
      final report = ArtifactMarkReport.parse({
        'type': 'anchored',
        'results': [
          {
            'id': 'c1',
            'state': 'attached',
            'rect': {'x': 8, 'y': 78, 'width': 206, 'height': 17},
          },
          {'id': 'c-gone', 'state': 'orphaned'},
        ],
        'scroll': {'x': 0, 'y': 0},
      });
      expect(report, isA<ArtifactMarkPlaces>());
      expect((report! as ArtifactMarkPlaces).found, {
        'c1': true,
        'c-gone': false,
      });
    });

    test('a report of a kind this build has no use for', () {
      expect(ArtifactMarkReport.parse({'type': 'selected'}), isNull);
      expect(ArtifactMarkReport.parse({'type': 'tracked', 'id': 'c1'}), isNull);
      expect(ArtifactMarkReport.parse({'type': 'activated'}), isNull);
    });
  });

  group('the places the page could not find', () {
    test('a passage that is gone is lost, one that is there is not', () {
      expect(
        artifactFrameLost(
          was: const {},
          markIds: const ['c1', 'c2'],
          found: const {'c1': true, 'c2': false},
        ),
        {'c2'},
      );
    });

    test(
      'a report that names only some marks leaves the rest as they were',
      () {
        // Porthole answers a `focus` with a report of that mark alone, then a
        // second one for the others: a partial report must not say a passage
        // is back.
        expect(
          artifactFrameLost(
            was: const {'c2'},
            markIds: const ['c1', 'c2'],
            found: const {'c1': true},
          ),
          {'c2'},
        );
      },
    );

    test('a mark no longer shown is forgotten (another file, resolved)', () {
      expect(
        artifactFrameLost(
          was: const {'c2'},
          markIds: const ['c1'],
          found: const {},
        ),
        isEmpty,
      );
    });

    test('a passage found again is no longer lost', () {
      expect(
        artifactFrameLost(
          was: const {'c2'},
          markIds: const ['c1', 'c2'],
          found: const {'c2': true},
        ),
        isEmpty,
      );
    });
  });
}
