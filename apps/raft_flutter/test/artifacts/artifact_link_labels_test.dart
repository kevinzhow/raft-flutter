import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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

/// W45-11-06: a framed Artifact's bare links to other Artifacts show the target's live title, or
/// Raft's "Deleted" / "No access to this", as the links route answers them for this reader
/// (Web v1.45 useArtifactLinkLabels, artifactLinkLabels). Driven through the links route's
/// fixtures and the wrapper page's bridge.
void main() {
  const base = 'https://app.raft.build/artifacts';
  const roadmap = '$base/AAAAAAAAAAAAAAAAAAAAAA';
  const pinned = '$base/AAAAAAAAAAAAAAAAAAAAAA/v/2';
  const gone = '$base/AAAAAAAAAAAAAAAAAAAAAA/v/9';
  const deleted = '$base/BBBBBBBBBBBBBBBBBBBBBB';
  const hidden = '$base/CCCCCCCCCCCCCCCCCCCCCC';
  const worded = '$base/DDDDDDDDDDDDDDDDDDDDDD';
  const secret = '$base/EEEEEEEEEEEEEEEEEEEEEE';
  const linksPath = '/artifacts/$artifactId/links?version=1';

  Map<String, Object?> link(
    String href,
    Map<String, Object?> target, {
    bool bare = true,
    int? version,
    bool authorSees = true,
    String path = 'probe.html',
  }) => {
    'href': href,
    'path': path,
    'bare': bare,
    'id': 'pt_00000000-0000-4000-8000-000000000001',
    'version': version,
    'target': target,
    'authorSees': authorSees,
  };

  Map<String, Object?> linksJson({int version = 1}) => {
    'version': version,
    'links': [
      link(roadmap, {'state': 'ok', 'title': '  Roadmap ', 'kind': 'markdown'}),
      link(pinned, {
        'state': 'ok',
        'title': 'Roadmap',
        'kind': 'html',
        'versionExists': true,
      }, version: 2),
      link(gone, {
        'state': 'ok',
        'title': 'Roadmap',
        'kind': 'html',
        'versionExists': false,
      }, version: 9),
      link(deleted, {'state': 'deleted'}),
      link(hidden, {'state': 'unavailable'}),
      link(worded, {
        'state': 'ok',
        'title': 'Spec',
        'kind': 'html',
      }, bare: false),
      link(secret, {
        'state': 'ok',
        'title': 'Payroll',
        'kind': 'csv',
      }, authorSees: false),
      // The same address again, in another file: the first label stands.
      link(roadmap, {
        'state': 'ok',
        'title': 'Other',
        'kind': 'html',
      }, path: 'more.html'),
    ],
  };

  String labelsScript(String deletedWord, String unavailableWord) =>
      'RaftArtifactHost.linkLabels(${jsonEncode([
        {'href': roadmap, 'text': 'Roadmap', 'tag': 'artifact-markdown'},
        {'href': pinned, 'text': 'Roadmap · v2', 'tag': 'artifact-html'},
        {'href': deleted, 'text': deletedWord, 'tag': 'artifact-deleted'},
        {'href': hidden, 'text': unavailableWord, 'tag': 'artifact-unavailable'},
      ])})';

  Iterable<String> labelCalls() => FakeArtifactWebView.scripts.where(
    (script) => script.startsWith('RaftArtifactHost.linkLabels('),
  );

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

  Future<void> open(WidgetTester tester, {Locale? locale}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final voiceOver = ValueNotifier(false);
    addTearDown(voiceOver.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: ArtifactWorkspaceViewer(
            session: ArtifactSession.of(w),
            target: const ArtifactLinkTarget(artifactId),
            page: true,
            onClose: () {},
            operatingSystem: 'android',
            voiceOver: voiceOver,
            hostScript: () async => '/* host */',
            save: (_, name, _) async => '/tmp/$name',
            openExternal: (_) async => true,
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  void send(String type, Object? detail) {
    final nonce = RegExp(r'data-bridge-nonce="([^"]+)"')
        .firstMatch(FakeArtifactWebView.html!)!
        .group(1)!;
    FakeArtifactWebView.post(
      jsonEncode({'nonce': nonce, 'type': type, 'detail': detail}),
    );
  }

  void answerViewer({String kind = 'html'}) =>
      client.answers['GET /artifacts/$artifactId'] = (_) =>
          artifactViewerJson(card: artifactCardJson(kind: kind));

  testWidgets('a framed version\'s bare links to other Artifacts get their '
      'titles, "Deleted" and "No access to this"', (tester) async {
    answerViewer();
    client.answers['GET $linksPath'] = (_) => linksJson();
    await open(tester);
    expect(
      labelCalls(),
      isEmpty,
      reason: 'nothing is given before the display is mounted',
    );
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), [labelsScript('Deleted', 'No access to this')]);
    expect(client.requests.where((r) => r == 'GET $linksPath'), hasLength(1));
  });

  testWidgets('the words follow the reader\'s language (Web zh-cn)', (
    tester,
  ) async {
    answerViewer();
    client.answers['GET $linksPath'] = (_) => linksJson();
    await open(tester, locale: const Locale('zh', 'CN'));
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), [labelsScript('已删除', '无权访问')]);
  });

  testWidgets('an answer for another version labels nothing', (tester) async {
    answerViewer();
    client.answers['GET $linksPath'] = (_) => linksJson(version: 2);
    await open(tester);
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), isEmpty);
    expect(client.requests, contains('GET $linksPath'));
  });

  testWidgets(
    'a refused links route labels nothing and the frame still loads',
    (tester) async {
      answerViewer();
      client.answers['GET $linksPath'] = (_) => RaftApiException.response(
        'Too many',
        status: 429,
        body: {'error': 'Too many', 'code': 'RATE_LIMITED'},
      );
      await open(tester);
      send('ready', {});
      send('outcome', {'state': 'loaded'});
      await tester.pump();
      expect(labelCalls(), isEmpty);
      expect(
        find.byKey(const ValueKey('artifact-splash-starting')),
        findsNothing,
      );
    },
  );

  testWidgets('a retried frame gives the same labels without asking again', (
    tester,
  ) async {
    answerViewer();
    client.answers['GET $linksPath'] = (_) => linksJson();
    client.answers['POST /artifacts/$artifactId/frame'] = (_) =>
        artifactFrameJson('retry');
    await open(tester);
    send('ready', {});
    await tester.pump();
    send('fallback', {
      'fallback': {'kind': 'failed'},
    });
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('artifact-frame-retry')));
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    FakeArtifactWebView.scripts.clear();
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), [labelsScript('Deleted', 'No access to this')]);
    expect(client.requests.where((r) => r == 'GET $linksPath'), hasLength(1));
  });

  testWidgets('after the workspace authority changes, a retried frame gets no '
      'labels read under the old one', (tester) async {
    answerViewer();
    client.answers['GET $linksPath'] = (_) => linksJson();
    client.answers['POST /artifacts/$artifactId/frame'] = (_) =>
        artifactFrameJson('retry');
    await open(tester);
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), [labelsScript('Deleted', 'No access to this')]);
    // Another server and role: the viewer's reads under the owner's authority are not this
    // reader's.
    w.server = RaftRecord({'id': 's2', 'role': 'member', 'name': 'Other'});
    await tester.pump();
    send('fallback', {
      'fallback': {'kind': 'failed'},
    });
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('artifact-frame-retry')));
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    FakeArtifactWebView.scripts.clear();
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), isEmpty);
  });

  Map<String, Object?> titled(String title, {int version = 1}) => {
    'version': version,
    'links': [
      link(roadmap, {'state': 'ok', 'title': title, 'kind': 'markdown'}),
    ],
  };

  String titledScript(String title) =>
      'RaftArtifactHost.linkLabels(${jsonEncode([
        {'href': roadmap, 'text': title, 'tag': 'artifact-markdown'},
      ])})';

  testWidgets('a links route that was unavailable is asked again by the '
      'retried frame', (tester) async {
    answerViewer();
    var asks = 0;
    client.answers['GET $linksPath'] = (_) => ++asks == 1
        ? RaftApiException.response(
            'Unavailable',
            status: 503,
            body: {'error': 'Unavailable', 'code': 'CONTENT_UNAVAILABLE'},
          )
        : titled('Recovered title');
    client.answers['POST /artifacts/$artifactId/frame'] = (_) =>
        artifactFrameJson('retry');
    await open(tester);
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), isEmpty);
    send('fallback', {
      'fallback': {'kind': 'failed'},
    });
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('artifact-frame-retry')));
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    send('ready', {});
    await tester.pump();
    expect(labelCalls(), [titledScript('Recovered title')]);
    expect(asks, 2);
  });

  testWidgets('switching versions and back asks the links route again, so '
      'a renamed target shows its new title', (tester) async {
    client.answers['GET /artifacts/$artifactId'] = (_) => artifactViewerJson(
      card: artifactCardJson(version: 2, latest: 2),
      versions: [1, 2],
    );
    client.answers['GET /artifacts/$artifactId?version=1'] = (_) =>
        artifactViewerJson(
          card: artifactCardJson(version: 1, latest: 2, pinned: true),
          versions: [1, 2],
        );
    var latestAsks = 0;
    client.answers['GET /artifacts/$artifactId/links?version=2'] = (_) =>
        titled(++latestAsks == 1 ? 'Roadmap' : 'Renamed roadmap', version: 2);
    client.answers['GET /artifacts/$artifactId/links?version=1'] = (_) =>
        titled('Roadmap');
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await tester.pump();
      }
      send('ready', {});
      await tester.pump();
    }

    await open(tester);
    send('ready', {});
    await tester.pump();
    expect(labelCalls().last, titledScript('Roadmap'));
    await tester.tap(find.byKey(const ValueKey('artifact-version-badge')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('artifact-version-row-1')));
    await settle();
    expect(find.text('Viewing v1'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-back-to-latest')),
    );
    await settle();
    expect(find.text('Viewing v1'), findsNothing);
    expect(latestAsks, 2);
    expect(labelCalls().last, titledScript('Renamed roadmap'));
  });

  testWidgets('a PDF has no links to label: nothing is asked', (tester) async {
    answerViewer(kind: 'pdf');
    await open(tester);
    send('ready', {});
    await tester.pump();
    expect(client.requests.where((r) => r.contains('/links')), isEmpty);
    expect(labelCalls(), isEmpty);
  });
}
