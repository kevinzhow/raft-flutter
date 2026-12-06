import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_composer.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_store.dart';
import 'package:raft_flutter/features/artifacts/artifact_review_batch_bar.dart';
import 'package:raft_flutter/features/artifacts/artifact_review_store.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

const _artifact = '/artifacts/$artifactId';
const _drafts = '$_artifact/review/drafts';
final _bar = find.byKey(const ValueKey('artifact-review-batch-bar'));
final _toast = find.byKey(const ValueKey('raft-toast'));

/// The review batch bar at the bottom of a phone under the app toast host,
/// one private draft loaded, a toast showing above the bar. [shown] removes
/// the bar with a rebuild above the toast host, so the toast portal, rebuilt
/// by the same pass, measures its floors in the frame the bar leaves.
Future<RaftToastController> _mount(
  WidgetTester t,
  ValueNotifier<bool> shown,
) async {
  final client = ArtifactFakeClient();
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'owner'});
  client.answers.addAll({
    'GET $_artifact/comments': (_) => {'comments': []},
    'GET $_drafts': (_) => {
      'drafts': [
        {
          'id': 'draft-one',
          'version': 1,
          'target': {'scope': 'artifact'},
          'body': [
            {'type': 'text', 'text': 'My private draft'},
          ],
        },
      ],
    },
  });
  final discussion = ArtifactCommentStore(workspace, artifactId);
  final review = ArtifactReviewStore(discussion);
  final composer = ValueNotifier<ArtifactReviewComposerState>((
    engaged: false,
    editingDraft: false,
  ));
  final toasts = RaftToastController();
  addTearDown(() async {
    toasts.dispose();
    composer.dispose();
    review.dispose();
    discussion.dispose();
    workspace.dispose();
    await client.dispose();
  });
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (context, bar, _) => RaftToastHost(
          controller: toasts,
          child: Scaffold(
            body: Column(
              children: [
                const Spacer(),
                if (bar)
                  ArtifactReviewBatchBar(
                    review: review,
                    version: 1,
                    onSent: () {},
                    onDiscarded: () {},
                    commentsOpen: false,
                    composerState: composer,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await t.runAsync(() => Future<void>.delayed(Duration.zero));
  await t.pumpAndSettle();
  expect(_bar, findsOneWidget);
  toasts.show('Saved as a draft.');
  await t.pump(const Duration(milliseconds: 100));
  expect(_toast, findsOneWidget);
  // The bar is a floor: the toast stands above it.
  expect(t.getRect(_toast).bottom, lessThan(t.getRect(_bar).top));
  return toasts;
}

void main() {
  testWidgets('a batch bar leaving the tree under a toast is not measured', (
    t,
  ) async {
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final toasts = await _mount(t, shown);

    shown.value = false;
    await t.pump();
    expect(t.takeException(), isNull);
    expect(_bar, findsNothing);
    expect(_toast, findsOneWidget);

    toasts.clear();
    await t.pumpAndSettle();
  });
}
