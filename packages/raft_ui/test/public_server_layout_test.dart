import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

// Web v1.21.12 public server page: the channel column is the signed-in
// Sidebar's parts (PublicServerSidebarFrame + accent rows), the channel header
// is an attached panel header, the loading and empty states use Spinner and
// EmptyState, and older pages load from the timeline's top sentinel.
void main() {
  // The legacy column (a57b9dab frame, uppercase label) is what the
  // pre-theme looks draw; the Raft look shares the mounted Sidebar frame
  // (see the last group). The tests below name the look they check.
  Future<void> mount(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
    Size size = const Size(1280, 800),
    String pack = raftThemePackId,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(pack: packForThemeId(pack), dark: dark),
        home: Scaffold(body: child),
      ),
    );
  }

  Widget sidebar({String? selected = 'a'}) => Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      height: 600,
      child: RaftPublicChannelSidebar(
        serverName: 'Raft Design',
        channels: const [
          RaftPublicServerChannel(id: 'a', name: 'general'),
          RaftPublicServerChannel(id: 'b', name: 'design-crit'),
        ],
        selectedId: selected,
        onSelect: (_) {},
      ),
    ),
  );

  testWidgets('selecting a row reports its id', (tester) async {
    String? picked;
    await mount(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          height: 600,
          child: RaftPublicChannelSidebar(
            serverName: 'S',
            channels: const [RaftPublicServerChannel(id: 'a', name: 'general')],
            selectedId: null,
            onSelect: (id) => picked = id,
          ),
        ),
      ),
    );
    await tester.tap(find.text('general'));
    expect(picked, 'a');
  });

  testWidgets('the loading page is a centred spinner, not a word', (
    tester,
  ) async {
    await mount(tester, const RaftPublicServerLoading(label: 'Loading…'));
    expect(find.byType(RaftSpinner), findsOneWidget);
    expect(find.text('Loading…'), findsNothing);
  });

  testWidgets('an empty state is an icon over its title', (tester) async {
    await mount(
      tester,
      const RaftPublicEmptyMessage(
        'No messages yet',
        glyph: RaftGlyph.messageSquare,
      ),
    );
    expect(tester.widget<RaftIcon>(find.byType(RaftIcon)).size, 36);
    expect(find.text('No messages yet'), findsOneWidget);
    final icon = tester.getRect(find.byType(RaftIcon));
    final title = tester.getRect(find.text('No messages yet'));
    expect(title.top - icon.bottom, closeTo(8, 1));
  });

  group('auto-loading older pages', () {
    Widget list(
      ScrollController c,
      int rows,
      VoidCallback onLoad, {
      bool enabled = true,
      bool reverse = false,
    }) => RaftPublicAutoLoadOlder(
      enabled: enabled,
      reverse: reverse,
      controller: c,
      onLoadOlder: onLoad,
      child: ListView(
        controller: c,
        reverse: reverse,
        children: [
          for (var i = 0; i < rows; i++)
            SizedBox(height: 50, child: Text('r$i')),
        ],
      ),
    );

    testWidgets('fires at the start, stays quiet away from it', (tester) async {
      var loads = 0;
      final c = ScrollController();
      addTearDown(c.dispose);
      await mount(
        tester,
        list(c, 40, () => loads++),
        size: const Size(400, 400),
      );
      await tester.pump();
      expect(
        loads,
        greaterThan(0),
        reason: 'a forward view opens at its start',
      );
      c.jumpTo(600);
      await tester.pump();
      loads = 0;
      c.jumpTo(700);
      await tester.pump();
      expect(loads, 0, reason: 'far from the start');
      c.jumpTo(40);
      await tester.pump();
      expect(loads, greaterThan(0));
    });

    testWidgets('a reversed view starts at its far end', (tester) async {
      var loads = 0;
      final c = ScrollController();
      addTearDown(c.dispose);
      await mount(
        tester,
        list(c, 40, () => loads++, reverse: true),
        size: const Size(400, 400),
      );
      await tester.pump();
      expect(loads, 0);
      c.jumpTo(c.position.maxScrollExtent);
      await tester.pump();
      expect(loads, greaterThan(0));
    });

    testWidgets('content shorter than the view asks without scrolling', (
      tester,
    ) async {
      var loads = 0;
      final c = ScrollController();
      addTearDown(c.dispose);
      await mount(
        tester,
        list(c, 3, () => loads++),
        size: const Size(400, 400),
      );
      await tester.pump();
      await tester.pump();
      expect(loads, greaterThan(0));
    });

    testWidgets('disabled never asks', (tester) async {
      var loads = 0;
      final c = ScrollController();
      addTearDown(c.dispose);
      await mount(
        tester,
        list(c, 3, () => loads++, enabled: false),
        size: const Size(400, 400),
      );
      await tester.pump();
      await tester.pump();
      expect(loads, 0);
    });
  });

  testWidgets(
    'the read-only thread panel: muted channel, plain close, no old-page button',
    (tester) async {
      var closed = 0, loads = 0;
      final c = ScrollController();
      addTearDown(c.dispose);
      await mount(
        tester,
        RaftPublicThreadPanel(
          replyCountLabel: '3 replies',
          title: 'Thread',
          channelContext: '— #general',
          closeLabel: 'Close thread',
          onClose: () => closed++,
          showClose: true,
          parent: const Text('parent'),
          replies: const [Text('r1'), Text('r2')],
          loading: false,
          emptyTitle: 'No replies yet',
          scrollController: c,
          onLoadOlder: () => loads++,
        ),
        size: const Size(380, 800),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Load older messages'), findsNothing);
      expect(loads, greaterThan(0), reason: 'the short thread is at its start');
      await tester.tap(find.byKey(const ValueKey('thread-close')));
      expect(closed, 1);
      // The old boxed icon button is gone.
      expect(find.byType(RaftPanelIconButton), findsNothing);
    },
  );

  testWidgets('Raft look: the channel column is the shared sidebar frame', (
    tester,
  ) async {
    await mount(tester, sidebar(), pack: raftThemePackId);
    final frame = find.byKey(const ValueKey('public-server-channel-sidebar'));
    expect(tester.getSize(frame).width, 240);
    // SectionEyebrow as written (v1.21.23): sentence case, not uppercased.
    expect(find.text('Public channels'), findsOneWidget);
    expect(find.text('PUBLIC CHANNELS'), findsNothing);
    expect(find.byType(RaftNavItem), findsNWidgets(2));
    expect(find.byType(RaftMountedSidebarFrame), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Web PublicServerPage.tsx bottomBanner: raft-ui's Banner grid. The actions
  // sit at the end of the copy's line, centred on it, while the content box is
  // at least 452px wide and the copy fits beside them; otherwise they take
  // their own row `mt-2` under the copy, end aligned.
  group('bottom banner', () {
    Widget banner(String message, {List<Widget>? actions}) => Align(
      alignment: Alignment.bottomCenter,
      child: RaftPublicBottomBanner(
        message: message,
        actions:
            actions ??
            [
              RaftPublicActionButton(
                label: 'Join',
                glyph: RaftGlyph.userPlus,
                accent: true,
                onPressed: () {},
              ),
              RaftPublicActionButton(
                label: 'Sign in',
                glyph: RaftGlyph.logIn,
                accent: false,
                onPressed: () {},
              ),
            ],
      ),
    );
    Rect rectOf(WidgetTester tester, String text) =>
        tester.getRect(find.widgetWithText(RaftPublicActionButton, text));

    testWidgets('desktop: a copy that fits keeps the actions on its line', (
      tester,
    ) async {
      await mount(tester, banner('Read only.'));
      final box = tester.getRect(
        find.byKey(const ValueKey('public-server-bottom-action')),
      );
      final copy = tester.getRect(find.text('Read only.'));
      final create = rectOf(tester, 'Join');
      final signIn = rectOf(tester, 'Sign in');
      expect(copy.left, box.left + 20);
      expect(signIn.right, box.right - 20);
      expect(create.right, lessThanOrEqualTo(signIn.left));
      for (final b in [create, signIn]) {
        expect(b.center.dy, closeTo(copy.center.dy, 0.5));
        expect(b.left, greaterThan(copy.right));
      }
      // One line of copy, not a copy row over an action row.
      expect(box.height, lessThan(copy.height + 2 * 16));
    });

    testWidgets('desktop: the buttons take taps along their full height', (
      tester,
    ) async {
      // The 32px buttons overhang the 20px copy line by 6px each side; a tap
      // there must still reach them (as in RaftBanner).
      final taps = <String>[];
      await mount(
        tester,
        banner(
          'Read only.',
          actions: [
            for (final label in ['Join', 'Sign in'])
              RaftPublicActionButton(
                label: label,
                glyph: RaftGlyph.logIn,
                accent: label == 'Join',
                onPressed: () => taps.add(label),
              ),
          ],
        ),
      );
      final copy = tester.getRect(find.text('Read only.'));
      for (final label in ['Join', 'Sign in']) {
        final b = rectOf(tester, label);
        expect(b.top, lessThan(copy.top));
        expect(b.bottom, greaterThan(copy.bottom));
        for (final y in [b.top + 2, b.center.dy, b.bottom - 2]) {
          await tester.tapAt(Offset(b.center.dx, y));
          await tester.pump();
        }
      }
      expect(taps, ['Join', 'Join', 'Join', 'Sign in', 'Sign in', 'Sign in']);
    });

    testWidgets(
      'desktop: a copy too long for the line puts the actions under it',
      (tester) async {
        final long = List.filled(12, 'view only').join(' ');
        await mount(tester, banner(long));
        final box = tester.getRect(
          find.byKey(const ValueKey('public-server-bottom-action')),
        );
        final copy = tester.getRect(find.text(long));
        final signIn = rectOf(tester, 'Sign in');
        expect(copy.width, box.width - 2 * 20);
        expect(signIn.top, copy.bottom + 8);
        expect(signIn.right, box.right - 20);
      },
    );

    testWidgets(
      'below 452px the actions take their own row even for a short copy',
      (tester) async {
        await mount(tester, banner('Read only.'), size: const Size(390, 844));
        final box = tester.getRect(
          find.byKey(const ValueKey('public-server-bottom-action')),
        );
        final copy = tester.getRect(find.text('Read only.'));
        final signIn = rectOf(tester, 'Sign in');
        expect(copy.left, box.left + 12);
        expect(signIn.top, copy.bottom + 8);
        expect(signIn.right, box.right - 12);
        expect(
          tester.widget<Text>(find.text('Read only.')).style?.fontSize,
          14,
        );
      },
    );

    testWidgets('no actions: the copy alone, no action row', (tester) async {
      await mount(
        tester,
        banner('Read only.', actions: const []),
        size: const Size(390, 844),
      );
      final box = tester.getRect(
        find.byKey(const ValueKey('public-server-bottom-action')),
      );
      final copy = tester.getRect(find.text('Read only.'));
      expect(box.bottom, closeTo(copy.bottom + 8, 0.5));
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('360x800 at text scale $scale does not overflow', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await mount(
          tester,
          banner(
            'Raft Design is view only. Create a Raft account to build a '
            'server of your own.',
          ),
          size: const Size(360, 800),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
