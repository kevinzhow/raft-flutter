import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show fixture;

/// Web `actionable = !readOnlyProjection && !retracted` (MessageItem.tsx), with
/// `retracted` covering a deleted message and one hidden for its reader: such a
/// row answers no tap, offers no toolbar, no thread reply and no select
/// checkbox. A row kept actionable looks the same and does nothing.
void main() {
  Map<String, dynamic> row(
    String id,
    int minute, {
    String content = 'Body',
    String? deletedAt,
    String? deletedBy,
    bool hidden = false,
  }) => {
    'id': id,
    'channelId': 'c1',
    'seq': minute + 1,
    if (!hidden) ...{
      'senderId': 'carol',
      'senderType': 'user',
      'senderName': 'Carol',
    },
    'createdAt': DateTime.utc(2026, 11, 1, 9, minute).toIso8601String(),
    'content': hidden ? '' : content,
    'deletedAt': deletedAt,
    'deletedBy': deletedBy,
    if (hidden) 'hiddenForMe': true,
  };

  Future<void> timeline(
    WidgetTester t,
    List<Map<String, dynamic>> rows, {
    required Future<void> Function(WidgetTester) act,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final (w, transport) = (await t.runAsync(() => fixture('owner')))!;
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest(
      rows,
      expectedGeneration: w.messageDomain.ledger.generation,
    );
    w.messageDomain.visibleIds['c1'] = {for (final r in rows) '${r['id']}'};
    transport.routes['GET /agents'] = (_) => [];
    transport.routes['GET /servers/s1/members'] = (_) => [];
    transport.routes['GET /tasks'] = (_) => [];
    transport.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
    transport.routes['GET /channels/c1/available-mentions'] = (_) => {
      'humans': [],
      'agents': [],
    };
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftChatView(controller: w)),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
    await act(t);
  }

  RaftMessageTile tileOf(WidgetTester t, String id) => t.widget<RaftMessageTile>(
    find.descendant(
      of: find.byKey(ValueKey('message-$id')),
      matching: find.byType(RaftMessageTile),
    ),
  );

  testWidgets('a deleted row offers no reply in thread', (t) async {
    await timeline(
      t,
      [
        row('m1', 0),
        row('m2', 1, deletedAt: '2026-11-01T10:00:00Z', deletedBy: 'author'),
        row('m3', 2, hidden: true),
      ],
      act: (t) async {
        // The row has no hover toolbar, so the tile's own fallback affordance
        // takes its place — a button that calls back into an inert row.
        expect(find.text('Reply in thread'), findsNothing);
        expect(tileOf(t, 'm2').onThread, isNull);
        expect(tileOf(t, 'm3').onThread, isNull);
        // An ordinary row keeps it.
        expect(tileOf(t, 'm1').onThread, isNotNull);
      },
    );
  });

  testWidgets('select mode checks ordinary rows alone', (t) async {
    await timeline(
      t,
      [
        row('m1', 0),
        row('m2', 1, deletedAt: '2026-11-01T10:00:00Z', deletedBy: 'author'),
        row('m3', 2, hidden: true),
      ],
      act: (t) async {
        final rect = t.getRect(find.byKey(const ValueKey('message-m1')));
        await t.longPressAt(Offset(rect.left + 2, rect.center.dy));
        await t.pumpAndSettle();
        await t.tap(find.text('Select message'));
        await t.pumpAndSettle();
        expect(find.text('1 selected'), findsOneWidget);
        final boxes = t
            .widgetList<RaftCheckbox>(find.byType(RaftCheckbox))
            .where(
              (box) =>
                  box.semanticLabel?.startsWith('Select message by ') ?? false,
            )
            .toList();
        // Only the one row a reader can act on, and nothing named for a
        // message that came without a sender.
        expect(boxes.map((box) => box.semanticLabel), [
          'Select message by Carol',
        ]);
        expect(tileOf(t, 'm2').selectionLeading, isNull);
        expect(tileOf(t, 'm3').selectionLeading, isNull);
      },
    );
  });
}
