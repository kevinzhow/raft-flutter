import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/quick_switcher.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'quick_switcher_test.dart' show catalog;
import 'support/search_text.dart';

// Web 1.45 SearchEntityResultsSection: destinations come in three sections
// (Channels, People, Computers), each with its total (the server's once it
// answers), Show all that lists the rest in place, and Load more that pages
// the group with its cursor; a failed page keeps the rows and offers Retry.

typedef _Request = ({Map<String, dynamic> params, Completer<Object?> answer});

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      );

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async => {};

  @override
  Future<dynamic> post(String path, {dynamic data}) async => {};

  @override
  Future<RaftClientConfig> clientConfig() async => RaftClientConfig.fallback;
}

class _Workspace extends WorkspaceController {
  _Workspace(super.client) {
    channels = [
      for (var i = 1; i <= 2; i++)
        RaftChannel({
          'id': 'proj-$i',
          'name': 'proj-$i',
          'type': 'channel',
          'joined': true,
        }),
    ];
  }

  final core = <_Request>[];

  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    if (path == '/search' &&
        (query?['app'] == 'channels' || query?['app'] == 'people')) {
      final answer = Completer<Object?>();
      core.add((params: {...?query}, answer: answer));
      return answer.future;
    }
    if (path == '/messages/search') return {'results': [], 'hasMore': false};
    if (path == '/search') return {'groups': []};
    return [];
  }
}

Map<String, Object?> _hit(String id) => {
  'id': id,
  'name': id,
  'description': null,
  'type': 'channel',
  'archived': false,
  'joined': true,
  'external': false,
  'guest': false,
  'canPost': true,
  'requiredAction': null,
};

Map<String, Object?> _page(
  String app,
  List<Map<String, Object?>> items, {
  int? total,
  String? next,
}) => {
  'groups': [
    {
      'app': app,
      'items': items,
      'nextCursor': next,
      'total': total ?? items.length,
    },
  ],
};

void main() {
  late RaftClient client;
  late _Workspace workspace;

  setUp(() {
    client = _Client()..user = RaftRecord({'id': 'owner', 'name': 'Owner'});
    client.selectServer('server');
    workspace = _Workspace(client)
      ..server = RaftRecord({'id': 'server', 'role': 'owner', 'plan': 'pro'});
  });

  tearDown(() async {
    workspace.dispose();
    await client.dispose();
  });

  Future<void> mount(
    WidgetTester t, {
    Size size = const Size(1200, 1400),
    double textScale = 1,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: ResourceView(
            controller: workspace,
            section: 'search',
            restoreSearchState: false,
            onMessage: (_, _) async {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> enter(WidgetTester t, String text) async {
    await t.enterText(find.byType(TextField).first, text);
    await t.pump(const Duration(milliseconds: 201));
    await t.pump();
  }

  Finder row(String id) => find.byKey(ValueKey('search-entity:channel:$id'));
  Finder showAll() =>
      find.byKey(const ValueKey('search-entity-show-all:channels'));
  Finder loadMore() => find.byKey(const Key('search-entity-load-more'));

  Future<void> answerFirstPage(WidgetTester t) async {
    workspace.core
        .lastWhere((r) => r.params['app'] == 'channels')
        .answer
        .complete(
          _page(
            'channels',
            [for (var i = 1; i <= 6; i++) _hit('proj-$i')],
            total: 37,
            next: 'cursor-1',
          ),
        );
    workspace.core
        .lastWhere((r) => r.params['app'] == 'people')
        .answer
        .complete(_page('people', []));
    await t.pumpAndSettle();
  }

  testWidgets('a section shows the server total, Show all and Load more', (
    t,
  ) async {
    await mount(t);
    await enter(t, 'proj');
    // Before the server answers: the local rows under their section, with no
    // count yet (the total is the server's).
    expect(findSearchText('Channels'), findsOneWidget);
    expect(row('proj-1'), findsOneWidget);
    expect(find.text('2'), findsNothing);
    expect(showAll(), findsNothing);

    await answerFirstPage(t);
    expect(find.text('37'), findsOneWidget);
    expect(row('proj-5'), findsOneWidget);
    expect(row('proj-6'), findsNothing);
    expect(loadMore(), findsNothing);

    await t.tap(showAll());
    await t.pumpAndSettle();
    expect(row('proj-6'), findsOneWidget);
    await t.tap(loadMore());
    await t.pump();
    expect(workspace.core.last.params, {
      'q': 'proj',
      'app': 'channels',
      'cursor': 'cursor-1',
      'limit': 50,
    });
    workspace.core.last.answer.complete(
      _page('channels', [_hit('proj-6'), _hit('proj-7')], total: 37),
    );
    await t.pumpAndSettle();
    // The next page is appended once; no next cursor ends Load more.
    expect(row('proj-7'), findsOneWidget);
    expect(row('proj-6'), findsOneWidget);
    expect(loadMore(), findsNothing);

    await t.tap(showAll());
    await t.pumpAndSettle();
    expect(row('proj-6'), findsNothing);
  });

  testWidgets('a failed page keeps the rows and offers Retry in its place', (
    t,
  ) async {
    await mount(t);
    await enter(t, 'proj');
    await answerFirstPage(t);
    await t.tap(showAll());
    await t.pumpAndSettle();
    await t.tap(loadMore());
    await t.pump();
    workspace.core.last.answer.completeError(
      const RaftApiException('Boom', status: 500),
    );
    await t.pumpAndSettle();
    expect(find.text('Could not load more results.'), findsOneWidget);
    expect(loadMore(), findsNothing);
    expect(row('proj-6'), findsOneWidget);
    await t.tap(find.byKey(const Key('search-entity-load-more-retry')));
    await t.pump();
    expect(workspace.core.last.params['cursor'], 'cursor-1');
    workspace.core.last.answer.complete(
      _page('channels', [_hit('proj-8')], total: 37, next: 'cursor-2'),
    );
    await t.pumpAndSettle();
    expect(find.text('Could not load more results.'), findsNothing);
    expect(row('proj-8'), findsOneWidget);
    expect(loadMore(), findsOneWidget);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('an expanded section fits 360x800 at text scale $scale', (
      t,
    ) async {
      await mount(t, size: const Size(360, 800), textScale: scale);
      await enter(t, 'proj');
      await answerFirstPage(t);
      expect(t.takeException(), isNull);
      final list = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      Future<void> tapInView(Finder target) async {
        await t.scrollUntilVisible(target, 100, scrollable: list);
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
      }

      await tapInView(showAll());
      await t.pumpAndSettle();
      await tapInView(loadMore());
      await t.pump();
      workspace.core.last.answer.completeError(
        const RaftApiException('Boom', status: 500),
      );
      await t.pumpAndSettle();
      final retry = find.byKey(const Key('search-entity-load-more-retry'));
      await t.scrollUntilVisible(retry, 100, scrollable: list);
      await t.ensureVisible(retry);
      await t.pumpAndSettle();
      expect(retry.hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the overlay draws the same three sections', (t) async {
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    QuickSwitcherData read() => QuickSwitcherData(
      catalog: catalog(),
      visited: const [],
      agents: const [],
      members: const [],
      origin: 'https://public-fixture.invalid',
    );
    final changes = ValueNotifier(0);
    addTearDown(changes.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Material(
            type: MaterialType.transparency,
            child: QuickSwitcher(
              listenable: changes,
              data: read,
              onClose: () {},
              onOpenEntity: (_, _) {},
              onOpenMessage: (_, _) {},
              onSearchAll: (_) {},
            ),
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField).first, 'de');
    await t.pump(const Duration(milliseconds: 250));
    await t.pump();
    final channels = find.byKey(
      const ValueKey('quick-switcher-section:channels'),
    );
    final computers = find.byKey(
      const ValueKey('quick-switcher-section:computers'),
    );
    expect(channels, findsOneWidget);
    expect(computers, findsOneWidget);
    expect(
      find.descendant(
        of: channels,
        matching: find.byKey(const ValueKey('quick-switcher-channel:c-design')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: computers,
        matching: find.byKey(const ValueKey('quick-switcher-computer:m1')),
      ),
      findsOneWidget,
    );
    expect(t.getTopLeft(channels).dy, lessThan(t.getTopLeft(computers).dy));
  });
}
