import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/workspace/workspace_content_host.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/features/artifacts/artifact_comments_panel.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/artifact_fake_client.dart';

/// Set RAFT_SHELL_SHOTS to a directory to keep the rendered screenshots.
final shotsDir = Platform.environment['RAFT_SHELL_SHOTS'];

void main() {
  setUpAll(() async {
    for (final family in [
      'SpaceGrotesk',
      'SpaceMono',
      'Inter',
      'Geist',
      'GeistMono',
    ]) {
      await (FontLoader('packages/raft_ui/$family')..addFont(
            rootBundle.load('packages/raft_ui/assets/fonts/$family.ttf'),
          ))
          .load();
    }
  });
  for (final dark in [false, true]) {
    for (final size in [const Size(390, 844), const Size(1280, 800)]) {
      testWidgets('loaded artifact shell $size $dark', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final client = ArtifactFakeClient();
        client.answers['GET /artifacts/$artifactId'] = (_) =>
            artifactViewerJson(frame: false);
        final w = WorkspaceController(client)
          ..server = RaftRecord({'id': 's1', 'role': 'owner'});
        final r = OpenObjectRouter(WorkspacePanes(workspaceObjectModules()))
          ..anchor = 'channel:c1'
          ..enabled = true;
        r.panes.open(
          'channel:c1',
          ObjectRef('artifact', {'artifactId': artifactId, 'version': 1}),
        );
        // The API wrapper encodes pinned versions in the path.
        client.answers['GET /artifacts/$artifactId?version=1'] = (_) =>
            artifactViewerJson(frame: false);
        final key = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: RepaintBoundary(
              key: key,
              child: Material(
                child: WorkspaceShell(
                  router: r,
                  enabled: true,
                  label: (_) => 'Artifact',
                  content: (_, state) => WorkspaceContentHost(
                    workspace: w,
                    state: state,
                    onClose: () {},
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        );
        for (var i = 0; i < 8; i++) {
          await t.pump();
        }
        expect(find.text('probe'), findsWidgets);
        final viewerState = t.state(find.byType(ArtifactWorkspaceViewer));
        r.onChanged?.call(false);
        await t.pump();
        expect(
          t.state(find.byType(ArtifactWorkspaceViewer)),
          same(viewerState),
        );
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = (await t.runAsync(() => boundary.toImage()))!;
        final bytes = await t.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.png),
        );
        image.dispose();
        if (shotsDir != null) {
          await t.runAsync(
            () => File(
              '$shotsDir/s1-artifact-loaded-${dark ? 'dark' : 'light'}-${size.width.toInt()}x${size.height.toInt()}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List()),
          );
        }
        final focused = ObjectRef('artifact', {
          'artifactId': artifactId,
          'version': 1,
          'commentId': 'comment-1',
        });
        r.openInShell(
          focused,
          const OpenOptions(source: OpenSource.conversation, asTab: true),
        );
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final panel = t.widget<ArtifactCommentsPanel>(
          find.byType(ArtifactCommentsPanel),
        );
        expect(panel.initialComment, 'comment-1');
        final landing = panel.landingKey;
        r.onChanged?.call(false);
        await t.pump();
        expect(
          t
              .widget<ArtifactCommentsPanel>(find.byType(ArtifactCommentsPanel))
              .landingKey,
          landing,
        );
        r.openInShell(
          focused,
          const OpenOptions(source: OpenSource.conversation, asTab: true),
        );
        for (var i = 0; i < 3; i++) {
          await t.pump();
        }
        expect(
          t
              .widget<ArtifactCommentsPanel>(find.byType(ArtifactCommentsPanel))
              .landingKey,
          landing + 1,
        );
        if (size.width < 768) {
          await t.binding.handlePopRoute();
          await t.pump(const Duration(seconds: 1));
          await t.pump();
        }
        await t.tap(
          find.byKey(ValueKey('shell-close-${r.panes.tabs.keys.single}')),
        );
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        await t.pump();
        expect(viewerState.mounted, false);
        await t.pumpWidget(const SizedBox());
        w.dispose();
      });
    }
  }
}
