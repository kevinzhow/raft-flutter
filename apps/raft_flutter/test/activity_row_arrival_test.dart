// ActivityRowArrival: a row that moved to the top while the reader was there
// grows into place once, in the frame that moves it (task #396).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/activity_surface_hold.dart';
import 'package:raft_flutter/features/activity_surface_order.dart';

Map<String, dynamic> _row(String id, int minute, {int unread = 0}) => {
  'kind': 'channel',
  'channelId': id,
  'lastMessageAt': '2026-10-10T09:${minute.toString().padLeft(2, '0')}:00Z',
  'unreadCount': unread,
};

void main() {
  testWidgets('a moved row that is not built in the frame it moved does not '
      'grow in when it is built later', (tester) async {
    final order = ActivitySurfaceOrder.of(Object())
      ..bind('alice@s1', viewer: 'alice');
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget host({required bool showRow}) => Directionality(
      textDirection: TextDirection.ltr,
      child: ActivitySurfaceHold(
        order: order,
        controller: controller,
        onFlush: () {},
        child: ListView(
          controller: controller,
          children: [
            const SizedBox(height: 40),
            if (showRow)
              ActivityRowArrival(
                order: order,
                rowKey: 'channel:c',
                child: const SizedBox(height: 40),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(host(showRow: false));
    order.observe([_row('a', 50), _row('c', 30)]);
    // c turns unread under a touch; the move applies 500 ms after it, at the
    // top, in a frame that does not build c.
    await tester.tap(find.byType(ListView));
    order.observe([_row('a', 50), _row('c', 55, unread: 1)]);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pumpWidget(host(showRow: true));
    expect(
      find.descendant(
        of: find.byType(ActivityRowArrival),
        matching: find.byType(SizeTransition),
      ),
      findsNothing,
    );
  });
}
