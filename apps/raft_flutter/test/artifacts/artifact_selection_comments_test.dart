import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_selection_comments.dart';

/// Porthole 0.23.0's `selected` report for a settled text selection, as the frame host sent it
/// in headless Chromium (tool/artifact-porthole-host/check.mjs, 2026-12-13).
const selectedText = {
  'type': 'selected',
  'anchor': {
    'kind': 'text',
    'selectors': [
      {
        'type': 'TextQuoteSelector',
        'exact': 'Plain words to select',
        'prefix': 'AAAAAAAAAAAAAAOur roadmapPricing',
      },
      {'type': 'TextPositionSelector', 'start': 73, 'end': 94},
      {'type': 'CssSelector', 'value': '#plain'},
    ],
    'label': 'Plain words to select',
    'context': {
      'headings': ['Pricing'],
    },
  },
  'rect': {'x': 8, 'y': 134.8125, 'width': 132.875, 'height': 17},
  'lastLineDocumentRect': {
    'x': 8,
    'y': 134.8125,
    'width': 132.875,
    'height': 17,
  },
  'scroll': {'x': 0, 'y': 0},
  'place': {
    'scroll': {'x': 0, 'y': 0},
  },
};

const pickedBlock = {
  'type': 'selected',
  'anchor': {
    'kind': 'element',
    'selectors': [
      {'type': 'CssSelector', 'value': 'main > h2:nth-of-type(2)'},
    ],
    'label': 'h2#plans Plans',
    'context': {
      'headings': ['Pricing', 'Plans'],
      'region': 'Main',
    },
  },
  'rect': {'x': 20, 'y': 300, 'width': 400, 'height': 30},
  'pointDocument': {'x': 40, 'y': 310},
  'scroll': {'x': 0, 'y': 0},
  'place': {
    'page': './pricing.html',
    'hash': '#plans',
    'scroll': {'x': 0, 'y': 0},
  },
};

ArtifactSelectedReport selected(Map<String, Object?> detail) =>
    ArtifactAnnotationReport.parse(detail)! as ArtifactSelectedReport;

void main() {
  group('the stored anchor is Web storedAnchor\'s shape', () {
    test('a text selection: kind, label, selectors, context', () {
      final report = selected(selectedText);
      // Web artifactReviewShapes.ts storedAnchor: the same fields, copied; the scroll, the boxes
      // and the place are not part of the anchor.
      expect(report.commentAnchor, {
        'type': 'annotation',
        'data': {
          'kind': 'text',
          'label': 'Plain words to select',
          'selectors': [
            {
              'type': 'TextQuoteSelector',
              'exact': 'Plain words to select',
              'prefix': 'AAAAAAAAAAAAAAOur roadmapPricing',
            },
            {'type': 'TextPositionSelector', 'start': 73, 'end': 94},
            {'type': 'CssSelector', 'value': '#plain'},
          ],
          'context': {
            'headings': ['Pricing'],
          },
        },
      });
      expect(report.rect.left, 8);
      expect(report.rect.bottom, 151.8125);
      expect(report.place, isNull, reason: 'a scroll alone is no place');
      expect(report.element, isFalse);
    });

    test('a picked block keeps its section and its page place', () {
      final report = selected(pickedBlock);
      expect(report.element, isTrue);
      expect(report.textKey, isNull);
      expect((report.anchor['context']! as Map)['region'], 'Main');
      expect(report.place, {'page': './pricing.html', 'hash': '#plans'});
    });

    test('a report not in Porthole\'s shape is dropped', () {
      for (final anchor in [
        {'kind': 'text', 'selectors': [], 'label': 3},
        {'kind': 'note', 'selectors': [], 'label': 'x'},
        {
          'kind': 'text',
          'selectors': [
            {'type': 'XPathSelector', 'value': '/html'},
          ],
          'label': 'x',
        },
      ]) {
        expect(
          ArtifactAnnotationReport.parse({...selectedText, 'anchor': anchor}),
          isNull,
        );
      }
      expect(
        ArtifactAnnotationReport.parse({'type': 'anchored', 'results': []}),
        isNull,
        reason: 'marks are #406\'s',
      );
    });

    test('a place keeps only Porthole\'s page and hash', () {
      expect(
        keptArtifactCommentPlace({
          'page': './a b.html',
          'hash': '#ok',
          'scroll': {'x': 0, 'y': 0},
        }),
        {'hash': '#ok'},
      );
      expect(keptArtifactCommentPlace({'page': 'report.html'}), isNull);
      expect(keptArtifactCommentPlace({'hash': '#'}), isNull);
    });
  });

  test('the comment lands on the file its page names, else on none', () {
    const files = [
      ArtifactFile(path: 'index.html', kind: ArtifactKind.html, entry: true),
      ArtifactFile(path: 'pricing.html', kind: ArtifactKind.html),
      ArtifactFile(path: 'notes.md', kind: ArtifactKind.markdown),
    ];
    String? path(String page) => artifactPlacedFilePath(files, {'page': page});
    expect(path('./'), 'index.html');
    expect(path('./pricing.html'), 'pricing.html');
    expect(path('./pricing'), 'pricing.html');
    expect(path('./notes.md.html'), 'notes.md');
    expect(path('./missing.html'), isNull);
    expect(artifactPlacedFilePath(files, null), isNull);
  });

  test('what the strip and the box say the comment is on', () {
    final text = selected(selectedText).anchor;
    expect(artifactSelectionQuote(text), 'Plain words to select');
    expect(artifactSelectionPlace(text), '“Plain words to select”');
    final block = selected(pickedBlock).anchor;
    expect(artifactSelectionQuote(block), 'h2#plans Plans');
    expect(artifactSelectionPlace(block), 'h2#plans Plans');
    expect(
      artifactSelectionQuote({
        'kind': 'text',
        'label': '',
        'selectors': [
          {'type': 'TextQuoteSelector', 'exact': '  two\n\nlines '},
        ],
      }),
      'two lines',
    );
  });

  group('what the frame is asked for (Web askFor)', () {
    ArtifactAnnotateMode? ask({
      bool canComment = true,
      ArtifactKind kind = ArtifactKind.html,
      bool touch = false,
      ArtifactCommentMode mode = ArtifactCommentMode.browsing,
      bool writing = false,
    }) => ArtifactSelectionComments.ask(
      canComment: canComment,
      kind: kind,
      touch: touch,
      mode: mode,
      writing: writing,
    );

    test('a reader who can\'t comment is asked for nothing', () {
      expect(ask(canComment: false), isNull);
      expect(ask(kind: ArtifactKind.text), isNull);
    });
    test('text everywhere outside comment mode, and in Markdown and PDF', () {
      expect(ask(), ArtifactAnnotateMode.textOnly);
      for (final kind in [ArtifactKind.markdown, ArtifactKind.pdf]) {
        expect(
          ask(kind: kind, mode: ArtifactCommentMode.commenting),
          ArtifactAnnotateMode.textOnly,
        );
      }
    });
    test('touch never picks blocks', () {
      expect(
        ask(touch: true, mode: ArtifactCommentMode.commenting),
        ArtifactAnnotateMode.textOnly,
      );
    });
    test('comment mode on HTML with a pointer picks a block, none while '
        'the box is open', () {
      expect(
        ask(mode: ArtifactCommentMode.commenting),
        ArtifactAnnotateMode.pick,
      );
      expect(ask(mode: ArtifactCommentMode.commenting, writing: true), isNull);
    });
  });

  group('the selection (Web onAnnotation)', () {
    late ArtifactSelectionComments comments;
    late int taken;
    const frame = 'f1';

    setUp(() {
      taken = 0;
      comments = ArtifactSelectionComments(takePageSelection: () => taken++);
    });
    tearDown(() => comments.dispose());

    void report(Map<String, Object?> detail, {bool canComment = true}) =>
        comments.report(
          ArtifactAnnotationReport.parse(detail)!,
          frame: frame,
          canComment: canComment,
        );

    test('a settled selection offers Comment; Comment opens the box', () {
      report(selectedText);
      expect(comments.selectionIn(frame)?.writing, isFalse);
      comments.commentNow();
      expect(comments.selectionIn(frame)?.writing, isTrue);
      expect(comments.selectionIn('f2'), isNull, reason: 'another frame');
    });

    test('a reader who can\'t comment gets nothing', () {
      report(selectedText, canComment: false);
      expect(comments.selectionIn(frame), isNull);
    });

    test('the selection cleared in the page goes; an open box stays', () {
      report(selectedText);
      report({'type': 'unselected'});
      expect(comments.selectionIn(frame), isNull);
      report(selectedText);
      comments.commentNow();
      report({'type': 'unselected'});
      expect(comments.selectionIn(frame)?.writing, isTrue);
    });

    test('a picked block opens the box at once and ends the pick', () {
      comments.enterCommenting();
      report(pickedBlock);
      expect(comments.selectionIn(frame)?.writing, isTrue);
      expect(
        comments.annotating(
          canComment: true,
          kind: ArtifactKind.html,
          touch: false,
          frame: frame,
        ),
        isNull,
      );
    });

    test('a new selection moves an empty box, never one with words', () {
      report(selectedText);
      comments.commentNow();
      final first = comments.selectionIn(frame)!.key;
      comments.composerHasOwnText = true;
      report({
        ...selectedText,
        'anchor': {
          ...selectedText['anchor']! as Map<String, Object?>,
          'label': 'other',
        },
      });
      expect(comments.selectionIn(frame)!.key, first);
      comments.composerHasOwnText = false;
      report(pickedBlock);
      expect(comments.selectionIn(frame)!.key, first, reason: 'no pick');
    });

    test('sent or dropped: the box goes, and the page\'s selection too', () {
      report(selectedText);
      comments.commentNow();
      comments.commentSent();
      expect(comments.selectionIn(frame), isNull);
      expect(taken, 1);
      report(selectedText);
      expect(
        comments.selectionIn(frame),
        isNotNull,
        reason: 'once taken away, the same words may be selected again',
      );
    });

    test('Escape: a selection goes and the same words don\'t come back, then '
        'comment mode ends; an open box keeps it', () {
      comments.enterCommenting();
      report(selectedText);
      expect(comments.handleEscape(), isTrue);
      expect(comments.selectionIn(frame), isNull);
      expect(taken, 0, reason: 'the page keeps its own selection');
      report(selectedText);
      expect(comments.selectionIn(frame), isNull, reason: 'already used');
      expect(comments.mode, ArtifactCommentMode.commenting);
      expect(comments.handleEscape(), isTrue);
      expect(comments.mode, ArtifactCommentMode.browsing);
      expect(comments.handleEscape(), isFalse);

      report({'type': 'unselected'});
      report(selectedText);
      comments.commentNow();
      expect(comments.handleEscape(), isFalse);
      report({'type': 'cancelled'});
      expect(comments.selectionIn(frame)?.writing, isTrue);
    });

    test('comment mode off drops the selection', () {
      comments.enterCommenting();
      report(pickedBlock);
      comments.done();
      expect(comments.selectionIn(frame), isNull);
      expect(comments.mode, ArtifactCommentMode.browsing);
    });
  });
}
