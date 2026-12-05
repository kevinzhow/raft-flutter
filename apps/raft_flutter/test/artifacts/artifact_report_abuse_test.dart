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

// Web `ArtifactViewerMenu`: another server's reader of a public Artifact is
// offered Report abuse in the signed-in viewer's menu too, last and apart, as
// on the public page. A member of the Artifact's own server is not: they have
// its people to tell.

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;
  late List<Uri> opened;

  setUp(() {
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
    opened = [];
  });

  tearDown(() => w.dispose());

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ArtifactWorkspaceViewer(
            session: ArtifactSession.of(w),
            target: const ArtifactLinkTarget(artifactId),
            page: false,
            onClose: () {},
            operatingSystem: 'linux',
            openExternal: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
  }

  void answer({required bool outsider, String homeKind = 'public'}) {
    client.answers['GET /artifacts/$artifactId'] = (_) => {
      ...artifactViewerJson(
        card: {
          ...artifactCardJson(),
          'home': homeKind == 'public'
              ? {'kind': 'public'}
              : {
                  'kind': 'conversation',
                  'conversation': {
                    'id': 'c1',
                    'name': 'general',
                    'type': 'channel',
                  },
                },
          'fromAnotherServer': outsider,
        },
      ),
    };
  }

  final report = find.text('Report abuse');

  testWidgets("another server's reader can report a public Artifact", (
    tester,
  ) async {
    answer(outsider: true);
    await open(tester);
    expect(report, findsOneWidget);

    await tester.tap(report);
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
    final mail = opened.single;
    expect(mail.scheme, 'mailto');
    expect(mail.path, 'contact@raft.build');
    expect(
      Uri.splitQueryString(mail.query),
      {
        'subject': 'Report an Artifact',
        'body': 'https://app.raft.build/artifacts/$artifactShort',
      },
      reason: 'the mail names the Artifact it is about',
    );
  });

  testWidgets('a member of its own server is not offered it', (tester) async {
    answer(outsider: false);
    await open(tester);
    expect(report, findsNothing);
  });

  testWidgets("an outsider's non-public Artifact is not offered it", (
    tester,
  ) async {
    answer(outsider: true, homeKind: 'conversation');
    await open(tester);
    expect(report, findsNothing);
  });
}
