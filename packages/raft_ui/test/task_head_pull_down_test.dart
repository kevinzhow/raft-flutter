// Web v1.45 TaskConversationDialog: the head is the conversation's first row
// and scrolls away with the messages, "first on a phone ... then on a desktop
// and in a task window too" (TaskConversationDialog.tsx:575-604); while it is
// out of view the bar names the task's state and pulls the head back down.
// v1.24's pinned head, at most 45% of the dialog off a phone, is gone.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Widget _surface(
  Size size, {
  String id = 't1',
  int number = 8,
  String title = 'Review the release',
  String ref = '#general:#8',
  String assignee = 'Dana',
  bool agent = false,
  double? slot,
  Widget? unresolvedBody,
  Object? error,
  bool discussion = true,
}) => MaterialApp(
  theme: raftTheme(),
  home: MediaQuery(
    data: MediaQueryData(size: size),
    child: RaftDensityScope(
      density: size.width < 768 ? RaftDensity.touch : RaftDensity.desktop,
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: slot ?? size.width,
            height: size.height,
            child: RaftTaskSurface(
              // Beside a list, as the Tasks page shows it.
              inPlace: slot != null,
              tasksPage: slot != null,
              conversation: RaftTaskConversation(
                ref: ref,
                onViewInChannel: () {},
              ),
              task: {
                'id': id,
                'taskNumber': number,
                'channelName': 'general',
                'title': title,
                'status': 'in_progress',
                'claimedByType': agent ? 'agent' : 'user',
                'claimedById': 'u1',
                'createdByName': 'Alice',
              },
              history: const [],
              assignees: const [],
              legacy: false,
              loading: false,
              historyLoading: false,
              busy: false,
              canStatus: true,
              canAssign: false,
              canCleanupDelete: false,
              statusOptions: raftTaskStatuses,
              displayNameFor: (_, _) => assignee,
              onClose: () {},
              onRetry: () async {},
              onLoadAssignees: () async {},
              onUpdate: (field, value) async {},
              formatTime: (_) => 'Oct 10, 2026, 09:00',
              unresolvedBody: unresolvedBody,
              error: error,
              discussionBuilder: !discussion
                  ? null
                  : (head) => CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: head),
                        SliverList.builder(
                          itemCount: 60,
                          itemBuilder: (_, i) =>
                              SizedBox(height: 48, child: Text('reply $i')),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    ),
  ),
);

final _summary = find.byKey(const ValueKey('task-modal-bar-summary'));
final _pullDown = find.byKey(const ValueKey('task-head-pull-down'));

Future<void> _scrollPastHead(WidgetTester t) async {
  await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
  await t.pump();
  await t.pump();
}

void main() {
  testWidgets('wide: the head is a row of the conversation too, and the bar '
      'names the task once it has scrolled away', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_surface(const Size(1280, 900)));
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('task-modal-bar-summary')), findsNothing);
    expect(find.text('Review the release'), findsOneWidget);

    await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await t.pump();
    await t.pump();
    expect(find.text('Review the release'), findsNothing);
    expect(
      find.byKey(const ValueKey('task-modal-bar-summary')),
      findsOneWidget,
    );

    // The same pull-down a phone's bar has.
    await t.tap(find.byKey(const ValueKey('task-modal-bar-summary')));
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('task-head-pull-down')), findsOneWidget);
    expect(find.text('Review the release'), findsOneWidget);
  });

  testWidgets('phone: the head scrolls away, the bar names the task and '
      'pulls the head down; a scroll closes it', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_surface(const Size(390, 844)));
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('task-modal-bar-summary')), findsNothing);
    expect(find.text('Review the release'), findsOneWidget);

    await t.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await t.pump();
    await t.pump();
    expect(
      find.byKey(const ValueKey('task-modal-bar-summary')),
      findsOneWidget,
    );
    // The bar here is narrower than 22rem: the avatar only, no name.
    expect(
      find.byKey(const ValueKey('task-modal-bar-assignee-name')),
      findsNothing,
    );
    expect(find.text('Review the release'), findsNothing);

    await t.tap(find.byKey(const ValueKey('task-modal-bar-summary')));
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('task-head-pull-down')), findsOneWidget);
    expect(find.text('Review the release'), findsOneWidget);

    // The messages below the panel (the panel covers the middle).
    await t.dragFrom(const Offset(200, 820), const Offset(0, -100));
    await t.pump();
    expect(find.byKey(const ValueKey('task-head-pull-down')), findsNothing);

    await t.tap(find.byKey(const ValueKey('task-modal-bar-summary')));
    await t.pump();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(find.byKey(const ValueKey('task-head-pull-down')), findsNothing);
    expect(
      find.byKey(const ValueKey('task-modal-bar-summary')),
      findsOneWidget,
    );

    // Back at the top: the head is a row again, the bar just its label.
    await t.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('task-modal-bar-summary')), findsNothing);
  });

  // Web TaskConversationDialog.tsx:384-417: in the bar's one desktop line
  // the summary is `max-w-full min-w-0` and the ref after it `shrink-[1000]`
  // (taskConversationBarClasses.ts), so the ref gives way first; inside the
  // summary the title (`shrink-[100]`) is cut before the assignee's name, and
  // the label, status and chevron (`shrink-0`) never are. Slots and names are
  // the review's probe (#790): a Tasks page column beside the list.
  for (final (slot, title, assignee, agent, ref, keepsRef) in [
    (380.0, 'Review the release', 'Kevin Zhou', false, '#general:#7', false),
    (
      420.0,
      'Review the release',
      'Alexandra Konstantinopoulou-Whitfield',
      false,
      '#engineering-platform:#142',
      false,
    ),
    (
      500.0,
      'Review the release',
      'Cindy Zhang (Agent)',
      true,
      '#wg-task-v2:#142',
      false,
    ),
    // A title short enough for the summary to fit whole: the ref stays.
    (500.0, 'Ship', 'Al', false, '#general:#7', true),
  ]) {
    testWidgets('a ${slot.toInt()}px desktop slot fits the bar summary '
        '("$title", $assignee, $ref)', (t) async {
      t.view.physicalSize = const Size(1280, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        _surface(
          const Size(1280, 900),
          slot: slot,
          title: title,
          ref: ref,
          assignee: assignee,
          agent: agent,
          number: 7,
        ),
      );
      await t.pump();
      await t.pump();
      await _scrollPastHead(t);
      expect(_summary, findsOneWidget);
      expect(t.takeException(), isNull);

      Finder part(String key) => find.descendant(
        of: find.byKey(const ValueKey('task-modal-bar')),
        matching: find.byKey(ValueKey(key)),
      );
      bool cut(String key) =>
          t.renderObject<RenderParagraph>(part(key)).didExceedMaxLines;
      final summary = t.getRect(_summary);
      final refBox = t.getRect(part('task-modal-bar-ref'));
      final bar = t.getRect(find.byKey(const ValueKey('task-modal-bar')));
      expect(summary.left, greaterThanOrEqualTo(bar.left));
      expect(refBox.right, lessThanOrEqualTo(slot));
      expect(refBox.left, greaterThanOrEqualTo(summary.right + 8 - .5));

      // `shrink-0`: never cut.
      expect(cut('task-modal-bar-label'), isFalse);
      expect(part('task-modal-bar-status'), findsOneWidget);
      // The ref gives way before anything in the summary does.
      final titleCut = cut('task-modal-bar-title');
      expect(titleCut, !keepsRef);
      if (titleCut) {
        expect(refBox.width, lessThan(.5));
      } else {
        expect(refBox.width, greaterThan(0));
      }
      // The title gives way before the assignee's name.
      final name = part('task-modal-bar-assignee-name');
      if (name.evaluate().isNotEmpty && cut('task-modal-bar-assignee-name')) {
        expect(t.getSize(part('task-modal-bar-title')).width, lessThan(.5));
      }
    });
  }

  // Web TaskHeadInView (TaskConversationDialog.tsx:611-628): unmounting the
  // head reports it back in view, which also closes the panel (:151-155), "so
  // the bar never keeps a summary for a head that is no longer a row".
  Future<void> openPullDown(WidgetTester t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_surface(const Size(1280, 900)));
    await t.pump();
    await t.pump();
    await _scrollPastHead(t);
    await t.tap(_summary);
    await t.pump();
    await t.pump();
    expect(_pullDown, findsOneWidget);
  }

  testWidgets('another task closes the pulled-down head', (t) async {
    await openPullDown(t);
    // The same messages' place: the new task's head is out of view too.
    await t.pumpWidget(
      _surface(const Size(1280, 900), id: 't2', number: 9, title: 'Next one'),
    );
    await t.pump();
    await t.pump();
    expect(_pullDown, findsNothing);
    expect(find.text('Review the release'), findsNothing);
    expect(_summary, findsOneWidget);
    expect(
      find.descendant(of: _summary, matching: find.text('Task #9')),
      findsOneWidget,
    );
  });

  for (final (name, unresolved, error, discussion) in [
    ('a loading body', true, null, true),
    ('a load error', false, 'boom', true),
    ('no discussion', false, null, false),
  ]) {
    testWidgets('$name in place of the head drops the summary and its '
        'pull-down', (t) async {
      await openPullDown(t);
      await t.pumpWidget(
        _surface(
          const Size(1280, 900),
          unresolvedBody: unresolved ? const Text('Loading body') : null,
          error: error,
          discussion: discussion,
        ),
      );
      await t.pump();
      await t.pump();
      expect(_pullDown, findsNothing);
      expect(_summary, findsNothing);
      expect(
        find.byKey(const ValueKey('task-modal-bar-label')),
        findsOneWidget,
      );

      // Back to the conversation, its head at the top; scrolled past it
      // again, the bar summarises the task with the panel closed.
      await t.pumpWidget(_surface(const Size(1280, 900)));
      await t.pump();
      await t.pump();
      expect(_summary, findsNothing);
      await _scrollPastHead(t);
      expect(_summary, findsOneWidget);
      expect(_pullDown, findsNothing);
    });
  }

  // Web TaskModalHead: `text-headline font-semibold` (600). raft-ui 0.95.3
  // dist/styles.css:181-185, `@media (width >= 48rem) and (pointer: fine)`
  // sets --text-headline 16px / 24px line height; a phone keeps 17/22
  // (styles.css:103-105). The surface picks touch density below 768.
  for (final (name, size, fontSize, line) in [
    ('a desktop window with a mouse', const Size(1280, 900), 16.0, 24.0),
    ('a phone', const Size(390, 844), 17.0, 22.0),
  ]) {
    testWidgets('the title is the Web headline, semibold: $name', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_surface(size));
      await t.pump();
      final style = t
          .widget<Text>(find.byKey(const ValueKey('task-modal-title')))
          .style!;
      expect(style.fontSize, fontSize);
      expect(style.height! * style.fontSize!, closeTo(line, .01));
      expect(style.fontWeight, FontWeight.w600);
    });
  }
}
