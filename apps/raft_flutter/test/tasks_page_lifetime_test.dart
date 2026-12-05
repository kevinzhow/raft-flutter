// The Tasks page's store lasts as long as its workspace session.
import 'package:flutter_test/flutter_test.dart';

import 'support/tasks_page_harness.dart';

void main() {
  testWidgets('the store ends with its session even while the client lives '
      'on: a counts retry does not outlive it', (t) async {
    final (w, server) = (await t.runAsync(
      () => tasksFixture(ownsClient: false),
    ))!;
    server.routes['GET /tasks/server/counts'] = (_) => (500, {'error': 'down'});
    await mountPage(t, w);
    expect(server.countReads, isNotEmpty, reason: 'it failed; a retry waits');

    await t.pumpWidget(const SizedBox());
    w.dispose();
    final read = server.countReads.length;
    await t.pump(const Duration(minutes: 1));
    expect(server.countReads.length, read);
    await t.runAsync(w.client.dispose);
  });
}
