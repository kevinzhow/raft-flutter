// A hidden pane keeps the delegates it already built (`listsOwner`), so its
// two keyed slivers still carry the epoch they were built with. The scroll
// view's `center` must name that same sliver: a center key no sliver carries
// leaves `RenderViewport.center` on a sliver the viewport no longer lists, so
// the timeline lays out from the wrong place and paints no rows.
//
// The pane the conversation shows is a PageView page (`RaftSectionPager`): it
// stays mounted and laid out while its `TickerMode` is off, and a live append
// at the latest end re-chooses the center (`showLatest` -> `recenter`) without
// remounting the list.
import 'package:flutter/material.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart' as chat;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/message_timeline.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show fixture;

const _rowHeight = 60.0;
const _rows = 200;

class _Host {
  _Host(this.tester, this.controller, this.center, this.visible);
  final WidgetTester tester;
  final RaftTimelineScrollController controller;

  /// The center row and the epoch that re-chose it, as the host owns them.
  final ValueNotifier<({int index, int epoch})> center;
  final ValueNotifier<bool> visible;

  ScrollPosition get position => controller.position;

  /// Rows the timeline has laid out.
  int get painted => find
      .byWidgetPredicate((widget) => widget.key is ValueKey<int>)
      .evaluate()
      .length;

  /// Re-chooses the center at the latest end, as `showLatest()` does.
  void recenterAtLatest(int index) {
    controller.followEnd();
    controller.align(RaftTimelineAlignment.end);
    center.value = (index: index, epoch: center.value.epoch + 1);
  }
}

Future<_Host> _open(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(600, 600);
  addTearDown(tester.view.reset);
  final controller = RaftTimelineScrollController(bottomAnchored: true);
  addTearDown(controller.dispose);
  final center = ValueNotifier((index: _rows, epoch: 0));
  addTearDown(center.dispose);
  final visible = ValueNotifier(true);
  addTearDown(visible.dispose);
  final messages = [
    for (var i = 0; i < _rows; i++)
      chat.Message.text(id: '$i', authorId: 'alice', text: 'row $i'),
  ];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ValueListenableBuilder(
          valueListenable: visible,
          builder: (_, showing, _) => TickerMode(
            enabled: showing,
            child: ValueListenableBuilder(
              valueListenable: center,
              builder: (_, value, _) => RaftMessageTimeline(
                controller: controller,
                messages: messages,
                centerIndex: value.index,
                epoch: value.epoch,
                indexOfId: (id) => int.parse(id),
                estimateRow: (_) => _rowHeight,
                rowBuilder: (_, index) => SizedBox(
                  key: ValueKey<int>(index),
                  height: _rowHeight,
                  child: Text('row $index'),
                ),
                slivers: (history, forward) => [history, forward],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() => tester.pumpWidget(const SizedBox()));
  return _Host(tester, controller, center, visible);
}

void main() {
  testWidgets('a re-center on the shown pane keeps the rows and the end', (
    tester,
  ) async {
    final host = await _open(tester);
    expect(host.painted, greaterThan(1));
    expect(host.position.pixels, host.position.maxScrollExtent);
    final painted = host.painted;
    host.recenterAtLatest(_rows - 1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(host.painted, painted);
    expect(host.position.pixels, closeTo(host.position.maxScrollExtent, .5));
  });

  testWidgets('a re-center while the pane TickerMode is off keeps the rows', (
    tester,
  ) async {
    final host = await _open(tester);
    final painted = host.painted;
    expect(painted, greaterThan(1));

    // The conversation shows another tab. The page stays laid out.
    host.visible.value = false;
    await tester.pump();
    expect(host.painted, painted, reason: 'a hidden page stays laid out');

    host.recenterAtLatest(_rows - 1);
    await tester.pump();
    expect(
      tester.takeException(),
      isNull,
      reason: 'the center key must name a sliver the timeline built',
    );
    expect(
      host.painted,
      painted,
      reason: 'the hidden page must keep its laid-out rows',
    );
    expect(host.position.pixels, closeTo(host.position.maxScrollExtent, .5));

    // Back on the chat tab, with the re-chosen center accepted.
    host.visible.value = true;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(host.painted, painted);
    expect(host.position.pixels, closeTo(host.position.maxScrollExtent, .5));
  });

  testWidgets('a reader\'s own message landing on a hidden conversation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
    addTearDown(w.dispose);
    api.routes['GET /agents'] = (_) => [];
    api.routes['GET /servers/s1/members'] = (_) => [];
    w.messageDomain.ledger.switchServer('s1');
    final rows = [for (var i = 0; i < 200; i++) _ledgerRow(i)];
    w.messageDomain.ledger.ingest(
      rows,
      expectedGeneration: w.messageDomain.ledger.generation,
    );
    w.messageDomain.visibleIds['c1'] = {
      for (final row in rows) row['id'] as String,
    };
    final showing = ValueNotifier(true);
    addTearDown(showing.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: showing,
            builder: (_, on, _) => TickerMode(
              enabled: on,
              child: RaftChatView(controller: w),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    // Read back through history, further than two viewports from the end, so
    // a return to the latest end re-chooses the center instead of jumping.
    final position = _timelinePosition(tester);
    position.jumpTo(
      position.maxScrollExtent - position.viewportDimension * 3,
    );
    await tester.pumpAndSettle();
    expect(
      position.maxScrollExtent - position.pixels,
      greaterThan(position.viewportDimension * 2),
      reason: 'the reader must be far enough up to force a re-center',
    );
    final before = _mountedRows(tester);
    expect(before, greaterThan(1));

    // The conversation switches to another tab: the chat page stays mounted
    // and laid out, only its TickerMode goes off.
    showing.value = false;
    await tester.pump();

    // The reader's own message lands from their other device.
    final own = _ledgerRow(200, sender: 'alice');
    w.messageDomain.ledger.ingest([
      own,
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1']!.add('m-200');
    w.notifyListeners();
    await tester.pump();
    await tester.pump();
    expect(
      tester.takeException(),
      isNull,
      reason: 'the hidden conversation must survive its own re-center',
    );
    expect(
      _mountedRows(tester),
      greaterThan(1),
      reason: 'the hidden conversation must keep its laid-out rows',
    );
  });
}

Map<String, dynamic> _ledgerRow(int i, {String? sender}) {
  final from = sender ?? (i % 3 == 0 ? 'bob' : 'carol');
  return {
    'id': 'm-$i',
    'channelId': 'c1',
    'seq': '${i + 1}',
    'senderId': from,
    'senderName': from,
    'createdAt': DateTime.utc(
      2026,
      11,
      23,
      8,
    ).add(Duration(minutes: i * 7)).toIso8601String(),
    'content': 'message $i in a conversation that is long enough to scroll',
  };
}

ScrollPosition _timelinePosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(RaftMessageTimeline),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

int _mountedRows(WidgetTester tester) => find
    .byWidgetPredicate(
      (widget) =>
          widget is KeyedSubtree &&
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('m-'),
      skipOffstage: false,
    )
    .evaluate()
    .length;
