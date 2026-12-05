import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/create_channel_dialog.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart'
    show RaftButton, RaftSheetPanel, RaftSpinner;

import 'mounted_message_navigation_test.dart' show mountPage, pageFixture;

Finder _key(String value) => find.byKey(ValueKey(value));

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
    testWidgets('Home opens a pinned Next action on narrow $platform', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        final pointer = platform == TargetPlatform.android
            ? PointerDeviceKind.touch
            : PointerDeviceKind.mouse;
        final (workspace, api) = await pageFixture(tester);
        workspace
          ..mobileNavigation = true
          ..channel = null
          ..section = 'home';
        api.routes['POST /channels'] = (_) => {
          'id': 'created-review',
          'name': 'review-notes',
          'type': 'channel',
          'joined': true,
        };
        await mountPage(tester, workspace, false, width: 390, height: 844);
        addTearDown(() => tester.pumpWidget(const SizedBox()));
        final home = workspace.location.uri;
        final open = find.bySemanticsLabel('Create Channel');
        Future<void> openSheet() async {
          await tester.tap(open, kind: pointer);
          await tester.pumpAndSettle();
          expect(workspace.location.uri, home);
          expect(find.byType(CreateChannelDialog), findsOneWidget);
        }

        await openSheet();
        final head = _key('raft-form-sheet-head');
        final close = find.descendant(
          of: head,
          matching: find.bySemanticsLabel('Close'),
        );
        final next = find.descendant(of: head, matching: find.text('Next'));
        expect(head, findsOneWidget);
        expect(close.hitTestable(), findsOneWidget);
        expect(next.hitTestable(), findsOneWidget);
        expect(find.bySemanticsLabel('Create channel'), findsWidgets);
        final header = tester.getRect(head);
        expect(header.left, 0);
        expect(header.right, 390);
        // The pinned Web 1.45 sheet uses 370 of the 844 logical px.
        expect(header.top, closeTo(474, 2));
        expect(header.height, 56);
        expect(tester.getCenter(close).dx, lessThan(tester.getCenter(next).dx));
        expect(find.text('Cancel'), findsNothing);
        await tester.tap(close, kind: pointer);
        await tester.pumpAndSettle();
        expect(workspace.location.uri, home);
        expect(find.byType(CreateChannelDialog), findsNothing);

        await openSheet();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(workspace.location.uri, home);
        expect(find.byType(CreateChannelDialog), findsNothing);

        await openSheet();
        await tester.fling(
          head,
          const Offset(0, 320),
          1800,
          deviceKind: pointer,
        );
        await tester.pumpAndSettle();
        expect(find.byType(CreateChannelDialog), findsNothing);

        await openSheet();
        final name = _key('create-channel-name');
        await tester.enterText(name, 'Invalid name');
        tester.view.viewInsets = const FakeViewPadding(bottom: 550);
        await tester.pumpAndSettle();
        final initial = tester.getRect(head);
        final panel = tester.getRect(find.byType(RaftSheetPanel));
        expect(panel.top, 0);
        expect(panel.bottom, 294);
        final formScroll = find.descendant(
          of: find.byType(CreateChannelDialog),
          matching: find.byType(CustomScrollView),
        );
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(of: formScroll, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        final beforeScroll = position.pixels;
        if (pointer == PointerDeviceKind.touch) {
          await tester.drag(formScroll, const Offset(0, -200));
        } else {
          await tester.sendEventToBinding(
            PointerScrollEvent(
              position: tester.getCenter(formScroll),
              scrollDelta: const Offset(0, 200),
            ),
          );
        }
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(beforeScroll));
        expect(tester.getRect(head), initial);
        expect(next.hitTestable(), findsOneWidget);
        await tester.tap(next, kind: pointer);
        await tester.pumpAndSettle();
        final validation = find.text(
          'Start with a letter, then letters, numbers, - or _',
        );
        expect(validation.hitTestable(), findsOneWidget);
        expect(
          api.calls.where(
            (call) => call.method == 'POST' && call.path == '/channels',
          ),
          isEmpty,
        );
        await tester.ensureVisible(name);
        await tester.enterText(name, 'review-notes');
        await tester.pump();
        expect(validation, findsNothing);
        expect(next.hitTestable(), findsOneWidget);
        await tester.tap(next, kind: pointer);
        await tester.pumpAndSettle();
        final requests = api.calls.where(
          (call) => call.method == 'POST' && call.path == '/channels',
        );
        expect(requests, isEmpty);
        final create = find.descendant(of: head, matching: find.text('Create'));
        await tester.tap(create.hitTestable(), kind: pointer);
        await tester.pumpAndSettle();
        expect(requests.single.data, containsPair('name', 'review-notes'));
        expect(find.byType(CreateChannelDialog), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      } finally {
        semantics.dispose();
      }
    }, variant: TargetPlatformVariant.only(platform));
  }

  testWidgets(
    'dark Home keeps channel details and retries a failed channel creation',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final (workspace, api) = await pageFixture(tester);
        workspace
          ..mobileNavigation = true
          ..channel = null
          ..section = 'home';
        api.routes['GET /channels/external-availability'] = (_) => {
          'freeLimitReached': false,
        };
        final firstResponse = Completer<(int, Map<String, String>)>();
        addTearDown(() {
          if (!firstResponse.isCompleted) {
            firstResponse.complete((503, {'error': 'Temporary failure'}));
          }
        });
        var attempts = 0;
        api.routes['POST /channels'] = (_) {
          if (++attempts == 1) return firstResponse.future;
          return {
            'id': 'created-review',
            'name': 'review-notes',
            'type': 'channel',
            'joined': true,
          };
        };
        await mountPage(tester, workspace, true, width: 390, height: 844);
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
        final home = workspace.location.uri;
        final form = find.byType(CreateChannelDialog);
        final head = _key('raft-form-sheet-head');
        final name = _key('create-channel-name');
        final description = find
            .descendant(of: form, matching: find.byType(EditableText))
            .at(1);
        Finder action(String label) =>
            find.descendant(of: head, matching: find.text(label)).hitTestable();
        final writes = api.calls.where(
          (call) => call.method == 'POST' && call.path == '/channels',
        );

        await tester.tap(find.bySemanticsLabel('Create Channel').hitTestable());
        await tester.pumpAndSettle();
        expect(form, findsOneWidget);
        final initialHeader = tester.getRect(head);
        await tester.enterText(name, 'review-notes');
        await tester.enterText(description, 'Keep these details');
        await tester.fling(head, const Offset(0, 320), 1800);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keep Editing').hitTestable());
        await tester.pumpAndSettle();
        expect(tester.getRect(head), initialHeader);
        expect(action('Next'), findsOneWidget);
        expect(workspace.location.uri, home);

        tester.view.physicalSize = const Size(920, 844);
        await tester.pumpAndSettle();
        expect(head, findsNothing);
        expect(find.text('review-notes'), findsOneWidget);
        expect(find.text('Keep these details'), findsOneWidget);
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        expect(tester.getRect(head), initialHeader);
        await tester.tap(action('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Add people to #review-notes'), findsOneWidget);
        final membersHeader = tester.getRect(head);
        expect(membersHeader.top, isNot(initialHeader.top));
        expect(membersHeader.height, initialHeader.height);
        expect(find.text('Back'), findsNothing);
        expect(writes, isEmpty);

        final close = find.descendant(
          of: head,
          matching: find.bySemanticsLabel('Close'),
        );
        await tester.tap(close);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keep Editing').hitTestable());
        await tester.pumpAndSettle();
        expect(tester.getRect(head), membersHeader);
        expect(find.text('Add people to #review-notes'), findsOneWidget);
        expect(writes, isEmpty);

        final create = action('Create');
        expect(create, findsOneWidget);
        final button = find.ancestor(
          of: create,
          matching: find.byType(RaftButton),
        );
        final buttonRect = tester.getRect(button);
        await tester.tap(create);
        for (var frame = 0; frame < 10 && writes.isEmpty; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(writes, hasLength(1));
        final spinner = find.descendant(
          of: head,
          matching: find.byType(RaftSpinner),
        );
        expect(spinner, findsOneWidget);
        expect(
          tester.getRect(
            find.ancestor(of: spinner, matching: find.byType(RaftButton)),
          ),
          buttonRect,
        );
        await tester.tapAt(buttonRect.center);
        await tester.pump();
        expect(writes, hasLength(1));
        firstResponse.complete((503, {'error': 'Temporary failure'}));
        await tester.pumpAndSettle();
        expect(spinner, findsNothing);
        expect(find.text('Temporary failure').hitTestable(), findsOneWidget);
        expect(find.text('Add people to #review-notes'), findsOneWidget);
        expect(workspace.channelById('created-review'), isNull);
        await tester.tap(action('Create'));
        await tester.pumpAndSettle();
        expect(writes, hasLength(2));
        expect(writes.last.data, writes.first.data);
        expect(writes.last.data, containsPair('name', 'review-notes'));
        expect(
          writes.last.data,
          containsPair('description', 'Keep these details'),
        );
        expect(form, findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('External quota keeps Next disabled until visibility changes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final (workspace, api) = await pageFixture(tester);
      workspace
        ..mobileNavigation = true
        ..channel = null
        ..section = 'home';
      api.routes['GET /channels/external-availability'] = (_) => {
        'freeLimitReached': true,
      };
      await mountPage(tester, workspace, false, width: 390, height: 844);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await tester.tap(find.bySemanticsLabel('Create Channel').hitTestable());
      await tester.pumpAndSettle();

      final form = find.byType(CreateChannelDialog);
      Finder option(String label) =>
          find.descendant(of: form, matching: find.text(label));
      final next = find.widgetWithText(RaftButton, 'Next');
      await tester.enterText(_key('create-channel-name'), 'partner-review');
      await tester.ensureVisible(option('External'));
      await tester.tap(option('External'));
      await tester.pumpAndSettle();
      expect(find.textContaining('already has a channel'), findsOneWidget);
      expect(find.text('Upgrade for more'), findsOneWidget);
      expect(tester.widget<RaftButton>(next).onPressed, isNull);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Add people to #partner-review'), findsNothing);

      await tester.ensureVisible(option('Private'));
      await tester.tap(option('Private'));
      await tester.pumpAndSettle();
      expect(find.text('Upgrade for more'), findsNothing);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Add people to #partner-review'), findsOneWidget);
      expect(
        api.calls.where(
          (call) => call.method == 'POST' && call.path.startsWith('/channels'),
        ),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      semantics.dispose();
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final atLimit in [false, true]) {
    testWidgets('prefilled External waits for availability (limit: $atLimit)', (
      tester,
    ) async {
      final (workspace, api) = await pageFixture(tester);
      final availability = Completer<Map<String, bool>>();
      addTearDown(() {
        if (!availability.isCompleted) {
          availability.complete({'freeLimitReached': atLimit});
        }
      });
      api.routes['GET /channels/external-availability'] = (_) =>
          availability.future;
      api.routes['GET /channels/external-connect-servers'] = (_) => {
        'servers': [],
      };
      await mountPage(tester, workspace, false, width: 390, height: 844);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      unawaited(
        CreateChannelDialog.show(
          tester.element(find.byType(WorkspaceView)),
          controller: workspace,
          prefilledVisibility: 'external',
        ),
      );
      await tester.pumpAndSettle();

      final next = find.widgetWithText(RaftButton, 'Next');
      final name = _key('create-channel-name');
      await tester.enterText(name, 'partner-race');
      await tester.pump();
      expect(tester.widget<RaftButton>(next).onPressed, isNull);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(name, findsOneWidget);
      expect(find.text('Add people to #partner-race'), findsNothing);

      availability.complete({'freeLimitReached': atLimit});
      await tester.pumpAndSettle();
      if (atLimit) {
        expect(find.textContaining('already has a channel'), findsOneWidget);
        expect(tester.widget<RaftButton>(next).onPressed, isNull);
        expect(name, findsOneWidget);
      } else {
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('Add people to #partner-race'), findsOneWidget);
        expect(_key('external-invite-emails'), findsOneWidget);
      }
      expect(
        api.calls.where(
          (call) => call.method == 'POST' && call.path == '/channels',
        ),
        isEmpty,
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('keeping edits through both steps retains the discard guard', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final (workspace, api) = await pageFixture(tester);
      workspace
        ..mobileNavigation = true
        ..channel = null
        ..section = 'home';
      api.routes['GET /channels/external-availability'] = (_) => {
        'freeLimitReached': false,
      };
      await mountPage(tester, workspace, false, width: 920, height: 844);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await tester.tap(find.bySemanticsLabel('Create Channel').hitTestable());
      await tester.pumpAndSettle();

      final name = _key('create-channel-name');
      final form = find.byType(CreateChannelDialog);
      final description = find
          .descendant(of: form, matching: find.byType(EditableText))
          .at(1);
      final close = find.descendant(
        of: form,
        matching: find.bySemanticsLabel('Close'),
      );
      final keep = find.text('Keep Editing');
      await tester.enterText(name, 'unsaved-room');
      await tester.enterText(description, 'An unsaved description');
      await tester.tap(find.widgetWithText(RaftButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Add people to #unsaved-room'), findsOneWidget);

      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(keep, findsOneWidget);
      await tester.tap(keep);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('unsaved-room'), findsOneWidget);
      expect(find.text('An unsaved description'), findsOneWidget);

      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(keep, findsOneWidget);
      await tester.tap(keep);
      await tester.pumpAndSettle();
      await tester.enterText(name, '');
      await tester.enterText(description, '');
      await tester.pumpAndSettle();
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(keep, findsNothing);
      expect(form, findsNothing);
    } finally {
      semantics.dispose();
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
