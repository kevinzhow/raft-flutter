import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

void main() {
  for (final dark in raftThemeMatrix([false, true])) {
    Widget host({
      String draft = '',
      int revision = 0,
      List<String>? edits,
      RaftComposerHandle? handle,
      Future<bool> Function(String)? send,
      Key? composerKey,
    }) => MaterialApp(
      theme: raftTheme(dark: dark).copyWith(platform: TargetPlatform.macOS),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: RaftComposer(
            key: composerKey,
            initialDraft: draft,
            draftRevision: revision,
            clearOnSubmit: true,
            handle: handle,
            onDraftChanged: edits?.add,
            onSend: send ?? (_) async => true,
          ),
        ),
      ),
    );
    testWidgets(
      'failed send persists recovery without rewriting live IME ${dark ? 'dark' : 'light'}',
      (t) async {
        final reply = Completer<bool>(), edits = <String>[];
        await t.pumpWidget(
          host(draft: 'sent', edits: edits, send: (_) => reply.future),
        );
        final c = t.widget<TextField>(find.byType(TextField)).controller!;
        await t.tap(find.byKey(const ValueKey('composer-submit')));
        await t.pump();
        expect(c.text, isEmpty);
        const value = TextEditingValue(
          text: 'new 中文',
          selection: TextSelection.collapsed(offset: 6),
          composing: TextRange(start: 4, end: 6),
        );
        c.value = value;
        reply.complete(false);
        await t.pump();
        expect(c.value, value);
        expect(edits.last, 'sent\nnew 中文');
        c.value = const TextEditingValue(
          text: 'new 中文继续😀',
          selection: TextSelection.collapsed(offset: 10),
          composing: TextRange(start: 4, end: 10),
        );
        await t.pump();
        expect(c.text, 'new 中文继续😀');
        expect(edits.last, 'sent\nnew 中文继续😀');
        c.value = c.value.copyWith(composing: TextRange.empty);
        await t.pump();
        await t.pump();
        expect(c.text, 'sent\nnew 中文继续😀');
        expect(c.selection.baseOffset, 15);
        expect(c.value.composing, TextRange.empty);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'successive external captions survive navigation during IME ${dark ? 'dark' : 'light'}',
      (t) async {
        final edits = <String>[];
        await t.pumpWidget(host(draft: 'native', edits: edits));
        final c = t.widget<TextField>(find.byType(TextField)).controller!;
        c.value = const TextEditingValue(
          text: 'native',
          selection: TextSelection.collapsed(offset: 6),
          composing: TextRange(start: 0, end: 6),
        );
        await t.pumpWidget(
          host(draft: 'native\none', revision: 1, edits: edits),
        );
        c.value = const TextEditingValue(
          text: 'native中文',
          selection: TextSelection.collapsed(offset: 8),
          composing: TextRange(start: 0, end: 8),
        );
        await t.pumpWidget(
          host(draft: 'native中文\none\ntwo', revision: 2, edits: edits),
        );
        expect(c.text, 'native中文');
        expect(edits.last, 'native中文\none\ntwo');
        await t.pumpWidget(
          host(
            draft: 'different channel',
            composerKey: const ValueKey('other'),
            edits: <String>[],
          ),
        );
        expect(
          t.widget<TextField>(find.byType(TextField)).controller!.text,
          'different channel',
        );
        expect(edits.last, 'native中文\none\ntwo');
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'programmatic mention preserves an emoji at synthetic midpoint ${dark ? 'dark' : 'light'}',
      (t) async {
        final handle = RaftComposerHandle();
        await t.pumpWidget(host(draft: '😀', handle: handle));
        final c = t.widget<TextField>(find.byType(TextField)).controller!;
        c.selection = const TextSelection.collapsed(offset: 1);
        expect(
          handle.insertMention(
            const RaftComposerSuggestion(
              type: 'user',
              id: 'fixture',
              name: 'Fixture',
            ),
          ),
          isTrue,
        );
        expect(c.text, '@Fixture 😀');
        expect(c.selection.baseOffset, 9);
        expect(c.text.runes.last, 0x1f600);
        await t.pump();
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'long dictation and ordinary rebuild preserve native editing value ${dark ? 'dark' : 'light'}',
      (t) async {
        await t.pumpWidget(host());
        final c = t.widget<TextField>(find.byType(TextField)).controller!;
        final text = '中文😀 ${'long speech ' * 1000}';
        final value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
          composing: TextRange(start: 0, end: text.length),
        );
        c.value = value;
        await t.pump();
        await t.pumpWidget(host());
        expect(c.value, value);
        expect(
          t.widget<TextField>(find.byType(TextField)).inputFormatters,
          isNull,
        );
        expect(t.takeException(), isNull);
      },
    );
  }

  // Gboard keeps the last English word composing until a space, so Send is
  // tapped in the middle of a composition all the time.
  group('Send during a composition', () {
    const submit = ValueKey('composer-submit');
    const english = TextEditingValue(
      text: 'On it, thanks',
      selection: TextSelection.collapsed(offset: 13),
      composing: TextRange(start: 7, end: 13),
    );
    const pinyin = TextEditingValue(
      text: 'ni hao',
      selection: TextSelection.collapsed(offset: 6),
      composing: TextRange(start: 0, end: 6),
    );
    late List<String> sent, drafts;
    late RaftComposerHandle handle;

    Widget host({
      String draft = '',
      int revision = 0,
      bool clearOnSubmit = true,
      bool quotes = false,
      bool blurs = false,
      Future<bool> Function(String)? send,
      RaftComposerDictation? dictation,
    }) => MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          // On a desktop only the expanded editor and the edit line's Save sit
          // in the field's tap region; elsewhere a press blurs the box first.
          child: TextFieldTapRegion(
            groupId: blurs ? 'elsewhere' : EditableText,
            child: RaftComposer(
              initialDraft: draft,
              draftRevision: revision,
              clearOnSubmit: clearOnSubmit,
              structuredQuotes: quotes,
              dictation: dictation,
              handle: handle,
              onDraftChanged: drafts.add,
              onSend: (text) {
                sent.add(text);
                return send?.call(text) ?? Future.value(true);
              },
            ),
          ),
        ),
      ),
    );

    TextEditingController editor(WidgetTester t) =>
        t.widget<TextField>(find.byType(TextField).last).controller!;
    bool sendEnabled(WidgetTester t) =>
        t
            .widget<RaftComposerAction>(find.byKey(submit).hitTestable())
            .onPressed !=
        null;

    /// Types [value] on the keyboard, as the input method reports it.
    Future<void> compose(WidgetTester t, TextEditingValue value) async {
      if (!t.testTextInput.hasAnyClients) {
        await t.showKeyboard(find.byType(TextField).last);
      }
      t.testTextInput.updateEditingValue(value);
      await t.pump();
      expect(editor(t).value, value);
    }

    Future<void> tapSend(WidgetTester t) async {
      expect(sendEnabled(t), isTrue);
      t.testTextInput.log.clear();
      await t.tap(find.byKey(submit).hitTestable());
      await t.pump();
      await t.pump();
    }

    List<Map<String, dynamic>> states(WidgetTester t) => [
      for (final call in t.testTextInput.log)
        if (call.method == 'TextInput.setEditingState')
          (call.arguments as Map).cast<String, dynamic>(),
    ];

    setUp(() {
      sent = [];
      drafts = [];
      handle = RaftComposerHandle();
    });

    testWidgets('sends the visible text once and empties the box', (t) async {
      await t.pumpWidget(host());
      await compose(t, english);
      await tapSend(t);
      expect(sent, ['On it, thanks']);
      expect(
        editor(t).value,
        const TextEditingValue(selection: TextSelection.collapsed(offset: 0)),
      );
      expect(drafts.last, isEmpty);
      expect(sendEnabled(t), isFalse);
      // The input method hears it as one change: no composition, no text. A
      // step in between would restart it on the word that was just sent.
      final heard = states(t);
      expect(heard.last['text'], isEmpty);
      expect(heard.last['composingBase'], -1);
      if (defaultTargetPlatform
          case TargetPlatform.android ||
              TargetPlatform.iOS ||
              TargetPlatform.macOS) {
        expect(heard, hasLength(1));
      }
      // The keyboard stays, and the next message starts from nothing.
      await compose(
        t,
        const TextEditingValue(
          text: 'Ok',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tapSend(t);
      expect(sent, ['On it, thanks', 'Ok']);
      expect(t.takeException(), isNull);
    }, variant: TargetPlatformVariant.all(excluding: {TargetPlatform.fuchsia}));

    testWidgets('a desktop press that blurs the box first sends the same', (
      t,
    ) async {
      await t.pumpWidget(host(blurs: true));
      await compose(t, english);
      await tapSend(t);
      expect(sent, ['On it, thanks']);
      expect(editor(t).text, isEmpty);
      expect(t.testTextInput.hasAnyClients, isFalse);
    }, variant: TargetPlatformVariant.desktop());

    testWidgets(
      'gives an input method that keeps its own preedit a new connection',
      (t) async {
        await t.pumpWidget(host());
        await compose(t, pinyin);
        final before = t.testTextInput.log
            .lastWhere((call) => call.method == 'TextInput.setClient')
            .arguments[0];
        await tapSend(t);
        expect(
          [
            for (final call in t.testTextInput.log)
              if (const {
                'TextInput.hide',
                'TextInput.clearClient',
                'TextInput.show',
              }.contains(call.method))
                call.method,
          ],
          ['TextInput.hide', 'TextInput.clearClient', 'TextInput.show'],
        );
        // What the old connection still commits is not typed again.
        for (final call in t.testTextInput.log.toList()) {
          if (call.method != 'TextInput.setClient') continue;
          expect(call.arguments[0], isNot(before));
        }
        await t.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.textInput.name,
          SystemChannels.textInput.codec.encodeMethodCall(
            MethodCall('TextInputClient.updateEditingState', [
              before,
              const TextEditingValue(text: 'ni hao').toJSON(),
            ]),
          ),
          (_) {},
        );
        await t.pump();
        expect(editor(t).text, isEmpty);
        expect(sent, ['ni hao']);
        expect(t.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.linux,
        TargetPlatform.windows,
      }),
    );

    testWidgets('Enter and the send shortcuts still belong to the candidates', (
      t,
    ) async {
      await t.pumpWidget(host());
      await compose(t, pinyin);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      for (final modifier in [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.metaLeft,
      ]) {
        await t.sendKeyDownEvent(modifier);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await t.sendKeyUpEvent(modifier);
      }
      await t.pump();
      expect(sent, isEmpty);
      expect(editor(t).value, pinyin);
      await tapSend(t);
      expect(sent, ['ni hao']);
    }, variant: TargetPlatformVariant.all(excluding: {TargetPlatform.fuchsia}));

    testWidgets('a draft written from outside meanwhile goes along once', (
      t,
    ) async {
      await t.pumpWidget(host());
      await compose(t, english);
      await t.pumpWidget(host(draft: 'On it, thanks\ncaption', revision: 1));
      expect(editor(t).value, english);
      await tapSend(t);
      expect(sent, ['On it, thanks\ncaption']);
      await t.pumpAndSettle();
      expect(editor(t).text, isEmpty);
      expect(drafts.last, isEmpty);
    });

    testWidgets('a draft emptied from outside meanwhile sends nothing', (
      t,
    ) async {
      await t.pumpWidget(host(draft: 'On it, thanks'));
      await compose(t, english);
      await t.pumpWidget(host(revision: 1));
      expect(editor(t).value, english);
      await tapSend(t);
      expect(sent, isEmpty);
      expect(editor(t).text, isEmpty);
    });

    testWidgets('a refused send puts the text back once, not composing', (
      t,
    ) async {
      await t.pumpWidget(host(send: (_) async => false));
      await compose(t, english);
      await tapSend(t);
      expect(sent, ['On it, thanks']);
      expect(editor(t).text, 'On it, thanks');
      expect(editor(t).value.composing, TextRange.empty);
    });

    testWidgets('a composer that waits for the answer ends it at the tap', (
      t,
    ) async {
      final reply = Completer<bool>();
      await t.pumpWidget(host(clearOnSubmit: false, send: (_) => reply.future));
      await compose(t, english);
      await tapSend(t);
      expect(sent, ['On it, thanks']);
      expect(editor(t).text, 'On it, thanks');
      expect(editor(t).value.composing, TextRange.empty);
      expect(states(t).last['composingBase'], -1);
      reply.complete(true);
      await t.pump();
      await t.pump();
      expect(editor(t).text, isEmpty);
    });

    testWidgets('after dictation is ready it sends a word taken up again', (
      t,
    ) async {
      final ready = Completer<bool>();
      await t.pumpWidget(
        host(
          dictation: (
            action: const SizedBox(),
            pending: true,
            cancel: () {},
            preview: null,
            notice: null,
            prepare: () => ready.future,
          ),
        ),
      );
      await compose(t, english);
      final edit = handle.beginDictation()!;
      await tapSend(t);
      expect(sent, isEmpty);
      expect(edit.insert('a lot'), isTrue);
      await t.pump();
      // Gboard composes the word before the caret again.
      await compose(
        t,
        const TextEditingValue(
          text: 'On it, thanks a lot',
          selection: TextSelection.collapsed(offset: 19),
          composing: TextRange(start: 16, end: 19),
        ),
      );
      ready.complete(true);
      await t.pumpAndSettle();
      expect(sent, ['On it, thanks a lot']);
      expect(editor(t).text, isEmpty);
    });

    testWidgets('works in a reply to a quote and in the expanded editor', (
      t,
    ) async {
      const quote = '> First quote\n> msg=00000001';
      await t.pumpWidget(host(draft: '$quote\n\nReply', quotes: true));
      await compose(
        t,
        const TextEditingValue(
          text: 'Reply now',
          selection: TextSelection.collapsed(offset: 9),
          composing: TextRange(start: 6, end: 9),
        ),
      );
      await tapSend(t);
      await t.pumpAndSettle();
      expect(sent, ['$quote\n\nReply now']);
      expect(editor(t).text, isEmpty);

      await t.enterText(find.byType(TextField), 'one\ntwo\nthree\nfour');
      await t.pump();
      await t.tap(find.byKey(const ValueKey('composer-expand')));
      await t.pumpAndSettle();
      expect(find.byType(RaftComposerExpandedView), findsOneWidget);
      await compose(t, english);
      await tapSend(t);
      await t.pumpAndSettle();
      expect(sent.last, 'On it, thanks');
      expect(find.byType(RaftComposerExpandedView), findsNothing);
      expect(editor(t).text, isEmpty);
      expect(t.takeException(), isNull);
    });
  });
}
