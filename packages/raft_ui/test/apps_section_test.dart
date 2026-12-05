// Web 1.45 IntegrationsSection: the Apps page's section in its Yours and
// Discover scopes, drawn with AppCard.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  RaftConnectedAppsSection Function(TextEditingController search) section, {
  Size size = const Size(1000, 800),
  TargetPlatform platform = TargetPlatform.linux,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final search = TextEditingController();
  addTearDown(search.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: platform),
      home: Scaffold(body: section(search)),
    ),
  );
}

void main() {
  testWidgets('Yours cards pair up in the grid at one height', (tester) async {
    await _pump(
      tester,
      (search) => RaftConnectedAppsSection(
        tab: RaftConnectedAppsTab.yours,
        counts: (yours: 2, discover: null),
        onTab: (_) {},
        searchController: search,
        cards: [
          RaftAppCard(
            name: 'Garden Journal',
            initials: 'GJ',
            source: 'Built in-house',
            onOpen: () {},
          ),
          RaftAppCard(
            name: 'Notion',
            initials: 'NO',
            status: 'Signed out',
            actionLabel: 'Sign in',
            onAction: () {},
            onOpen: () {},
          ),
        ],
      ),
    );
    Finder card(String name) => find
        .ancestor(of: find.text(name), matching: find.byType(RaftAppCard))
        .first;
    final garden = tester.getRect(card('Garden Journal'));
    final notion = tester.getRect(card('Notion'));
    expect(garden.top, notion.top);
    expect(garden.right, lessThan(notion.left));
    expect(garden.height, notion.height);
    expect(find.byKey(const ValueKey('app-card-action')), findsOneWidget);
  });

  testWidgets('a member sees Yours alone: no scope switch', (tester) async {
    for (final scopes in [
      RaftConnectedAppsTab.values,
      const [RaftConnectedAppsTab.yours],
    ]) {
      await _pump(
        tester,
        (search) => RaftConnectedAppsSection(
          tab: RaftConnectedAppsTab.yours,
          scopes: scopes,
          counts: (yours: 3, discover: 12),
          onTab: (_) {},
          searchController: search,
        ),
      );
      expect(
        find.byKey(const ValueKey('connected-apps-tab-discover')),
        scopes.length > 1 ? findsOneWidget : findsNothing,
      );
      expect(
        find.byKey(const ValueKey('connected-apps-tab-yours')),
        scopes.length > 1 ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('Recommended apps sit under their heading, then All apps', (
    tester,
  ) async {
    await _pump(
      tester,
      (search) => RaftConnectedAppsSection(
        tab: RaftConnectedAppsTab.discover,
        counts: (yours: 0, discover: 1),
        onTab: (_) {},
        searchController: search,
        standalone: true,
        scrollable: true,
        recommendationServerName: 'Acme',
        recommendations: [
          RaftAppCard(
            variant: RaftAppCardVariant.discover,
            name: 'Stamp',
            initials: 'ST',
            official: true,
            onAdd: () {},
            onOpen: () {},
          ),
        ],
        cards: [
          RaftAppCard(
            variant: RaftAppCardVariant.discover,
            name: 'Linear',
            initials: 'LI',
            onOpen: () {},
          ),
        ],
      ),
    );

    final heading = find.text('Recommended for Acme');
    final style = tester.widget<Text>(heading).style!;
    final tokens = RaftTokens.of(tester.element(heading));
    expect(style.color, tokens.ui.foregroundHint);
    expect(style.fontSize! * style.height!, 18);
    final stamp = tester.getRect(
      find.ancestor(of: find.text('Stamp'), matching: find.byType(RaftAppCard)),
    );
    final all = find.text('All apps');
    expect(tester.getTopLeft(all).dy, greaterThan(stamp.bottom));
    expect(
      tester
          .getTopLeft(
            find.ancestor(
              of: find.text('Linear'),
              matching: find.byType(RaftAppCard),
            ),
          )
          .dy,
      greaterThan(tester.getBottomLeft(all).dy),
    );
  });

  testWidgets('an empty scope says so, with its step', (tester) async {
    var browsed = 0;
    await _pump(
      tester,
      (search) => RaftConnectedAppsSection(
        tab: RaftConnectedAppsTab.yours,
        counts: (yours: 0, discover: null),
        onTab: (_) {},
        searchController: search,
        empty: RaftConnectedAppsEmpty(
          title: 'No apps yet',
          actionLabel: 'Browse apps',
          actionKey: const ValueKey('browse'),
          onAction: () => browsed++,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('apps-yours-empty')), findsOneWidget);
    expect(find.text('No apps yet'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('browse')));
    expect(browsed, 1);
  });

  testWidgets('failed Yours read keeps the footer one section gap away', (
    tester,
  ) async {
    await _pump(
      tester,
      (search) => RaftConnectedAppsSection(
        tab: RaftConnectedAppsTab.yours,
        counts: (yours: 0, discover: null),
        onTab: (_) {},
        searchController: search,
        error: 'Failed to load connected apps',
        onRetry: () {},
        yoursFooter: const Text('Link previews'),
        standalone: true,
        scrollable: true,
      ),
      size: const Size(390, 844),
      platform: TargetPlatform.android,
    );

    final gap =
        tester.getTopLeft(find.text('Link previews')).dy -
        tester.getBottomLeft(find.byType(RaftBanner)).dy;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(gap, 24);
  });

  testWidgets('Marketplace review copy is centered in the section', (
    tester,
  ) async {
    const note = 'Raft reviews every third-party listing.';
    await _pump(
      tester,
      (search) => RaftConnectedAppsSection(
        tab: RaftConnectedAppsTab.discover,
        counts: (yours: 0, discover: 0),
        onTab: (_) {},
        searchController: search,
        reviewNote: note,
      ),
    );

    final textCenter = tester.getCenter(find.text(note)).dx;
    final sectionCenter = tester
        .getCenter(find.byKey(const ValueKey('connected-apps-section')))
        .dx;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(textCenter, sectionCenter);
  });
}
