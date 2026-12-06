// W45-11-12: the comment list marks what is new since the reader last looked
// (Web v1.45 useArtifactCommentReading.ts, artifactCommentListOrder.ts
// readMarkAtLoad / readMarkAfterLook, ArtifactCommentThreadCard's
// NewRepliesDivider).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  String text,
  int minute, {
  String? replyTo,
  String authorId = 'u2',
}) => {
  'id': id,
  'createdAt': '2026-11-19T03:${'$minute'.padLeft(2, '0')}:00Z',
  'resolvedAt': null,
  'author': {
    ...artifactActor(authorId == 'u1' ? 'Developer' : 'Peer Reviewer'),
    'id': authorId,
  },
  'body': [
    {'type': 'text', 'text': text},
  ],
  'target': {'scope': 'artifact'},
  'version': 1,
  'replyTo': replyTo,
};

final _divider = find.byKey(const ValueKey('artifact-comment-new-divider'));

List<String?> labels() => [
  for (final element in _divider.evaluate())
    (element.widget as RaftCommentNewDivider).label,
];

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController workspace;
  late List<Map<String, Object?>> comments;
  late Map<String, Object?> viewer;

  setUp(() {
    client = ArtifactFakeClient();
    workspace = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner'});
    comments = [
      _comment('a', 'The logo is too small', 1),
      _comment('a1', 'Seen reply', 2, replyTo: 'a'),
      _comment('a2', 'First new reply', 5, replyTo: 'a'),
      _comment('a3', 'My own answer', 6, replyTo: 'a', authorId: 'u1'),
      _comment('a4', 'Second new reply', 7, replyTo: 'a'),
      _comment('b', 'Old footer note', 3),
      _comment('c', 'A whole new thread', 8),
    ];
    // The viewer's route read what was new before it moved the read
    // position: three comments, from a2.
    viewer = {
      ...artifactViewerJson(),
      'viewer': artifactActor(),
      'capabilities': {'comment': true, 'delete': true},
      'unseenAtOpen': {
        'newerVersion': false,
        'newComments': 3,
        'firstNewComment': 'a2',
      },
    };
    client.answers['GET /artifacts/$artifactId'] = (_) => viewer;
    client.answers['GET $_path'] = (_) => {
      'comments': comments,
      'olderCursor': null,
    };
  });

  tearDown(() async {
    workspace.dispose();
    await client.dispose();
  });

  Future<void> mount(
    WidgetTester tester, {
    ArtifactLinkTarget target = const ArtifactLinkTarget(artifactId),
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
            target: target,
            page: size.width < 768,
            onClose: () {},
            operatingSystem: 'linux',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openList(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('artifact-comments-trigger')).hitTestable(),
    );
    await tester.pumpAndSettle();
  }

  Future<void> closeList(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('artifact-comments-close')));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'what was new before the open is marked; closing the list reads it',
    (tester) async {
      await mount(tester);
      await openList(tester);
      expect(labels(), ['2 new replies', '1 new comment']);
      // In the first thread, before its first new reply, counting the new
      // ones by others; the reader's own answer is not new.
      final replies = _divider.first;
      expect(
        tester.getTopLeft(replies).dy,
        greaterThan(tester.getTopLeft(find.text('Seen reply')).dy),
      );
      expect(
        tester.getTopLeft(replies).dy,
        lessThan(tester.getTopLeft(find.text('First new reply')).dy),
      );
      // A new thread says so, above its first comment.
      final thread = _divider.last;
      expect(
        tester.getTopLeft(thread).dy,
        lessThan(tester.getTopLeft(find.text('A whole new thread')).dy),
      );

      // Closed and opened again: all of it was looked at.
      await closeList(tester);
      await openList(tester);
      expect(_divider, findsNothing);

      // What comes in while it is open is new; the reader's own is not.
      comments = [
        ...comments,
        _comment('a5', 'Late reply', 9, replyTo: 'a'),
        _comment('a6', 'Mine, just now', 10, replyTo: 'a', authorId: 'u1'),
      ];
      client.ingress.add(RaftEvent('activity:changed', {'serverId': 's1'}));
      await tester.pumpAndSettle();
      expect(find.text('Late reply'), findsOneWidget);
      expect(find.text('Mine, just now'), findsOneWidget);
      expect(labels(), ['1 new reply']);

      await closeList(tester);
      await openList(tester);
      expect(_divider, findsNothing);
    },
  );

  testWidgets('resizing across the phone width keeps the open list\'s marks', (
    tester,
  ) async {
    await mount(tester);
    await openList(tester);
    expect(labels(), ['2 new replies', '1 new comment']);
    // The aside becomes the phone's sheet: the list stays open, so nothing
    // was looked at and closed.
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('First new reply'), findsOneWidget);
    expect(labels().first, '2 new replies');
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(labels(), ['2 new replies', '1 new comment']);
  });

  for (final (name, review) in [
    ('one of its comments', [_comment('c2', 'In the review', 2)]),
    ('none of its comments', <Map<String, Object?>>[]),
  ]) {
    testWidgets('showing all after a review with $name marks nothing read as '
        'new', (tester) async {
      comments = [
        _comment('c1', 'Oldest', 1),
        _comment('c2', 'In the review', 2),
        _comment('c3', 'Later', 3),
        _comment('c4', 'Latest', 4),
      ];
      viewer = {
        ...viewer,
        'unseenAtOpen': {'newerVersion': false, 'newComments': 0},
      };
      client.answers['GET /artifacts/$artifactId?version=1'] = (_) => viewer;
      client.answers['GET $_path?review=r1'] = (_) => {
        'comments': review,
        'olderCursor': null,
        'review': review.isEmpty ? null : {'body': const []},
      };
      await mount(
        tester,
        target: const ArtifactLinkTarget.activity(
          artifactId,
          1,
          reviewId: 'r1',
        ),
      );
      expect(labels(), isEmpty);
      await tester.tap(find.text('Show all comments'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsOneWidget);
      expect(labels(), isEmpty);
    });
  }

  testWidgets('an outsider keeps no read position: nothing is marked', (
    tester,
  ) async {
    viewer = {...viewer, 'unseenAtOpen': null};
    await mount(tester);
    await openList(tester);
    expect(find.text('First new reply'), findsOneWidget);
    expect(_divider, findsNothing);
  });

  testWidgets(
    'from a server that does not say, the comment opened on starts what is new',
    (tester) async {
      viewer = {...viewer}..remove('unseenAtOpen');
      await mount(
        tester,
        target: const ArtifactLinkTarget.activity(
          artifactId,
          null,
          commentId: 'a4',
        ),
      );
      // Opened on a comment, the list is open on it.
      expect(labels(), ['1 new reply', '1 new comment']);
    },
  );

  testWidgets('a count without its first comment marks the newest by others', (
    tester,
  ) async {
    viewer = {
      ...viewer,
      'unseenAtOpen': {'newerVersion': false, 'newComments': 2},
    };
    await mount(tester);
    await openList(tester);
    // a4 and c: one reply in the first thread, the whole second one.
    expect(labels(), ['1 new reply', '1 new comment']);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('a phone at text scale $scale does not overflow', (
      tester,
    ) async {
      await mount(tester, size: const Size(360, 800), textScale: scale);
      tester.takeException();
      await openList(tester);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('First new reply'),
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
      expect(_divider, findsWidgets);
      expect(
        _overflowing(find.byKey(const ValueKey('artifact-comments-panel'))),
        isEmpty,
      );
    });
  }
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
