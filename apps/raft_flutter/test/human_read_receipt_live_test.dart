import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/message_timeline.dart';

import 'dm_read_status_test.dart' show openDm, statusKey;

/// Web v1.33.1 removed agent read progress (`agent_read_progress_v0`, the
/// `read_progress:*` frames and `AgentReadFaces`) and kept `readReceiptStore`
/// with `DmReadStatusLine`. These cases pin the half that stays: a hydrated
/// HUMAN peer frontier renders the Read line, and a live `scope_read:updated`
/// frame for a HUMAN peer moves it with no reload and no other row rebuilt.
///
/// The second case is the guard on the subscription: the mounted timeline is
/// what listens to the store (`ChatTimelinePresentation.bindReadReceipts`).
/// Drop that listener and the store still advances the frontier while the UI
/// never repaints, so this case fails while every store-level test still passes.
void main() {
  testWidgets('a hydrated human peer frontier renders the DM Read line', (
    tester,
  ) async {
    await openDm(tester, peerKind: 'human', peerId: 'bob', peerSeq: 30);
    expect(find.byKey(statusKey), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a live human scope_read:updated moves the DM Read line', (
    tester,
  ) async {
    final (w, _) = await openDm(
      tester,
      peerKind: 'human',
      peerId: 'bob',
      peerSeq: 0,
    );
    expect(find.byKey(statusKey), findsNothing);
    final builds = RaftMessageTimeline.debugRowBuilds;
    w.readReceipts.consumeEvent(
      const RaftEvent('scope_read:updated', {
        'scopeId': 'd1',
        'peerKind': 'human',
        'peerId': 'bob',
        'maxReadSeq': 20,
      }),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(statusKey),
      findsOneWidget,
      reason: 'the live frame must repaint the row without a hydrate',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('message-two')),
        matching: find.byKey(statusKey),
      ),
      findsOneWidget,
    );
    expect(RaftMessageTimeline.debugRowBuilds - builds, 1);
    expect(tester.takeException(), isNull);
  });
}
