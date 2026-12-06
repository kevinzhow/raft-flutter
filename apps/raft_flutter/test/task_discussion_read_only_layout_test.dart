// The read-only task discussion's own parts (Web TaskConversationReadOnly):
// the empty state of each access and the notice in the composer's place fit
// a 360x800 phone at the default text size and at 3.1x, under a timeline
// that keeps its room.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/task_conversation_surface.dart';
import 'package:raft_flutter/features/task_surface_controller.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  for (final access in TaskDiscussionAccess.values) {
    for (final scale in [1.0, 3.1]) {
      testWidgets('${access.name} discussion fits 360x800 at x$scale', (
        t,
      ) async {
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(360, 800);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            builder: (context, child) => RaftTextScaling(child: child!),
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  final subject = taskDiscussionSubject(
                    context,
                    const {'hostMessageId': 'host-7'},
                    const SizedBox(),
                    access: access,
                  );
                  return Column(
                    children: [
                      Expanded(
                        key: const ValueKey('timeline'),
                        child: SingleChildScrollView(
                          child: threadEmptyContent(context, subject),
                        ),
                      ),
                      ?taskDiscussionComposer(subject),
                    ],
                  );
                },
              ),
            ),
          ),
        );
        await t.pump();
        expect(t.takeException(), isNull);
        final writable = access == TaskDiscussionAccess.writable;
        expect(
          find.byKey(const ValueKey('channel-read-only-composer')),
          writable ? findsNothing : findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('task-conversation-elsewhere')),
          access == TaskDiscussionAccess.elsewhere ? findsOne : findsNothing,
        );
        // The conversation keeps at least a quarter of the screen.
        expect(
          t.getSize(find.byKey(const ValueKey('timeline'))).height,
          greaterThan(800 / 4),
        );
      });
    }
  }
}
