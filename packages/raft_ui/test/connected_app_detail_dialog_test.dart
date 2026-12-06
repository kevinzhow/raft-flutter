import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  testWidgets('app confirmation client ID uses the mono code token', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: const Scaffold(
          body: RaftInlineCodeMessage(
            prefix: 'Grant access to ',
            code: 'garden_journal',
            suffix: ' again.',
          ),
        ),
      ),
    );

    final label = find.text('garden_journal');
    final context = tester.element(label);
    final tokens = RaftTokens.of(context);
    final style = tester.widget<Text>(label).style!;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(style.fontSize, 13);
    expect(style.height! * style.fontSize!, 20);
    expect(style.color, tokens.ui.foreground);
  });

  testWidgets('empty permission rows match the phone inset group height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.android),
        home: const Scaffold(
          body: RaftAppPermissionsSummary(
            columns: [
              ('Approved data', [], 'No data access'),
              ('Developer subscriptions', [], 'No subscriptions'),
              ('Active events', [], 'No active events'),
            ],
          ),
        ),
      ),
    );

    final height = tester.getSize(find.byType(RaftCard)).height;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(height, 214);
  });

  for (final (size, platform) in [
    (const Size(390, 844), TargetPlatform.android),
    (const Size(1280, 900), TargetPlatform.linux),
  ]) {
    testWidgets('app details pin identity and actions at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final opener = FocusNode();
      addTearDown(opener.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: platform),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                focusNode: opener,
                onPressed: () => showRaftDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (modal) => RaftConnectedAppDetailCard(
                    head: const RaftConnectedAppDetailHead(
                      eyebrow: 'App detail',
                      name: 'Garden',
                      initials: 'G',
                      byline: 'By Garden Team',
                    ),
                    onClose: () => Navigator.of(modal).pop(),
                    closeLabel: 'Close app detail',
                    sections: [
                      for (var index = 0; index < 30; index++)
                        RaftConnectedAppDetailSection(
                          title: 'Section $index',
                          cream: true,
                          child: const Text('Garden details and permissions'),
                        ),
                    ],
                    footer: [
                      RaftConnectedAppButton(
                        label: 'Close',
                        onPressed: () => Navigator.of(modal).pop(),
                      ),
                    ],
                  ),
                ),
                child: const Text('Open Garden'),
              ),
            ),
          ),
        ),
      );
      opener.requestFocus();
      await tester.tap(find.text('Open Garden'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final section = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(RaftConnectedAppDetailSection).first,
              matching: find.byType(Container),
            )
            .first,
      );
      final edge = (section.decoration as BoxDecoration).border as Border;
      expect(edge.top.color, const Color(0xffd1d1d1));
      final title = find.text('Garden');
      final footer = find.text('Close');
      expect(title.hitTestable(), findsOneWidget);
      expect(footer.hitTestable(), findsOneWidget);
      final panelBounds = tester.getRect(find.byType(RaftDialogSurface));
      final actionsBounds = tester.getRect(find.byType(RaftDialogActions));
      final inset = platform == TargetPlatform.linux ? 16 : 20;
      expect(actionsBounds.left - panelBounds.left, inset);
      expect(panelBounds.right - actionsBounds.right, inset);
      expect(panelBounds.bottom - actionsBounds.bottom, inset);
      final titlePosition = tester.getTopLeft(title);
      final footerPosition = tester.getTopLeft(footer);
      final body = find.ancestor(
        of: find.text('Section 0'),
        matching: find.byType(Scrollable),
      );
      await tester.drag(body, const Offset(0, -450));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title), titlePosition);
      expect(tester.getTopLeft(footer), footerPosition);
      expect(find.text('Section 0').hitTestable(), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(opener.hasFocus, isTrue);
    });
  }

  // An installed App built here has Edit in its head (W45-10-07): beside the
  // name it squeezed the identity out of a phone's width, and the head out
  // of its height.
  for (final width in [360.0, 320.0, 280.0]) {
    for (final scale in [1.0, 1.3, 2.0, 3.1]) {
      testWidgets('a head with Edit fits ${width.toInt()}x800 at text scale '
          '$scale', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var edits = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: TargetPlatform.android),
            builder: (context, page) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: page!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showRaftDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (modal) => RaftConnectedAppDetailCard(
                      head: RaftConnectedAppDetailHead(
                        name: 'Garden Journal',
                        initials: 'GJ',
                        tagline: 'Use it to look up what was planted where.',
                        byline: 'Garden Team',
                        link: const RaftConnectedAppUrlLink(
                          url: 'https://garden.example',
                          label: 'garden.example',
                        ),
                        actions: [
                          RaftButton(
                            key: const ValueKey('head-edit'),
                            label: 'Edit',
                            glyph: RaftGlyph.pencil,
                            glyphSize: 14,
                            uiVariant: RaftButtonVariant.outline,
                            uiSize: RaftButtonSize.md,
                            onPressed: () => edits++,
                          ),
                        ],
                      ),
                      onClose: () => Navigator.of(modal).pop(),
                      closeLabel: 'Close app detail',
                      sections: [
                        for (var index = 0; index < 3; index++)
                          RaftConnectedAppDetailSection(
                            title: 'Section $index',
                            child: const Text('Garden details'),
                          ),
                      ],
                      dismiss: RaftConnectedAppButton(
                        label: 'Close',
                        onPressed: () => Navigator.of(modal).pop(),
                      ),
                    ),
                  ),
                  child: const Text('Open Garden'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Garden'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
        final edit = find.byKey(const ValueKey('head-edit'));
        await tester.ensureVisible(edit);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        expect(edits, 1);
        expect(find.text('Close').hitTestable(), findsOneWidget);
      });
    }
  }
}
