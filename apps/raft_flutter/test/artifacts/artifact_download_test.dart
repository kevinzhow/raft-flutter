// #398: an Artifact's Download is not the viewer's. It shows its progress in
// a toast instead of holding the viewer, saves after the viewer closed, and a
// cut connection continues from the last byte with a Range request.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart' show ResponseBody;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/attachment_image_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../support/artifact_fake_client.dart';
import '../support/artifact_saves.dart';
import '../support/fake_artifact_webview.dart';

class _MemoryStore implements AttachmentImageByteStore {
  final values = <AttachmentImageStoreKey, Uint8List>{};
  @override
  Future<Uint8List?> read(AttachmentImageStoreKey key) async => values[key];
  @override
  Future<void> write(AttachmentImageStoreKey key, Uint8List bytes) async =>
      values[key] = bytes;
  @override
  Future<void> remove(AttachmentImageStoreKey key) async => values.remove(key);
  @override
  Future<void> purgeChannel(String identity, String channelId) async {}
  @override
  Future<void> purgeIdentity(String identity) async {}
}

final _file = Uint8List.fromList([for (var i = 0; i < 4000; i++) i % 241]);
const _path = 'GET /artifacts/$artifactId/files/report.pdf?version=1';

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;
  late List<(String, String, int)> saved;
  late Directory folder;
  late ValueNotifier<bool> shown;

  setUp(() {
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    client = ArtifactFakeClient();
    w = WorkspaceController(client, attachmentImageStore: _MemoryStore())
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
    saved = [];
    folder = Directory.systemTemp.createTempSync('raft-artifact-saves');
    shown = ValueNotifier(true);
    client.answers['GET /artifacts/$artifactId'] = (_) => artifactViewerJson(
      card: artifactCardJson(kind: 'pdf', title: 'report.pdf'),
      files: [
        {
          'path': 'report.pdf',
          'kind': 'pdf',
          'sizeBytes': _file.length,
          'entry': true,
        },
      ],
      frame: false,
    );
  });

  tearDown(() {
    shown.dispose();
    w.dispose();
    folder.deleteSync(recursive: true);
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final voiceOver = ValueNotifier(false);
    addTearDown(voiceOver.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        builder: (context, child) => RaftToastHost(child: child!),
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (_, on, _) => on
                ? ArtifactWorkspaceViewer(
                    session: ArtifactSession.of(w),
                    target: const ArtifactLinkTarget(artifactId),
                    page: true,
                    onClose: () {},
                    operatingSystem: 'android',
                    voiceOver: voiceOver,
                    hostScript: () async => '/* host */',
                    files: ArtifactSaves(saved, folder),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  Future<void> download(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await tester.pump();
  }

  bool toast(String text) => find
      .descendant(of: find.byType(RaftToastPortal), matching: find.text(text))
      .evaluate()
      .isNotEmpty;

  testWidgets('a download shows a progress toast and saves after the viewer '
      'closed', (tester) async {
    final gate = Completer<void>();
    client.answers[_path] = (_) => gate.future.then((_) => _file);
    await open(tester);
    await download(tester);
    await settleSaves(tester, () => toast('Downloading report.pdf'));
    expect(toast('Downloading report.pdf'), isTrue);

    shown.value = false;
    await tester.pump();
    expect(find.byType(ArtifactWorkspaceViewer), findsNothing);
    gate.complete();
    await settleSaves(tester, () => saved.isNotEmpty);
    expect(saved, [('report.pdf', 'application/pdf', _file.length)]);
    await settleSaves(tester, () => toast('Saved report.pdf'));
    expect(toast('Saved report.pdf'), isTrue);
    await tester.pump(const Duration(seconds: 9));
  });

  testWidgets('a cut download continues from the last byte with Range', (
    tester,
  ) async {
    var calls = 0;
    client.answers[_path] = (_) {
      if (calls++ > 0) return _file;
      // The connection dies after the first 1000 bytes.
      return ResponseBody(
        Stream.fromIterable([_file.sublist(0, 1000)])
            .followedBy(const SocketException('cut')),
        200,
        headers: {
          'content-length': ['${_file.length}'],
          'etag': ['"a1"'],
        },
      );
    };
    await open(tester);
    await download(tester);
    await settleSaves(tester, () => saved.isNotEmpty);
    expect(client.streamRanges, [null, 'bytes=1000-']);
    expect(saved, [('report.pdf', 'application/pdf', _file.length)]);
    expect(
      await tester.runAsync(
        () => File('${folder.path}/report.pdf').readAsBytes(),
      ),
      _file,
    );
    await tester.pump(const Duration(seconds: 9));
  });
}

extension on Stream<Uint8List> {
  /// This stream, then [error].
  Stream<Uint8List> followedBy(Object error) async* {
    yield* this;
    throw error;
  }
}
