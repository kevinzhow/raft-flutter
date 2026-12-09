import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _firstQuote = '> First quote\n> msg=00000001';
const _secondQuote = '> Second quote\n> msg=00000002';
const _warning = 'Press Backspace again to remove';
final _quotes = find.byType(RaftComposerQuoteChip);
final _fields = find.byType(EditableText);

Future<void> _mount(
  WidgetTester tester,
  String draft,
  Size size,
  TargetPlatform platform, {
  List<RaftComposerSuggestion> suggestions = const [],
  Future<bool> Function(String)? onSend,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: platform),
      home: Scaffold(
        body: Column(
          children: [
            const Spacer(),
            RaftComposer(
              initialDraft: draft,
              structuredQuotes: true,
              suggestions: suggestions,
              onSend: onSend ?? (_) async => true,
            ),
          ],
        ),
      ),
    ),
  );
}

EditableText _field(WidgetTester tester, Finder finder) =>
    tester.widget<EditableText>(finder);

Future<void> _setCaret(WidgetTester tester, Finder finder, int offset) async {
  await tester.showKeyboard(finder);
  final editor = _field(tester, finder).controller;
  editor.selection = TextSelection.collapsed(offset: offset);
  await tester.pump();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void _hasCaret(WidgetTester tester, Finder finder, int offset) {
  final editor = _field(tester, finder);
  expect(editor.focusNode.hasFocus, isTrue);
  expect(editor.controller.selection, TextSelection.collapsed(offset: offset));
}

String _stack() => [
  for (var i = 0; i < 34; i++)
    '> Quote $i\n> msg=${i.toRadixString(16).padLeft(8, '0')}',
  'Reply',
].join('\n\n');

Future<ScrollPosition> _scrollToBottom(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
  return position;
}

void main() {
  for (final (size, platform) in const [
    (Size(390, 844), TargetPlatform.linux),
    (Size(856, 944), TargetPlatform.android),
    (Size(944, 856), TargetPlatform.android),
  ]) {
    group('${size.width.toInt()}×${size.height.toInt()} $platform', () {
      testWidgets('Backspace arms, then removes the preceding quote', (
        tester,
      ) async {
        await _mount(tester, 'Intro\n\n$_firstQuote\n\nReply', size, platform);
        await _setCaret(tester, _fields.last, 0);
        expect(_quotes, findsOneWidget);
        await _press(tester, LogicalKeyboardKey.backspace);
        expect(_quotes, findsOneWidget);
        expect(find.bySemanticsLabel(_warning), findsOneWidget);
        await _press(tester, LogicalKeyboardKey.backspace);
        expect(_quotes, findsNothing);
        expect(_fields, findsOneWidget);
        expect(_field(tester, _fields).controller.text, 'Intro\nReply');
        _hasCaret(tester, _fields, 5);
      });

      testWidgets('arrows open an intro and navigate between text fields', (
        tester,
      ) async {
        await _mount(tester, '$_firstQuote\n\nReply', size, platform);
        await _setCaret(tester, _fields, 0);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        expect(_fields, findsNWidgets(2));
        _hasCaret(tester, _fields.first, 0);
        tester.testTextInput.enterText('Intro');
        await tester.pump();
        await _press(tester, LogicalKeyboardKey.arrowDown);
        _hasCaret(tester, _fields.last, 0);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        _hasCaret(tester, _fields.first, 5);
        expect(_quotes, findsOneWidget);
      });
    });
  }

  testWidgets('Backspace collapses an empty interleaved field only', (
    tester,
  ) async {
    await _mount(
      tester,
      'Intro\n\n$_firstQuote\n\n$_secondQuote\n\nReply',
      const Size(390, 844),
      TargetPlatform.linux,
    );
    await tester.tap(find.bySemanticsLabel('Insert reply below'));
    await tester.pumpAndSettle();
    expect(_fields, findsNWidgets(3));
    _hasCaret(tester, _fields.at(1), 0);
    await _press(tester, LogicalKeyboardKey.backspace);
    expect(_fields, findsNWidgets(2));
    expect(_quotes, findsNWidgets(2));
    expect(find.bySemanticsLabel(_warning), findsNothing);
    _hasCaret(tester, _fields.first, 5);
  });

  for (final (trigger, type) in [('@', 'user'), ('#', 'channel')]) {
    testWidgets(
      'autocomplete $trigger owns ArrowDown and Enter above a quote',
      (tester) async {
        var sends = 0;
        await _mount(
          tester,
          '$_firstQuote\n\nReply',
          const Size(820, 560),
          TargetPlatform.linux,
          suggestions: [
            RaftComposerSuggestion(id: 'alice', type: type, name: 'alice'),
            RaftComposerSuggestion(id: 'bob', type: type, name: 'bob'),
          ],
          onSend: (_) async {
            sends++;
            return true;
          },
        );
        await _setCaret(tester, _fields.last, 0);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        tester.testTextInput.enterText(trigger);
        await tester.pumpAndSettle();
        expect(find.textContaining('bob'), findsWidgets);
        await _press(tester, LogicalKeyboardKey.arrowDown);
        _hasCaret(tester, _fields.first, 1);
        await _press(tester, LogicalKeyboardKey.enter);
        expect(_field(tester, _fields.first).controller.text, '${trigger}bob ');
        expect(sends, 0);
      },
    );
  }

  testWidgets(
    'removing the first visible quote restores offscreen reply focus',
    (tester) async {
      await _mount(
        tester,
        _stack(),
        const Size(390, 844),
        TargetPlatform.linux,
      );
      final position = await _scrollToBottom(tester);
      await _setCaret(tester, _fields.last, 3);
      position.jumpTo(position.minScrollExtent);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Remove quote').first);
      await tester.pumpAndSettle();
      final reply = find.byWidgetPredicate(
        (widget) => widget is EditableText && widget.controller.text == 'Reply',
      );
      expect(reply.hitTestable(), findsOneWidget);
      _hasCaret(tester, reply, 0);
      expect(position.pixels, greaterThan(position.minScrollExtent));
    },
  );

  testWidgets('leaving untouched quote gaps preserves the destination caret', (
    tester,
  ) async {
    await _mount(
      tester,
      '$_firstQuote\n\n$_secondQuote\n\nReply',
      const Size(390, 844),
      TargetPlatform.linux,
    );
    await _setCaret(tester, _fields.last, 0);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    expect(_fields, findsNWidgets(2));
    await _press(tester, LogicalKeyboardKey.arrowDown);
    expect(_fields, findsOneWidget);
    _hasCaret(tester, _fields.last, 0);

    await tester.tap(find.bySemanticsLabel('Insert reply below'));
    await tester.pumpAndSettle();
    expect(_fields, findsNWidgets(2));
    final replyController = _field(tester, _fields.last).controller;
    await _setCaret(tester, _fields.last, 3);
    await tester.pumpAndSettle();
    expect(_fields, findsOneWidget);
    expect(_quotes, findsNWidgets(2));
    expect(find.bySemanticsLabel('Insert reply below'), findsOneWidget);
    expect(_field(tester, _fields.last).controller, same(replyController));
    _hasCaret(tester, _fields.last, 3);

    await tester.tap(find.bySemanticsLabel('Insert reply below'));
    await tester.pumpAndSettle();
    _field(tester, _fields.first).focusNode.unfocus();
    await tester.pumpAndSettle();
    expect(_fields, findsOneWidget);
    expect(_field(tester, _fields).focusNode.hasFocus, isFalse);
  });

  testWidgets('arming a phone quote keeps the focused reply visible', (
    tester,
  ) async {
    await _mount(
      tester,
      _stack(),
      const Size(390, 620),
      TargetPlatform.android,
    );
    await _scrollToBottom(tester);
    await _setCaret(tester, _fields.last, 0);
    final viewport = find.byType(ListView);
    expect(
      tester.getRect(_fields.last).bottom,
      lessThanOrEqualTo(tester.getRect(viewport).bottom + 1),
    );
    await _press(tester, LogicalKeyboardKey.backspace);
    expect(find.bySemanticsLabel(_warning), findsOneWidget);
    _hasCaret(tester, _fields.last, 0);
    expect(
      tester.getRect(_fields.last).bottom,
      lessThanOrEqualTo(tester.getRect(viewport).bottom + 1),
    );
  });

  testWidgets('armed quote keycap uses middle alignment in the hint', (
    tester,
  ) async {
    await _mount(
      tester,
      '$_firstQuote\n\nReply',
      const Size(820, 560),
      TargetPlatform.linux,
    );
    await _setCaret(tester, _fields.last, 0);
    await _press(tester, LogicalKeyboardKey.backspace);
    final richHint = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().startsWith('Press '),
      ),
    );
    final keycaps = <WidgetSpan>[];
    richHint.text.visitChildren((span) {
      if (span is WidgetSpan && span.child is RaftKbd) keycaps.add(span);
      return true;
    });
    expect(keycaps.single.alignment, PlaceholderAlignment.middle);
  });

  testWidgets('arrow focus scrolls past an imported stack with lazy rows', (
    tester,
  ) async {
    const quoteCount = 34;
    final draft = [
      'Intro',
      for (var i = 0; i < quoteCount; i++)
        '> Quote $i\n> msg=${i.toRadixString(16).padLeft(8, '0')}',
      'Reply',
    ].join('\n\n');
    await _mount(tester, draft, const Size(390, 844), TargetPlatform.linux);
    Finder textField(String text) => find.byWidgetPredicate(
      (widget) => widget is EditableText && widget.controller.text == text,
    );
    final intro = textField('Intro'), reply = textField('Reply');
    await _setCaret(tester, intro, 5);
    expect(_quotes.evaluate().length, lessThan(quoteCount));
    expect(reply, findsNothing);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    _hasCaret(tester, reply, 0);
    expect(reply.hitTestable(), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    _hasCaret(tester, intro, 5);
    expect(intro.hitTestable(), findsOneWidget);
  });

  testWidgets('held, modified, ranged and composing keys keep normal editing', (
    tester,
  ) async {
    await _mount(
      tester,
      '$_firstQuote\n\nReply',
      const Size(390, 844),
      TargetPlatform.linux,
    );
    await _setCaret(tester, _fields, 0);
    final editor = _field(tester, _fields).controller;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await _press(tester, LogicalKeyboardKey.backspace);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(find.bySemanticsLabel(_warning), findsNothing);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'あReply',
        selection: TextSelection.collapsed(offset: 0),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.arrowUp);
    expect(_fields, findsOneWidget);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'Reply',
        selection: TextSelection(baseOffset: 0, extentOffset: 1),
      ),
    );
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.backspace);
    expect(editor.text, 'eply');
    expect(find.bySemanticsLabel(_warning), findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(_quotes, findsOneWidget);
    expect(find.bySemanticsLabel(_warning), findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.backspace);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    expect(find.bySemanticsLabel(_warning), findsNothing);
    _hasCaret(tester, _fields, 1);
  });
}
