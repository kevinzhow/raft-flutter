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

// Web 1.45 ArtifactShareMenu.tsx (#proj-workspace:#375): one Share panel for
// who can open the Artifact and every way of passing it on. Opened from the
// viewer's ⋯ here. The rows and when each is there:
//
//  - Who can open: a choice of where it may move (artifactVisibility), or
//    "<audience> can open" with why it can't be changed (the reason is left
//    out for another server's reader);
//  - Copy link: copies the address, the row says Copied for 1.5 s;
//  - Copy embed code: where the deployment has an embed origin, the version
//    is a kind the embed page frames (HTML, Markdown, PDF) and the Artifact is
//    public (copied at once) or the reader may make it public (asks first,
//    then copies once link sharing is on: never before);
//  - Share to other apps / Send as file: only where the system share sheet is
//    (artifact_share_system_test.dart).

const _viewerRoute = 'GET /artifacts/$artifactId';
const _homeRoute = 'POST /artifacts/$artifactId/home';
const _embedOrigin = 'https://embed.example.test';
const _address = 'https://app.raft.build/artifacts/$artifactShort';
const _embedCode =
    '<iframe src="$_embedOrigin/$artifactId" title="probe" width="100%" '
    'height="600" style="border:0" loading="lazy"></iframe>';

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;
  late List<String> copied;

  Map<String, Object?> viewerJson({
    String kind = 'html',
    Map<String, Object?> home = const {
      'kind': 'conversation',
      'conversation': {'id': 'c1', 'name': 'general', 'type': 'channel'},
    },
    Map<String, Object?> capabilities = const {
      'publish': true,
      'comment': true,
      'changeHome': true,
      'unpublish': false,
      'narrowHome': false,
      'delete': true,
    },
    bool fromAnotherServer = false,
  }) => {
    ...artifactViewerJson(
      frame: false,
      files: [
        {
          'path': kind == 'html' ? 'probe.html' : 'probe.txt',
          'kind': kind,
          'sizeBytes': 120,
          'entry': true,
        },
      ],
    ),
    'card': {
      ...artifactCardJson(kind: kind),
      'home': home,
      'fromAnotherServer': ?(fromAnotherServer ? true : null),
    },
    'capabilities': capabilities,
  };

  setUp(() {
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
    client.answers.addAll({
      _viewerRoute: (_) => viewerJson(),
      'GET /artifacts/$artifactId/files/probe.txt?version=1': (_) => 'text',
      'GET /artifacts/$artifactId/comments': (_) => {'comments': []},
      'GET /artifacts/$artifactId/review/drafts': (_) => {'drafts': []},
    });
    copied = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    w.dispose();
    await client.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: RaftToastHost(
          child: Scaffold(
            body: ArtifactWorkspaceViewer(
              session: ArtifactSession.of(w),
              target: const ArtifactLinkTarget(artifactId),
              page: size.width < 768,
              onClose: () {},
              operatingSystem: 'linux',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final panel = find.byKey(const ValueKey('artifact-share-panel'));
  final copyLink = find.byKey(const ValueKey('artifact-share-copy-link'));
  final send = find.byKey(const ValueKey('artifact-share-send'));
  final embed = find.byKey(const ValueKey('artifact-share-embed'));
  final scope = find.byKey(const ValueKey('artifact-share-scope-select'));
  final readOnly = find.byKey(const ValueKey('artifact-share-readonly-who'));
  final reason = find.byKey(const ValueKey('artifact-share-readonly-reason'));

  Future<void> openShare(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
  }

  testWidgets('⋯ Share opens one panel: who can open, Copy link and Send to '
      'conversation, and nothing of the system share sheet on a desktop', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
    // Web's ⋯ keeps Copy link; who can see it and Send moved into Share.
    expect(find.text('Copy link'), findsOneWidget);
    expect(find.text('Who can see it'), findsNothing);
    expect(find.text('Send to conversation'), findsNothing);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(panel, findsOneWidget);
    expect(find.text('Who can open'), findsOneWidget);
    expect(copyLink, findsOneWidget);
    expect(send, findsOneWidget);
    expect(find.text('Share to other apps'), findsNothing);
    expect(find.text('Send as file'), findsNothing);
    // No embed origin on this deployment: no embed code to copy.
    expect(embed, findsNothing);
    expect(copied, isEmpty);
  });

  testWidgets('Copy link copies the address and the row says Copied for a '
      'moment', (tester) async {
    await open(tester);
    await openShare(tester);
    await tester.tap(copyLink);
    await tester.pump();
    expect(copied, [_address]);
    expect(
      find.descendant(of: copyLink, matching: find.text('Copied')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.descendant(of: copyLink, matching: find.text('Copy link')),
      findsOneWidget,
    );
    expect(panel, findsOneWidget, reason: 'copying keeps the panel open');
  });

  testWidgets(
    'Copy embed code on a public Artifact copies the iframe at once',
    (tester) async {
      client.embedOrigin = _embedOrigin;
      client.answers[_viewerRoute] = (_) =>
          viewerJson(home: {'kind': 'public'});
      await open(tester);
      await openShare(tester);
      await tester.tap(embed);
      await tester.pump();
      expect(copied, [_embedCode]);
      expect(
        find.descendant(of: embed, matching: find.text('Copied')),
        findsOneWidget,
      );
      expect(client.requests, isNot(contains(_homeRoute)));
      await tester.pump(const Duration(milliseconds: 1600));
    },
  );

  testWidgets('Copy embed code on an Artifact that is not public asks first, '
      'and copies only once the server turned link sharing on', (tester) async {
    client.embedOrigin = _embedOrigin;
    client.answers[_homeRoute] = (_) => viewerJson(home: {'kind': 'public'});
    await open(tester);
    await openShare(tester);
    await tester.tap(embed);
    await tester.pumpAndSettle();

    expect(find.text('Turn on link sharing?'), findsOneWidget);
    expect(
      find.text(
        "Anyone with the link can view it, and it won't show up in search "
        'engines. The embed code is copied once link sharing is on.',
      ),
      findsOneWidget,
    );
    expect(copied, isEmpty, reason: 'nothing is copied before the confirm');
    expect(client.requests, isNot(contains(_homeRoute)));

    await tester.tap(find.text('Turn on link sharing'));
    await tester.pumpAndSettle();
    expect(client.bodies[_homeRoute], {'to': 'public'});
    expect(copied, [_embedCode]);
    expect(find.text('Embed code copied.'), findsOneWidget);
    // The panel now says who can open it: nowhere to move it back to here
    // (no narrowing, no unpublish), so it reads as a line.
    expect(
      find.descendant(
        of: readOnly,
        matching: find.text('Anyone with the link can open'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a refused link sharing copies nothing', (tester) async {
    client.embedOrigin = _embedOrigin;
    client.answers[_homeRoute] = (_) => RaftApiException.response(
      'No',
      status: 403,
      body: const {'code': 'FORBIDDEN'},
    );
    await open(tester);
    await openShare(tester);
    await tester.tap(embed);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on link sharing'));
    await tester.pumpAndSettle();
    expect(client.requests, contains(_homeRoute));
    expect(copied, isEmpty);
    expect(find.text('Embed code copied.'), findsNothing);
  });

  for (final (name, json) in [
    ('a kind the embed page does not frame', () => viewerJson(kind: 'text')),
    (
      'a reader who may not make it public',
      () => viewerJson(
        capabilities: const {
          'publish': false,
          'comment': true,
          'changeHome': false,
        },
      ),
    ),
    (
      "another server's reader of a public one",
      () => viewerJson(home: {'kind': 'public'}, fromAnotherServer: true),
    ),
  ]) {
    testWidgets('no Copy embed code for $name', (tester) async {
      client.embedOrigin = _embedOrigin;
      client.answers[_viewerRoute] = (_) => json();
      await open(tester);
      await openShare(tester);
      expect(panel, findsOneWidget);
      expect(embed, findsNothing);
    });
  }

  testWidgets('a reader who may not move it reads who can open and why', (
    tester,
  ) async {
    client.answers[_viewerRoute] = (_) =>
        viewerJson(capabilities: const {'publish': false, 'comment': true});
    await open(tester);
    await openShare(tester);
    expect(scope, findsNothing);
    expect(
      find.descendant(
        of: readOnly,
        matching: find.text('Members of #general can open'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: reason,
        matchRoot: true,
        matching: find.text(
          "Only a full server member who authored it, the agent's owner, or "
          'a server admin can change this.',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets("another server's reader is not told why they can't change it", (
    tester,
  ) async {
    client.answers[_viewerRoute] = (_) => viewerJson(
      home: {'kind': 'public'},
      fromAnotherServer: true,
      capabilities: const {'publish': false, 'comment': false},
    );
    await open(tester);
    await openShare(tester);
    expect(readOnly, findsOneWidget);
    expect(reason, findsNothing);
  });

  testWidgets('who can open offers where it may move; the whole server '
      'applies at once and the panel follows it', (tester) async {
    client.answers[_homeRoute] = (_) => viewerJson(home: {'kind': 'server'});
    await open(tester);
    await openShare(tester);
    expect(readOnly, findsNothing);
    await tester.tap(scope);
    await tester.pumpAndSettle();
    expect(find.text('Anyone with the link'), findsOneWidget);
    expect(
      find.text('Members and agents of this server, not guests'),
      findsOneWidget,
    );
    await tester.tap(find.text('Everyone in Dev'));
    await tester.pumpAndSettle();
    expect(client.bodies[_homeRoute], {'to': 'server'});
    expect(
      find.descendant(of: scope, matching: find.text('Everyone in Dev')),
      findsOneWidget,
    );
  });

  testWidgets('Send to conversation closes the panel and opens the send '
      'dialog', (tester) async {
    await open(tester);
    await openShare(tester);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(find.text('Send to conversation'), findsOneWidget);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('a 360x800 phone at text scale $scale shows the whole panel '
        'without overflow', (tester) async {
      client.embedOrigin = _embedOrigin;
      await open(tester, size: const Size(360, 800), textScale: scale);
      tester.takeException();
      await openShare(tester);
      expect(tester.takeException(), isNull);
      expect(panel, findsOneWidget);
      expect(_overflowing(panel), isEmpty);
      await tester.scrollUntilVisible(
        embed,
        40,
        scrollable: find
            .ancestor(of: embed, matching: find.byType(Scrollable))
            .first,
      );
      expect(embed.hitTestable(), findsOneWidget);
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
