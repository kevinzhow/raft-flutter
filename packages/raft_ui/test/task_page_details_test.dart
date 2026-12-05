import 'dart:ui' show SemanticsAction;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

final _toggle = find.byKey(const ValueKey('task-details-toggle'));
final _summary = find.byKey(const ValueKey('task-modal-bar-summary'));
final _drawer = find.byKey(const ValueKey('task-head-pull-down'));
final _title = find.byKey(const ValueKey('task-modal-title'));
final _discussion = find.byKey(const ValueKey('discussion'));
final _draft = find.byKey(const ValueKey('draft'));

Future<void> _openTask(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  TargetPlatform platform = TargetPlatform.android,
  bool inPlace = false,
  bool tallHistory = false,
  bool legacy = false,
  bool unavailable = false,
  ValueNotifier<String>? liveStatus,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: platform),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (context) => Scaffold(
                  body: ListenableBuilder(
                    listenable:
                        liveStatus ??
                        const AlwaysStoppedAnimation('in_progress'),
                    builder: (context, _) => RaftTaskSurface(
                      page: !inPlace,
                      inPlace: inPlace,
                      conversation: RaftTaskConversation(
                        ref: '#general:#8',
                        onViewInChannel: () {},
                      ),
                      task: {
                        'id': 't1',
                        'taskNumber': 8,
                        'title': 'Review the release',
                        'status': liveStatus?.value ?? 'in_progress',
                        'createdByName': 'Alice',
                      },
                      history: [
                        if (tallHistory)
                          for (var i = 0; i < 30; i++)
                            {
                              'eventType': 'created',
                              'actorName': 'Reviewer $i',
                            },
                      ],
                      assignees: const [],
                      legacy: legacy,
                      loading: false,
                      historyLoading: false,
                      busy: false,
                      canStatus: true,
                      canAssign: false,
                      canCleanupDelete: false,
                      statusOptions: raftTaskStatuses,
                      onClose: () => Navigator.of(context).pop(),
                      onRetry: () async {},
                      onLoadAssignees: () async {},
                      onUpdate: (_, _) async {},
                      formatTime: (_) => '09:00',
                      unresolvedBody: unavailable
                          ? const Text('Task unavailable')
                          : null,
                      discussionBuilder: (slot) => Column(
                        children: [
                          Expanded(
                            child: CustomScrollView(
                              key: const ValueKey('discussion'),
                              slivers: [
                                SliverToBoxAdapter(child: slot),
                                SliverList.builder(
                                  itemCount: 60,
                                  itemBuilder: (_, i) => SizedBox(
                                    height: 48,
                                    child: Text('reply $i'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const TextField(key: ValueKey('draft')),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('Open task'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open task'));
  await tester.pumpAndSettle();
}

ScrollPosition _position(WidgetTester tester, Finder parent) => tester
    .state<ScrollableState>(
      find.descendant(of: parent, matching: find.byType(Scrollable)).first,
    )
    .position;

Future<void> _tap(
  WidgetTester tester,
  Finder target, {
  bool mouse = false,
}) async {
  await tester.tap(
    target,
    kind: mouse ? PointerDeviceKind.mouse : PointerDeviceKind.touch,
  );
  await tester.pumpAndSettle();
}

void _expectSummarySemantics(WidgetTester tester, {required bool expanded}) {
  final data = tester.getSemantics(_summary).getSemanticsData();
  expect(data.flagsCollection.isButton, isTrue);
  expect(data.hasAction(SemanticsAction.tap), isTrue);
  expect(data.flagsCollection.isExpanded.toBoolOrNull(), expanded);
}

void main() {
  // The head is the conversation's first row on a task page, as in its modal
  // (Web TaskConversationDialog.tsx:575-604): no details toggle of its own,
  // and the bar pulls the head down once it has scrolled away
  // (TaskHeadPullDown.tsx:16-25, "the same head as the conversation's first
  // row ... without losing the place in the discussion").
  for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
    testWidgets('narrow task page keeps the head as its first row on '
        '$platform', (tester) async {
      await _openTask(tester, platform: platform);
      expect(_toggle, findsNothing);
      expect(
        find.descendant(of: _discussion, matching: _title),
        findsOneWidget,
      );
      expect(_summary, findsNothing);
      expect(_drawer, findsNothing);
      await tester.enterText(_draft, 'Unsent reply');
      final position = _position(tester, _discussion);
      position.jumpTo(480);
      await tester.pumpAndSettle();
      // The head scrolled away: the bar names the task instead of its label.
      expect(_summary, findsOneWidget);
      _expectSummarySemantics(tester, expanded: false);
      final viewport = tester.getRect(_discussion);
      final draft = tester.state(
        find.descendant(of: _draft, matching: find.byType(EditableText)),
      );

      final mouse = platform == TargetPlatform.linux;
      await _tap(tester, _summary, mouse: mouse);
      expect(_drawer, findsOneWidget);
      _expectSummarySemantics(tester, expanded: true);
      expect(find.descendant(of: _drawer, matching: _title), findsOneWidget);
      expect(tester.getRect(_discussion), viewport);
      expect(_position(tester, _discussion), same(position));
      expect(position.pixels, 480);

      await _tap(tester, _summary, mouse: mouse);
      expect(_drawer, findsNothing);
      expect(tester.getRect(_discussion), viewport);
      expect(_position(tester, _discussion), same(position));
      expect(position.pixels, 480);
      expect(find.text('Unsent reply'), findsOneWidget);
      expect(
        tester.state(
          find.descendant(of: _draft, matching: find.byType(EditableText)),
        ),
        same(draft),
      );

      // Focus goes back to the bar when Escape closes the panel.
      await _tap(tester, _summary, mouse: mouse);
      expect(_drawer, findsOneWidget);
      final focus = tester
          .widget<RaftTaskBarSummary>(find.byType(RaftTaskBarSummary))
          .focusNode!;
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_drawer, findsNothing);
      expect(focus.hasPrimaryFocus, isTrue);

      // Back at the top the head is a row again and the bar is its label.
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(_summary, findsNothing);
      expect(
        find.descendant(of: _discussion, matching: _title),
        findsOneWidget,
      );
    }, semanticsEnabled: true);
  }

  testWidgets('platform Back closes the pulled-down head before the task', (
    tester,
  ) async {
    await _openTask(tester);
    _position(tester, _discussion).jumpTo(480);
    await tester.pumpAndSettle();
    await _tap(tester, _summary);
    expect(_drawer, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_drawer, findsNothing);
    await _tap(tester, _summary);
    expect(_drawer, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Open task'), findsOneWidget);
  });

  for (final size in [const Size(856, 944), const Size(944, 856)]) {
    testWidgets('wide touch slot keeps the head as its first row at $size', (
      tester,
    ) async {
      await _openTask(tester, size: size, inPlace: true);
      // Beside a list the slot shows the same task page (Web
      // TaskContentSlot.tsx:163 `TaskConversationPage ... page`), so the head
      // is this conversation's first row here too, with no fold of its own.
      expect(_toggle, findsNothing);
      expect(
        find.descendant(of: _discussion, matching: _title),
        findsOneWidget,
      );
      expect(_summary, findsNothing);
      final position = _position(tester, _discussion);
      position.jumpTo(480);
      await tester.pumpAndSettle();
      final viewport = tester.getRect(_discussion);
      expect(_summary, findsOneWidget);
      _expectSummarySemantics(tester, expanded: false);

      await _tap(tester, _summary);
      expect(_drawer, findsOneWidget);
      expect(find.descendant(of: _drawer, matching: _title), findsOneWidget);
      _expectSummarySemantics(tester, expanded: true);
      // The head comes down over the messages, which keep their place.
      expect(tester.getRect(_discussion), viewport);
      expect(_position(tester, _discussion), same(position));
      expect(position.pixels, 480);

      await _tap(tester, _summary);
      expect(_drawer, findsNothing);
      expect(tester.getRect(_discussion), viewport);
      expect(_position(tester, _discussion), same(position));
      expect(position.pixels, 480);
    }, semanticsEnabled: true);
  }

  testWidgets('short window scrolls history inside the pulled-down head', (
    tester,
  ) async {
    await _openTask(tester, size: const Size(390, 235), tallHistory: true);
    // The history belongs to the one head, so opening it grows the head row
    // too: read the latest replies, well past it, or the head comes back into
    // view and the bar stops summarising the task.
    final discussion = _position(tester, _discussion);
    discussion.jumpTo(discussion.maxScrollExtent);
    await tester.pumpAndSettle();
    await _tap(tester, _summary);
    await _tap(tester, find.text('History'));
    final at = discussion.pixels;
    final position = _position(tester, _drawer);
    final bounds = tester.getRect(_drawer);
    expect(bounds.bottom, lessThanOrEqualTo(235));
    expect(position.maxScrollExtent, greaterThan(120));
    await tester.dragFrom(bounds.center, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(_drawer, findsOneWidget);
    expect(position.pixels, greaterThan(0));
    // The discussion keeps its place under the panel.
    expect(_position(tester, _discussion).pixels, at);
  });

  testWidgets('the pulled-down head follows live task status', (tester) async {
    final status = ValueNotifier('in_progress');
    addTearDown(status.dispose);
    await _openTask(tester, liveStatus: status);
    _position(tester, _discussion).jumpTo(480);
    await tester.pumpAndSettle();
    await _tap(tester, _summary);
    status.value = 'closed';
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: _drawer, matching: find.text('Closed')),
      findsOneWidget,
    );
  });

  testWidgets('legacy pages keep their read-only presentation', (tester) async {
    await _openTask(tester, legacy: true);
    expect(_toggle, findsNothing);
    expect(find.text('Review the release'), findsOneWidget);
  });

  testWidgets('unavailable pages keep their resolution body', (tester) async {
    await _openTask(tester, unavailable: true);
    expect(_toggle, findsNothing);
    expect(find.text('Task unavailable'), findsOneWidget);
  });
}
