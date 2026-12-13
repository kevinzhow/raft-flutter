// #404: the comment list says where each comment points, as Web v1.45's list
// does (ArtifactCommentThreadCard `AnchorMeta`, artifactAnchorSection.ts,
// artifactAnchorStatus.ts). Fixtures are the server's comment JSON.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_comments_panel.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

const _artifact = '/artifacts/$artifactId';

/// A line's words as a screen reader hears them, without the isolates.
Finder _spoken(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.label?.replaceAll(RegExp('[\u2068\u2069]'), '') == text,
);

final _lostPin = find.byWidgetPredicate(
  (widget) => widget is RaftIcon && widget.glyph == RaftGlyph.mapPinOff,
);

var _clock = 0;

Map<String, Object?> _comment(
  String id, {
  Map<String, Object?>? target,
  Map<String, Object?>? place,
}) => {
  'id': id,
  'createdAt': '2026-11-19T03:00:${(_clock++).toString().padLeft(2, '0')}Z',
  'resolvedAt': null,
  'resolvedBy': null,
  'deletedAt': null,
  'editedAt': null,
  'author': artifactActor(),
  'body': [
    {'type': 'text', 'text': 'Note $id'},
  ],
  'target': target ?? {'scope': 'artifact'},
  'place': ?place,
  'version': 1,
  'replyTo': null,
};

Map<String, Object?> _on(String path, [Map<String, Object?>? anchor]) => {
  'scope': 'file',
  'path': path,
  'anchor': anchor,
};

Map<String, Object?> _lines(int start, int end, [String? quote]) => {
  'type': 'lines',
  'data': {'start': start, 'end': end, 'quote': ?quote},
};

/// What the anchor and page lines read, in list order, without the
/// isolates around the page's own words.
List<String> _lineTexts(
  WidgetTester tester, {
  String key = 'artifact-comment-anchor',
}) => [
  for (final line in find.byKey(ValueKey(key)).evaluate())
    tester
        .widget<Text>(
          find.descendant(
            of: find.byWidget(line.widget),
            matching: find.byType(Text),
          ),
        )
        .textSpan!
        .toPlainText()
        .replaceAll(RegExp('[\u2068\u2069]'), ''),
];

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController workspace;

  setUp(() {
    _clock = 0;
    client = ArtifactFakeClient();
    workspace = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner'});
    client.answers['GET $_artifact/will-notify'] = (_) => {'recipients': []};
    client.answers['GET $_artifact/review/drafts'] = (_) => {'drafts': []};
  });

  tearDown(() async {
    workspace.dispose();
    await client.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 4000),
    Locale? locale,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: ArtifactWorkspaceViewer(
            session: ArtifactSession.of(workspace),
            target: const ArtifactLinkTarget(artifactId),
            page: size.width < 768,
            onClose: () {},
            operatingSystem: 'linux',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('artifact-comments-trigger')).hitTestable(),
    );
    await tester.pumpAndSettle();
  }

  group('a page Artifact (html, markdown, pdf, code, csv files)', () {
    setUp(() {
      client.answers['GET $_artifact'] = (_) => artifactViewerJson(
        files: [
          {'path': 'index.html', 'kind': 'html', 'entry': true},
          {'path': 'notes.md', 'kind': 'markdown'},
          {'path': 'report.pdf', 'kind': 'pdf'},
          {'path': 'app.dart', 'kind': 'text'},
          {'path': 'data.csv', 'kind': 'csv'},
        ],
      );
      client.answers['GET $_artifact/comments'] = (_) => {
        'comments': [
          // A text selection under two headings: its own heading is shown.
          _comment(
            'quote',
            target: _on('index.html', {
              'type': 'annotation',
              'data': {
                'kind': 'text',
                'label': 'Plans are billed monthly',
                'selectors': [
                  {
                    'type': 'TextQuoteSelector',
                    'exact': 'Plans are\nbilled monthly',
                  },
                ],
                'context': {
                  'headings': ['Pricing', 'Plans'],
                },
              },
            }),
          ),
          // A picked heading: not said twice, the heading above it is.
          _comment(
            'element',
            target: _on('index.html', {
              'type': 'annotation',
              'data': {
                'kind': 'element',
                'label': 'h2#plans Plans',
                'selectors': [
                  {'type': 'CssSelector', 'value': '#plans'},
                ],
                'context': {
                  'headings': ['Pricing', 'Plans'],
                },
              },
            }),
          ),
          // An element in a named region, no headings.
          _comment(
            'region',
            target: _on('notes.md', {
              'type': 'annotation',
              'data': {
                'kind': 'element',
                'label': 'table Totals',
                'selectors': [
                  {'type': 'CssSelector', 'value': 'table'},
                ],
                'context': {'region': 'Summary'},
              },
            }),
          ),
          _comment(
            'pdf',
            target: _on('report.pdf', {
              'type': 'annotation',
              'data': {
                'kind': 'text',
                'label': 'Revenue grew 12%',
                'selectors': [
                  {'type': 'TextQuoteSelector', 'exact': 'Revenue grew 12%'},
                ],
              },
            }),
          ),
          _comment(
            'page',
            target: _on('index.html', {
              'type': 'page',
              'data': {
                'name': 'checkout',
                'label': 'Checkout button',
                'quote': 'Pay now',
              },
            }),
          ),
          _comment(
            'page-name',
            target: _on('index.html', {
              'type': 'page',
              'data': {'name': 'faq-3'},
            }),
          ),
          _comment(
            'lines',
            target: _on('app.dart', _lines(3, 5, 'void main() {')),
          ),
          _comment('line', target: _on('app.dart', _lines(2, 2))),
          _comment(
            'rows',
            target: _on('data.csv', {
              'type': 'csv-rows',
              'data': {'start': 4, 'end': 6},
            }),
          ),
          _comment(
            'row',
            target: _on('data.csv', {
              'type': 'csv-rows',
              'data': {'start': 4, 'end': 4, 'quote': 'north,12'},
            }),
          ),
          // Written at a page with a fragment (Porthole P155).
          _comment(
            'at-page',
            target: _on('notes.md', {
              'type': 'annotation',
              'data': {
                'kind': 'text',
                'label': 'Totals',
                'selectors': const [],
              },
            }),
            place: {'page': 'index.html', 'hash': '#pricing'},
          ),
          // Whole file and whole Artifact: no anchor line.
          _comment('whole-file', target: _on('notes.md')),
          _comment('whole-artifact'),
          _comment(
            'whole-artifact-at',
            place: {'page': 'index.html', 'hash': '#faq'},
          ),
        ],
        'olderCursor': null,
      };
    });

    testWidgets('each anchor kind says where it points, as Web does', (
      tester,
    ) async {
      await open(tester);
      expect(
        _lineTexts(tester),
        unorderedEquals([
          'Plans · Plans are billed monthly: “Plans are billed monthly”',
          'Pricing · h2#plans Plans',
          'Summary · table Totals',
          'Revenue grew 12%: “Revenue grew 12%”',
          "Checkout button: the page's excerpt “Pay now”",
          'faq-3',
          'Lines 3–5: “void main() {”',
          'Line 2',
          'Rows 4–6',
          'Row 4: “north,12”',
          'Totals · index.html#pricing',
        ]),
      );
      // A whole-Artifact comment written at a page says only the page.
      expect(_lineTexts(tester, key: 'artifact-comment-where'), [
        'index.html#faq',
      ]);
      // Nothing is drawn as lost without a reason to (Web: found until the
      // shown file or the frame says otherwise).
      expect(_lostPin, findsNothing);
    });

    testWidgets('the section\'s whole chain is the tooltip of its line', (
      tester,
    ) async {
      await open(tester);
      final tooltips = tester
          .widgetList<RaftTooltip>(
            find.descendant(
              of: find.byKey(const ValueKey('artifact-comment-anchor')),
              matching: find.byType(RaftTooltip),
            ),
          )
          .map((tip) => tip.message.replaceAll(RegExp('[\u2068\u2069]'), ''))
          .toSet();
      expect(tooltips, {'Pricing › Plans'});
    });

    testWidgets('in a file, comments on the whole file come first', (
      tester,
    ) async {
      await open(tester);
      final wholeFile = tester.getTopLeft(find.text('Note whole-file')).dy;
      final anchored = tester.getTopLeft(find.text('Note region')).dy;
      expect(wholeFile, lessThan(anchored));
    });

    // Web `sortThreads` Page order (`placeInFile`): the whole file, then
    // lines and rows by their first, then a page's places by where the text
    // was when written (TextPositionSelector; the frame's order is #406's),
    // those that don't say last; each tie oldest first. Live on v1.45: Web
    // listed moved.txt's Line 2, Line 3, Lines 4–5 whatever order they were
    // written in.
    testWidgets('in a file, comments go in the order of the page', (
      tester,
    ) async {
      Map<String, Object?> at(String kind, int? start) => {
        'type': 'annotation',
        'data': {
          'kind': kind,
          'label': 'x',
          'selectors': [
            if (start != null)
              {'type': 'TextPositionSelector', 'start': start, 'end': 99},
          ],
        },
      };
      client.answers['GET $_artifact/comments'] = (_) => {
        'comments': [
          _comment('lines-4', target: _on('app.dart', _lines(4, 5))),
          _comment('faq', target: _on('index.html', at('element', 92))),
          _comment('no-position', target: _on('index.html', at('text', null))),
          _comment('line-2', target: _on('app.dart', _lines(2, 2))),
          _comment(
            'named',
            target: _on('index.html', {
              'type': 'page',
              'data': {'name': 'checkout'},
            }),
          ),
          _comment('billing', target: _on('index.html', at('text', 25))),
          _comment('line-3', target: _on('app.dart', _lines(3, 3))),
          _comment('page-file', target: _on('index.html')),
        ],
        'olderCursor': null,
      };
      await open(tester);
      List<String> order(List<String> ids) => ids
        ..sort(
          (a, b) => tester
              .getTopLeft(find.text('Note $a'))
              .dy
              .compareTo(tester.getTopLeft(find.text('Note $b')).dy),
        );
      expect(order(['lines-4', 'line-2', 'line-3']), [
        'line-2',
        'line-3',
        'lines-4',
      ]);
      expect(order(['faq', 'no-position', 'named', 'billing', 'page-file']), [
        'page-file',
        'billing',
        'faq',
        'no-position',
        'named',
      ]);
    });

    testWidgets('a long quote is cut at the end of one line', (tester) async {
      client.answers['GET $_artifact/comments'] = (_) => {
        'comments': [
          _comment(
            'long',
            target: _on('app.dart', _lines(1, 1, 'word ' * 200)),
          ),
        ],
        'olderCursor': null,
      };
      await open(tester, size: const Size(390, 844));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const ValueKey('artifact-comment-anchor')),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.maxLines, 1);
      expect(paragraph.didExceedMaxLines, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('places the frame reports lost are marked, a page\'s own '
        'as not in this version', (tester) async {
      await open(tester);
      // What #406 feeds from Porthole's report of the marks it can't place.
      tester
          .widget<ArtifactCommentsPanel>(find.byType(ArtifactCommentsPanel))
          .store
          .showFrameLost({'page', 'quote'});
      await tester.pumpAndSettle();
      expect(
        _lineTexts(tester),
        containsAll(['Checkout button', 'Plans · Plans are billed monthly']),
      );
      expect(_lostPin, findsNWidgets(2));
      expect(_spoken('Checkout button: not in this version'), findsOneWidget);
      expect(
        _spoken('Plans · Plans are billed monthly: position not found'),
        findsOneWidget,
      );
    });

    testWidgets('in Chinese, with Web\'s zh-cn words', (tester) async {
      await open(tester, locale: const Locale('zh', 'CN'));
      expect(
        _lineTexts(tester),
        containsAll([
          '第 3–5 行：「void main() {」',
          '第 4 行：「north,12」',
          'Checkout button：页面提供的摘录“Pay now”',
        ]),
      );
    });
  });

  group('a text file shown in the viewer', () {
    setUp(() {
      client.answers['GET $_artifact'] = (_) => artifactViewerJson(
        card: artifactCardJson(kind: 'text'),
        frame: false,
        files: [
          {'path': 'notes.txt', 'kind': 'text', 'entry': true},
        ],
      );
      client.answers['GET $_artifact/files/notes.txt?version=1'] = (_) =>
          'alpha\nbeta gamma\ndelta\n';
      client.answers['GET $_artifact/comments'] = (_) => {
        'comments': [
          _comment(
            'here',
            target: _on('notes.txt', _lines(2, 2, 'beta gamma')),
          ),
          _comment('past-end', target: _on('notes.txt', _lines(3, 7))),
          _comment('moved', target: _on('notes.txt', _lines(1, 1, 'omega'))),
        ],
        'olderCursor': null,
      };
    });

    testWidgets('a line range past the file, or whose words changed, is lost', (
      tester,
    ) async {
      await open(tester);
      expect(
        _lineTexts(tester),
        unorderedEquals([
          'Line 2: “beta gamma”',
          // Lost: the place alone, dimmed after the lost pin.
          'Lines 3–7',
          'Line 1',
        ]),
      );
      expect(_lostPin, findsNWidgets(2));
      // A screen reader hears why.
      expect(_spoken('Lines 3–7: position not found'), findsOneWidget);
      expect(_spoken('Line 1: position not found'), findsOneWidget);
    });
  });

  group('a csv file shown in the viewer', () {
    setUp(() {
      client.answers['GET $_artifact'] = (_) => artifactViewerJson(
        card: artifactCardJson(kind: 'csv'),
        frame: false,
        files: [
          {'path': 'data.csv', 'kind': 'csv', 'entry': true},
        ],
      );
      client.answers['GET $_artifact/files/data.csv?version=1'] = (_) =>
          'region,total\nnorth,12\nsouth,9\n';
      client.answers['GET $_artifact/comments'] = (_) => {
        'comments': [
          // Rows count under the header, as Web's do.
          _comment(
            'first-row',
            target: _on('data.csv', {
              'type': 'csv-rows',
              'data': {'start': 1, 'end': 1, 'quote': 'north,12'},
            }),
          ),
          _comment(
            'gone-rows',
            target: _on('data.csv', {
              'type': 'csv-rows',
              'data': {'start': 2, 'end': 3},
            }),
          ),
        ],
        'olderCursor': null,
      };
    });

    testWidgets('a row that is no longer there is lost', (tester) async {
      await open(tester);
      expect(
        _lineTexts(tester),
        unorderedEquals(['Row 1: “north,12”', 'Rows 2–3']),
      );
      expect(_lostPin, findsOneWidget);
      expect(_spoken('Rows 2–3: position not found'), findsOneWidget);
    });
  });

  group('several files', () {
    setUp(() {
      client.answers['GET $_artifact'] = (_) => artifactViewerJson(
        files: [
          {'path': 'a.html', 'kind': 'html', 'entry': true},
          {'path': 'b.txt', 'kind': 'text'},
          {'path': 'c.csv', 'kind': 'csv'},
        ],
      );
      client.answers['GET $_artifact/comments'] = (_) => {
        'comments': [
          // Oldest first; a file no longer in the version, a whole file and
          // lines come before an anchored page place, as Page order would.
          _comment('gone', target: _on('gone.md')),
          _comment('whole-csv', target: _on('c.csv')),
          _comment('empty-quote', target: _on('b.txt', _lines(1, 1, ''))),
          _comment('spaces-quote', target: _on('b.txt', _lines(2, 2, '   '))),
          _comment(
            'selection',
            target: _on('a.html', {
              'type': 'annotation',
              'data': {
                'kind': 'text',
                'label': 'Hello',
                'selectors': [
                  {'type': 'TextQuoteSelector', 'exact': 'Hello'},
                ],
              },
            }),
          ),
          _comment(
            'outside-page',
            place: {'page': '../secret.html', 'hash': '#top'},
          ),
        ],
        'olderCursor': null,
      };
    });

    testWidgets("files are grouped in the version's order, as Web does", (
      tester,
    ) async {
      await open(tester);
      final headings = [
        'Whole Artifact',
        'a.html',
        'b.txt',
        'c.csv',
        'gone.md',
      ];
      final tops = [
        for (final heading in headings)
          tester.getTopLeft(find.text(heading).first).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()), reason: '$tops');
    });

    testWidgets('an empty quote is the place alone', (tester) async {
      await open(tester);
      expect(
        _lineTexts(tester),
        unorderedEquals(['Line 1', 'Line 2', 'Hello: “Hello”']),
      );
    });

    testWidgets('a page that is not a file path is not named', (tester) async {
      await open(tester);
      expect(_lineTexts(tester, key: 'artifact-comment-where'), ['#top']);
    });
  });
}
