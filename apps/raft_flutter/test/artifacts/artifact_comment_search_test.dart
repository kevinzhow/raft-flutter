// W45-11-08: search inside the comment list (Web v1.45
// ArtifactCommentSearchField, artifactCommentSearch.ts,
// useArtifactCommentSearch.ts).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

const _path = '/artifacts/$artifactId/comments';

Map<String, Object?> _comment(
  String id,
  String text, {
  String? replyTo,
  bool resolved = false,
  String author = 'Developer',
  String authorId = 'u1',
}) => {
  'id': id,
  'createdAt': '2026-11-19T03:00:0${id.length % 10}Z',
  'resolvedAt': resolved ? '2026-11-19T04:00:00Z' : null,
  'author': {...artifactActor(author), 'id': authorId},
  'body': [
    {'type': 'text', 'text': text},
  ],
  'target': {'scope': 'artifact'},
  'version': 1,
  'replyTo': replyTo,
};

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController workspace;

  setUp(() {
    client = ArtifactFakeClient();
    workspace = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner'});
    client.answers['GET /artifacts/$artifactId'] = (_) => {
      ...artifactViewerJson(),
      'viewer': artifactActor(),
      'capabilities': {'comment': true, 'delete': true},
    };
    client.answers['GET $_path'] = (_) => {
      'comments': [
        _comment('a', 'The logo is too small'),
        _comment('a1', 'Agreed, bigger please', replyTo: 'a'),
        _comment('b', 'Fix the footer spacing'),
        _comment(
          'c',
          'Swap the colours',
          author: 'Peer Reviewer',
          authorId: 'u2',
        ),
        {
          ..._comment('m', '', author: 'Ops Bot', authorId: 'u4'),
          'body': [
            {'type': 'text', 'text': 'Ping '},
            {'type': 'mention', 'actor': artifactActor()},
            {'type': 'text', 'text': ' and '},
            {
              'type': 'mention',
              'actor': {
                'type': 'user',
                'id': 'u3',
                'name': 'lead',
                'displayName': 'Design Lead',
              },
            },
          ],
        },
        _comment('d', 'Old note about the LOGO font', resolved: true),
        _comment('e', 'Resolved typo', resolved: true),
      ],
      'olderCursor': null,
    };
  });

  tearDown(() async {
    workspace.dispose();
    await client.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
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

  final field = find.byKey(const ValueKey('artifact-comments-search-input'));

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  /// The marked runs drawn in the comment list.
  List<String> marks(WidgetTester tester) => [
    for (final text in tester.widgetList<RichText>(
      find.descendant(
        of: find.byKey(const ValueKey('artifact-comments-panel')),
        matching: find.byType(RichText),
      ),
    ))
      ..._marked(text.text),
  ];

  testWidgets('a word keeps the threads where it is, marked', (tester) async {
    await open(tester);
    expect(field, findsOneWidget);
    await type(tester, 'logo');
    // The thread whose root says it, with its reply, and the resolved one,
    // its section opened for the search.
    expect(find.textContaining('The logo is too small'), findsOneWidget);
    expect(find.textContaining('Agreed, bigger please'), findsOneWidget);
    expect(find.textContaining('Old note about the LOGO font'), findsOneWidget);
    expect(find.textContaining('Fix the footer spacing'), findsNothing);
    expect(find.textContaining('Resolved typo'), findsNothing);
    expect(marks(tester), unorderedEquals(['logo', 'LOGO']));

    // Every word must be there: a reply's own words find its thread.
    await type(tester, 'bigger please');
    expect(find.textContaining('The logo is too small'), findsOneWidget);
    expect(find.textContaining('Old note about the LOGO font'), findsNothing);
    expect(marks(tester), unorderedEquals(['bigger', 'please']));
  });

  testWidgets("an author's name finds their comments", (tester) async {
    await open(tester);
    await type(tester, '@peer');
    expect(find.textContaining('Swap the colours'), findsOneWidget);
    expect(find.textContaining('The logo is too small'), findsNothing);
    expect(marks(tester), ['Peer']);
  });

  // Web ArtifactCommentText's ArtifactMention: the words are marked inside
  // a mention too, an `@` just before a word taken into its mark.
  testWidgets('the words are marked inside mentions', (tester) async {
    await open(tester);
    await type(tester, 'lead');
    expect(find.textContaining('Ping'), findsOneWidget);
    expect(marks(tester), ['Lead']);
    // The reader's own mention is a chip: marked in it too.
    await type(tester, '@developer');
    expect(marks(tester), contains('@Developer'));
  });

  testWidgets('nothing found says so; Esc and × give the list back', (
    tester,
  ) async {
    await open(tester);
    // The Resolved section starts folded.
    expect(find.textContaining('Old note about the LOGO font'), findsNothing);
    await type(tester, 'zebra');
    expect(find.text('No comments match'), findsOneWidget);
    expect(find.textContaining('Fix the footer spacing'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('No comments match'), findsNothing);
    expect(find.textContaining('Fix the footer spacing'), findsOneWidget);
    // Folded again, as the list had it.
    expect(find.textContaining('Old note about the LOGO font'), findsNothing);

    await type(tester, 'footer');
    expect(find.textContaining('The logo is too small'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('artifact-comments-search-clear')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('The logo is too small'), findsOneWidget);
    expect(marks(tester), isEmpty);
  });

  testWidgets('the Resolved section folds while searching, then opens again', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 'logo');
    expect(find.textContaining('Old note about the LOGO font'), findsOneWidget);
    await tester.tap(find.textContaining('Resolved ('));
    await tester.pumpAndSettle();
    expect(find.textContaining('Old note about the LOGO font'), findsNothing);
    // New words start afresh: the section is open for them.
    await type(tester, 'LOGO font');
    expect(find.textContaining('Old note about the LOGO font'), findsOneWidget);
  });

  testWidgets('a comment sent that the search does not find ends it', (
    tester,
  ) async {
    client.answers['POST $_path'] = (_) => {
      'comment': _comment('f', 'Brand new message'),
      'notified': [],
    };
    await open(tester);
    await type(tester, 'zebra');
    expect(find.text('No comments match'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('artifact-comment-input')),
      'Brand new message',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('artifact-comment-send')));
    await tester.pumpAndSettle();
    expect(client.requests, contains('POST $_path'));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('No comments match'), findsNothing);
    expect(find.textContaining('Brand new message'), findsOneWidget);
    expect(find.textContaining('Fix the footer spacing'), findsOneWidget);
  });

  testWidgets('a reply the search finds keeps it', (tester) async {
    client.answers['POST $_path'] = (_) => {
      'comment': _comment('a2', 'Logo reply here', replyTo: 'a'),
      'notified': [],
    };
    await open(tester);
    await type(tester, 'logo');
    await tester.tap(find.text('Reply').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('artifact-comment-input')).first,
      'Logo reply here',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('artifact-comment-send')).first);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'logo');
    expect(find.textContaining('Logo reply here'), findsOneWidget);
    expect(find.textContaining('Fix the footer spacing'), findsNothing);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('a phone at text scale $scale does not overflow', (
      tester,
    ) async {
      await open(tester, size: const Size(360, 800), textScale: scale);
      expect(field, findsOneWidget);
      await type(tester, 'logo');
      expect(tester.takeException(), isNull);
      expect(
        _overflowing(find.byKey(const ValueKey('artifact-comments-panel'))),
        isEmpty,
      );
      await type(tester, 'zebra');
      expect(tester.takeException(), isNull);
      // At 3.1 the phone's sheet leaves the list little room under its head
      // and foot: the field scrolls with it, and the answer is under it.
      await tester.scrollUntilVisible(
        find.text('No comments match'),
        40,
        scrollable: find
            .descendant(
              // The list, not the head: under larger text the panel head
              // scrolls its own row too.
              of: find.byKey(const ValueKey('artifact-comments-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('No comments match'), findsOneWidget);
    });
  }
}

List<String> _marked(InlineSpan span) {
  final found = <String>[];
  span.visitChildren((child) {
    if (child is RaftBackgroundSpan && child.toPlainText().isNotEmpty) {
      found.add(child.toPlainText());
      return true;
    }
    return true;
  });
  return found;
}

List<String> _overflowing(Finder part) {
  final found = <String>[];
  void visit(RenderObject object) {
    if (object is RenderFlex &&
        object.toStringShallow().contains('OVERFLOWING')) {
      found.add('$object');
    }
    object.visitChildren(visit);
  }

  for (final element in part.evaluate()) {
    if (element.renderObject case final object?) visit(object);
  }
  return found;
}
