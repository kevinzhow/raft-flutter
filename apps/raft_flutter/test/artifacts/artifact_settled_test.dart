import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/features/message_presentation.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../support/artifact_fake_client.dart';
import '../support/fake_artifact_webview.dart';

// Settled (#334, Web `artifactSettled.ts`, `useArtifactSettle.ts`,
// `ArtifactSettledParts.tsx`): whoever may comment on an Artifact may mark it
// done, and take it back to Working. The states, before any of this is drawn:
//
// What the shown card says
//  - absent: no `settled` key (an outsider's read, or a server without it).
//    Nothing of Settled anywhere: no tag, no Settle in the menu.
//  - Working (`settled: null`): no tag; the menu offers Settle.
//  - Settled (`settled: {by, at, version}`): the tag beside the version, on a
//    chat card and on a dashboard row; the menu offers Unsettle.
// The asking
//  - idle: the menu item acts.
//  - asking: the item is disabled, so a second press starts nothing.
//  - answered: the answer's state replaces what the card said, and a settle
//    that changed something has the follow state read again.
//  - refused: nothing changes and a toast says why.
// Who: the item is there only where the card says Settled at all and the
// reader may comment. A reader who may not still sees the tag.

void main() {
  const settleRoute = 'POST /artifacts/$artifactId/settle';
  const unsettleRoute = 'DELETE /artifacts/$artifactId/settle';
  const viewerRoute = 'GET /artifacts/$artifactId';
  late ArtifactFakeClient client;
  late WorkspaceController w;

  setUp(() {
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
  });

  tearDown(() => w.dispose());

  /// Web `ArtifactSettled`: who settled it, when, at which version.
  Map<String, Object?> settled({
    int version = 2,
    String name = 'Developer',
    String id = 'u1',
  }) => {
    'by': {...artifactActor(name), 'id': id},
    'at': '2026-11-20T09:30:00.000Z',
    'version': version,
  };

  /// The reader's locale's "Nov 20, 9:30 AM" for Web's `shortDateTime`.
  String shownTime() =>
      DateFormat.MMMd('en')
          .add_jm()
          .format(DateTime.parse('2026-11-20T09:30:00.000Z').toLocal());

  void reads(
    Map<String, Object?>? state, {
    bool comment = true,
    bool following = false,
    bool says = true,
  }) {
    client.answers[viewerRoute] = (_) => {
      ...artifactViewerJson(following: following),
      'card': {
        ...artifactCardJson(version: 2, latest: 2),
        if (says) 'settled': state,
      },
      'capabilities': {
        'publish': true,
        'comment': comment,
        'changeHome': true,
        'unpublish': false,
        'narrowHome': false,
        'delete': true,
      },
    };
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: RaftToastHost(
          child: Scaffold(
            body: ArtifactWorkspaceViewer(
              session: ArtifactSession.of(w),
              target: const ArtifactLinkTarget(artifactId),
              page: false,
              onClose: () {},
              operatingSystem: 'linux',
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
  }

  final tag = find.byKey(const ValueKey('artifact-settled-tag'));

  testWidgets('settling it tells the server and says so in the head', (
    tester,
  ) async {
    reads(null);
    await open(tester);
    expect(tag, findsNothing, reason: 'it is Working');

    await openMenu(tester);
    client.answers[settleRoute] = (_) => {
      'settled': settled(),
      'changed': false,
    };
    await tester.tap(find.text('Settle'));
    await tester.pumpAndSettle();

    expect(client.requests, contains(settleRoute));
    expect(tag, findsOneWidget);
    await openMenu(tester);
    expect(find.text('Unsettle'), findsOneWidget);
    expect(find.text('Settle'), findsNothing);
  });

  testWidgets('unsettling takes it back to Working', (tester) async {
    reads(settled());
    await open(tester);
    expect(tag, findsOneWidget);

    await openMenu(tester);
    client.answers[unsettleRoute] = (_) => {'settled': null, 'changed': true};
    await tester.tap(find.text('Unsettle'));
    await tester.pumpAndSettle();

    expect(client.requests, contains(unsettleRoute));
    expect(tag, findsNothing);
  });

  /// What the tag says: the line it shows on hover, and the name a screen
  /// reader gives it (Web's visible "Settled" plus its `sr-only` detail).
  (String, String?) tagWords(WidgetTester tester) => (
    tester
        .widget<RaftTooltip>(
          find.ancestor(of: tag, matching: find.byType(RaftTooltip)),
        )
        .message,
    tester.widget<Semantics>(tag).properties.label,
  );

  testWidgets('the tag says when the reader settled it and at which version', (
    tester,
  ) async {
    reads(settled());
    await open(tester);
    final (line, name) = tagWords(tester);
    expect(
      line,
      'You settled it on ${shownTime()} (v2)',
      reason: "the reader's own settle is theirs",
    );
    expect(name, 'Settled: $line');
  });

  testWidgets('the tag names whoever else settled it', (tester) async {
    reads(settled(name: 'Remy', id: 'u2'));
    await open(tester);
    expect(tagWords(tester).$1, 'Remy settled it on ${shownTime()} (v2)');
  });

  testWidgets('a settle that changed something reads the follow state again', (
    tester,
  ) async {
    reads(null);
    await open(tester);
    final readsBefore = client.requests.where((r) => r == viewerRoute).length;
    await openMenu(tester);
    reads(settled(), following: true);
    client.answers[settleRoute] = (_) => {
      'settled': settled(),
      'changed': true,
    };
    await tester.tap(find.text('Settle'));
    await tester.pumpAndSettle();

    expect(
      client.requests.where((r) => r == viewerRoute).length,
      readsBefore + 1,
      reason: 'the server follows whoever never unfollowed it',
    );
    await openMenu(tester);
    expect(find.text('Unfollow'), findsOneWidget);
  });

  testWidgets('a settle that changed nothing reads nothing again', (
    tester,
  ) async {
    reads(null);
    await open(tester);
    final readsBefore = client.requests.where((r) => r == viewerRoute).length;
    await openMenu(tester);
    client.answers[settleRoute] = (_) => {
      'settled': settled(),
      'changed': false,
    };
    await tester.tap(find.text('Settle'));
    await tester.pumpAndSettle();

    expect(client.requests.where((r) => r == viewerRoute).length, readsBefore);
    expect(tag, findsOneWidget);
  });

  testWidgets('a refused settle says who may, and it stays Working', (
    tester,
  ) async {
    reads(null);
    await open(tester);
    await openMenu(tester);
    client.answers[settleRoute] = (_) => RaftApiException.response(
      'Forbidden',
      status: 403,
      body: {'error': 'Forbidden', 'code': 'FORBIDDEN'},
    );
    await tester.tap(find.text('Settle'));
    await tester.pumpAndSettle();

    expect(
      find.text('Only people who can comment on it can settle or unsettle it.'),
      findsOneWidget,
    );
    expect(tag, findsNothing);
  });

  testWidgets('any other failure offers another try', (tester) async {
    reads(null);
    await open(tester);
    await openMenu(tester);
    client.answers[settleRoute] = (_) => RaftApiException.response(
      'Server error',
      status: 500,
      body: {'error': 'Server error'},
    );
    await tester.tap(find.text('Settle'));
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't change whether it's settled. Try again."),
      findsOneWidget,
    );
    expect(tag, findsNothing);
  });

  testWidgets('a reader who may not comment sees the tag and is offered no '
      'settling', (tester) async {
    reads(settled(), comment: false);
    await open(tester);
    expect(tag, findsOneWidget);

    await openMenu(tester);
    expect(find.text('Unsettle'), findsNothing);
    expect(find.text('Settle'), findsNothing);
  });

  testWidgets('a card that says nothing of Settled offers nothing', (
    tester,
  ) async {
    reads(null, says: false);
    await open(tester);
    expect(tag, findsNothing);

    await openMenu(tester);
    expect(find.text('Settle'), findsNothing);
    expect(find.text('Unsettle'), findsNothing);
  });

  testWidgets("a settled Artifact's chat card says so too", (tester) async {
    client.answers['POST /objects/summaries'] = (_) => {
      'kind': 'artifact',
      'summaries': [
        {
          'ref': {'id': artifactId},
          'ok': true,
          'summary': {
            ...artifactCardJson(version: 2, latest: 2),
            'settled': settled(),
          },
        },
      ],
    };
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: MessagePresentation(
            controller: w,
            message: RaftMessage({
              'id': 'm1',
              'channelId': 'c1',
              'content': 'https://app.raft.build/artifacts/$artifactShort',
            }),
            onExternalLink: (_) {},
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tag, findsOneWidget);
  });
}
