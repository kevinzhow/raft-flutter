import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/src/composer_quote_chip.dart';

void main() {
  testWidgets('desktop quote can focus the reply below and remove by mouse', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(1280, 700));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final semantics = t.ensureSemantics();
    final below = FocusNode();
    var removed = false;
    const chipKey = Key('quote');
    const name = 'Alice';
    const excerpt =
        'Start with the exact pinned route and\n compare both viewports to '
        'check handling naturally before publication.';
    const normalized =
        'Start with the exact pinned route and compare both viewports to '
        'check handling naturally before publication.';

    try {
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: StatefulBuilder(
                builder: (context, setState) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!removed)
                      RaftComposerQuoteChip(
                        key: chipKey,
                        author: name,
                        avatar: const SizedBox(key: Key('author-avatar')),
                        excerpt: excerpt,
                        onFocusBelow: below.requestFocus,
                        onRemove: () => setState(() => removed = true),
                      ),
                    TextField(focusNode: below),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final chip = find.byKey(chipKey);
      expect(t.getSize(chip), const Size(360, 26));
      expect(
        t.getSize(find.byKey(const Key('author-avatar'))),
        const Size.square(14),
      );
      expect(find.text(normalized), findsOneWidget);
      expect(
        find.bySemanticsLabel('Quote from Alice: $normalized'),
        findsOneWidget,
      );
      final insert = find.bySemanticsLabel('Insert reply below');
      final remove = find.bySemanticsLabel('Remove quote');
      expect(insert, findsOneWidget);
      expect(remove, findsOneWidget);
      expect(
        t.getRect(insert).right,
        lessThanOrEqualTo(t.getRect(remove).left),
      );

      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(below.hasFocus, isTrue);
      await t.tap(remove, kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      expect(chip, findsNothing);
      expect(below.hasFocus, isTrue);
    } finally {
      semantics.dispose();
      await t.pumpWidget(const SizedBox.shrink());
      below.dispose();
    }
  });

  testWidgets('phone restores a neutral full-width quote without metadata', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final semantics = t.ensureSemantics();
    var removed = false;
    try {
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: true)
              .copyWith(platform: TargetPlatform.android),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: RaftComposerQuoteChip(
                excerpt: ' \n ',
                onRemove: () => removed = true,
              ),
            ),
          ),
        ),
      );
      final chip = find.byType(RaftComposerQuoteChip);
      expect(t.getSize(chip), const Size(390, 30));
      expect(find.text('Quoted message'), findsOneWidget);
      expect(find.bySemanticsLabel('Quoted message'), findsOneWidget);
      expect(find.bySemanticsLabel('Insert reply below'), findsNothing);
      final remove = find.bySemanticsLabel('Remove quote');
      expect(t.getRect(chip).right - t.getRect(remove).right, 2);
      await t.tap(remove);
      expect(removed, isTrue);
    } finally {
      semantics.dispose();
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
