import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/object_watch.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_store.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../support/artifact_fake_client.dart';
import '../support/fake_artifact_webview.dart';

// #406: the viewer marks the existing comments on the framed page, jumps the
// page to the comment the reader taps in the list, and opens the list on a
// mark the reader taps in the page. Web v1.45:
// packages/web/src/apps/artifacts/ArtifactCommentsContext.tsx (`marks`,
// `focusedMark`, `openThreadFromFrame`) and artifactCommentMarks.ts.

const _artifact = '/artifacts/$artifactId';
const _comments = '$_artifact/comments';

Map<String, Object?> _annotation(String quote) => {
  'type': 'annotation',
  'data': {
    'kind': 'text',
    'label': quote,
    'selectors': [
      {'type': 'TextQuoteSelector', 'exact': quote},
    ],
  },
};

final _lostPin = find.byWidgetPredicate(
  (widget) => widget is RaftIcon && widget.glyph == RaftGlyph.mapPinOff,
);

/// A line's words as a screen reader hears them, without the isolates.
Finder _spoken(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.label?.replaceAll(RegExp('[\u2068\u2069]'), '') == text,
);

var _clock = 0;

Map<String, Object?> _comment(
  String id, {
  String path = 'probe.html',
  Map<String, Object?>? anchor,
  String? replyTo,
  String? resolvedAt,
  String text = 'Note',
}) => {
  'id': id,
  'createdAt': '2026-12-01T03:00:${(_clock++).toString().padLeft(2, '0')}Z',
  'resolvedAt': resolvedAt,
  'resolvedBy': resolvedAt == null ? null : artifactActor(),
  'deletedAt': null,
  'editedAt': null,
  'author': artifactActor(),
  'body': [
    {'type': 'text', 'text': text},
  ],
  'target': {'scope': 'file', 'path': path, 'anchor': anchor},
  'version': 1,
  'replyTo': replyTo,
};

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;
  late List<Map<String, Object?>> rows;

  setUp(() {
    _clock = 0;
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
    rows = [
      _comment('posted', anchor: _annotation('First passage'), text: 'Here'),
      _comment('whole', text: 'On the file'),
      _comment(
        'done',
        anchor: _annotation('Second passage'),
        resolvedAt: '2026-12-02T00:00:00Z',
        text: 'Settled',
      ),
    ];
    client.answers['GET $_artifact'] = (_) => artifactViewerJson();
    client.answers['GET $_artifact/will-notify'] = (_) => {'recipients': []};
    client.answers['GET $_artifact/review/drafts'] = (_) => {'drafts': []};
    client.answers['GET $_comments'] = (_) => {
      'comments': rows,
      'olderCursor': null,
    };
  });

  tearDown(() async {
    w.dispose();
    await client.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 1400),
    ArtifactLinkTarget target = const ArtifactLinkTarget(artifactId),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.android),
        builder: (context, child) => RaftToastHost(child: child!),
        home: Scaffold(
          body: ArtifactWorkspaceViewer(
            session: ArtifactSession.of(w),
            target: target,
            page: size.width < 768,
            onClose: () {},
            operatingSystem: 'android',
            hostScript: () async => '/* host */',
            openExternal: (_) async => true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void send(String type, Object? detail) {
    final nonce = RegExp(r'data-bridge-nonce="([^"]+)"')
        .firstMatch(FakeArtifactWebView.html!)!
        .group(1)!;
    FakeArtifactWebView.post(
      jsonEncode({'nonce': nonce, 'type': type, 'detail': detail}),
    );
  }

  Future<void> load(WidgetTester tester) async {
    send('ready', {});
    await tester.pump();
    send('initialized', null);
    send('outcome', {'state': 'loaded'});
    await tester.pumpAndSettle();
  }

  Future<void> report(WidgetTester tester, Map<String, Object?> detail) async {
    send('annotation', detail);
    await tester.pumpAndSettle();
  }

  List<String> shown() => FakeArtifactWebView.scripts
      .where((script) => script.contains('annotations("show"'))
      .toList();
  List<String> focused() => FakeArtifactWebView.scripts
      .where((script) => script.contains('annotations("focus"'))
      .toList();

  final openComments = find.byKey(const ValueKey('artifact-comments-trigger'));
  final commentsList = find.byKey(const ValueKey('artifact-comments-list'));

  Finder threadCard(String id) =>
      find.byKey(ValueKey(('artifact-comment-thread', id)));

  /// A thread's card where the reader can see it: built, and its head inside
  /// the list's own viewport.
  void expectInList(WidgetTester tester, String id) {
    expect(threadCard(id), findsOneWidget, reason: 'the card was never built');
    final card = tester.getRect(threadCard(id));
    final list = tester.getRect(commentsList);
    expect(
      card.top,
      inInclusiveRange(list.top - 1, list.bottom),
      reason: 'the card $card is outside the list $list',
    );
    expect(card.bottom, greaterThan(list.top));
  }

  /// More comments than one screen of the list holds, the last far below it.
  void manyComments({bool lastResolved = false}) {
    rows = [
      for (var n = 0; n < 30; n++)
        _comment(
          'c$n',
          anchor: _annotation('Passage $n'),
          text: 'Note $n',
          resolvedAt: lastResolved && n == 29 ? '2026-12-02T00:00:00Z' : null,
        ),
    ];
  }

  const landOnLast = ArtifactLinkTarget.activity(
    artifactId,
    null,
    commentId: 'c29',
  );

  /// How many times the comments of [path] were read.
  int reads([String path = _comments]) =>
      client.requests.where((request) => request == 'GET $path').length;

  /// What the viewer asked of the socket about one object.
  List<Object?> asked(String event) => [
    for (final (name, payload) in client.emitted)
      if (name == event) payload,
  ];

  /// The Artifact's live ping for [part] (core's object watch): its own id,
  /// which is the id the viewer watches with.
  RaftEvent ping(String part, {String id = artifactId}) =>
      RaftEvent('object:changed', {'kind': 'artifact', 'id': id, 'part': part});

  Map<String, Object?> later() =>
      _comment('later', anchor: _annotation('Third passage'), text: 'New');

  testWidgets('the page is marked for the comments on the file it shows, and '
      'not for the others', (tester) async {
    await open(tester);
    await load(tester);
    expect(shown(), hasLength(1));
    final marks = jsonDecode(
      RegExp(r'annotations\("show", (.*)\)$')
          .firstMatch(shown().single)!
          .group(1)!,
    ) as List;
    expect(marks, hasLength(1));
    expect((marks.single as Map)['id'], 'posted');
    expect((marks.single as Map)['count'], 1);
  });

  testWidgets('a comment that comes in while the page is open is marked at '
      'once; one resolved on another client is not', (tester) async {
    await open(tester);
    await load(tester);
    expect(shown(), hasLength(1));

    rows = [
      ...rows,
      _comment('later', anchor: _annotation('Third passage'), text: 'New'),
    ];
    client.ingress.add(RaftEvent('activity:changed', {'serverId': 's1'}));
    await tester.pumpAndSettle();
    expect(shown(), hasLength(2));
    expect(shown().last, allOf(contains('"posted"'), contains('"later"')));

    rows = [
      for (final row in rows)
        if (row['id'] == 'later')
          {...row, 'resolvedAt': '2026-12-03T00:00:00Z'}
        else
          row,
    ];
    client.ingress.add(RaftEvent('activity:changed', {'serverId': 's1'}));
    await tester.pumpAndSettle();
    expect(shown(), hasLength(3));
    expect(shown().last, isNot(contains('"later"')));
  });

  testWidgets('tapping a comment in the list scrolls the page to it; a '
      'comment with no place on the page asks for nothing', (tester) async {
    await open(tester);
    await load(tester);
    await tester.tap(openComments.hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('whole')).hitTestable());
    await tester.pumpAndSettle();
    expect(focused(), isEmpty, reason: 'the whole file has no mark');

    await tester.tap(find.byKey(const ValueKey('posted')).hitTestable());
    await tester.pumpAndSettle();
    expect(focused(), ['RaftArtifactHost.annotations("focus", "posted")']);
  });

  // The comment chosen in the list is the one the page is put back on when it
  // runs again (6447e721c). Once the reader is somewhere else it is chosen no
  // more: Web clears its active thread on another version
  // (ArtifactCommentsContext.tsx:409-417), and a mark tapped in the page is no
  // jump at all (510-518, `inFrame`).
  group('the comment chosen in the list', () {
    Future<void> choosePosted(WidgetTester tester) async {
      await tester.tap(openComments.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('posted')).hitTestable());
      await tester.pumpAndSettle();
      expect(focused(), hasLength(1));
    }

    /// The page runs again (a retry, a reload for an expired view).
    Future<void> rerun(WidgetTester tester) async {
      send('initialized', null);
      await tester.pumpAndSettle();
    }

    testWidgets('is not jumped to on another version', (tester) async {
      client.answers['GET $_artifact'] = (_) => artifactViewerJson(
        card: artifactCardJson(version: 2, latest: 2),
        versions: [1, 2],
      );
      client.answers['GET $_artifact?version=1'] = (_) => artifactViewerJson(
        card: artifactCardJson(version: 1, latest: 2, pinned: true),
        versions: [1, 2],
      );
      await open(tester);
      await load(tester);
      await choosePosted(tester);

      await tester.tap(find.byKey(const ValueKey('artifact-version-badge')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('artifact-version-row-1')));
      await tester.pumpAndSettle();
      expect(find.text('Viewing v1'), findsOneWidget);
      await load(tester);
      expect(focused(), hasLength(1), reason: 'v1 opens at its top');
      expect(shown().last, contains('"posted"'), reason: 'v1 is marked too');
    });

    testWidgets('is not jumped to on another file, nor on the first one '
        'shown again', (tester) async {
      client.answers['GET $_artifact'] = (_) => artifactViewerJson(
        files: [
          {
            'path': 'probe.html',
            'kind': 'html',
            'sizeBytes': 3780,
            'entry': true,
          },
          {'path': 'second.html', 'kind': 'html', 'sizeBytes': 20},
        ],
      );
      client.answers['POST $_artifact/frame'] = (_) => artifactFrameJson('f');
      await open(tester);
      await load(tester);
      await choosePosted(tester);

      Future<void> showFile(String path) async {
        // The files stay beside the page once open.
        if (find
            .byKey(const ValueKey('artifact-files-panel'))
            .evaluate()
            .isEmpty) {
          await tester.tap(
            find.byKey(const ValueKey('artifact-viewer-menu-trigger')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Files'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(ValueKey('artifact-files-row-$path')));
        await tester.pumpAndSettle();
        await load(tester);
      }

      await showFile('second.html');
      await showFile('probe.html');
      expect(focused(), hasLength(1), reason: 'it opens at its top');
      expect(shown().last, contains('"posted"'), reason: 'it is marked again');
    });

    testWidgets('is forgotten when the list closes: the page running again '
        'stays at its top', (tester) async {
      await open(tester);
      await load(tester);
      await choosePosted(tester);
      await tester.tap(openComments.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Here'), findsNothing, reason: 'the list is closed');

      await rerun(tester);
      expect(shown(), hasLength(2));
      expect(focused(), hasLength(1));
    });

    testWidgets('gives way to a mark tapped in the page: the page running '
        'again jumps to neither', (tester) async {
      rows = [
        ...rows,
        _comment('other', anchor: _annotation('Third passage'), text: 'Too'),
      ];
      await open(tester);
      await load(tester);
      await choosePosted(tester);
      await report(tester, {
        'type': 'activated',
        'id': 'other',
        'rect': {'x': 220, 'y': 78, 'width': 32, 'height': 18},
      });

      await rerun(tester);
      expect(shown(), hasLength(2));
      expect(focused(), hasLength(1), reason: 'the tapped mark is no jump');
    });
  });

  testWidgets('a mark tapped in the page opens the comment list on its '
      'thread, and does not move the page', (tester) async {
    await open(tester);
    await load(tester);
    expect(find.text('Here'), findsNothing, reason: 'the list is closed');

    await report(tester, {
      'type': 'activated',
      'id': 'posted',
      'rect': {'x': 220, 'y': 78, 'width': 32, 'height': 18},
    });
    expect(find.text('Here'), findsOneWidget);
    expect(
      focused(),
      isEmpty,
      reason: 'the mark is under the finger already (#404)',
    );
  });

  // With the list open beside the page, each way goes again for the same
  // comment: Web counts each mark tapped (`frameActivations`,
  // ArtifactCommentsContext.tsx:504-515) and ends a search that hides the
  // thread asked for (ArtifactCommentsPanel.tsx:238-247).
  group('back and forth with the list open', () {
    Future<void> tapMark(WidgetTester tester, String id) => report(tester, {
      'type': 'activated',
      'id': id,
      'rect': {'x': 220, 'y': 78, 'width': 32, 'height': 18},
    });

    bool active(WidgetTester tester, String id) => tester
        .widget<RaftCommentCard>(
          find.descendant(
            of: threadCard(id),
            matching: find.byType(RaftCommentCard),
          ),
        )
        .active;

    setUp(() {
      rows = [
        ...rows,
        _comment('other', anchor: _annotation('Third passage'), text: 'Too'),
      ];
    });

    testWidgets('the comment chosen again in the list scrolls the page to it '
        'again', (tester) async {
      await open(tester);
      await load(tester);
      await tester.tap(openComments.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('posted')).hitTestable());
      await tester.pumpAndSettle();
      expect(focused(), hasLength(1));

      // The reader scrolled the page away, and taps the same card.
      await tester.tap(find.byKey(const ValueKey('posted')).hitTestable());
      await tester.pumpAndSettle();
      expect(focused(), [
        'RaftArtifactHost.annotations("focus", "posted")',
        'RaftArtifactHost.annotations("focus", "posted")',
      ]);
    });

    testWidgets('replying in the chosen card leaves the page where the reader '
        'has it', (tester) async {
      await open(tester);
      await load(tester);
      await tester.tap(openComments.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('posted')).hitTestable());
      await tester.pumpAndSettle();
      expect(focused(), hasLength(1));

      // Focus moving into the card (its Reply, then its reply box) is not the
      // card chosen again (review R2 of #956).
      await tester.tap(
        find
            .descendant(of: threadCard('posted'), matching: find.text('Reply'))
            .hitTestable(),
      );
      await tester.pumpAndSettle();
      final box = find.descendant(
        of: threadCard('posted'),
        matching: find.byType(TextField),
      );
      expect(box, findsOneWidget);
      expect(focused(), hasLength(1));

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(box.hitTestable());
      await tester.pumpAndSettle();
      expect(focused(), hasLength(1));
    });

    testWidgets('the same mark tapped again in the page takes the list back '
        'to its comment', (tester) async {
      await open(tester);
      await load(tester);
      await tapMark(tester, 'posted');
      expect(active(tester, 'posted'), isTrue);
      await tester.tap(find.byKey(const ValueKey('other')).hitTestable());
      await tester.pumpAndSettle();
      expect(active(tester, 'other'), isTrue);

      await tapMark(tester, 'posted');
      expect(active(tester, 'posted'), isTrue);
      expect(active(tester, 'other'), isFalse);
    });

    testWidgets('a mark tapped in the page whose comment the search hides '
        'ends the search and shows it', (tester) async {
      await open(tester);
      await load(tester);
      await tester.tap(openComments.hitTestable());
      await tester.pumpAndSettle();
      final search = find.byKey(
        const ValueKey('artifact-comments-search-input'),
      );
      await tester.enterText(search, 'Too');
      await tester.pumpAndSettle();
      expect(threadCard('posted'), findsNothing);
      expect(threadCard('other'), findsOneWidget);

      await tapMark(tester, 'posted');
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      expectInList(tester, 'posted');
      expect(active(tester, 'posted'), isTrue);
    });
  });

  testWidgets('a mark the page was never shown opens nothing', (tester) async {
    await open(tester);
    await load(tester);
    await report(tester, {
      'type': 'activated',
      'id': 'done',
      'rect': {'x': 220, 'y': 78, 'width': 32, 'height': 18},
    });
    expect(find.text('Settled'), findsNothing);
  });

  testWidgets('a passage the page could not find is said to be lost in the '
      'list, and found again when it comes back', (tester) async {
    await open(tester);
    await load(tester);
    await tester.tap(openComments.hitTestable());
    await tester.pumpAndSettle();
    expect(_lostPin, findsNothing);

    await report(tester, {
      'type': 'anchored',
      'results': [
        {'id': 'posted', 'state': 'orphaned'},
      ],
      'scroll': {'x': 0, 'y': 0},
    });
    // The lost pin before the place, and the words for a screen reader (#404).
    expect(_lostPin, findsOneWidget);
    expect(_spoken('First passage: position not found'), findsOneWidget);

    await report(tester, {
      'type': 'anchored',
      'results': [
        {
          'id': 'posted',
          'state': 'attached',
          'rect': {'x': 8, 'y': 78, 'width': 206, 'height': 17},
        },
      ],
      'scroll': {'x': 0, 'y': 0},
    });
    expect(_lostPin, findsNothing);
  });

  testWidgets('the list opened on a comment far down scrolls to it', (
    tester,
  ) async {
    manyComments();
    await open(tester, target: landOnLast);
    await load(tester);
    expectInList(tester, 'c29');
  });

  testWidgets('a mark tapped in the page scrolls the open list to its '
      'comment far down', (tester) async {
    manyComments();
    await open(tester);
    await load(tester);
    await tester.tap(openComments.hitTestable());
    await tester.pumpAndSettle();
    expect(
      threadCard('c29'),
      findsNothing,
      reason: 'the last comment is far below the first screen',
    );

    await report(tester, {
      'type': 'activated',
      'id': 'c29',
      'rect': {'x': 220, 'y': 78, 'width': 32, 'height': 18},
    });
    expectInList(tester, 'c29');
  });

  testWidgets('a landing on a resolved comment far down opens the resolved '
      'group and scrolls to it', (tester) async {
    manyComments(lastResolved: true);
    await open(tester, target: landOnLast);
    await load(tester);
    expectInList(tester, 'c29');
  });

  // The list builds only the cards near what it shows, so a landing has to
  // move it until its card is built: by what the list built where it went,
  // not by guessing a place from the thread's row.
  group('a landing far down', () {
    String words(int n) => List.filled(n, 'words').join(' ');

    testWidgets('below many drafts of the reader\'s reaches its only thread', (
      tester,
    ) async {
      rows = [
        _comment('c0', anchor: _annotation('Passage 0'), text: 'The thread'),
      ];
      client.answers['GET $_artifact/review/drafts'] = (_) => {
        'drafts': [
          for (var n = 0; n < 12; n++)
            {..._comment('d$n', text: 'Draft $n ${words(30)}'), 'id': 'd$n'},
        ],
      };
      await open(
        tester,
        size: const Size(1280, 900),
        target: const ArtifactLinkTarget.activity(
          artifactId,
          null,
          commentId: 'c0',
        ),
      );
      await load(tester);
      expectInList(tester, 'c0');
      // The last of the drafts, just above it.
      expect(
        tester.getRect(find.byKey(const ValueKey('d11'))).bottom,
        lessThanOrEqualTo(tester.getRect(threadCard('c0')).top),
      );
    });

    testWidgets('among threads of very different heights reaches the one '
        'asked for', (tester) async {
      rows = [
        for (var n = 0; n < 40; n++)
          _comment('c$n', anchor: _annotation('Passage $n'), text: 'Note $n'),
        // The first six are long conversations, the rest one line each.
        for (var n = 0; n < 6; n++)
          for (var r = 0; r < 6; r++)
            _comment(
              'c$n-r$r',
              anchor: _annotation('Passage $n'),
              replyTo: 'c$n',
              text: 'Reply $r ${words(40)}',
            ),
      ];
      await open(
        tester,
        size: const Size(1280, 900),
        target: const ArtifactLinkTarget.activity(
          artifactId,
          null,
          commentId: 'c10',
        ),
      );
      await load(tester);
      expectInList(tester, 'c10');
    });

    testWidgets('a mark tapped while the list is still on its way to another '
        'lands on the one tapped last', (tester) async {
      rows = [
        for (var n = 0; n < 40; n++)
          _comment('c$n', anchor: _annotation('Passage $n'), text: 'Note $n'),
        for (var n = 0; n < 6; n++)
          for (var r = 0; r < 6; r++)
            _comment(
              'c$n-r$r',
              anchor: _annotation('Passage $n'),
              replyTo: 'c$n',
              text: 'Reply $r ${words(40)}',
            ),
      ];
      await open(tester, size: const Size(1280, 900));
      await load(tester);
      Map<String, Object?> mark(String id) => {
        'type': 'activated',
        'id': id,
        'rect': {'x': 220, 'y': 78, 'width': 32, 'height': 18},
      };
      // The second tap comes while the first landing's next step is still
      // queued for the frame (review R2 of #956).
      send('annotation', mark('c39'));
      await tester.pump();
      send('annotation', mark('c10'));
      await tester.pumpAndSettle();
      expectInList(tester, 'c10');
    });
  });

  // The comments of an Artifact the reader has open are kept live by core's
  // object watch, whoever made the change and whether or not the reader
  // follows it: Web
  // packages/web/src/apps/artifacts/useArtifactActivityRefresh.ts:19-33.
  // `activity:changed` is not enough, it leaves the actor and everyone who
  // does not follow out (server apps/artifacts/events.ts followerRecipients).
  group('live', () {
    testWidgets('a comments ping reads them again and marks the comment that '
        'came in', (tester) async {
      await open(tester);
      await load(tester);
      expect(shown(), hasLength(1));
      final before = reads();

      rows = [...rows, later()];
      client.ingress.add(ping('comments'));
      await tester.pumpAndSettle();
      expect(reads(), before + 1);
      expect(shown().last, allOf(contains('"posted"'), contains('"later"')));
    });

    testWidgets('a ping for another object, or for another part of this one, '
        'reads nothing', (tester) async {
      await open(tester);
      await load(tester);
      final before = reads();

      rows = [...rows, later()];
      client.ingress.add(ping('comments', id: 'pt_someone-else'));
      client.ingress.add(ping('version'));
      await tester.pumpAndSettle();
      expect(reads(), before);
    });

    testWidgets('the Artifact is watched while the viewer is open, again '
        'after a reconnect, and let go when it closes', (tester) async {
      await open(tester);
      await load(tester);
      const object = {'kind': 'artifact', 'id': artifactId};
      expect(asked('object:watch'), [object]);
      final before = reads();

      // The rooms do not outlive a socket: watched again, and read again,
      // because pings may have been missed meanwhile (Web `resync`).
      rows = [...rows, later()];
      client.ingress.add(const RaftEvent('connected', {}));
      await tester.pumpAndSettle();
      expect(asked('object:watch'), [object, object]);
      expect(reads(), greaterThan(before));
      expect(shown().last, contains('"later"'));

      expect(asked('object:unwatch'), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(asked('object:unwatch'), [object]);
    });

    // The client outlives a server switch; the rooms it watched on the last
    // server mean nothing on the next (Web drops its watches with the
    // surface, objectWatch.ts).
    testWidgets('comments read under one server let the Artifact go when the '
        'server changes: the next socket is never asked to watch it', (
      tester,
    ) async {
      const object = {'kind': 'artifact', 'id': artifactId};
      final store = ArtifactCommentStore(w, artifactId);
      await tester.pump();
      expect(asked('object:watch'), [object]);

      client.selectServer('s2');
      w
        ..server = RaftRecord({'id': 's2', 'role': 'owner', 'name': 'Other'})
        ..notifyListeners();
      expect(store.current, isFalse);
      expect(asked('object:unwatch'), [object]);

      client.ingress.add(const RaftEvent('connected', {}));
      await tester.pump();
      expect(asked('object:watch'), [object], reason: 'not on the new socket');

      store.dispose();
      expect(asked('object:unwatch'), [object], reason: 'let go once');
    });

    testWidgets('a watch stopped twice lets go once: what another watcher '
        'hears is not taken with it', (tester) async {
      final watch = RaftObjectWatch.of(client);
      final heard = <String>[];
      // The same callback twice: two surfaces that hand over the same one.
      final first = watch.watch('artifact', artifactId, heard.add);
      watch.watch('artifact', artifactId, heard.add);

      first();
      first();
      expect(asked('object:unwatch'), isEmpty, reason: 'one still watches');
      client.ingress.add(ping('comments'));
      expect(heard, ['comments']);
    });

    testWidgets('after a connect every object is watched again before any '
        'watcher reads: one that lets go as it reads is not watched after '
        'its unwatch', (tester) async {
      final watch = RaftObjectWatch.of(client);
      late final VoidCallback stopSecond;
      final stopFirst = watch.watch('artifact', 'pt_first', (signal) {
        if (signal == RaftObjectWatch.resync) stopSecond();
      });
      stopSecond = watch.watch('artifact', 'pt_second', (_) {});
      addTearDown(stopFirst);
      client.emitted.clear();

      client.ingress.add(const RaftEvent('connected', {}));
      // Web objectWatch.ts `onConnect`: every watch, then every resync.
      expect(
        [
          for (final (name, payload) in client.emitted)
            '$name ${(payload! as Map)['id']}',
        ],
        [
          'object:watch pt_first',
          'object:watch pt_second',
          'object:unwatch pt_second',
        ],
      );
    });

    testWidgets('a viewer opened by the short id watches by the own id, the '
        'one the pings carry', (tester) async {
      const short = '/artifacts/$artifactShort';
      client.answers['GET $short'] = (_) => artifactViewerJson();
      client.answers['GET $short/will-notify'] = (_) => {'recipients': []};
      client.answers['GET $short/review/drafts'] = (_) => {'drafts': []};
      client.answers['GET $short/comments'] = (_) => {
        'comments': rows,
        'olderCursor': null,
      };
      await open(tester, target: const ArtifactLinkTarget(artifactShort));
      await load(tester);
      // The card comes from the short path, the comments and the watch go by
      // the id it answers with (artifact_viewer_page.dart `_mountDiscussion`).
      expect(reads('$short/comments'), 0);
      expect(asked('object:watch'), [
        {'kind': 'artifact', 'id': artifactId},
      ]);
      final before = reads();

      rows = [...rows, later()];
      client.ingress.add(ping('comments'));
      await tester.pumpAndSettle();
      expect(reads(), before + 1);
    });
  });
}
