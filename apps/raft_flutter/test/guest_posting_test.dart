// A Guest posts and replies in the one channel it reads, of any type, like a
// member; it never joins a channel itself (Web ChatPanel / ThreadPanelComposer
// `!isGuest`, shared canGuestPostToChannel = canGuestReadChannel).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/channel_footer_inset_fixture.dart';

Future<void> _mount(WidgetTester t, FooterState state, {bool thread = false}) =>
    FooterInsetFixture.mount(
      t,
      size: const Size(856, 944),
      platform: TargetPlatform.android,
      inset: 0,
      pack: raftThemePackId,
      dark: false,
      state: state,
      thread: thread,
      workspace: false,
    );

void main() {
  for (final thread in [false, true]) {
    final where = thread ? 'thread' : 'channel';
    testWidgets('a guest in its public channel gets the $where composer', (
      t,
    ) async {
      await _mount(t, FooterState.guest, thread: thread);
      expect(find.byType(RaftChatView), findsOneWidget);
      expect(find.byType(RaftComposer), findsOneWidget);
      expect(find.byType(RaftChannelBannerFooter), findsNothing);
      expect(find.byType(RaftChannelJoinFooter), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('a guest outside a channel gets no $where Join', (t) async {
      await _mount(t, FooterState.guestOutside, thread: thread);
      expect(find.byType(RaftComposer), findsNothing);
      expect(find.byType(RaftChannelJoinFooter), findsNothing);
      expect(find.byType(RaftChannelBannerFooter), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('a member outside a channel still gets the $where Join', (
      t,
    ) async {
      await _mount(t, FooterState.join, thread: thread);
      expect(find.byType(RaftChannelJoinFooter), findsOneWidget);
      expect(find.byType(RaftComposer), findsNothing);
    });
  }
}
