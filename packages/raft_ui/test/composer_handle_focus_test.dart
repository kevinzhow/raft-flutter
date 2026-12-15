import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

/// RaftComposerHandle.focus: the field takes the focus, and with `toEnd` the
/// caret goes after the text (Web MessageInput taking an edit's hand-off).
void main() {
  late RaftComposerHandle handle;

  Future<EditableText> mount(WidgetTester tester, {bool visible = true}) async {
    handle = RaftComposerHandle();
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Visibility(
            visible: visible,
            maintainState: true,
            child: RaftComposer(
              handle: handle,
              initialDraft: 'Hello there',
              onSend: (_) async => false,
            ),
          ),
        ),
      ),
    );
    return tester.widget<EditableText>(
      find.byType(EditableText, skipOffstage: false),
    );
  }

  testWidgets('focus keeps the caret where it was; toEnd puts it after the '
      'text', (tester) async {
    final editor = await mount(tester);
    editor.controller.selection = const TextSelection.collapsed(offset: 3);
    expect(handle.focus(), isTrue);
    await tester.pump();
    expect(editor.focusNode.hasFocus, isTrue);
    expect(
      editor.controller.selection,
      const TextSelection.collapsed(offset: 3),
    );

    editor.focusNode.unfocus();
    await tester.pump();
    expect(handle.focus(toEnd: true), isTrue);
    await tester.pump();
    expect(editor.focusNode.hasFocus, isTrue);
    expect(
      editor.controller.selection,
      const TextSelection.collapsed(offset: 11),
    );
  });

  testWidgets('a hidden composer takes neither the focus nor the caret', (
    tester,
  ) async {
    final editor = await mount(tester, visible: false);
    editor.controller.selection = const TextSelection.collapsed(offset: 3);
    expect(handle.focus(toEnd: true), isFalse);
    await tester.pump();
    expect(editor.focusNode.hasFocus, isFalse);
    expect(
      editor.controller.selection,
      const TextSelection.collapsed(offset: 3),
    );
  });
  // Martin's R1 on #971 (REPRO-5, REPRO-6).
  testWidgets('focus(toEnd: true) on a structured-quote composer with caret in an earlier segment must move '
      'focus and caret to the end of the final segment', (tester) async {
    final handle = RaftComposerHandle();
    const draft = 'Before\n\n> Quoted line\n> msg=12345678\n\nAfter';
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: RaftComposer(
            handle: handle,
            structuredQuotes: true,
            initialDraft: draft,
            onSend: (_) async => false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() => tester.pumpWidget(const SizedBox()));

    final fields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    expect(fields.length, 2, reason: 'precondition: Before and After fields');
    expect(fields.first.controller.text, 'Before');
    expect(fields.last.controller.text, 'After');

    // Place caret in the FIRST segment ("Before") at offset 2, then unfocus.
    fields.first.focusNode.requestFocus();
    await tester.pump();
    fields.first.controller.selection = const TextSelection.collapsed(
      offset: 2,
    );
    await tester.pump();
    fields.first.focusNode.unfocus();
    await tester.pump();

    expect(handle.focus(toEnd: true), isTrue);
    await tester.pump();

    expect(
      fields.last.focusNode.hasFocus,
      isTrue,
      reason: 'focus(toEnd: true) must focus the last segment after the quote',
    );
    expect(
      fields.last.controller.selection,
      const TextSelection.collapsed(offset: 5),
      reason: 'caret must sit at the end of the final segment ("After")',
    );
  });

  testWidgets(
    'focus(toEnd: true) while the expanded editor is open must focus the live expanded EditableText',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final handle = RaftComposerHandle();
      const draft = 'Line 1\nLine 2\nLine 3\nLine 4';
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: Scaffold(
            body: RaftComposer(
              handle: handle,
              initialDraft: draft,
              onSend: (_) async => false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open the expanded composer editor.
      addTearDown(() => tester.pumpWidget(const SizedBox()));
      final expandButton = find.byKey(const ValueKey('composer-expand'));
      expect(
        expandButton,
        findsOne,
        reason: 'precondition: expand button exists',
      );
      await tester.tap(expandButton);
      await tester.pumpAndSettle();

      final expandedField = tester.widget<EditableText>(
        find.byType(EditableText).last,
      );
      expandedField.controller.selection = const TextSelection.collapsed(
        offset: 2,
      );
      expandedField.focusNode.unfocus();
      await tester.pump();
      expect(expandedField.focusNode.hasFocus, isFalse);

      expect(handle.focus(toEnd: true), isTrue);
      await tester.pump();

      expect(
        expandedField.focusNode.hasFocus,
        isTrue,
        reason:
            'focusField must request focus on activeFocus (expandedFocus), '
            'not the unmounted inline FocusNode',
      );
      expect(
        expandedField.controller.selection,
        const TextSelection.collapsed(offset: draft.length),
      );
    },
  );
}
