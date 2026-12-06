import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/platform/native_sharing.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

// Web 1.45 ArtifactShareMenu's phone rows (#proj-workspace:#435): Share to
// other apps hands the address to the system share sheet, and Send as file
// the version's one file (a single-file Artifact that is not an HTML page,
// at most 50 MB, of the reader's own server). They are offered where the
// share sheet is (Android, iOS: `app.raft/sharing`), never fire before the
// press, and Send as file's read stops with the panel, the server or the
// version shown.

const _viewerRoute = 'GET /artifacts/$artifactId';
const _fileRoute = 'GET /artifacts/$artifactId/files/probe.txt?version=1';
const _address = 'https://app.raft.build/artifacts/$artifactShort';
const _channel = MethodChannel('test.raft/sharing');

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;
  late Directory staging;
  late List<Map<Object?, Object?>> shares;
  late NativeSharing sharing;
  Object? shareFailure;

  /// Android's bridge: a sheet stays open (its call pending) until it is
  /// dismissed, and a share asked meanwhile is refused as `busy`.
  late bool holdSheet;
  Completer<void>? openSheet;
  late int refusedBusy;

  Map<String, Object?> viewerJson({
    String kind = 'text',
    List<Map<String, Object?>>? files,
    Map<String, Object?> home = const {
      'kind': 'conversation',
      'conversation': {'id': 'c1', 'name': 'general', 'type': 'channel'},
    },
    bool fromAnotherServer = false,
  }) => {
    ...artifactViewerJson(
      frame: false,
      files:
          files ??
          [
            {'path': 'probe.txt', 'kind': kind, 'sizeBytes': 13, 'entry': true},
          ],
    ),
    'card': {
      ...artifactCardJson(kind: kind),
      'home': home,
      'fromAnotherServer': ?(fromAnotherServer ? true : null),
    },
  };

  setUp(() {
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
    client.answers.addAll({
      _viewerRoute: (_) => viewerJson(),
      _fileRoute: (_) => 'Artifact text',
      'GET /artifacts/$artifactId/comments': (_) => {'comments': []},
      'GET /artifacts/$artifactId/review/drafts': (_) => {'drafts': []},
    });
    staging = Directory.systemTemp.createTempSync('artifact-share-test');
    shares = [];
    shareFailure = null;
    holdSheet = false;
    openSheet = null;
    refusedBusy = 0;
    sharing = NativeSharing(
      channel: _channel,
      supported: true,
      ios: false,
      readContent: (_) => const Stream.empty(),
      stagingDirectory: () async => staging,
      temporaryDirectory: () async => staging,
      incomingDirectory: () async => staging,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          if (call.method != 'share') return null;
          if (holdSheet && openSheet != null) {
            refusedBusy++;
            throw PlatformException(code: 'busy');
          }
          final arguments = Map<Object?, Object?>.of(call.arguments as Map);
          final path = arguments['path'];
          if (path is String) {
            arguments['bytes'] = File(path).readAsStringSync();
          }
          shares.add(arguments);
          if (shareFailure case final failure?) throw failure;
          if (holdSheet) {
            final sheet = openSheet = Completer<void>();
            await sheet.future;
            openSheet = null;
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    w.dispose();
    await client.dispose();
    if (staging.existsSync()) staging.deleteSync(recursive: true);
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.android),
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
              page: true,
              onClose: () {},
              operatingSystem: 'android',
              sharing: sharing,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the real file system answer (the private copy is written to
  /// disk), pumping between, until [done] or a bound.
  Future<void> settle(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  /// Ends the viewer, which drops its private copy (and the copy's expiry).
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester, () => false);
  }

  final panel = find.byKey(const ValueKey('artifact-share-panel'));
  final otherApps = find.byKey(const ValueKey('artifact-share-other-apps'));
  final sendFile = find.byKey(const ValueKey('artifact-share-send-file'));

  Future<void> openShare(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
  }

  int fileReads() => client.requests.where((r) => r == _fileRoute).length;

  testWidgets('Share to other apps hands the address to the share sheet, and '
      'only on the press', (tester) async {
    await open(tester);
    await openShare(tester);
    expect(otherApps, findsOneWidget);
    expect(shares, isEmpty);
    await tester.tap(otherApps);
    await tester.pumpAndSettle();
    expect(shares, [
      {'text': _address, 'mimeType': 'text/plain', 'title': 'probe'},
    ]);
    expect(find.text('Share failed'), findsNothing);
  });

  testWidgets('a share sheet that fails says Share failed', (tester) async {
    shareFailure = PlatformException(code: 'share_unavailable');
    await open(tester);
    await openShare(tester);
    await tester.tap(otherApps);
    await tester.pumpAndSettle();
    expect(shares, hasLength(1));
    expect(find.text('Share failed'), findsOneWidget);
  });

  testWidgets('Send as file reads the one file on the press and hands a '
      'private copy of it to the share sheet', (tester) async {
    await open(tester);
    await openShare(tester);
    final before = fileReads();
    expect(sendFile, findsOneWidget);
    expect(shares, isEmpty, reason: 'nothing is shared before the press');

    await tester.tap(sendFile);
    await settle(tester, () => shares.isNotEmpty);
    expect(fileReads(), before + 1);
    expect(shares, hasLength(1));
    final share = shares.single;
    expect(share['mimeType'], 'text/plain');
    expect(share['bytes'], 'Artifact text');
    final path = share['path']! as String;
    expect(path.split(Platform.pathSeparator).last, 'probe.txt');
    expect(path, startsWith(staging.path));
    await close(tester);
    expect(File(path).existsSync(), isFalse, reason: 'the copy goes too');
  });

  for (final (name, json) in [
    ('an HTML page', () => viewerJson(kind: 'html')),
    (
      'several files',
      () => viewerJson(
        files: [
          {'path': 'probe.txt', 'kind': 'text', 'entry': true},
          {'path': 'more.txt', 'kind': 'text', 'entry': false},
        ],
      ),
    ),
    (
      'a file over 50 MB',
      () => viewerJson(
        files: [
          {
            'path': 'probe.txt',
            'kind': 'text',
            'sizeBytes': 50 * 1024 * 1024 + 1,
            'entry': true,
          },
        ],
      ),
    ),
    (
      "another server's reader",
      () => viewerJson(home: {'kind': 'public'}, fromAnotherServer: true),
    ),
  ]) {
    testWidgets('no Send as file for $name', (tester) async {
      client.answers[_viewerRoute] = (_) => json();
      await open(tester);
      await openShare(tester);
      expect(panel, findsOneWidget);
      expect(otherApps, findsOneWidget);
      expect(sendFile, findsNothing);
    });
  }

  testWidgets('closing Share while the file is read shares nothing', (
    tester,
  ) async {
    await open(tester);
    await openShare(tester);
    final held = Completer<Object?>();
    client.answers[_fileRoute] = (_) => held.future;
    await tester.tap(sendFile);
    await tester.pump();
    expect(
      tester.widget<RaftListRow>(sendFile).disabled,
      isTrue,
      reason: 'the row waits while the file is read',
    );
    Navigator.of(tester.element(panel)).pop();
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    held.complete('Artifact text');
    await settle(tester, () => false);
    expect(shares, isEmpty);
    expect(staging.listSync(recursive: true), isEmpty);
  });

  testWidgets('another server chosen while the file is read shares nothing', (
    tester,
  ) async {
    await open(tester);
    await openShare(tester);
    final held = Completer<Object?>();
    client.answers[_fileRoute] = (_) => held.future;
    await tester.tap(sendFile);
    await tester.pump();
    w.server = RaftRecord({'id': 's2', 'role': 'owner', 'name': 'Other'});
    held.complete('Artifact text');
    await settle(tester, () => false);
    expect(shares, isEmpty);
    expect(staging.listSync(recursive: true), isEmpty);
    expect(find.text('Share failed'), findsNothing);
  });

  testWidgets('a second press on Share to other apps while the sheet is open '
      'asks for no second sheet and says nothing failed', (tester) async {
    holdSheet = true;
    await open(tester);
    await openShare(tester);
    await tester.tap(otherApps);
    await tester.pump();
    expect(
      tester.widget<RaftListRow>(sendFile).disabled,
      isTrue,
      reason: 'one share sheet at a time',
    );
    await tester.tap(otherApps);
    await tester.pump();
    await tester.tap(sendFile);
    await settle(tester, () => false);
    expect(shares, hasLength(1));
    expect(refusedBusy, 0);
    expect(find.text('Share failed'), findsNothing);
    openSheet!.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<RaftListRow>(otherApps).disabled, isFalse);
    expect(tester.widget<RaftListRow>(sendFile).disabled, isFalse);
  });

  for (final (name, row) in [
    ('Share to other apps', otherApps),
    ('Send as file', sendFile),
  ]) {
    testWidgets('$name refused because a sheet is already open is not '
        'called a failure', (tester) async {
      shareFailure = PlatformException(code: 'busy');
      await open(tester);
      await openShare(tester);
      await tester.tap(row);
      await settle(tester, () => shares.isNotEmpty);
      await tester.pumpAndSettle();
      expect(shares, hasLength(1));
      expect(find.text('Share failed'), findsNothing);
    });
  }

  testWidgets('another server chosen while the file is read stops the read '
      'at once', (tester) async {
    await open(tester);
    await openShare(tester);
    final held = Completer<Object?>();
    client.answers[_fileRoute] = (_) => held.future;
    await tester.tap(sendFile);
    await tester.pump();
    final read = client.streamCancellations.last!;
    expect(read.cancelled, isFalse);
    client.selectServer('s2');
    w.server = RaftRecord({'id': 's2', 'role': 'owner', 'name': 'Other'});
    w.notifyListeners();
    await tester.pump();
    expect(read.cancelled, isTrue);
    expect(panel, findsOneWidget);
    held.complete('Artifact text');
    await settle(tester, () => false);
    expect(shares, isEmpty);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('a 360x800 phone at text scale $scale shows every row without '
        'overflow', (tester) async {
      await open(tester, size: const Size(360, 800), textScale: scale);
      tester.takeException();
      await openShare(tester);
      expect(tester.takeException(), isNull);
      expect(_overflowing(panel), isEmpty);
      await tester.scrollUntilVisible(
        sendFile,
        40,
        scrollable: find
            .ancestor(of: sendFile, matching: find.byType(Scrollable))
            .first,
      );
      expect(sendFile.hitTestable(), findsOneWidget);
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
