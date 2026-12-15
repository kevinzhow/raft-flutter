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
}
