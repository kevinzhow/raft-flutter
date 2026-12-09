import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/platform/web_billing.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

import 'support/channel_footer_inset_fixture.dart';

const _windows = [
  (Size(856, 944), TargetPlatform.android, 32.0),
  (Size(944, 856), TargetPlatform.android, 32.0),
  (Size(390, 844), TargetPlatform.linux, 0.0),
];

const _themes = [(raftThemePackId, false), (raftThemePackId, true)];

Finder get _join => find.descendant(
  of: find.byType(RaftChannelJoinFooter),
  matching: find.byType(RaftRecipeButton),
);

void main() {
  testWidgets('the upcoming freeze switches to read-only without a reload', (
    t,
  ) async {
    final oldClock = sourceTimeNow;
    final oldLauncher = webBillingLauncher;
    addTearDown(() {
      sourceTimeNow = oldClock;
      webBillingLauncher = oldLauncher;
    });
    sourceTimeNow = t.binding.clock.now;
    Uri? billing;
    webBillingLauncher = (url) async {
      billing = url;
      return true;
    };
    final deadline = sourceTimeNow().add(const Duration(seconds: 10));
    await FooterInsetFixture.mount(
      t,
      size: const Size(856, 944),
      platform: TargetPlatform.android,
      inset: 32,
      pack: raftThemePackId,
      dark: false,
      state: FooterState.externalFrozen,
      workspace: false,
      freezeAt: deadline.toUtc().toIso8601String(),
    );
    final warning = find.byKey(const ValueKey('external-freeze-notice-banner'));
    expect(warning, findsOneWidget);
    expect(find.byType(RaftComposer), findsOneWidget);
    final banner = t.getRect(
      find.descendant(of: warning, matching: find.byType(RaftBanner)),
    );
    final composer = t.getRect(
      find.byKey(const ValueKey('composer-shell-slot')),
    );
    expect(banner.left, composer.left);
    expect(banner.right, composer.right);
    final rows = find.byType(RaftMessageTile);
    expect(rows, findsWidgets);
    expect(t.widget<RaftMessageTile>(rows.first).onReactionAdd, isNotNull);
    await t.tap(
      find.descendant(of: warning, matching: find.text('Upgrade to Pro')),
    );
    expect(billing?.queryParameters['upgrade'], 'external_channel_frozen');
    expect(
      billing?.queryParameters['upgradeFreezeAt'],
      deadline.toUtc().toIso8601String(),
    );
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    expect(warning, findsNothing);
    expect(find.byType(RaftChannelBannerFooter), findsOneWidget);
    expect(find.byType(RaftComposer), findsNothing);
    expect(t.widget<RaftMessageTile>(rows.first).onReactionAdd, isNull);
    expect(t.widget<RaftMessageTile>(rows.first).onTouchDoubleTap, isNull);
  });

  testWidgets('thread reactions stop at the parent channel freeze', (t) async {
    final oldClock = sourceTimeNow;
    addTearDown(() => sourceTimeNow = oldClock);
    sourceTimeNow = t.binding.clock.now;
    final deadline = sourceTimeNow().add(const Duration(seconds: 10));
    await FooterInsetFixture.mount(
      t,
      size: const Size(390, 844),
      platform: TargetPlatform.android,
      inset: 32,
      pack: raftThemePackId,
      dark: true,
      state: FooterState.externalFrozen,
      thread: true,
      workspace: false,
      freezeAt: deadline.toUtc().toIso8601String(),
    );
    final rows = find.byType(RaftMessageTile);
    expect(rows, findsWidgets);
    expect(
      t
          .widgetList<RaftMessageTile>(rows)
          .any((row) => row.onReactionAdd != null),
      isTrue,
    );
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    expect(find.byType(RaftChannelBannerFooter), findsOneWidget);
    expect(rows, findsWidgets);
    for (final row in t.widgetList<RaftMessageTile>(rows)) {
      expect(row.onReactionAdd, isNull);
      expect(row.onTouchDoubleTap, isNull);
    }
  });

  for (final (pack, dark) in raftThemeMatrix(
    _themes,
    dark: (theme) => theme.$2,
  )) {
    for (final (size, platform, inset) in _windows) {
      for (final thread in [false, true]) {
        testWidgets(
          '$pack/$dark ${size.width}x${size.height} '
          '${thread ? 'thread' : 'workspace'} Join clears the system bar then becomes a composer',
          (t) async {
            final f = await FooterInsetFixture.mount(
              t,
              size: size,
              platform: platform,
              inset: inset,
              pack: pack,
              dark: dark,
              thread: thread,
            );
            expect(find.byType(RaftChatView), findsOneWidget);
            expect(_join, findsOneWidget);
            expect(find.byType(RaftComposer), findsNothing);
            expect(
              RaftInteraction.of(t.element(find.byType(RaftChatView))).touch,
              platform == TargetPlatform.android,
            );
            final footer = t.getRect(find.byType(RaftChannelJoinFooter));
            expect(footer.bottom, closeTo(size.height, .01));
            final button = t.getRect(_join);
            expect(
              button.bottom,
              closeTo(size.height - inset - 12, .01),
              reason:
                  'The Web p-3 footer gap must sit above the system bar once.',
            );
            expect(_join.hitTestable(), findsOneWidget);
            await t.tap(_join);
            await t.pumpAndSettle();
            expect(f.client.joinRequests, 1);
            expect(f.workspace.channels.single.joined, isTrue);
            expect(find.byType(RaftChannelJoinFooter), findsNothing);
            expect(find.byType(RaftComposer), findsOneWidget);
            final shell = find.byKey(const ValueKey('composer-shell-slot'));
            final rest = t.getRect(shell);
            expect(rest.bottom, lessThanOrEqualTo(size.height - inset));
            if (platform == TargetPlatform.android) {
              t.view
                ..viewInsets = const FakeViewPadding(bottom: 300)
                ..padding = FakeViewPadding.zero;
              await t.pumpAndSettle();
              final host = find.byKey(const ValueKey('composer-host-slot'));
              expect(t.getRect(host).bottom, closeTo(size.height - 300, .01));
              expect(
                t.getRect(shell).bottom,
                lessThanOrEqualTo(size.height - 300),
                reason: 'The IME replaces the navigation inset, not adds it.',
              );
              t.view
                ..viewInsets = FakeViewPadding.zero
                ..padding = FakeViewPadding(bottom: inset);
              await t.pumpAndSettle();
              expect(t.getRect(shell), rest);
            }
            expect(t.takeException(), isNull);
          },
        );
      }
    }

    for (final (state, message) in [
      (FooterState.archived, 'This channel is archived.'),
      (
        FooterState.externalFrozen,
        'Free allows 1 external channel. Upgrade, or leave the extra channels, to post again.',
      ),
    ]) {
      testWidgets('$pack/$dark mounted $state notice clears the system bar', (
        t,
      ) async {
        const size = Size(856, 944);
        const inset = 32.0;
        await FooterInsetFixture.mount(
          t,
          size: size,
          platform: TargetPlatform.android,
          inset: inset,
          pack: pack,
          dark: dark,
          state: state,
          workspace: false,
        );
        final notice = find.textContaining(message, findRichText: true);
        expect(notice, findsOneWidget);
        expect(find.byType(RaftComposer), findsNothing);
        expect(
          t.getRect(notice).bottom,
          lessThanOrEqualTo(size.height - inset),
          reason: 'Read-only content must remain outside the system bar too.',
        );
        expect(t.takeException(), isNull);
      });
    }
  }
}
