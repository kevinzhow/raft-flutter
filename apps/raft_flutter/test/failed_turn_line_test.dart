import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/failed_turn_store.dart';
import 'package:raft_flutter/features/failed_turn_copy.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';

import 'failed_turn_copy_test.dart' show notice;

FailedTurnRow row(FailedTurnNotice n, {bool retrying = false}) => FailedTurnRow(
  notice: n,
  agent: RaftWorkingAgent(
    id: n.agentId,
    name: 'Niko',
    text: '',
    avatar: const SizedBox(width: 16, height: 16),
  ),
  retrying: retrying,
);
Widget harness(
  Widget child, {
  TargetPlatform platform = TargetPlatform.linux,
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('zh')],
  theme: raftTheme(dark: brightness == Brightness.dark)
      .copyWith(platform: platform),
  home: Scaffold(
    body: RaftTapSlopHost(
      child: Align(alignment: Alignment.bottomLeft, child: child),
    ),
  ),
);
void main() {
  for (final entry in [
    (FailedTurnClass.runtime, FailedTurnAction.retry, 'Retry'),
    (FailedTurnClass.auth, FailedTurnAction.signIn, 'Sign in'),
    (FailedTurnClass.modelConfig, FailedTurnAction.changeModel, 'Change model'),
    (FailedTurnClass.billing, FailedTurnAction.openSettings, 'Open settings'),
    (
      FailedTurnClass.inputTooLarge,
      FailedTurnAction.resetSession,
      'Reset session',
    ),
  ]) {
    testWidgets('one notice ${entry.$2.name} invokes action', (t) async {
      FailedTurnAction? action;
      await t.pumpWidget(
        harness(
          FailedTurnLine(
            rows: [
              row(
                notice(
                  entry.$1,
                  retry: entry.$2 == FailedTurnAction.retry,
                  manager: true,
                ),
              ),
            ],
            onAction: (_, a) => action = a,
          ),
        ),
      );
      expect(find.textContaining("Niko couldn't reply"), findsOneWidget);
      await t.tap(find.text(entry.$3));
      expect(action, entry.$2);
      expect(t.takeException(), isNull);
    });
  }
  for (final (platform, size) in [
    (TargetPlatform.linux, const Size(390, 844)),
    (TargetPlatform.android, const Size(390, 844)),
    (TargetPlatform.android, const Size(856, 944)),
    (TargetPlatform.android, const Size(944, 856)),
  ]) {
    testWidgets('multiple ${platform.name} $size opens rows and actions', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        harness(
          FailedTurnLine(
            rows: [
              row(notice(FailedTurnClass.runtime, retry: true)),
              row(notice(FailedTurnClass.auth, manager: true, id: 'a2')),
            ],
            onAction: (_, _) {},
          ),
          platform: platform,
        ),
      );
      await t.tap(find.text("2 agents couldn't reply"));
      await t.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(
        find.byKey(
          ValueKey(
            platform == TargetPlatform.android
                ? 'failed-turn-drawer'
                : 'failed-turn-popover',
          ),
        ),
        findsOneWidget,
      );
    });
  }
  testWidgets('narrow line wraps and preserves working summary', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      harness(
        FailedTurnLine(
          rows: [row(notice(FailedTurnClass.inputTooLarge, manager: true))],
          onAction: (_, _) {},
          working: const Text(' · Niko is typing…'),
        ),
      ),
    );
    expect(find.textContaining('Niko is typing'), findsOneWidget);
    expect(t.getSize(find.byType(FailedTurnLine)).height, greaterThan(24));
    expect(t.takeException(), isNull);
  });
  for (final refusal in [
    null,
    FailedTurnRetryRefusal.rateLimited,
    FailedTurnRetryRefusal.computerOffline,
  ]) {
    testWidgets('retry pending then $refusal', (t) async {
      final completer = Completer<void>();
      final n = notice(FailedTurnClass.runtime, retry: true);
      final store = FailedTurnStore(
        events: const Stream.empty(),
        readNotices: (_) async => [n],
        readDetail: (_, _) async => null,
        sendRetry: (_) => completer.future,
      );
      final dispose = store.watch((channelId: 'c1', parentMessageId: null));
      addTearDown(dispose);
      addTearDown(store.dispose);
      await t.pump();
      Widget line() => ListenableBuilder(
        listenable: store,
        builder: (context, _) => FailedTurnLine(
          rows: [
            for (final held in store.notices((
              channelId: 'c1',
              parentMessageId: null,
            )))
              row(held.notice, retrying: store.isRetrying(n.turnId)),
          ],
          onAction: (_, _) {
            unawaited(store.retry(n));
          },
        ),
      );
      await t.pumpWidget(harness(line()));
      await t.tap(find.text('Retry'));
      await t.pump();
      expect(find.text('Retrying…'), findsOneWidget);
      if (refusal == null) {
        completer.complete();
      } else {
        completer.completeError(FailedTurnRetryException(refusal));
      }
      await t.pump();
      expect(find.text('Retrying…'), findsNothing);
      expect(
        find.text('Retry'),
        refusal == null ? findsNothing : findsOneWidget,
      );
    });
  }
  testWidgets(
    'touch drawer follows pending retry and closes at one remaining notice',
    (t) async {
      final completion = Completer<void>();
      final a = notice(FailedTurnClass.runtime, retry: true);
      final b = notice(FailedTurnClass.auth, manager: true, id: 'a2');
      final store = FailedTurnStore(
        events: const Stream.empty(),
        readNotices: (_) async => [a, b],
        readDetail: (_, _) async => null,
        sendRetry: (_) => completion.future,
      );
      final stop = store.watch((channelId: 'c1', parentMessageId: null));
      addTearDown(stop);
      addTearDown(store.dispose);
      await t.pump();
      List<FailedTurnRow> rows() => [
        for (final held in store.notices((
          channelId: 'c1',
          parentMessageId: null,
        )))
          row(held.notice, retrying: store.isRetrying(held.notice.turnId)),
      ];
      await t.pumpWidget(
        harness(
          ListenableBuilder(
            listenable: store,
            builder: (context, _) => FailedTurnLine(
              rows: rows(),
              changes: store,
              readRows: rows,
              onAction: (r, _) => unawaited(store.retry(r.notice)),
            ),
          ),
          platform: TargetPlatform.android,
        ),
      );
      await t.tap(find.text("2 agents couldn't reply"));
      await t.pumpAndSettle();
      await t.tap(find.text('Retry'));
      await t.pump();
      expect(find.text('Retrying…'), findsOneWidget);
      completion.complete();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('failed-turn-drawer')), findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'manager raw detail is only a tooltip and logs stay before working',
    (t) async {
      final n = notice(FailedTurnClass.runtime, retry: true, manager: true);
      FailedTurnAction? action = FailedTurnAction.retry;
      await t.pumpWidget(
        harness(
          FailedTurnLine(
            rows: [
              FailedTurnRow(
                notice: n,
                agent: row(n).agent,
                detail: 'Diagnostic detail',
              ),
            ],
            working: const Text('Typing…'),
            onAction: (_, v) => action = v,
          ),
        ),
      );
      expect(find.byType(RaftTooltip), findsOneWidget);
      expect(find.text('Diagnostic detail'), findsNothing);
      await t.tap(find.text('View logs'));
      expect(action, isNull);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('touch Retry accepts a pointer above the text ink', (t) async {
    var calls = 0;
    await t.pumpWidget(
      harness(
        Center(
          child: FailedTurnLine(
            rows: [row(notice(FailedTurnClass.runtime, retry: true))],
            onAction: (_, _) => calls++,
          ),
        ),
        platform: TargetPlatform.android,
      ),
    );
    final label = t.getRect(find.text('Retry'));
    await t.tapAt(Offset(label.center.dx, label.top - 6));
    await t.pump();
    expect(calls, 1);
  });
  testWidgets(
    'desktop multiple trigger opens by keyboard and Escape closes it',
    (t) async {
      await t.pumpWidget(
        harness(
          FailedTurnLine(
            rows: [
              row(notice(FailedTurnClass.runtime, retry: true)),
              row(notice(FailedTurnClass.auth, manager: true, id: 'a2')),
            ],
            onAction: (_, _) {},
          ),
        ),
      );
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('failed-turn-popover')), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('failed-turn-popover')), findsNothing);
    },
  );
  testWidgets('Retry exposes an agent-specific accessible button name', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    try {
      await t.pumpWidget(
        harness(
          FailedTurnLine(
            rows: [row(notice(FailedTurnClass.runtime, retry: true))],
            onAction: (_, _) {},
          ),
        ),
      );
      t.getSemantics(find.byType(RaftFailedTurnLine));
      expect(
        find.bySemanticsLabel(RegExp("Retry Niko's reply")),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });
  testWidgets(
    'clearing every notice closes the touch drawer after its host unmounts',
    (t) async {
      final a = notice(FailedTurnClass.runtime, retry: true);
      final b = notice(FailedTurnClass.auth, manager: true, id: 'a2');
      final events = StreamController<RaftEvent>.broadcast(sync: true);
      final store = FailedTurnStore(
        events: events.stream,
        readNotices: (_) async => [a, b],
        readDetail: (_, _) async => null,
        sendRetry: (_) async {},
      );
      final stop = store.watch((channelId: 'c1', parentMessageId: null));
      addTearDown(stop);
      addTearDown(store.dispose);
      addTearDown(events.close);
      await t.pump();
      List<FailedTurnRow> rows() => [
        for (final held in store.notices((
          channelId: 'c1',
          parentMessageId: null,
        )))
          row(held.notice),
      ];
      await t.pumpWidget(
        harness(
          ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final visible = rows();
              return visible.isEmpty
                  ? const SizedBox()
                  : FailedTurnLine(
                      rows: visible,
                      changes: store,
                      readRows: rows,
                      onAction: (_, _) {},
                    );
            },
          ),
          platform: TargetPlatform.android,
        ),
      );
      await t.tap(find.text("2 agents couldn't reply"));
      await t.pumpAndSettle();
      for (final n in [a, b]) {
        events.add(
          RaftEvent(agentTurnFailedClearedEvent, {
            'agentId': n.agentId,
            'turnId': n.turnId,
            'channelId': n.channelId,
            'parentMessageId': null,
            'reason': 'retrying',
          }),
        );
      }
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('failed-turn-drawer')), findsNothing);
    },
  );
}
