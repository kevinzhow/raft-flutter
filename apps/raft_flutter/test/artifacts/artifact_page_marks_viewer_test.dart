import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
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
      widget.properties.label?.replaceAll(RegExp('[\u2068\u2069]'), '') ==
          text,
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
            target: const ArtifactLinkTarget(artifactId),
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

  testWidgets('the page is marked for the comments on the file it shows, and '
      'not for the others', (tester) async {
    await open(tester);
    await load(tester);
    expect(shown(), hasLength(1));
    final marks =
        jsonDecode(
              RegExp(r'annotations\("show", (.*)\)$')
                  .firstMatch(shown().single)!
                  .group(1)!,
            )
            as List;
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
}
