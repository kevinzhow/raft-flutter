import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/tasks_page_harness.dart';

void main() {
  for (final denied in [false, true]) {
    testWidgets(
      denied
          ? 'missing task surface never permits cleanup when fresh history is inaccessible'
          : 'Fresh accessible task missing local parent offers only terminal cleanup',
      (t) async {
        final task = pageTask('orphan', number: 7, channelId: 'gone');
        final (w, server) = (await t.runAsync(
          () => tasksFixture(tasks: [task]),
        ))!;
        addTearDown(w.dispose);
        server.routes['GET /tasks/channel/gone/number/7'] = (_) =>
            (404, {'error': 'Not found'});
        server.routes['GET /tasks/orphan/history'] = (_) => denied
            ? (403, {'error': 'Forbidden'})
            : (200, {'events': <dynamic>[]});
        sizeWindow(t, const Size(1280, 900));
        await t.pumpWidget(
          tasksApp(
            ResourceView(
              controller: w,
              section: 'tasks',
              onMessage: (_, _) async {},
            ),
          ),
        );
        await settleTasks(t);
        await t.tap(find.text('Task orphan'));
        await settleTasks(t);
        expect(
          server.requests.where(
            (r) => r.path == '/tasks/channel/gone/number/7',
          ),
          isNotEmpty,
        );
        expect(
          server.requests.where((r) => r.path == '/tasks/orphan/history'),
          isNotEmpty,
        );
        expect(find.text('Assign'), findsNothing);
        expect(find.text('Claim'), findsNothing);
        final badge = find.byKey(const ValueKey('task-properties-status'));
        if (denied) {
          if (badge.hitTestable().evaluate().isNotEmpty) {
            await t.tap(badge);
            await settleTasks(t);
          }
          expect(find.byType(RaftInlineBadgeMenu), findsNothing);
          expect(server.writes('PATCH'), isEmpty);
          expect(server.writes('DELETE'), isEmpty);
          expect(server.writes('POST'), isEmpty);
        } else {
          await t.tap(badge);
          await settleTasks(t);
          final menu = find.byType(RaftInlineBadgeMenu);
          for (final status in ['done', 'closed']) {
            expect(
              find.descendant(of: menu, matching: find.byKey(ValueKey(status))),
              findsOneWidget,
            );
          }
          for (final status in [
            'backlog',
            'todo',
            'in_progress',
            'in_review',
          ]) {
            expect(
              find.descendant(of: menu, matching: find.byKey(ValueKey(status))),
              findsNothing,
            );
          }
          await t.tap(
            find.descendant(
              of: menu,
              matching: find.byKey(const ValueKey('done')),
            ),
          );
          await settleTasks(t);
          expect(server.writes('PATCH').single.path, '/tasks/orphan/status');
          expect(server.writes('PATCH').single.data, {'status': 'done'});
        }
        await t.pumpWidget(const SizedBox());
        await t.pumpAndSettle();
      },
    );
  }
}
