import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';

import 'workspace_shell_contract_test.dart' show mountShell, retire;
import 'workspace_source_location_contract_test.dart' show pageFixture, frames;

// Web utils/chatAttentionUnread.ts: the rail's Chat dot lights for a loud
// joined channel or DM with unread. A muted joined channel lights it only with
// its own @ mark; a muted DM never does.
void main() {
  testWidgets('a muted channel or DM with unread does not light the rail '
      'Chat dot; a muted channel\'s own @ does', (t) async {
    final (w, _) = await pageFixture(t, section: 'activity');
    final loud = w.channel!;
    final muted = RaftChannel({
      'id': 'm1',
      'name': 'muted',
      'joined': true,
      'activityMuted': true,
    });
    final mutedDm = RaftChannel({
      'id': 'd1',
      'type': 'dm',
      'peerDisplayName': 'Ada',
      'activityMuted': true,
    });
    w.channels = [loud, muted];
    w.dms = [mutedDm];
    await mountShell(t, w, false);
    final dot = find.descendant(
      of: find.byKey(const ValueKey('rail-chat')),
      matching: find.byKey(const ValueKey('rail-attention-indicator')),
    );
    Future<void> reads(
      Map<String, int> unread, {
      Set<String> mentions = const {},
    }) async {
      w.conversationReads
        ..unread = unread
        ..mentions = mentions;
      w.notifyListeners();
      await frames(t, () {});
    }

    await reads({'m1': 4, 'd1': 3});
    expect(dot, findsNothing, reason: 'muted rows show a quiet count');
    await reads({'m1': 4, 'd1': 3}, mentions: {'d1'});
    expect(dot, findsNothing, reason: 'a mention does not pierce a DM mute');
    await reads({'m1': 4, 'd1': 3}, mentions: {'m1'});
    expect(dot, findsOneWidget, reason: 'the muted channel shows its @');
    await reads({'m1': 0, 'd1': 3}, mentions: {'m1'});
    expect(dot, findsNothing, reason: 'an @ without unread is no attention');
    await reads({loud.id: 1});
    expect(dot, findsOneWidget, reason: 'a loud joined channel lights it');
    await retire(t);
  }, variant: TargetPlatformVariant({TargetPlatform.linux}));
}
