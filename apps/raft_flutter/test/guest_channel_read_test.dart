import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/forward_messages_dialog.dart';
import 'package:raft_flutter/features/message_hover_toolbar.dart';
import 'package:raft_flutter/features/message_menu_targets.dart';
import 'package:raft_flutter/features/message_selection.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_context_transition_test.dart' show row;
import 'message_presentation_test.dart' show fixture;

/// Web never gates reading on the server-wide `viewChannel` capability: a
/// guest's channel list is already filtered by the server and the messages
/// endpoint answers per channel (`canGuestReadChannel`). The client must load
/// what a guest may read.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a guest loads a joined channel\'s messages', () async {
    final (w, api) = await fixture('guest');
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    api.routes['GET /messages/channel/c1'] = (_) => {
      'messages': [row('m1', 'c1', 1), row('m2', 'c1', 2)],
    };
    api.routes['POST /channels/c1/read'] = (_) => {};
    await w.selectChannel(w.channel!);
    expect(w.messageDomain.messages.map((m) => m.id), ['m1', 'm2']);
    expect(
      api.calls.where((c) => c.path == '/messages/channel/c1'),
      isNotEmpty,
    );
  });

  test('a guest opens a thread of a channel it can read', () async {
    final (w, api) = await fixture('guest');
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    api.routes['GET /messages/context/parent'] = (_) => {
      'messages': [row('parent', 'c1', 1)],
    };
    api.routes['GET /channels/c1/threads/parent'] = (_) => {
      'threadChannelId': 'thread-1',
    };
    api.routes['GET /messages/channel/thread-1'] = (_) => {
      'messages': [row('r1', 'thread-1', 1)],
    };
    api.routes['POST /channels/thread-1/read'] = (_) => {};
    await w.openThreadIdentity(
      parentChannelId: 'c1',
      parentMessageId: 'parent',
      navigate: false,
    );
    expect(w.threadIdentity?.parentMessageId, 'parent');
    expect(w.replies.map((m) => m.id), ['r1']);
  });

  testWidgets('a guest reads the timeline, posts and reacts in its channel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (w, api) = (await tester.runAsync(() => fixture('guest')))!;
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      row('m1', 'c1', 1),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1'};
    api.routes['GET /servers/s1/setup-projection'] = (_) => {
      'phase': 'complete',
      'surface': 'complete',
      'blocksChat': false,
    };
    api.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftChatView(controller: w)),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Message m1'), findsOneWidget);
    // A Guest posts in its joined channel like a member (Web v1.45 ChatPanel;
    // shared canGuestPostToChannel).
    expect(find.byType(RaftComposer), findsOneWidget);
    expect(find.byType(RaftChannelBannerFooter), findsNothing);
    expect(
      tester
          .widget<RaftMessageTile>(find.byType(RaftMessageTile))
          .onReactionAdd,
      isNotNull,
    );
    w.channel = RaftChannel({'id': 'c1', 'type': 'dm'});
    w.notifyListeners();
    await tester.pump();
    expect(
      tester
          .widget<RaftMessageTile>(find.byType(RaftMessageTile))
          .onReactionAdd,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  // Web forwardSelectionUtils.ts `forwardAvailability`: a Guest may never
  // forward messages (hover toolbar, context menu, and selection toolbar all
  // hide Forward; members keep it).
  for (final role in ['guest', 'member']) {
    testWidgets(
      'a $role ${role == 'guest' ? 'cannot' : 'can'} forward from hover '
      'toolbar, context menu, and selection toolbar',
      (tester) async {
        tester.view.physicalSize = const Size(800, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final (w, api) = (await tester.runAsync(() => fixture(role)))!;
        addTearDown(w.dispose);
        w.messageDomain.ledger.switchServer('s1');
        w.messageDomain.ledger.ingest([
          row('m1', 'c1', 1),
        ], expectedGeneration: w.messageDomain.ledger.generation);
        w.messageDomain.visibleIds['c1'] = {'m1'};
        api.routes['GET /servers/s1/setup-projection'] = (_) => {
          'phase': 'complete',
          'surface': 'complete',
          'blocksChat': false,
        };
        api.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
        final handle = ChatSelectionHandle();
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: TargetPlatform.linux),
            home: Scaffold(
              body: RaftChatView(controller: w, selectionHandle: handle),
            ),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }

        final expectForward = role == 'member';
        final message = w.messageDomain.messages.single;
        final targets = MessageMenuTargets.of(
          tester.element(find.byType(RaftChatView)),
          w,
          message,
          threadPanel: false,
          parentTile: false,
          summary: null,
          active: true,
        );
        expect(targets.forward, expectForward);
        if (!expectForward) {
          expect(
            await forwardMessages(
              tester.element(find.byType(RaftChatView)),
              w,
              [message],
            ),
            isFalse,
          );
        }

        final rowFinder = find.byKey(const ValueKey('message-m1'));
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(rowFinder));
        await tester.pumpAndSettle();
        final hover = tester.widget<MessageHoverToolbar>(
          find.byType(MessageHoverToolbar),
        );
        expect(hover.onForward != null, expectForward);
        expect(
          find.byKey(const ValueKey('message-forward-m1')),
          expectForward ? findsOneWidget : findsNothing,
        );

        // Open the message context menu: Guests see neither Forward nor Select
        // message (Web MessageItem.tsx:5191, 5225); members see both.
        await tester.tap(find.byKey(const ValueKey('message-more-m1')));
        await tester.pumpAndSettle();
        expect(
          find.text('Forward'),
          expectForward ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Select message'),
          expectForward ? findsOneWidget : findsNothing,
        );
        if (expectForward) {
          await tester.tap(find.text('Select message'));
          await tester.pumpAndSettle();
          final toolbar = tester.widget<RaftSelectionToolbar>(
            find.byType(RaftSelectionToolbar),
          );
          expect(toolbar.onForward, isNotNull);
          expect(find.text('Forward'), findsOneWidget);
          // Role downgrade to guest clears selection via workspaceAuthority.
          w.server = RaftRecord({...w.server!.json, 'role': 'guest'});
          w.notifyListeners();
          await tester.pump();
          expect(find.byType(RaftSelectionToolbar), findsNothing);
        } else {
          await tester.tapAt(const Offset(5, 5));
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
      },
    );
  }
}
