import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

import 'failed_turn_line_test.dart' show harness;

RaftWorkingAgent agent(String text) => RaftWorkingAgent(
  id: 'kirby',
  name: 'Kirby',
  text: text,
  avatar: const SizedBox(width: 16, height: 16),
);

Widget line(String text, {VoidCallback? onAction}) => RaftFailedTurnLine(
  rows: [
    RaftFailedTurnRow(
      agent: agent(''),
      sentence:
          "Niko couldn't reply: the conversation is too long for its model.",
      detail: 'HTTP 502 Bad Gateway',
      actionLabel: 'Reset session',
      onAction: onAction,
    ),
  ],
  title: "Couldn't reply",
  multipleLabel: '',
  viewLogsLabel: 'View logs',
  working: RaftWorkingSummary(
    agents: [agent(text)],
    inline: true,
    sentence: 'Kirby is $text',
  ),
);

void main() {
  setUpAll(() async {
    for (final family in [
      'SpaceGrotesk',
      'SpaceMono',
      'Inter',
      'Geist',
      'GeistMono',
    ]) {
      final data = await rootBundle.load(
        'packages/raft_ui/assets/fonts/$family.ttf',
      );
      await (FontLoader(
        'packages/raft_ui/$family',
      )..addFont(Future.value(data))).load();
    }
  });
  testWidgets('touch manager detail leaves expanded reset target reachable', (
    t,
  ) async {
    addTearDown(() => t.pumpWidget(const SizedBox()));
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    var calls = 0;
    await t.pumpWidget(
      harness(
        line('typing…', onAction: () => calls++),
        platform: TargetPlatform.android,
      ),
    );
    final rect = t.getRect(find.text('Reset session'));
    await t.tapAt(Offset(rect.center.dx, rect.top - 6));
    await t.pump();
    expect(calls, 1);
  });

  testWidgets('working popover survives parent working text update', (t) async {
    addTearDown(() => t.pumpWidget(const SizedBox()));
    await t.pumpWidget(harness(line('typing…')));
    await t.tap(find.text('Kirby is typing…'));
    await t.pumpAndSettle();
    expect(find.text('Working now'), findsOneWidget);
    await t.pumpWidget(harness(line('editing…')));
    await t.pump();
    expect(find.text('Working now'), findsOneWidget);
    expect(find.text('Kirby is editing…'), findsOneWidget);
  });

  testWidgets('manager detail tooltip survives parent working text update', (
    t,
  ) async {
    addTearDown(() => t.pumpWidget(const SizedBox()));
    await t.pumpWidget(harness(line('typing…')));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    final paragraph = t.renderObject<RenderParagraph>(
      find
          .descendant(
            of: find.byType(RaftFailedTurnLine),
            matching: find.byType(RichText),
          )
          .first,
    );
    await mouse.moveTo(paragraph.localToGlobal(const Offset(5, 5)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('HTTP 502 Bad Gateway'), findsOneWidget);
    await t.pumpWidget(harness(line('editing…')));
    await t.pump();
    expect(find.text('HTTP 502 Bad Gateway'), findsOneWidget);
  });
}
