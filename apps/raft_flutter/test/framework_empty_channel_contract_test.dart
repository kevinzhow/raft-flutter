import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'mounted_message_navigation_test.dart' show pageFixture;
import 'support/app_services_fixture.dart';

void main() {
  for (final id in [raftThemePackId]) {
    for (final dark in [false, true]) {
      testWidgets('mounted empty channel follows Source content/$id/$dark', (
        tester,
      ) async {
        final (w, api) = await pageFixture(tester);
        api.routes['GET /announcements/active'] = (_) => null;
        // Empty because its page was read, not because nothing was.
        api.routes['GET /messages/channel/c1'] = (_) => {'messages': []};
        await tester.runAsync(() => w.selectChannel(w.channel!));
        addTearDown(() => tester.pumpWidget(const SizedBox()));
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(pack: packForThemeId(id), dark: dark),
            home: withAppServices(
              WorkspaceView(
                controller: w,
                appearance: const RaftAppearance(),
                onAppearance: (_) async {},
                onLogout: () async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final empty = find.byType(RaftEmptyState);
        expect(empty, findsOneWidget);
        expect(
          find.descendant(of: empty, matching: find.text('No messages yet')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: empty,
            matching: find.text('Start the conversation.'),
          ),
          findsNothing,
        );
        expect(find.text('Send a message to this channel.'), findsNothing);
        {
          final glyph = tester.widget<RaftIcon>(
            find.descendant(of: empty, matching: find.byType(RaftIcon)),
          );
          expect(glyph.glyph, RaftGlyph.messageSquare);
          expect(glyph.size, 36);
          final title = tester.widget<Text>(find.text('No messages yet'));
          // raft-ui 0.95.3 `text-headline` with a mouse at 768px or wider:
          // 16/24 (Web v1.24 measured h2 16px / 24px).
          expect(title.style!.fontSize, 16);
          expect(title.style!.height, 24 / 16);
        }
        expect(w.channel!.id, 'c1');
        expect(find.byType(RaftComposer), findsOneWidget);
        final editor = tester.widget<EditableText>(
          find.descendant(
            of: find.byType(RaftComposer),
            matching: find.byType(EditableText),
          ),
        );
        // ChatPanel composerAutoFocus defaults true; MessageInput restricts
        // it to hover-capable input. The real desktop channel owns this focus.
        expect(editor.focusNode.hasFocus, isTrue);
        await tester.tap(find.byKey(const Key('nav-saved')));
        await tester.pumpAndSettle();
        expect(editor.focusNode.hasFocus, isFalse);
        w.notifyListeners();
        await tester.pumpAndSettle();
        expect(editor.focusNode.hasFocus, isFalse);

        expect(
          api.calls.where((r) => r.method == 'POST' && r.path == '/messages'),
          isEmpty,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
    }
  }
  for (final width in [390.0, 856.0]) {
    for (final dark in [false, true]) {
      testWidgets('touch channel never requests initial focus/$width/$dark', (
        tester,
      ) async {
        final (w, api) = await pageFixture(tester);
        api.routes['GET /announcements/active'] = (_) => null;
        addTearDown(() => tester.pumpWidget(const SizedBox()));
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: withAppServices(
              WorkspaceView(
                controller: w,
                appearance: const RaftAppearance(),
                onAppearance: (_) async {},
                onLogout: () async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final editor = tester.widget<EditableText>(
          find.descendant(
            of: find.byType(RaftComposer),
            matching: find.byType(EditableText),
          ),
        );
        expect(editor.focusNode.hasFocus, isFalse);
        expect(tester.testTextInput.isVisible, isFalse);
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));
    }
  }
}
