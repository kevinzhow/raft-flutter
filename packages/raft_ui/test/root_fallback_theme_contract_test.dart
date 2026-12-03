import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/raft_theme.dart' show raftThemePackFormat;
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

void main() {
  for (final themeId in raftThemeMatrix([raftThemePackId])) {
    testWidgets(
      '$themeId preserves fallback copy and reload action',
      (tester) async {
        tester.view
          ..physicalSize = const Size(1280, 800)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
        var reloaded = 0;
        var openedHome = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(pack: packForThemeId(themeId)),
            home: RaftRootErrorFallback(
              message: 'Test error',
              onReload: () => reloaded++,
              onOpenHome: () => openedHome++,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text('Test error'), findsOneWidget);
        expect(find.text('Reload app'), findsOneWidget);
        final reload = find.byKey(const ValueKey('root-error-reload'));
        final home = find.byKey(const ValueKey('root-error-open-home'));
        expect(tester.getSize(reload).height, 44);
        expect(tester.getSize(home).height, 44);
        await tester.tap(home);
        await tester.tap(reload);
        await tester.pumpAndSettle();
        expect(openedHome, 1);
        expect(reloaded, 1);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.linux,
        TargetPlatform.android,
      }),
    );
  }

  testWidgets('user pack legacy fallback keeps both stack disclosure states', (
    tester,
  ) async {
    final pack = RaftThemePack.parse(
      jsonEncode({
        'format': raftThemePackFormat,
        'id': 'user:legacy-root-error',
        'name': {'en': 'Legacy root error'},
        'version': '1.0.0',
        'extends': 'raft',
        'modes': {
          'light': {
            'options': {'rootError.look': 'legacy'},
          },
          'dark': {},
        },
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(pack: pack),
        home: RaftRootErrorFallback(
          message: 'Test error',
          stack: 'Native stack content',
          componentStack: 'Component stack content',
          onReload: () {},
        ),
      ),
    );
    final card = tester.widget<Container>(
      find.byKey(const ValueKey('root-error-card')),
    );
    expect(
      (card.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(8),
    );
    expect(find.text('Native stack content'), findsNothing);
    expect(find.text('Component stack content'), findsOneWidget);
    await tester.tap(find.text('Stack trace'));
    await tester.pump();
    expect(find.text('Native stack content'), findsOneWidget);
    expect(find.text('Component stack content'), findsOneWidget);
    await tester.tap(find.text('Component stack'));
    await tester.pump();
    expect(find.text('Component stack content'), findsNothing);
    expect(find.text('Native stack content'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
