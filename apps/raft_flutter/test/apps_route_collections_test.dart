import 'dart:async';
import 'dart:ui' show SemanticsRole, Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/apps_route.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

void main() {
  // Web 1.45 AppCard: the name is CardTitle (16/24, 14/22 on a desktop);
  // the source line is Text.Sans caption (text-xs/4) at every width.
  for (final (viewport, toolbarHeight, nameSize) in [
    (const Size(390, 844), 72.0, 16.0),
    (const Size(1280, 900), 34.0, 14.0),
  ]) {
    testWidgets('Apps toolbar and card text match the Web at $viewport', (
      tester,
    ) async {
      final client = ScreenFixtureClient(
        (method, path, _) => switch (path) {
          '/mcp/apps' => {'apps': <Object?>[]},
          '/integrations/marketplace' => [
            {
              ..._installed('Garden Journal'),
              'privateShared': false,
              'publisherName': 'Octo Labs',
              'marketplaceInstallBadge': {
                'kind': 'bucket',
                'bucket': '100_plus',
              },
            },
          ],
          '/integrations/marketplace/listings' => {'items': [], 'total': 0},
          _ => const <Object?>[],
        },
        user: const {'id': 'member'},
        server: 'workspace',
      );
      final workspace = WorkspaceController(client)
        ..server = RaftRecord({
          'id': 'workspace',
          'slug': 'garden',
          'name': 'Garden',
          'role': 'owner',
        });
      addTearDown(workspace.dispose);
      addTearDown(client.dispose);
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: Scaffold(body: AppsRoute(workspace: workspace)),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(RaftFitToolbar)).height, toolbarHeight);
      final card = find.byKey(
        const ValueKey('connected-app-item-garden-journal'),
      );
      final source = find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('app-card-source')),
      );
      expect(tester.widget<Text>(source).data, 'By Octo Labs · 100+ servers');
      final nameStyle = _drawn(
        tester,
        find.descendant(of: card, matching: find.text('Garden Journal')),
      );
      final sourceStyle = _drawn(tester, source);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(nameStyle.fontSize, nameSize);
      expect(sourceStyle.fontSize, 12);
      expect(sourceStyle.height! * sourceStyle.fontSize!, 16);
    });
  }

  testWidgets('narrow Settings Applications uses the Apps scope picker', (
    tester,
  ) async {
    final client = ScreenFixtureClient(
      (method, path, _) => switch (path) {
        '/mcp/apps' => {'apps': <Object?>[]},
        '/integrations/marketplace' => [_installed('Garden Journal')],
        '/integrations/marketplace/listings' => {'items': [], 'total': 0},
        _ => const <Object?>[],
      },
      user: const {'id': 'member'},
      server: 'workspace',
    );
    final workspace = WorkspaceController(client)
      ..server = RaftRecord({
        'id': 'workspace',
        'slug': 'garden',
        'name': 'Garden',
        'role': 'owner',
      });
    addTearDown(workspace.dispose);
    addTearDown(client.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(body: IntegrationsView(controller: workspace)),
      ),
    );
    await tester.pumpAndSettle();

    const scope = ValueKey('connected-apps-scope-select');
    expect(find.byKey(scope), findsOneWidget);
    expect(tester.getSize(find.byKey(scope)).height, 32);
    expect(find.text('Third-party apps for this server'), findsNothing);
    await tester.tap(find.byKey(scope));
    await tester.pumpAndSettle();
    final count = find.text('1');
    expect(
      tester.widget<Text>(count).style!.fontFamily,
      RaftTokens.of(tester.element(count)).monoFont,
    );
    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    expect(find.byKey(scope), findsOneWidget);
    expect(find.text('No apps in the Marketplace yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'touch refresh keeps the installed list until the read finishes',
    (tester) async {
      final refreshed = Completer<List<Object?>>();
      var reads = 0, mcpReads = 0;
      final client = ScreenFixtureClient(
        (method, path, _) => switch (path) {
          '/integrations/marketplace' =>
            ++reads == 1 ? [_installed('Garden Journal')] : refreshed.future,
          '/mcp/apps' =>
            ++mcpReads == 1
                ? throw const RaftApiException(
                    'MCP Apps temporarily unavailable',
                    status: 503,
                  )
                : {'apps': <Object?>[]},
          '/integrations/marketplace/listings' => {'items': [], 'total': 0},
          _ => const <Object?>[],
        },
        user: const {'id': 'member'},
        server: 'workspace',
      );
      final workspace = WorkspaceController(client)
        ..server = RaftRecord({
          'id': 'workspace',
          'slug': 'garden',
          'name': 'Garden',
          'role': 'owner',
        });
      addTearDown(workspace.dispose);
      addTearDown(client.dispose);
      tester.view.physicalSize = const Size(856, 944);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          home: Scaffold(body: AppsRoute(workspace: workspace)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Garden Journal'), findsOneWidget);
      final app = find.byKey(
        const ValueKey('connected-app-item-garden-journal'),
      );
      expect(tester.getTopLeft(app).dx, 20);
      expect(reads, 1);
      expect(mcpReads, 1);
      final warning = find.ancestor(
        of: find.text("Couldn't load MCP Apps."),
        matching: find.byType(RaftBanner),
      );
      expect(warning, findsOneWidget);
      expect(
        find.descendant(of: warning, matching: find.byType(RaftButton)),
        findsNothing,
      );
      expect(tester.getTopLeft(warning).dy - tester.getBottomLeft(app).dy, 8);

      final scroller = find.byType(CustomScrollView);
      final gesture = await tester.startGesture(
        tester.getTopLeft(scroller) + const Offset(80, 20),
        kind: PointerDeviceKind.touch,
      );
      await gesture.moveBy(const Offset(0, 24));
      await tester.pump();
      await gesture.moveBy(const Offset(0, 220));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(reads, 2);
      expect(mcpReads, 2);
      expect(find.text('Garden Journal'), findsOneWidget);
      refreshed.complete([_installed('Garden Planner')]);
      await tester.pumpAndSettle();
      expect(find.text('Garden Planner'), findsOneWidget);
      expect(find.text('Garden Journal'), findsNothing);
      expect(warning, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('empty Marketplace keeps applied filters first', (tester) async {
    var listingsReads = 0;
    final client = ScreenFixtureClient(
      (method, path, _) {
        if (path == '/integrations/marketplace/listings') {
          listingsReads++;
          return {'items': <Object?>[], 'total': 0};
        }
        if (path == '/mcp/apps') return {'apps': <Object?>[]};
        return const <Object?>[];
      },
      user: const {'id': 'member'},
      server: 'workspace',
    );
    final workspace = WorkspaceController(client)
      ..server = RaftRecord({
        'id': 'workspace',
        'slug': 'garden',
        'name': 'Garden',
        'role': 'owner',
      });
    addTearDown(workspace.dispose);
    addTearDown(client.dispose);
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(body: AppsRoute(workspace: workspace)),
      ),
    );
    await tester.pumpAndSettle();
    expect(listingsReads, 1);
    final browse = find.byKey(const ValueKey('apps-browse-discover'));
    expect(
      find.descendant(of: browse, matching: find.text('Browse apps')),
      findsOneWidget,
    );
    expect(
      tester.widget<RaftButton>(browse).uiVariant,
      RaftButtonVariant.standard,
    );
    await tester.tap(browse);
    await tester.pumpAndSettle();

    expect(listingsReads, 2);
    expect(find.text('No apps in the Marketplace yet'), findsOneWidget);
    expect(find.text('Browse apps'), findsNothing);

    // Web 1.45 Discover has one filter, its Category (no Type); Clear all
    // follows it once it narrows the list.
    expect(find.byKey(const ValueKey('apps-filter-type')), findsNothing);
    const clearAll = ValueKey('apps-filter-clear-all');
    expect(find.byKey(clearAll), findsNothing);
    final category = find.byKey(
      const ValueKey('connected-apps-category-filter'),
    );
    await tester.tap(category);
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    try {
      final selectedCategory = tester.getSemantics(
        find.bySemanticsLabel('All categories').hitTestable().last,
      );
      expect(selectedCategory.getSemanticsData().role, SemanticsRole.listItem);
      expect(
        selectedCategory.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue,
      );
      await tester.tap(find.text('Communication').hitTestable());
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('All categories'), findsNothing);
    } finally {
      semantics.dispose();
    }
    expect(listingsReads, 3);
    expect(find.text('No marketplace apps match this view'), findsOneWidget);
    expect(find.text('Nothing matches Communication.'), findsOneWidget);
    expect(
      tester.getTopLeft(category).dx,
      lessThan(tester.getTopLeft(find.byKey(clearAll)).dx),
    );
  });

  // Clear all appears once the search alone narrows Yours: the toolbar fits
  // again with it, so it sits after the Source filter instead of over it
  // (the filter shrank to its first width before, Clear all painted on it).
  for (final (viewport, source) in [
    (const Size(1280, 800), false),
    (const Size(1280, 800), true),
    (const Size(390, 844), false),
  ]) {
    testWidgets('Clear all after a search keeps Source whole at $viewport'
        '${source ? ' with a Source' : ''}', (tester) async {
      final client = ScreenFixtureClient(
        (method, path, _) => switch (path) {
          '/mcp/apps' => {'apps': <Object?>[]},
          '/integrations/marketplace' => [_installed('Garden Journal')],
          '/integrations/marketplace/listings' => {'items': [], 'total': 0},
          _ => const <Object?>[],
        },
        user: const {'id': 'member'},
        server: 'workspace',
      );
      final workspace = WorkspaceController(client)
        ..server = RaftRecord({
          'id': 'workspace',
          'slug': 'garden',
          'name': 'Garden',
          'role': 'owner',
        });
      addTearDown(workspace.dispose);
      addTearDown(client.dispose);
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: Scaffold(body: AppsRoute(workspace: workspace)),
        ),
      );
      await tester.pumpAndSettle();
      const searchKey = ValueKey('connected-apps-search');
      const filterKey = ValueKey('apps-filter-origin');
      const clearKey = ValueKey('apps-filter-clear-all');
      final searchBefore = tester.getRect(find.byKey(searchKey));
      final filterBefore = tester.getRect(find.byKey(filterKey));
      if (source) {
        await tester.tap(find.byKey(filterKey));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Shared').hitTestable().last);
        await tester.pumpAndSettle();
      }
      await tester.enterText(
        find.descendant(
          of: find.byKey(searchKey),
          matching: find.byType(EditableText),
        ),
        'zzz',
      );
      await tester.pumpAndSettle();

      final toolbar = tester.getRect(find.byType(RaftFitToolbar));
      final search = tester.getRect(find.byKey(searchKey));
      final filter = tester.getRect(find.byKey(filterKey));
      final clear = tester.getRect(find.byKey(clearKey));
      final viewportRect = tester.getRect(
        find.ancestor(
          of: find.byKey(filterKey),
          matching: find.byType(Scrollable),
        ),
      );
      final rects =
          'search $search, filter $filter, Clear all $clear, '
          'filter viewport $viewportRect';
      // Clear all starts at least a gap after the filter, both inside the
      // toolbar.
      expect(clear.left - filter.right, greaterThanOrEqualTo(8), reason: rects);
      expect(clear.right, lessThanOrEqualTo(toolbar.right), reason: rects);
      // The filter is whole in its scroller, not clipped under Clear all.
      expect(
        filter.left,
        greaterThanOrEqualTo(viewportRect.left),
        reason: rects,
      );
      expect(
        filter.right,
        lessThanOrEqualTo(viewportRect.right),
        reason: rects,
      );
      // Each is hit at its own two ends.
      for (final (key, rect) in [(filterKey, filter), (clearKey, clear)]) {
        for (final x in [rect.left + 2, rect.right - 2]) {
          final hit = tester.hitTestOnBinding(Offset(x, rect.center.dy));
          final target = tester.renderObject(find.byKey(key));
          expect(
            hit.path.any((e) => e.target == target),
            isTrue,
            reason: '$key at $x: $rects',
          );
        }
      }
      if (viewport.width >= 768) {
        // One line: the search gave Clear all and its gap their room.
        expect(search.top, filter.top, reason: rects);
        expect(clear.left - filter.right, 8, reason: rects);
        if (!source) {
          expect(filter.size, filterBefore.size, reason: rects);
          expect(search.width, searchBefore.width - clear.width - 8);
        }
      } else {
        // A phone: the filters' own line below, the search unchanged.
        expect(filter.top, greaterThan(search.bottom), reason: rects);
        expect(search, searchBefore, reason: rects);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('cold Apps waits one second before showing its placeholders', (
    tester,
  ) async {
    final clients = Completer<List<Object?>>();
    final client = ScreenFixtureClient(
      (method, path, _) => switch (path) {
        '/integrations/clients' => clients.future,
        '/mcp/apps' => {'apps': <Object?>[]},
        '/integrations/marketplace/listings' => {'items': [], 'total': 0},
        _ => const <Object?>[],
      },
      user: const {'id': 'member'},
      server: 'workspace',
    );
    final workspace = WorkspaceController(client)
      ..server = RaftRecord({
        'id': 'workspace',
        'slug': 'garden',
        'name': 'Garden',
        'role': 'owner',
      });
    addTearDown(workspace.dispose);
    addTearDown(client.dispose);
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(body: AppsRoute(workspace: workspace)),
      ),
    );
    const placeholders = ValueKey('apps-yours-loading-collection');
    await tester.pump(const Duration(milliseconds: 999));
    expect(find.byKey(placeholders), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byKey(placeholders), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(placeholders)).dx, 16);
    clients.complete([]);
    await tester.pumpAndSettle();
    expect(find.byKey(placeholders), findsNothing);
    expect(find.text('No apps yet'), findsOneWidget);
  });

  testWidgets('Marketplace Retry reads listings and replaces the error', (
    tester,
  ) async {
    final listingQueries = <Map<String, dynamic>?>[];
    final client = ScreenFixtureClient(
      (method, path, query) {
        if (path == '/integrations/marketplace/listings') {
          listingQueries.add(query);
          if (listingQueries.length == 2) {
            return const RaftApiException('Unavailable', status: 503);
          }
          if (listingQueries.length == 3) {
            return {
              'items': [
                {
                  'kind': 'app',
                  'id': 'app:garden-journal',
                  'installed': false,
                  'installBucket': '100_plus',
                  'publisherName': 'Octo Labs',
                  'app': {..._installed('Garden Journal'), 'installedAt': null},
                },
              ],
              'total': 1,
            };
          }
          return {'items': <Object?>[], 'total': 0};
        }
        if (path == '/mcp/apps') return {'apps': <Object?>[]};
        return const <Object?>[];
      },
      user: const {'id': 'member'},
      server: 'workspace',
    );
    final workspace = WorkspaceController(client)
      ..server = RaftRecord({
        'id': 'workspace',
        'slug': 'garden',
        'name': 'Garden',
        'role': 'owner',
      });
    addTearDown(workspace.dispose);
    addTearDown(client.dispose);
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(body: AppsRoute(workspace: workspace)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('apps-browse-discover')));
    await tester.pumpAndSettle();

    const failure = ValueKey('apps-marketplace-load-failed');
    expect(find.byKey(failure), findsOneWidget);
    expect(find.text('No apps in the Marketplace yet'), findsNothing);
    await tester.tap(
      find.descendant(of: find.byKey(failure), matching: find.text('Retry')),
    );
    await tester.pumpAndSettle();

    expect(listingQueries, hasLength(3));
    expect(listingQueries.last, listingQueries[1]);
    expect(find.byKey(failure), findsNothing);
    final card = find.byKey(
      const ValueKey('apps-marketplace-row-app:garden-journal'),
    );
    final count = find.text('Showing 1 / 1');
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(count).dy - tester.getBottomLeft(card).dy, 12);
    final countStyle = tester.widget<Text>(count).style!;
    final nameStyle = _drawn(tester, find.text('Garden Journal'));
    // Web 1.45 AppCard: how widely it is used is part of the sans source
    // line, no longer a mono installs badge.
    final source = find.descendant(
      of: card,
      matching: find.text('By Octo Labs · 100+ servers'),
    );
    expect(source, findsOneWidget);
    expect(find.text('100+ installs'), findsNothing);
    final sourceStyle = _drawn(tester, source);
    final monoFamily = RaftTokens.of(tester.element(source)).monoFont;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(nameStyle.fontSize, 14);
    expect(sourceStyle.fontFamily, isNot(monoFamily));
    expect(countStyle.fontFamily, monoFamily);
  });
}

Map<String, Object?> _installed(String name) => {
  'id': 'garden-journal',
  'clientId': 'garden-journal',
  'name': name,
  'publishStatus': 'published',
  'installedAt': '2026-11-20T00:00:00Z',
};

/// The style a text is drawn with, its theme's included.
TextStyle _drawn(WidgetTester tester, Finder text) => tester
    .widget<RichText>(
      find.descendant(of: text, matching: find.byType(RichText)),
    )
    .text
    .style!;
