// The Tasks page's store lasts as long as its workspace session and is shared
// by every Tasks page mounted at once: a page that goes neither hides the
// store from the page that replaces it nor outlives the session.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/tasks_page/tasks_page.dart';

import 'support/tasks_page_harness.dart';

void main() {
  testWidgets('a layout change while the numbers refresh hands the page over '
      'and the numbers stay live', (t) async {
    final (w, server) = (await t.runAsync(
      () => tasksFixture(tasks: [pageTask('a1')]),
    ))!;
    sizeWindow(t, const Size(1280, 900));
    Future<void> showIn(int layout) => t.pumpWidget(
      tasksApp(
        KeyedSubtree(
          key: ValueKey(layout),
          child: TasksPage(
            controller: w,
            onOpenTask: (_) {},
            currentTaskId: null,
          ),
        ),
      ),
    );
    await showIn(0);
    await settleTasks(t);
    // Leave Tasks and come back: the page reads the numbers again at a new
    // done-since cutoff, and they don't answer yet.
    await t.pumpWidget(const SizedBox());
    final counts = server.holds['GET /tasks/server/counts'] = Completer();
    await showIn(1);
    await settleTasks(t);

    // The layout class changes: the next page mounts before this one goes.
    await showIn(2);
    expect(t.takeException(), isNull);

    server.holds.remove('GET /tasks/server/counts');
    counts.complete();
    await settleTasks(t);
    final read = server.countReads.length;
    server.tasks.add(pageTask('a2'));
    (w.client as TasksClient).emit('task:created', {
      'serverId': 's1',
      'task': server.tasks.last,
    });
    await t.pump(const Duration(seconds: 10));
    await settleTasks(t);
    expect(server.countReads.length, greaterThan(read));

    await t.pumpWidget(const SizedBox());
    w.dispose();
  });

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

  testWidgets('a counts read that fails after its session ended schedules '
      'no retry', (t) async {
    final (w, server) = (await t.runAsync(
      () => tasksFixture(ownsClient: false),
    ))!;
    final counts = server.holds['GET /tasks/server/counts'] = Completer();
    await mountPage(t, w);
    expect(server.countReads, isNotEmpty, reason: 'the numbers are in flight');

    await t.pumpWidget(const SizedBox());
    w.dispose();
    final read = server.countReads.length;
    server.routes['GET /tasks/server/counts'] = (_) => (500, {'error': 'down'});
    server.holds.remove('GET /tasks/server/counts');
    counts.complete();
    await settleTasks(t);
    // A retry left behind would read again within a minute, or still be
    // pending when the test ends.
    await t.pump(const Duration(minutes: 1));
    expect(server.countReads.length, read);
    await t.runAsync(w.client.dispose);
  });

  testWidgets('a page of the previous server leaving after the switch does '
      'not take the new page off screen', (t) async {
    final (w, server) = (await t.runAsync(
      () => tasksFixture(tasks: [pageTask('a1')]),
    ))!;
    sizeWindow(t, const Size(1280, 900));
    Future<void> showIn(int layout) => t.pumpWidget(
      tasksApp(
        KeyedSubtree(
          key: ValueKey(layout),
          child: TasksPage(
            controller: w,
            onOpenTask: (_) {},
            currentTaskId: null,
          ),
        ),
      ),
    );
    await showIn(0);
    await settleTasks(t);

    // The role changes: the store starts over, and the next page mounts
    // before the previous server's page goes.
    w.server = RaftRecord({'id': 's1', 'role': 'admin'});
    await showIn(1);
    await settleTasks(t);
    expect(t.takeException(), isNull);

    final read = server.countReads.length;
    server.tasks.add(pageTask('a2'));
    (w.client as TasksClient).emit('task:created', {
      'serverId': 's1',
      'task': server.tasks.last,
    });
    await t.pump(const Duration(seconds: 10));
    await settleTasks(t);
    expect(server.countReads.length, greaterThan(read));

    await t.pumpWidget(const SizedBox());
    w.dispose();
  });
}
