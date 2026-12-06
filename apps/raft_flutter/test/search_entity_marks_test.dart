import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/quick_switcher.dart';
import 'package:raft_flutter/features/resource_search.dart';
import 'package:raft_flutter/features/search_core_groups.dart';
import 'package:raft_ui/raft_ui.dart';

import 'quick_switcher_test.dart' show catalog;
import 'support/search_text.dart';

// Web 1.45 EntityResultRow: one mark at most (Archived, else External /
// Guest / Agent), "Not joined · description" for a public channel the reader
// hasn't joined, and a person's avatar as core's search sent it.

SearchEntity _channel(
  String id, {
  SearchEntityStatus? status,
  String? description,
  String type = 'channel',
}) => SearchEntity('channel', id, id, 'Channel', {
  'id': id,
  'name': id,
  'type': type,
  'description': ?description,
}, status: status);

final _entities = [
  _channel(
    'old-shared',
    status: const SearchEntityStatus(archived: true, external: true),
  ),
  _channel('shared', status: const SearchEntityStatus(external: true)),
  _channel('with-guests', status: const SearchEntityStatus(guest: true)),
  _channel(
    'lobby',
    description: 'Front door',
    status: const SearchEntityStatus(
      joined: false,
      canPost: false,
      requiredAction: 'join_channel',
    ),
  ),
  _channel('plain', status: const SearchEntityStatus()),
  const SearchEntity('agent', 'a1', 'Helper', '@helper', {'id': 'a1'}),
  const SearchEntity('user', 'u-guest', 'Visitor', 'visitor', {
    'userId': 'u-guest',
  }, status: SearchEntityStatus(guest: true)),
  const SearchEntity(
    'user',
    'u-bob',
    'Bob',
    'bob',
    {'userId': 'u-bob'},
    status: SearchEntityStatus(),
    avatarUrl: '/api/avatars/users/abc123.webp',
  ),
  const SearchEntity('computer', 'm1', 'Box', 'box.local', {'id': 'm1'}),
];

Widget _page({double textScale = 1}) => MaterialApp(
  theme: raftTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(
    body: ResourceSearchResults(
      query: 'o',
      rows: const [],
      entitySections: searchEntitySections(
        composeSearchEntityGroups(
          query: 'o',
          local: _entities,
          channels: const CoreGroupIdle(),
          people: const CoreGroupIdle(),
        ),
        expanded: (_) => true,
      ),
      origin: 'https://fixture.invalid',
      plan: 'pro',
      now: DateTime.utc(2026, 12, 6),
      selectedKey: null,
      onMessage: (_) {},
      onEntity: (_) {},
      hasMore: false,
      onMore: () {},
      members: const [
        {
          'userId': 'u-bob',
          'name': 'bob',
          'avatarUrl': '/api/avatars/users/ddd000.webp',
        },
      ],
    ),
  ),
);

Finder _row(String key) => find.byKey(ValueKey('search-entity:$key'));

List<String> _marks(WidgetTester t, String key) => [
  for (final badge in t.widgetList<RaftBadge>(
    find.descendant(of: _row(key), matching: find.byType(RaftBadge)),
  ))
    badge.label,
];

void main() {
  testWidgets('a destination row shows one mark at most, as Web', (t) async {
    t.view.physicalSize = const Size(1200, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_page());
    await t.pump();

    expect(_marks(t, 'channel:old-shared'), ['Archived']);
    expect(_marks(t, 'channel:shared'), ['External']);
    expect(_marks(t, 'channel:with-guests'), ['External']);
    expect(_marks(t, 'channel:plain'), isEmpty);
    expect(_marks(t, 'agent:a1'), ['Agent']);
    expect(_marks(t, 'user:u-guest'), ['Guest']);
    expect(_marks(t, 'user:u-bob'), isEmpty);
    expect(_marks(t, 'computer:m1'), isEmpty);
    // The v1.24 kind badges are gone: the section says the kind.
    for (final kind in ['Channel', 'Computer', 'Human']) {
      expect(find.widgetWithText(RaftBadge, kind), findsNothing);
    }

    // External from the server's status draws the external channel icon.
    for (final key in ['channel:shared', 'channel:with-guests']) {
      expect(
        find.descendant(
          of: _row(key),
          matching: find.byType(RaftExternalChannelMark),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: _row('channel:plain'),
        matching: find.byType(RaftExternalChannelMark),
      ),
      findsNothing,
    );
  });

  testWidgets('a public channel the reader has not joined says so', (t) async {
    t.view.physicalSize = const Size(1200, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final semantics = t.ensureSemantics();
    await t.pumpWidget(_page());
    await t.pump();
    expect(
      find.descendant(
        of: _row('channel:lobby'),
        matching: findSearchText('Not joined · Front door'),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('#lobby, not joined')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('a person row draws the avatar core search sent', (t) async {
    t.view.physicalSize = const Size(1200, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_page());
    await t.pump();
    final content = t.widget<RaftAvatarContent>(
      find.descendant(
        of: _row('user:u-bob'),
        matching: find.byType(RaftAvatarContent),
      ),
    );
    expect(content.uploadedUrl, contains('abc123'));
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('destination rows fit a 360x800 phone at text scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_page(textScale: scale));
      await t.pump();
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(
        _row('computer:m1'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the overlay row draws the same marks', (t) async {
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
    Future<void> type(String text) async {
      await t.enterText(find.byType(TextField).first, text);
      await t.pump(const Duration(milliseconds: 250));
      await t.pump();
    }

    List<String> marks(String key) => [
      for (final badge in t.widgetList<RaftBadge>(
        find.descendant(
          of: find.byKey(ValueKey('quick-switcher-$key')),
          matching: find.byType(RaftBadge),
        ),
      ))
        badge.label,
    ];

    await type('ops');
    expect(marks('channel:c-ops'), isEmpty);
    await type('old');
    expect(marks('channel:c-old'), ['Archived']);
    await type('newbie');
    expect(marks('agent:a-new'), ['Agent']);
    await type('bob');
    expect(marks('user:u-bob'), isEmpty);
  });
}
