import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

import 'message_context_transition_test.dart' show row;
import 'mounted_message_navigation_test.dart' show pageFixture;
import 'support/app_services_fixture.dart';

const _hint = "The link may be wrong, or you can't see it.";

/// A `#channel msg=<short id>` ref whose message the channel's context read
/// can't find: one in a task's discussion (the server's short-id lookup
/// covers the channel and its threads only, routes/messages.ts
/// GET /context/:messageId) or one that does not exist. Web
/// (MessageItem.handleOpenMessageRef -> nav.toMessage -> messageStore
/// loadMessageContext -> ChatPanel) opens the channel at its latest messages
/// and says so in a warning toast: "Message not found" / "The link may be
/// wrong, or you can't see it." (message.chatPanel.messageNotFound[Hint]).
void main() {
  for (final found in [false, true]) {
    testWidgets(
      found
          ? 'a message ref found in its channel jumps to it with no toast'
          : 'a message ref the channel does not hold opens the channel and '
                'shows the not-found toast',
      (tester) async {
        final (w, api) = await pageFixture(tester);
        const shortId = '63fd71e3';
        const fullId = '63fd71e3-0000-4000-8000-000000000001';
        final rungic = RaftChannel({
          'id': 'c2',
          'name': 'rungic',
          'type': 'channel',
          'joined': true,
        });
        w.channels = [w.channels.first, rungic];
        api.routes['GET /announcements/active'] = (_) => {'announcements': []};
        api.routes['GET /messages/channel/c1'] = (_) => {
          'messages': [
            {...row('carrier', 'c1', 1), 'content': '#rungic msg=$shortId'},
          ],
        };
        // Many latest rows: the top of the timeline (where Flutter's history
        // banner sits) is far above what the reader sees.
        final latest = [
          for (var i = 1; i <= 60; i++) row('latest-$i', 'c2', i),
        ];
        api.routes['GET /messages/channel/c2'] = (_) => {'messages': latest};
        api.routes['GET /messages/context/$shortId'] = (o) {
          expect(o.queryParameters['channelId'], 'c2');
          if (!found) return (404, {'error': 'Message not found'});
          return {
            'messages': [
              ...latest.take(30),
              {...row(fullId, 'c2', 31), 'content': 'The linked message'},
            ],
            'targetMessageId': fullId,
            'hasOlder': true,
            'hasNewer': false,
          };
        };
        await tester.runAsync(() => w.selectChannel(w.channels.first));
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: withAppServices(
                RaftToastHost(child: RaftChatView(controller: w)),
              ),
            ),
          ),
        );
        try {
          await tester.pumpAndSettle();
          final ref = find.textContaining(
            '#rungic msg=$shortId',
            findRichText: true,
          );
          expect(ref.hitTestable(), findsWidgets);
          await tester.tap(ref.hitTestable().first);
          for (var i = 0; i < 10; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pumpAndSettle();
          expect(w.channel?.id, 'c2');
          if (found) {
            expect(w.messageDomain.state.highlightedMessageId, fullId);
            expect(find.text(_hint), findsNothing);
          } else {
            expect(w.messageDomain.state.highlightedMessageId, isNull);
            // The toast is seen where the reader is (the latest messages),
            // not at the top of the list.
            final toastHint = find.text(_hint);
            expect(toastHint.hitTestable(), findsOneWidget);
            expect(find.text('Message not found').hitTestable(), findsWidgets);
          }
          expect(tester.takeException(), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 10));
        }
      },
    );
  }
}
