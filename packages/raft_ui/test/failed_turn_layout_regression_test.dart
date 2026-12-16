import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_previews/ui/failed_turn_reset_previews.dart';
import 'package:raft_ui/raft_ui.dart';

RaftFailedTurnRow _uiRow(
  String id, {
  String sentence = "Niko couldn't reply: something went wrong.",
  String? actionLabel = 'Retry',
  String? detail,
  String? othersHint,
  bool showViewLogs = false,
}) => RaftFailedTurnRow(
  agent: RaftWorkingAgent(
    id: id,
    name: id,
    text: '',
    avatar: RaftAvatarContent(
      name: id,
      kind: RaftAvatarContentKind.agent,
      pixelKey: id,
    ),
  ),
  sentence: sentence,
  actionLabel: actionLabel,
  retryAriaLabel: "Retry $id's reply",
  detail: detail,
  othersHint: othersHint,
  showViewLogs: showViewLogs,
  onAction: () {},
  onViewLogs: () {},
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
      ByteData data;
      try {
        data = await rootBundle.load(
          'packages/raft_ui/assets/fonts/$family.ttf',
        );
      } on FlutterError {
        data = await rootBundle.load('assets/fonts/$family.ttf');
      }
      await (FontLoader(
        'packages/raft_ui/$family',
      )..addFont(Future.value(data))).load();
    }
  });
  testWidgets('hint separator follows sentence punctuation exactly', (t) async {
    for (final ending in ['。', '！', '？', '.']) {
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: RaftFailedTurnLine(
              rows: [
                _uiRow(
                  'Niko',
                  sentence: 'Niko$ending',
                  othersHint: 'Ask Alice',
                  actionLabel: null,
                ),
              ],
              title: '',
              multipleLabel: '',
              viewLogsLabel: '',
            ),
          ),
        ),
      );
      expect(
        find.text(
          'Niko$ending${ending == '.' ? ' ' : ''}Ask Alice',
          findRichText: true,
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets(
    'wrapped sentence leaves room for inline action and exact hint separator',
    (t) async {
      for (final sentence in [
        "Niko couldn't reply: the conversation is too long for its model.",
        'Niko 无法回复：对话超出了它的模型能处理的长度。',
      ]) {
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 390,
                  child: RaftFailedTurnLine(
                    rows: [
                      _uiRow('Niko', sentence: sentence, actionLabel: 'Retry'),
                    ],
                    title: '',
                    multipleLabel: '',
                    viewLogsLabel: '',
                  ),
                ),
              ),
            ),
          ),
        );
        final action = t.getRect(find.text('Retry'));
        final line = t.getRect(find.byType(RaftFailedTurnLine));
        expect(action.bottom, lessThanOrEqualTo(line.top + 40));
      }
    },
  );

  testWidgets('desktop multi-agent popover opens above the line and composer', (
    t,
  ) async {
    t.view.physicalSize = const Size(1024, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: RaftFailedTurnLine(
                    rows: [_uiRow('Niko'), _uiRow('Kirby')],
                    title: "Couldn't reply",
                    multipleLabel: "2 agents couldn't reply",
                    viewLogsLabel: 'View logs',
                  ),
                ),
              ),
              // Realistic multiline/attachment composer area below the line (240px > 200px popover height).
              const SizedBox(height: 240, child: Placeholder()),
            ],
          ),
        ),
      ),
    );

    final triggerRect = t.getRect(find.text("2 agents couldn't reply"));
    await t.tap(find.text("2 agents couldn't reply"));
    await t.pumpAndSettle();

    final popoverRect = t.getRect(
      find.byKey(const ValueKey('failed-turn-popover')),
    );
    debugPrint('REPRO-6a trigger=$triggerRect popover=$popoverRect');

    expect(popoverRect.bottom, lessThanOrEqualTo(triggerRect.top));
  });

  testWidgets(
    'desktop multi-agent popover is capped at 420px on tall viewports',
    (t) async {
      t.view.physicalSize = const Size(1280, 1440);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomLeft,
              child: RaftFailedTurnLine(
                rows: [
                  for (var i = 1; i <= 15; i++)
                    _uiRow(
                      'Agent$i',
                      sentence:
                          "Agent$i couldn't reply: the conversation is too long for its model.",
                    ),
                ],
                title: "Couldn't reply",
                multipleLabel: "15 agents couldn't reply",
                viewLogsLabel: 'View logs',
              ),
            ),
          ),
        ),
      );

      await t.tap(find.text("15 agents couldn't reply"));
      await t.pumpAndSettle();

      final popoverSize = t.getSize(
        find.byKey(const ValueKey('failed-turn-popover')),
      );
      debugPrint('REPRO-6b popoverSize=$popoverSize');

      expect(popoverSize.height, lessThanOrEqualTo(420));
    },
  );

  testWidgets('manager detail tooltip excludes actions and working summary', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomLeft,
            child: RaftFailedTurnLine(
              rows: [
                _uiRow(
                  'Niko',
                  detail: 'HTTP 502 Bad Gateway',
                  showViewLogs: true,
                ),
              ],
              working: const Text('Kirby is typing…'),
              title: "Couldn't reply",
              multipleLabel: "1 agent couldn't reply",
              viewLogsLabel: 'View logs',
            ),
          ),
        ),
      ),
    );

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
    final sentencePoint = paragraph.localToGlobal(const Offset(5, 5));
    await mouse.moveTo(sentencePoint);
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('HTTP 502 Bad Gateway'), findsOneWidget);
    await mouse.moveTo(t.getCenter(find.text('Kirby is typing…')));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('HTTP 502 Bad Gateway'), findsNothing);
  });

  testWidgets(
    'touch single-line notice keeps its 24px layout with real fonts',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomLeft,
              child: RaftFailedTurnLine(
                rows: [_uiRow('Niko', sentence: "Niko couldn't reply.")],
                title: "Couldn't reply",
                multipleLabel: "1 agent couldn't reply",
                viewLogsLabel: 'View logs',
              ),
            ),
          ),
        ),
      );

      final height = t.getSize(find.byType(RaftFailedTurnLine)).height;
      debugPrint('REPRO-8 touch single-line height=$height');
      expect(height, 24);
    },
  );

  testWidgets('failed-turn previews render at 3.1x text scale', (t) async {
    final exceptions = <Object>[];
    final oldHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      exceptions.add(details.exception);
    };
    addTearDown(() => FlutterError.onError = oldHandler);

    for (final (name, size, builder) in [
      ('failedTurnResetPreview', const Size(460, 600), failedTurnResetPreview),
      (
        'failedTurnWorkingPreview',
        const Size(390, 180),
        failedTurnWorkingPreview,
      ),
      ('failedTurnLinePreview', const Size(390, 240), failedTurnLinePreview),
    ]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      exceptions.clear();
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(3.1)),
            child: child!,
          ),
          home: Scaffold(body: builder()),
        ),
      );
      await t.pumpAndSettle();
      debugPrint(
        'REPRO-9 $name @3.1x exceptions=${exceptions.length}: $exceptions',
      );
    }
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
  });
}
