// Run from apps/raft_flutter:
//   ARTIFACT_DETAILS_OUT=/abs/dir ../../tool/flutter test \
//     tool/captures/artifact_details_capture_test.dart
//
// Flutter-only captures of the Artifact viewer's Details surface (#334) in
// both themes at both widths: a bottom sheet at 390x844 (the head folds the
// trigger into the ⋯ menu there) and a dialog card at 1280x900.
// `showRaftForm`'s own breakpoint is 768. Skipped unless ARTIFACT_DETAILS_OUT
// names a directory.
//
// The fixtures answer all four of the surface's sections at once — Status,
// Linked from (all three of its groups), Who's seen it (here now, the reader,
// and a read position) and the Artifacts opened lately here. Neither viewport
// holds that much in one frame, and the fixtures are not trimmed until one
// does: a surface cut down to fit is a shot of less, not a shot of this. Each
// size is shot at the top and again at the end of its scroll.
//
// Eight files: details-<theme>-<phone|desktop>-<top|end>.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_recent.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/server_rollout_flags.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../test/flutter_test_config.dart' show RaftTestBinding;
import '../../test/parity/parity_harness.dart' show loadParityFonts;
import '../../test/support/artifact_fake_client.dart';
import '../../test/support/fake_artifact_webview.dart';

/// One actor of the presence answer. `artifactActor()` is always `u1`, which
/// is the reader's own id, and a presence list of the reader alone has no
/// section at all (R4) — so everybody else here is built by hand.
Map<String, Object?> _who(String id, String name, {String type = 'user'}) => {
  'type': type,
  'id': id,
  'name': name.toLowerCase(),
  'displayName': name,
  'avatarUrl': null,
};

void main() {
  RaftTestBinding.showShadows();
  final out = Platform.environment['ARTIFACT_DETAILS_OUT'];
  if (out == null) {
    test('details capture (set ARTIFACT_DETAILS_OUT)', () {}, skip: true);
    return;
  }
  const viewerRoute = 'GET /artifacts/$artifactId';
  const presenceRoute = 'GET /artifacts/$artifactId/presence';
  const backlinksRoute = 'GET /artifacts/$artifactId/backlinks';
  const otherArtifact = 'pt_1f0c2a6e-5f2f-4d0a-9b3a-2c7c1d8e4f55';
  const thirdArtifact = 'pt_2a7b3c4d-5e6f-4071-8293-a4b5c6d7e8f9';
  const widths = {'phone': Size(390, 844), 'desktop': Size(1280, 900)};
  const themes = {'light': false, 'dark': true};

  for (final MapEntry(key: theme, value: dark) in themes.entries) {
    for (final MapEntry(key: width, value: size) in widths.entries) {
      testWidgets('$theme $width', (t) async {
        await t.runAsync(loadParityFonts);
        FakeArtifactWebView.reset();
        WebViewPlatform.instance = FakeArtifactWebView();
        final client = ArtifactFakeClient();
        final w = WorkspaceController(client)
          ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
        addTearDown(w.dispose);

        // The viewer stands beside #design: the conversation names the recent
        // section's heading and its own channel row, and the reader's channel
        // list is what lets a backlink discussion be named and counted.
        // A test-only member in a file the analyzer does not see as a test
        // (it lives under tool/, and `flutter test` runs it all the same).
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues(const {});
        addTearDown(DevicePreferences.reset);
        await DevicePreferences.load();
        FeatureFlagMemory.write(serverRolloutMemoryScope(w), {
          ChannelSideFlags.taskV2Key: true,
        });
        final design = RaftChannel({
          'id': 'c1',
          'name': 'design',
          'type': 'channel',
          'joined': true,
        });
        w
          ..channels = [design]
          ..channel = design
          ..section = 'chat';

        // Status: settled, by somebody else, so the line under the pill says
        // a name rather than "You".
        client.answers[viewerRoute] = (_) => {
          ...artifactViewerJson(),
          'card': {
            ...artifactCardJson(version: 2, latest: 2, title: 'Release gates'),
            'settled': {
              'by': _who('u2', 'Remy'),
              'at': '2026-11-20T09:30:00.000Z',
              'version': 2,
            },
          },
        };

        // Who's seen it: one person here now, the reader, and one who
        // stopped on an older version — the row that says both "Updated
        // since" and when they read it, which is the longest trailing meta
        // the list draws and the one the 1280 shot has to hold whole.
        client.answers[presenceRoute] = (_) => {
          'viewing': [
            {
              'actor': _who('u2', 'Remy'),
              'state': 'viewing',
              'path': null,
              'since': '2026-11-20T09:00:00.000Z',
            },
          ],
          'readCurrentVersion': const [],
          'readOtherVersion': [
            {
              'actor': _who('u3', 'Niko'),
              'at': '2026-11-18T09:00:00.000Z',
              'version': 1,
            },
          ],
          'ownRead': null,
        };

        // Linked from: the Artifact's own original message, one Artifact
        // whose current version links it, and one more discussion — Web's
        // three groups, each with one row.
        Map<String, Object?> links(
          String id, {
          String excerpt = 'see this',
          bool origin = false,
        }) => {
          'messageId': id,
          'conversationId': 'c1',
          'author': _who('u3', 'Niko'),
          'createdAt': '2026-11-20T09:00:00.000Z',
          'excerpt': excerpt,
          if (origin) 'isOrigin': true,
        };
        client.answers[backlinksRoute] = (_) => {
          'documents': {
            'items': [
              artifactCardJson(id: otherArtifact, title: 'The release brief'),
            ],
            'total': 1,
            'capped': false,
          },
          'discussions': {
            'items': [
              links('m1', excerpt: 'Saved the gates here', origin: true),
              links('m2', excerpt: 'Linked it again for the review'),
            ],
            'total': 2,
            'capped': false,
          },
        };

        // Recently opened here: one other Artifact, so the list is a switcher
        // (R5) and the Artifact in front is drawn among them, marked. The
        // viewer records itself when its data lands.
        final opening = DateTime.now().millisecondsSinceEpoch;
        rememberArtifactRecent(
          w,
          'c1',
          ArtifactRecentEntry(
            id: artifactLinkId(thirdArtifact),
            title: 'Gate triage notes',
            version: 4,
            openedAt: opening - const Duration(hours: 3).inMilliseconds,
          ),
        );

        t.view.physicalSize = size * 3;
        t.view.devicePixelRatio = 3;
        addTearDown(t.view.reset);
        final key = GlobalKey();
        final raft = raftTheme(dark: dark);
        await t.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: raft,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: RepaintBoundary(
                key: key,
                child: RaftTooltipProvider(child: child!),
              ),
            ),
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
        for (var i = 0; i < 20; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }

        // The head keeps the trigger at desktop width and folds it into ⋯
        // below 768, so the capture presses whichever is there — the same
        // walk as `artifact_details_test.dart`'s `openDetails`.
        final trigger = find.byKey(const ValueKey('artifact-details-trigger'));
        if (trigger.evaluate().isEmpty) {
          await t.tap(
            find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
          );
          await t.pumpAndSettle();
          await t.tap(find.text('Details'));
        } else {
          await t.tap(trigger);
        }
        await t.pumpAndSettle();

        // Every section is answered, so every section must be in the shot.
        for (final id in const ['status', 'backlinks', 'presence', 'recent']) {
          expect(
            find.byKey(ValueKey('artifact-details-$id')),
            findsOneWidget,
            reason: 'the $id section is missing from the $theme $width shot',
          );
        }
        // The longest trailing meta the list draws, whole in every shot: the
        // name is the half that gives way (`ArtifactPresence.tsx:212-219`),
        // so a row never loses when they read it. The measurement is printed
        // because it is the number the 1280 card has to have room for.
        final when = find.byKey(
          const ValueKey('artifact-presence-when-user:u3'),
        );
        final row = find.byKey(const ValueKey('artifact-presence-row-user:u3'));
        final measured =
            'META $theme $width meta=${t.getSize(when).width} '
            'row=${t.getSize(row).width}';
        expect(
          t.renderObject<RenderParagraph>(when).didExceedMaxLines,
          isFalse,
          reason: 'the $theme $width shot cuts "Updated since · …"',
        );

        final scroller = find.ancestor(
          of: find.byKey(const ValueKey('artifact-details-status')),
          matching: find.byType(Scrollable),
        );
        final position = t.state<ScrollableState>(scroller.first).position;
        stderr.writeln('$measured below=${position.maxScrollExtent}');

        Future<void> shot(String name) async {
          await t.pump(const Duration(milliseconds: 400));
          await t.pump(const Duration(milliseconds: 400));
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 3);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            File('$out/details-$name.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }

        // Neither the 844-high sheet nor the 900-high card holds this much
        // at once (measured: 149.4 logical pixels below the sheet's fold,
        // 43.0 below the card's — the `below=` the line above prints), and
        // the answer is not a smaller fixture — a surface trimmed until it
        // fits is a shot of less, not a shot of this. So: the top, and, where
        // there is more below it, the end.
        await shot('$theme-$width-top');
        if (position.maxScrollExtent > 0) {
          position.jumpTo(position.maxScrollExtent);
          await t.pump();
          await shot('$theme-$width-end');
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
