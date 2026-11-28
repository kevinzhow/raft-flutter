import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

Finder button(String label) =>
    find.byWidgetPredicate((w) => w is RaftButton && w.tooltip == label);
void main() {
  for (final dark in raftThemeMatrix([false, true])) {
    testWidgets(
      '${dark ? 'dark' : 'light'} compact row, busy permissions and top/end menu',
      (t) async {
        t.view.physicalSize = const Size(1400, 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final theme = raftTheme(dark: dark);
        final tokens = theme.extension<RaftTokens>()!;
        var width = 1200.0, busy = false, cancel = 0, copy = 0, preview = 0;
        late StateSetter update;
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return Align(
                    alignment: Alignment.bottomRight,
                    child: SizedBox(
                      width: width,
                      child: RaftDensityScope(
                        density: RaftDensity.touch,
                        child: RaftSelectionToolbar(
                          selected: 2,
                          total: 6,
                          busy: busy,
                          onExit: () => cancel++,
                          onSelectAll: () {},
                          onForward: () {},
                          onCopyLinks: () {},
                          onCopyMarkdown: () => copy++,
                          onPreview: () => preview++,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.widget<RaftButton>(button('Copy link')).label, 'Copy link');
        expect(
          t.getSize(button('More')).height,
          28,
        ); // MessageMultiSelectToolbar's compact action size.
        final count = t.widget<Text>(find.text('2 selected'));
        final controlText = tokens.typeSlot('control');
        expect(count.style!.fontSize, controlText.fontSize);
        expect(count.style!.height, controlText.height);
        expect(count.style!.fontWeight, FontWeight.w700);
        final surface = t.widget<Material>(
          find
              .descendant(
                of: find.byType(RaftSelectionToolbar),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(surface.color, tokens.popover);
        update(() => width = 320);
        await t.pumpAndSettle();

        expect(t.takeException(), isNull);
        final trigger = t.getRect(button('More'));
        await t.tap(button('More'));
        await t.pumpAndSettle();
        final panel = t.getRect(find.byType(RaftMenuPanel));
        expect(
          panel.right,
          closeTo(
            (trigger.right - panel.width).roundToDouble() + panel.width,
            .01,
          ),
        );
        expect(panel.bottom, closeTo(trigger.top - 8, .01));
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pump();
        expect(
          t
              .widget<RaftMenuItem>(
                find.widgetWithText(RaftMenuItem, 'Generate Image'),
              )
              .focusNode!
              .hasFocus,
          isTrue,
        );
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pumpAndSettle();
        expect(find.byType(RaftMenuPanel), findsNothing);
        expect(
          t.widget<RaftButton>(button('More')).focusNode!.hasFocus,
          isTrue,
        );
        update(() => busy = true);
        await t.pumpAndSettle();
        expect(t.widget<RaftButton>(button('Select all')).onPressed, isNull);
        expect(t.widget<RaftButton>(button('Forward')).onPressed, isNull);
        expect(t.widget<RaftButton>(button('Copy link')).onPressed, isNotNull);
        await t.tap(button('More'));
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byType(RaftSpinner), findsOneWidget);
        expect(
          t
              .widget<RaftMenuItem>(
                find.widgetWithText(RaftMenuItem, 'Rendering...'),
              )
              .onPressed,
          isNull,
        );
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pump();
        expect(
          t
              .widget<RaftMenuItem>(
                find.widgetWithText(RaftMenuItem, 'Copy MD'),
              )
              .focusNode!
              .hasFocus,
          isTrue,
        );
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pumpAndSettle();
        expect(copy, 1);
        expect(preview, 0);
        await t.tap(button('Cancel'));
        expect(
          cancel,
          1,
          reason: 'Source Cancel remains enabled while capture is pending.',
        );
        update(() {
          width = 1200;
          busy = false;
        });
        await t.pumpAndSettle();
        expect(t.widget<RaftButton>(button('Copy link')).label, 'Copy link');
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      '${dark ? 'dark' : 'light'} zero selected and disabled forward remain admitted correctly',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: Scaffold(
              body: RaftSelectionToolbar(
                selected: 0,
                total: 3,
                onExit: () {},
                onForward: () {},
                forwardDisabledReason: 'Unavailable target',
                onCopyLinks: () {},
              ),
            ),
          ),
        );
        expect(find.byTooltip('Select all'), findsNothing);
        expect(t.widget<RaftButton>(button('More')).onPressed, isNull);
        expect(t.widget<RaftButton>(button('Copy link')).onPressed, isNull);
        expect(
          t.widget<RaftButton>(button('Unavailable target')).onPressed,
          isNull,
        );
        expect(t.widget<RaftButton>(button('Cancel')).onPressed, isNotNull);
      },
    );
  }
  testWidgets(
    'copied link keeps Source aria-label and tooltip instead of transient visual text',
    (t) async {
      final semantics = t.ensureSemantics();
      try {
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: RaftSelectionToolbar(
                selected: 1,
                total: 1,
                copied: true,
                onExit: () {},
                onCopyLinks: () {},
              ),
            ),
          ),
        );
        expect(t.widget<RaftButton>(button('Copy link')).label, 'Copied');
        final labeled = find.bySemanticsLabel('Copy link');
        expect(labeled, findsOneWidget);
        expect(t.getSemantics(labeled).label, 'Copy link');
        expect(
          t
              .getSemantics(labeled)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        expect(t.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
  for (final dark in raftThemeMatrix([false, true])) {
    testWidgets(
      'production inherited face compacts Copy link into one authored row ${dark ? 'dark' : 'light'}',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final theme = raftTheme(dark: dark);
        final tokens = theme.extension<RaftTokens>()!;
        await t.runAsync(() async {
          for (final (name, file) in [
            (tokens.bodyFont, 'SpaceGrotesk.ttf'),
            (tokens.monoFont, 'SpaceMono.ttf'),
          ]) {
            ByteData data;
            try {
              data = await rootBundle.load(
                'packages/raft_ui/assets/fonts/$file',
              );
            } on FlutterError {
              data = await rootBundle.load('assets/fonts/$file');
            }
            await (FontLoader(name)..addFont(Future.value(data))).load();
          }
        });
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: RaftSelectionToolbar(
                  selected: 2,
                  total: 2,
                  onExit: () {},
                  onForward: () {},
                  onCopyLinks: () {},
                  onPreview: () {},
                  onCopyMarkdown: () {},
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final top = t.getRect(button('Cancel')).top;
        for (final label in ['Forward', 'Copy link', 'More']) {
          expect(t.getRect(button(label)).top, closeTo(top, .01));
        }
        expect(t.widget<RaftButton>(button('Copy link')).label, isEmpty);
        expect(t.widget<RaftButton>(button('Forward')).label, 'Forward');

        expect(
          t
              .getSize(
                find.byKey(const ValueKey('message-selection-toolbar-pill')),
              )
              .height,
          56,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
}
