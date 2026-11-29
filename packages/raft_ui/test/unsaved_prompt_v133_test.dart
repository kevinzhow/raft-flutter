// v1.33 made the unsaved prompt a small Dialog rather than an AlertDialog: it
// has a close ×, and with no Save to offer it becomes a question ("Discard
// changes?" / "Discard") instead of a choice.
// Source: Web packages/web/src/components/channel/ChannelOverflowMenu.tsx:473-540
// at v1.33.1-source.1 (da842d091).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Widget host(Widget prompt, {Locale? locale}) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: locale == null
        ? prompt
        : Builder(
            builder: (context) => Localizations.override(
              context: context,
              locale: locale,
              child: prompt,
            ),
          ),
  ),
);

void main() {
  testWidgets('with Save to offer it is a choice, titled Unsaved changes', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        RaftUnsavedChangesPrompt(
          message: 'The channel name or description has unsaved edits.',
          onKeepEditing: () {},
          onDiscard: () {},
          onSaveAndClose: () {},
        ),
      ),
    );
    await t.pump();
    expect(find.text('Unsaved changes'), findsOne);
    expect(find.text('Discard changes'), findsOne);
    expect(find.text('Save and close'), findsOne);
  });

  testWidgets(
    'with nothing to save it is a question, titled Discard changes?',
    (t) async {
      await t.pumpWidget(
        host(
          RaftUnsavedChangesPrompt(
            message: 'A Joint invitation has not been sent.',
            onKeepEditing: () {},
            onDiscard: () {},
          ),
        ),
      );
      await t.pump();
      expect(find.text('Discard changes?'), findsOne);
      expect(find.text('Discard'), findsOne);
      expect(find.text('Unsaved changes'), findsNothing);
      expect(find.text('Discard changes'), findsNothing);
      expect(find.text('Save and close'), findsNothing);
    },
  );

  testWidgets('the close × keeps editing, and is gone while a save runs', (
    t,
  ) async {
    var kept = 0;
    await t.pumpWidget(
      host(
        RaftUnsavedChangesPrompt(
          message: 'The channel name or description has unsaved edits.',
          onKeepEditing: () => kept++,
          onDiscard: () {},
          onSaveAndClose: () {},
        ),
      ),
    );
    await t.pump();
    final close = find.byKey(const ValueKey('channel-overflow-unsaved-close'));
    expect(close, findsOne);
    await t.tap(close);
    await t.pump();
    expect(kept, 1);

    await t.pumpWidget(
      host(
        RaftUnsavedChangesPrompt(
          message: 'The channel name or description has unsaved edits.',
          busy: true,
          onKeepEditing: () => kept++,
          onDiscard: () {},
          onSaveAndClose: () {},
        ),
      ),
    );
    await t.pump();
    await t.tap(close, warnIfMissed: false);
    await t.pump();
    expect(kept, 1, reason: 'the × does nothing while the save is in flight');
  });

  testWidgets('the Chinese Discard here is the catalog\'s 放弃, not 丢弃', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        RaftUnsavedChangesPrompt(
          message: 'A Joint invitation has not been sent.',
          onKeepEditing: () {},
          onDiscard: () {},
        ),
        locale: const Locale('zh', 'CN'),
      ),
    );
    await t.pump();
    expect(find.text('放弃更改？'), findsOne);
    expect(find.text('放弃'), findsOne);
    expect(find.text('丢弃'), findsNothing);
  });
}
