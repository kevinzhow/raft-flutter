// Web searchComposerHandoff.ts (#triage:#579): a conversation opened from the
// ⌘K search overlay takes keyboard focus in its composer, also when it is the
// one already on screen behind the overlay; closing the overlay without
// opening anything gives focus back to where it was.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/search_composer_handoff.dart';
import 'package:raft_ui/raft_ui.dart';

import 'mounted_message_navigation_test.dart' show pageFixture, mountPage;

void main() {
  // The hand-off expires after 2 s of real time; a loaded test machine must
  // not decide the outcome, so the workspace's clock stands still.
  setUp(() => SearchComposerHandoff.now = () => DateTime.utc(2026, 12, 6));
  tearDown(() => SearchComposerHandoff.now = DateTime.now);

  test('a hand-off is claimed once, by its conversation, within 2 s', () {
    var at = DateTime.utc(2026, 12, 6);
    final handoff = SearchComposerHandoff(clock: () => at);
    handoff.handOff('c1');
    expect(handoff.claim('c2'), isFalse);
    expect(handoff.claim('c1'), isTrue);
    expect(handoff.claim('c1'), isFalse);
    handoff.handOff('c1');
    at = at.add(const Duration(seconds: 3));
    expect(handoff.claim('c1'), isFalse);
    handoff
      ..handOff('c1')
      ..reset();
    expect(handoff.claim('c1'), isFalse);
  });

  Future<void> openSwitcher(WidgetTester t) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyK);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('quick-switcher-input')), findsOneWidget);
  }

  Future<void> search(WidgetTester t, String query) async {
    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('quick-switcher-input')),
        matching: find.byType(EditableText),
      ),
      query,
    );
    await t.pumpAndSettle();
  }

  /// Lets the fixture's HTTP answers land (real I/O), frame by frame.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.pumpAndSettle();
  }

  bool composerFocused(WidgetTester t) => t
      .widget<EditableText>(
        find.descendant(
          of: find.byType(RaftComposer),
          matching: find.byType(EditableText),
        ),
      )
      .focusNode
      .hasFocus;

  Future<WorkspaceController> mount(WidgetTester t) async {
    final (w, api) = await pageFixture(t);
    w.channels = [
      w.channel!,
      RaftChannel({'id': 'c2', 'name': 'second', 'joined': true}),
    ];
    for (final id in ['c1', 'c2']) {
      api.routes['GET /messages/channel/$id'] = (_) => {'messages': []};
    }
    await t.runAsync(() => w.selectChannel(w.channels.first));
    await mountPage(t, w, false, width: 1280);
    // Focus is somewhere else than the composer to begin with.
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump();
    expect(composerFocused(t), isFalse);
    return w;
  }

  testWidgets(
    'a conversation opened from the overlay takes focus in its composer',
    (t) async {
      await mount(t);
      await openSwitcher(t);
      await search(t, 'second');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(t);
      expect(find.byKey(const Key('quick-switcher-input')), findsNothing);
      expect(composerFocused(t), isTrue);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'the conversation already behind the overlay takes focus too; Escape does not move it',
    (t) async {
      final w = await mount(t);
      await openSwitcher(t);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('quick-switcher-input')), findsNothing);
      expect(composerFocused(t), isFalse);
      await openSwitcher(t);
      await search(t, 'test');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(t);
      expect(find.byKey(const Key('quick-switcher-input')), findsNothing);
      expect((w.section, w.channel?.id), ('chat', 'c1'));
      expect(composerFocused(t), isTrue);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}
