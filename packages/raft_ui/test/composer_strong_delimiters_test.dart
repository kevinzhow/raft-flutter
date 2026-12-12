import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _draft = 'intro 🙂\nstart **粗🙂体** here\nsecond\nthird';

EditableTextState _editor(WidgetTester tester) =>
    tester.state<EditableTextState>(find.byType(EditableText));

Iterable<TextSpan> _spans(InlineSpan span) sync* {
  if (span is TextSpan) {
    yield span;
    for (final child in span.children ?? const <InlineSpan>[]) {
      yield* _spans(child);
    }
  }
}

List<double?> _strongAlpha(EditableTextState editor) => [
  for (final span in _spans(editor.renderEditable.text!))
    if (span.text == '**') span.style?.color?.a,
];

Rect _caret(EditableTextState editor, int offset) =>
    editor.renderEditable.getLocalRectForCaret(TextPosition(offset: offset));

double _advance(EditableTextState editor, int start, int end) =>
    (_caret(editor, end).left - _caret(editor, start).left).abs();

Future<void> _expand(
  WidgetTester tester, {
  required TargetPlatform platform,
  required Size size,
  String draft = _draft,
  Future<bool> Function()? paste,
  Future<bool> Function(String)? send,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final flag = ValueNotifier(true);
  addTearDown(flag.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(platform: platform).copyWith(platform: platform),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: RaftComposer(
            initialDraft: draft,
            liveMarkdownFlag: flag,
            onPasteAttachments: paste,
            onSend: send ?? (_) async => true,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('composer-expand')));
  await tester.pumpAndSettle();
  expect(find.byType(EditableText), findsOneWidget);
  expect(_editor(tester).widget.focusNode.hasFocus, isTrue);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('heading at the end keeps a caret through blur and refocus', (
    tester,
  ) async {
    const draft = 'start\nnext\n# ';
    try {
      await _expand(
        tester,
        platform: TargetPlatform.linux,
        size: const Size(1200, 844),
        draft: draft,
      );
      final editor = _editor(tester);
      final controller = editor.widget.controller;
      for (final text in [draft, '${draft} \t', draft.trimRight()]) {
        controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        await tester.pumpAndSettle();
        editor.widget.focusNode.unfocus();
        await tester.pumpAndSettle();
        final caret = _caret(editor, text.length);
        expect(caret.top, greaterThan(_caret(editor, 7).top));
        expect(caret.height, greaterThan(0));
        expect(_advance(editor, 11, 12), lessThan(.25));
        await tester.tapAt(editor.renderEditable.localToGlobal(caret.center));
        await tester.pumpAndSettle();
        expect(editor.widget.focusNode.hasFocus, isTrue);
        expect(controller.text, text);
        expect(controller.selection.extentOffset, text.length);
      }
    } finally {
      await _close(tester);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('heading detection respects backtick info and fence endings', (
    tester,
  ) async {
    const draft =
        '```code```\n## Title\n````dart\n```\n## Short\n````\u00a0\n## Literal\n'
        '```` \t\n## Heading\nEnd';
    try {
      await _expand(
        tester,
        platform: TargetPlatform.linux,
        size: const Size(1200, 844),
        draft: draft,
      );
      final editor = _editor(tester);
      final controller = editor.widget.controller;
      controller.selection = TextSelection.collapsed(offset: draft.length);
      await tester.pumpAndSettle();
      double width(String name) {
        final start = draft.indexOf('## $name');
        return _advance(editor, start, start + 3);
      }

      expect(['Title', 'Short', 'Literal', 'Heading'].map(width), [
        lessThan(.25),
        greaterThan(2),
        greaterThan(2),
        lessThan(.25),
      ]);
      controller.value = controller.value.copyWith(
        composing: TextRange(start: draft.length - 3, end: draft.length),
      );
      await tester.pump();
      expect(width('Title'), greaterThan(2));
      expect(editor.renderEditable.text!.toPlainText(), draft);
    } finally {
      await _close(tester);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('heading prefix follows the focused line and preserves source', (
    tester,
  ) async {
    const draft = '## Project notes\nNext step\n#channel';
    try {
      await _expand(
        tester,
        platform: TargetPlatform.linux,
        size: const Size(1200, 844),
        draft: draft,
      );
      final editor = _editor(tester);
      final controller = editor.widget.controller;
      Future<void> select(int start, int end) async {
        final selection = TextSelection(baseOffset: start, extentOffset: end);
        controller.selection = selection;
        await tester.pumpAndSettle();
        expect(controller.selection, selection);
        expect(editor.renderEditable.text!.toPlainText(), draft);
      }

      await select(draft.length, draft.length);
      expect(_advance(editor, 0, 3), lessThan(0.25));
      final spans = _spans(editor.renderEditable.text!);
      final heading = spans.singleWhere((s) => s.text == 'Project notes');
      final body = spans.singleWhere((s) => s.text == 'Next step');
      expect(
        heading.style!.fontSize,
        closeTo(body.style!.fontSize! * 1.143, .01),
      );
      await select(6, 6);
      expect(_advance(editor, 0, 3), greaterThan(2));
      final prefix = _spans(editor.renderEditable.text!)
          .singleWhere((s) => s.text == '## ');
      expect(prefix.style?.color?.a, .5);
      await select(draft.length, draft.indexOf('\n'));
      expect(_advance(editor, 0, 3), greaterThan(2));
      editor.widget.focusNode.unfocus();
      await tester.pumpAndSettle();
      expect(_advance(editor, 0, 3), lessThan(0.25));
      expect(controller.text, draft);
    } finally {
      await _close(tester);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('heading marks stay literal inside a longer code fence', (
    tester,
  ) async {
    const draft = '~~~~\n~~~\n## literal\n~~~~\n## Heading\n#channel';
    try {
      await _expand(
        tester,
        platform: TargetPlatform.linux,
        size: const Size(680, 700),
        draft: draft,
      );
      final editor = _editor(tester);
      editor.widget.controller.selection = TextSelection.collapsed(
        offset: draft.length,
      );
      await tester.pumpAndSettle();
      final channel = draft.indexOf('#channel');
      expect(_advance(editor, channel, channel + 1), greaterThan(2));
      final literal = draft.indexOf('## literal');
      final heading = draft.indexOf('## Heading');
      expect(_advance(editor, literal, literal + 3), greaterThan(2));
      expect(_advance(editor, heading, heading + 3), lessThan(.25));
      expect(editor.renderEditable.text!.toPlainText(), draft);
    } finally {
      await _close(tester);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
    'expanded pointer editor reveals simple strong delimiters around its selection',
    (tester) async {
      final sent = <String>[];
      var pasteRequests = 0;
      const clipboard = ' plus **raw**';
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') return {'text': clipboard};
        if (call.method == 'Clipboard.hasStrings') return {'value': true};
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      try {
        await _expand(
          tester,
          platform: TargetPlatform.linux,
          size: const Size(390, 844),
          paste: () async {
            pasteRequests++;
            return false;
          },
          send: (text) async {
            sent.add(text);
            return true;
          },
        );
        final editor = _editor(tester);
        final controller = editor.widget.controller;
        final first = _draft.indexOf('**');
        final contentStart = _draft.indexOf('粗');
        final last = _draft.lastIndexOf('**') + 2;

        Future<void> edit(TextEditingValue value) async {
          tester.testTextInput.updateEditingValue(value);
          await tester.pumpAndSettle();
          expect(controller.value, value);
          expect(_editor(tester).widget.controller, same(controller));
          expect(editor.renderEditable.text!.toPlainText(), value.text);
        }

        const outside = TextEditingValue(
          text: _draft,
          selection: TextSelection.collapsed(offset: 0),
        );
        await edit(outside);
        expect(_strongAlpha(editor), [0, 0]);
        expect(_advance(editor, first, first + 2), lessThan(0.25));
        final bold = _spans(editor.renderEditable.text!)
            .singleWhere((span) => span.text == '粗🙂体');
        expect(bold.style?.fontWeight, FontWeight.w700);

        final inside = outside.copyWith(
          selection: TextSelection.collapsed(offset: contentStart + 1),
        );
        await edit(inside);
        expect(_strongAlpha(editor), everyElement(greaterThan(0)));
        expect(_advance(editor, first, first + 2), greaterThan(2));
        final touching = outside.copyWith(
          selection: TextSelection(baseOffset: last + 2, extentOffset: last),
        );
        await edit(touching);
        expect(_strongAlpha(editor), everyElement(greaterThan(0)));

        editor.widget.focusNode.unfocus();
        await tester.pumpAndSettle();
        expect(controller.value, touching);
        expect(_strongAlpha(editor), [0, 0]);
        editor.widget.focusNode.requestFocus();
        await tester.pumpAndSettle();
        expect(controller.value, touching);
        expect(_strongAlpha(editor), everyElement(greaterThan(0)));

        const markedText = 'ちゅう';
        final marked = inside.copyWith(
          text: _draft.replaceRange(contentStart, contentStart + 1, markedText),
          selection: TextSelection.collapsed(
            offset: contentStart + markedText.length,
          ),
          composing: TextRange(
            start: contentStart,
            end: contentStart + markedText.length,
          ),
        );
        await edit(marked);
        final markedSpan = _spans(editor.renderEditable.text!)
            .singleWhere((span) => span.text == markedText);
        expect(markedSpan.style?.decoration, TextDecoration.underline);
        expect(_strongAlpha(editor), isEmpty);

        await edit(marked.copyWith(composing: TextRange.empty));
        expect(_strongAlpha(editor), everyElement(greaterThan(0)));
        await edit(
          marked.copyWith(
            selection: TextSelection.collapsed(offset: marked.text.length),
            composing: TextRange.empty,
          ),
        );
        expect(_strongAlpha(editor), [0, 0]);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        final expected = marked.text + clipboard;
        expect(pasteRequests, 1);
        expect(controller.text, expected);
        expect(editor.renderEditable.text!.toPlainText(), expected);
        await tester.tap(
          find.byKey(const ValueKey('composer-submit')).hitTestable(),
        );
        await tester.pumpAndSettle();
        expect(sent, [expected]);
      } finally {
        await _close(tester);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'hidden strong markers have zero width at line start and inline',
    (tester) async {
      const draft =
          'Above the editor\n**Ship** and **launch** soon.\nthird\nfourth';
      try {
        await _expand(
          tester,
          platform: TargetPlatform.linux,
          size: const Size(680, 700),
          draft: draft,
        );
        final editor = _editor(tester);
        editor.widget.controller.selection = const TextSelection.collapsed(
          offset: 0,
        );
        await tester.pumpAndSettle();
        expect(_strongAlpha(editor), [0, 0, 0, 0]);
        expect(editor.renderEditable.text!.toPlainText(), draft);
        for (final marker in RegExp(r'\*\*').allMatches(draft)) {
          expect(
            _advance(editor, marker.start, marker.end),
            lessThan(0.25),
            reason: 'raw marker at ${marker.start}',
          );
        }
        final leading = draft.indexOf('Ship');
        expect(
          _caret(editor, leading).left,
          closeTo(_caret(editor, 0).left, .25),
        );
      } finally {
        await _close(tester);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'mouse and arrows reveal delimiters at hidden source boundaries',
    (tester) async {
      const draft = 'Before **Ship** after.\nsecond\nthird\nfourth';
      final opening = draft.indexOf('**');
      final closing = draft.lastIndexOf('**') + 2;
      try {
        await _expand(
          tester,
          platform: TargetPlatform.linux,
          size: const Size(680, 700),
          draft: draft,
        );
        final editor = _editor(tester);
        final controller = editor.widget.controller;
        Future<void> collapseAt(int offset) async {
          controller.selection = TextSelection.collapsed(offset: offset);
          await tester.pumpAndSettle();
        }

        await collapseAt(opening - 1);
        expect(_strongAlpha(editor), [0, 0]);
        for (final expected in [opening, opening + 1, opening + 2]) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(controller.selection.extentOffset, expected);
          expect(_strongAlpha(editor), everyElement(greaterThan(0)));
        }
        await collapseAt(closing + 1);
        expect(_strongAlpha(editor), [0, 0]);
        for (final expected in [closing, closing - 1, closing - 2]) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
          expect(controller.selection.extentOffset, expected);
          expect(_strongAlpha(editor), everyElement(greaterThan(0)));
        }

        for (final markerEnd in [opening + 2, closing]) {
          await collapseAt(0);
          expect(_strongAlpha(editor), [0, 0]);
          final local = _caret(editor, markerEnd).centerLeft;
          final point = editor.renderEditable.localToGlobal(local);
          await tester.tapAt(point, kind: PointerDeviceKind.mouse);
          await tester.pumpAndSettle();
          expect(controller.selection.isCollapsed, isTrue);
          expect(
            controller.selection.extentOffset,
            inInclusiveRange(markerEnd - 2, markerEnd),
          );
          expect(_strongAlpha(editor), everyElement(greaterThan(0)));
          await tester.pump(kDoubleTapTimeout);
        }

        await collapseAt(opening + 2);
        final render = editor.renderEditable;
        final start = render.localToGlobal(
          _caret(editor, opening + 2).centerLeft,
        );
        final end = render.localToGlobal(
          _caret(editor, closing - 2).centerLeft,
        );
        final mouse = await tester.startGesture(
          start,
          kind: PointerDeviceKind.mouse,
        );
        await mouse.moveTo(end);
        await mouse.up();
        await tester.pumpAndSettle();
        expect(controller.selection.textInside(controller.text), 'Ship');

        controller.selection = TextSelection(
          baseOffset: closing,
          extentOffset: opening,
        );
        await tester.pumpAndSettle();
        expect(controller.selection.textInside(controller.text), '**Ship**');
        expect(controller.text, draft);
        expect(editor.renderEditable.text!.toPlainText(), draft);
      } finally {
        await _close(tester);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets('intraword punctuation keeps its literal asterisks', (
    tester,
  ) async {
    const draft = 'lead a**!**b then **bold**\nsecond\nthird\nfourth';
    try {
      await _expand(
        tester,
        platform: TargetPlatform.linux,
        size: const Size(680, 700),
        draft: draft,
      );
      final editor = _editor(tester);
      editor.widget.controller.selection = const TextSelection.collapsed(
        offset: 0,
      );
      await tester.pumpAndSettle();
      expect(editor.renderEditable.text!.toPlainText(), draft);
      expect(_strongAlpha(editor), [0, 0]);
      expect(
        _spans(editor.renderEditable.text!)
            .where((span) => span.style?.fontWeight == FontWeight.w700)
            .map((span) => span.text),
        ['bold'],
      );
      final literal = draft.indexOf('**!**');
      expect(_advance(editor, literal, literal + 5), greaterThan(10));
    } finally {
      await _close(tester);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('ambiguous strong delimiters keep their existing visible paint', (
    tester,
  ) async {
    try {
      await _expand(
        tester,
        platform: TargetPlatform.linux,
        size: const Size(390, 844),
        draft:
            r'\**escape** ***nested*** **_nested_** ** spaced**'
            '\n**plain**',
      );
      final editor = _editor(tester);
      final controller = editor.widget.controller;
      controller.selection = const TextSelection.collapsed(offset: 0);
      await tester.pumpAndSettle();
      final marks = _strongAlpha(editor);
      expect(marks.length, greaterThan(2));
      expect(marks.take(marks.length - 2), everyElement(greaterThan(0)));
      expect(marks.skip(marks.length - 2), [0, 0]);
    } finally {
      await _close(tester);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  for (final size in [const Size(856, 944), const Size(944, 856)]) {
    testWidgets(
      'expanded touch editor keeps literal strong delimiters at $size',
      (tester) async {
        try {
          await _expand(tester, platform: TargetPlatform.android, size: size);
          final editor = _editor(tester);
          editor.widget.controller.selection = const TextSelection.collapsed(
            offset: 0,
          );
          await tester.pumpAndSettle();
          final span = editor.renderEditable.text! as TextSpan;
          expect(span.toPlainText(), _draft);
          expect(span.children, isNull);
          final first = _draft.indexOf('**');
          expect(_advance(editor, first, first + 2), greaterThan(2));
        } finally {
          await _close(tester);
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  }
}
