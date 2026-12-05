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
import 'package:raft_flutter/features/message_timeline.dart';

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
}
