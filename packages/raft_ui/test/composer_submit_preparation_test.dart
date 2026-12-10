import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  const submit = ValueKey('composer-submit');
  const draft = 'Before provisional after';
  const finalDraft = 'Before final after';

  testWidgets(
    'dictation retains its anchor when Flutter normalizes the caret',
    (tester) async {
      final handle = RaftComposerHandle();
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: RaftComposer(
              handle: handle,
              initialDraft: 'Keep',
              onSend: (_) async => false,
            ),
          ),
        ),
      );
      final editor = tester
          .widget<EditableText>(find.byType(EditableText))
          .controller;
      const invalid = TextSelection.collapsed(offset: -1);
      const end = TextSelection.collapsed(offset: 4);
      editor.selection = invalid;
      final moved = handle.beginDictation()!;
      editor.selection = const TextSelection.collapsed(offset: 1);
      expect(moved.insert('stale'), isFalse);

      final movedToEnd = handle.beginDictation()!;
      editor.selection = end;
      expect(movedToEnd.insert('stale'), isFalse);

      editor.selection = invalid;
      final normalized = handle.beginDictation()!;
      editor.selection = end;
      expect(normalized.insert('final'), isTrue);
      expect(editor.text, 'Keep final');
    },
  );

  testWidgets('waits for the editor before taking and clearing the draft', (
    tester,
  ) async {
    final prepare = Completer<bool>();
    final outgoing = <String>[];
    final persisted = <String>[];
    final handle = RaftComposerHandle();
    var preparations = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: RaftComposer(
            handle: handle,
            initialDraft: draft,
            clearOnSubmit: true,
            dictation: (
              action: const SizedBox(),
              pending: false,
              cancel: () {},
              preview: null,
              notice: null,
              prepare: () {
                preparations++;
                return prepare.future;
              },
            ),
            onDraftChanged: persisted.add,
            onSend: (text) async {
              outgoing.add(text);
              return true;
            },
          ),
        ),
      ),
    );
    final field = find.byType(EditableText);
    await tester.tap(field);
    await tester.pump();
    final editor = tester.widget<EditableText>(field).controller;
    editor.selection = const TextSelection(baseOffset: 7, extentOffset: 18);
    await tester.pump();
    final edit = handle.beginDictation()!;
    await tester.tap(find.byKey(submit));
    await tester.pump();
    await tester.tap(find.byKey(submit), warnIfMissed: false);
    expect(preparations, 1);
    expect(editor.text, draft);
    expect(outgoing, isEmpty);
    expect(persisted, isNot(contains('')));

    expect(edit.insert('final'), isTrue);
    expect(edit.insert('duplicate'), isFalse);
    prepare.complete(true);
    await tester.pumpAndSettle();
    expect(outgoing, [finalDraft]);
    expect(editor.text, isEmpty);
    expect(persisted.last, isEmpty);
  });

  testWidgets('a prepared send cannot cross an owner draft replacement', (
    tester,
  ) async {
    final prepare = Completer<bool>();
    final outgoing = <String>[];
    final revision = ValueNotifier(0);
    final handle = RaftComposerHandle();
    addTearDown(revision.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: revision,
            builder: (context, value, _) => RaftComposer(
              handle: handle,
              draftRevision: value,
              initialDraft: value == 0 ? draft : 'New draft',
              clearOnSubmit: true,
              dictation: (
                action: const SizedBox(),
                pending: false,
                cancel: () {},
                preview: null,
                notice: null,
                prepare: () => prepare.future,
              ),
              onSend: (text) async {
                outgoing.add(text);
                return true;
              },
            ),
          ),
        ),
      ),
    );
    final edit = handle.beginDictation()!;
    await tester.tap(find.byKey(submit));
    revision.value++;
    await tester.pump();
    expect(edit.insert('late result'), isFalse);
    prepare.complete(true);
    await tester.pumpAndSettle();
    expect(outgoing, isEmpty);
    final editor = tester.widget<EditableText>(find.byType(EditableText));
    expect(editor.controller.text, 'New draft');
  });
}
