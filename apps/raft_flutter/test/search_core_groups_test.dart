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

// Web 1.45 useCoreSearchGroups: channels and people come from
// `GET /search?app=channels|people`, one request per group after the
// debounce; the local rows paint first and each group's answer replaces them.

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
      RaftChannel({
        'id': 'alpha-local',
        'name': 'alpha-local',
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

Map<String, Object?> _channel(String id, {String? description}) => {
  'id': id,
  'name': id,
  'description': description,
  'type': 'channel',
  'archived': false,
  'joined': true,
  'external': false,
  'guest': false,
  'canPost': true,
  'requiredAction': null,
};

Map<String, Object?> _person(String id, String name) => {
  'kind': 'human',
  'id': id,
  'name': name,
  'displayName': null,
  'avatarUrl': null,
  'role': 'member',
  'guest': false,
  'dmChannelId': null,
  'canPost': false,
  'requiredAction': 'create_dm',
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
    Size size = const Size(1200, 900),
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

  List<Map<String, dynamic>> asked() => [
    for (final request in workspace.core) request.params,
  ];

  _Request request(String app, String q) => workspace.core.lastWhere(
    (r) => r.params['app'] == app && r.params['q'] == q,
  );

  Finder row(String key) => find.byKey(ValueKey('search-entity:$key'));

  testWidgets('the server decides which channels and people a query finds', (
    t,
  ) async {
    await mount(t);
    await enter(t, 'alpha');
    expect(asked(), [
      {'q': 'alpha', 'app': 'channels'},
      {'q': 'alpha', 'app': 'people'},
    ]);
    // The local rows paint first.
    expect(row('channel:alpha-local'), findsOneWidget);
    expect(findSearchText('Searching…'), findsWidgets);

    request('channels', 'alpha').answer.complete(
      _page('channels', [_channel('alpha-server'), _channel('alpha-local')]),
    );
    request(
      'people',
      'alpha',
    ).answer.complete(_page('people', [_person('u-zed', 'alphazed')]));
    await t.pumpAndSettle();
    expect(row('channel:alpha-server'), findsOneWidget);
    expect(row('user:u-zed'), findsOneWidget);
    // The server's order, not the local ranking.
    expect(
      t.getTopLeft(row('channel:alpha-server')).dy,
      lessThan(t.getTopLeft(row('channel:alpha-local')).dy),
    );
    expect(find.byKey(const Key('search-entity-incomplete')), findsNothing);

    // `#` asks channels only, `@` people only.
    workspace.core.clear();
    await enter(t, '#alpha');
    expect(asked().map((p) => p['app']), ['channels']);
    workspace.core.clear();
    await enter(t, '@alpha');
    expect(asked().map((p) => p['app']), ['people']);
  });

  testWidgets('a new query drops the older answers', (t) async {
    await mount(t);
    await enter(t, 'old');
    await enter(t, 'new');
    request(
      'channels',
      'new',
    ).answer.complete(_page('channels', [_channel('new-server')]));
    request(
      'channels',
      'old',
    ).answer.complete(_page('channels', [_channel('old-server')]));
    await t.pumpAndSettle();
    expect(row('channel:new-server'), findsOneWidget);
    expect(row('channel:old-server'), findsNothing);
  });

  testWidgets('a failed group keeps its local rows and offers Retry', (
    t,
  ) async {
    await mount(t);
    await enter(t, 'alpha');
    request(
      'channels',
      'alpha',
    ).answer.completeError(const RaftApiException('Boom', status: 500));
    request('people', 'alpha').answer.complete(_page('people', []));
    await t.pumpAndSettle();
    expect(row('channel:alpha-local'), findsOneWidget);
    expect(
      findSearchText(
        "Couldn't search all channels and people, so only those already loaded are shown.",
      ),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('search-entity-incomplete-retry')));
    await t.pump();
    expect(findSearchText('Searching…'), findsWidgets);
    expect(workspace.core.last.params, {'q': 'alpha', 'app': 'channels'});
    workspace.core.last.answer.complete(
      _page('channels', [_channel('alpha-server')]),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('search-entity-incomplete')), findsNothing);
    expect(row('channel:alpha-server'), findsOneWidget);
    expect(row('channel:alpha-local'), findsNothing);
  });

  testWidgets('offline says so instead of Retry', (t) async {
    await mount(t);
    await enter(t, 'alpha');
    request('channels', 'alpha').answer.completeError(
      const RaftApiException('Cannot connect to the Raft server.'),
    );
    request('people', 'alpha').answer.completeError(
      const RaftApiException('Cannot connect to the Raft server.'),
    );
    await t.pumpAndSettle();
    expect(
      findSearchText(
        "You're offline, so only channels and people already loaded are shown.",
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('search-entity-incomplete-retry')),
      findsNothing,
    );
    expect(row('channel:alpha-local'), findsOneWidget);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the failed note fits a 360x800 phone at text scale $scale', (
      t,
    ) async {
      await mount(t, size: const Size(360, 800), textScale: scale);
      await enter(t, 'alpha');
      request(
        'channels',
        'alpha',
      ).answer.completeError(const RaftApiException('Boom', status: 500));
      request(
        'people',
        'alpha',
      ).answer.completeError(const RaftApiException('Boom', status: 500));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('search-entity-incomplete')), findsOneWidget);
      await t.scrollUntilVisible(
        row('channel:alpha-local'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the overlay asks core search too', (t) async {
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
              appSearchWorkspace: workspace,
            ),
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField).first, 'design');
    await t.pump(const Duration(milliseconds: 250));
    expect(
      find.byKey(const ValueKey('quick-switcher-channel:c-design')),
      findsOneWidget,
    );
    request(
      'channels',
      'design',
    ).answer.complete(_page('channels', [_channel('design-server')]));
    request('people', 'design').answer.complete(_page('people', []));
    await t.pump();
    expect(
      find.byKey(const ValueKey('quick-switcher-channel:design-server')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('quick-switcher-channel:c-design')),
      findsNothing,
    );
  });
}
