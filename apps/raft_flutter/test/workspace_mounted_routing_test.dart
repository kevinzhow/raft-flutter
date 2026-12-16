import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';

import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_side_cards.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/thread_object_window.dart';
import 'package:raft_flutter/features/attachment_view.dart';
import 'package:raft_flutter/features/task_content_slot.dart';

import 'workspace_source_location_contract_test.dart' show pageFixture;
import 'shell_artifact_place_test.dart' show mountArtifactThread, card, viewer;
import 'task_surface_test.dart' show flush;

void main() {
  testWidgets(
    'mounted header, existing thread tab and attachment route to records',
    (t) async {
      final (w, _) = await pageFixture(t, section: 'chat');
      final model = WorkspacePanes(workspaceObjectModules());
      final router = OpenObjectRouter(model)
        ..enabled = true
        ..registered = true
        ..anchor = 'channel:c1'
        ..visible = ((_) => true)
        ..fileCanTab = ((_, _) => true);
      WorkspaceObjectRouting.debugRouter(w, router);
      addTearDown(() => WorkspaceObjectRouting.debugRouter(w, null));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttachmentView(
              controller: w,
              metadata: const {
                'id': 'f',
                'filename': 'report.pdf',
                'mimeType': 'application/pdf',
                'sizeBytes': 10,
              },
            ),
          ),
        ),
      );
      await flush(t);
      for (final card in [ChannelSideCard.tasks, ChannelSideCard.files]) {
        ChannelSideCards.press(w, card, shown: false);
        expect(
          model.tabs.values.any((tab) => tab.ref.fields['panel'] == card.name),
          true,
        );
        ChannelSideCards.press(w, card, shown: true);
        expect(
          model.tabs.values.any((tab) => tab.ref.fields['panel'] == card.name),
          false,
        );
      }
      final thread = ObjectRef('thread', {
        'parentMessageId': 'parent',
        'channelId': 'c1',
      });
      model.open('channel:c1', thread);
      openThreadReplies(
        t.element(find.byType(AttachmentView)),
        w,
        RaftMessage({'id': 'parent', 'channelId': 'c1', 'content': 'parent'}),
      );
      expect(model.tabs.values.single.openSeq, 2);
      await t.tap(find.text('report.pdf'));
      await flush(t);
      expect(model.tabs.values.any((tab) => tab.key == 'file:f'), true);
      final recorded = model.tabs.length;
      expect(
        openTaskFromList(w, {
          'kind': 'task',
          'taskId': 'task-1',
          'parentChannelId': 'c1',
        }, wide: true),
        true,
      );
      expect(model.tabs.length, recorded);
      expect(w.location.query('task'), 'c1:task:task-1');
      await t.pumpWidget(const SizedBox());
    },
  );

  for (final enabled in [false, true]) {
    for (final size in [
      const Size(390, 844),
      const Size(856, 944),
      const Size(1600, 900),
    ]) {
      testWidgets('mounted artifact entry flag=$enabled size=$size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final c = await mountArtifactThread(t);
        final model = WorkspacePanes(workspaceObjectModules());
        final router = OpenObjectRouter(model)
          ..enabled = enabled
          ..registered = true
          ..anchor = 'activity';
        WorkspaceObjectRouting.debugRouter(c.w, router);
        addTearDown(() => WorkspaceObjectRouting.debugRouter(c.w, null));
        final before = c.w.location.uri;
        await t.tap(card);
        await flush(t);
        await t.pumpAndSettle();
        if (enabled) {
          expect(model.tabs.values.single.ref.kind, 'artifact');
          expect(c.w.location.uri, before);
          expect(viewer, findsNothing);
          await t.tap(card);
          await flush(t);
          expect(model.tabs.length, 1);
          expect(model.tabs.values.single.openSeq, 2);
        } else {
          expect(model.tabs, isEmpty);
          expect(viewer, findsOneWidget);
        }
      });
    }
  }
}
