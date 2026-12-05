// The idle-push rule for the Members and Computers columns (#396): the reader
// has scrolled down the directory and touches nothing. Someone else creates an
// agent, a person joins, or a computer is attached, and the server's order
// lists it above the reader. That is allowed; the rows under the reader's eyes
// moving is not. A reader at the top is watching the first rows, so what lands
// there shows as usual.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/desktop_directory_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/live_frame_stability.dart';

class _DirectoryClient extends RaftClient {
  _DirectoryClient()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'self'});
    selectServer('s');
  }
  final stream = StreamController<RaftEvent>.broadcast(sync: true);

  /// Agents `b10`..`b69`, so a new agent named `a…` sorts above them all.
  final agents = [
    for (var i = 10; i < 70; i++) {'id': 'b$i', 'name': 'Bot $i'},
  ];

  /// Four people: one full band of tiles at 1040px wide.
  final members = [
    for (var i = 10; i < 14; i++) {'userId': 'h$i', 'name': 'Person $i'},
  ];

  /// The viewer's own computers first, then the others in server order.
  final machines = [
    for (var i = 10; i < 50; i++) {'id': 'm$i', 'name': 'Computer $i'},
  ];
  @override
  Stream<RaftEvent> get events => stream.stream;
  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    if (path == '/agents') return [...agents];
    if (path.endsWith('/members')) return [...members];
    if (path.endsWith('/machines')) return [...machines];
    return [];
  }
}

bool _isRow(String key) =>
    RegExp(r'^desktop-directory-(agent|human|computer)-\w+$').hasMatch(key);

Finder get _column => find.byType(DesktopDirectoryView);

ScrollPosition _position(WidgetTester t) => t
    .state<ScrollableState>(
      find
          .descendant(
            of: _column,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            ),
          )
          .last,
    )
    .position;

ListSurface _surface(WidgetTester t) => ListSurface(
  position: () => _position(t),
  rows: () => paintedRows(t, of: _column, where: _isRow),
);

/// The directory column at [size], phone-style ([mobile]) or the desktop
/// page, or the Computers column ([computers]).
Future<_DirectoryClient> _mount(
  WidgetTester t, {
  required Size size,
  bool mobile = false,
  bool computers = false,
}) async {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(t.view.reset);
  final client = _DirectoryClient();
  final w = WorkspaceController(client)
    ..server = RaftRecord({'id': 's', 'role': 'owner'});
  addTearDown(() async {
    await t.pumpWidget(const SizedBox());
    w.dispose();
    await client.stream.close();
    await client.dispose();
  });
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: DesktopDirectoryView(
          controller: w,
          onSelected: (_) {},
          mobileRoot: mobile,
          computers: computers,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return client;
}

/// Scrolls down to [offset] and checks the reader rests on rows below the
/// first one, [first].
Future<void> _rest(WidgetTester t, double offset, String first) async {
  _position(t).jumpTo(offset);
  await t.pumpAndSettle();
  final resting = _surface(t).rows();
  expect(
    resting.length,
    greaterThan(2),
    reason: 'the reader must be resting on rows',
  );
  expect(
    resting.keys.contains(first),
    false,
    reason: 'the reader must have scrolled past the first row',
  );
}

/// Lands [push] while the reader rests, and checks their rows and the
/// elements of the rows that did not change.
Future<void> _land(
  WidgetTester t,
  String label,
  FutureOr<void> Function() push,
) async {
  final held = _surface(t).rows().keys.last;
  final element = t.element(find.byKey(ValueKey(held)));
  final position = _position(t);
  final watch = LiveFrameWatch(t, _surface(t));
  await watch.land(label, Pinning.rows, push);
  watch.expectSteady();
  expect(
    identical(_position(t), position),
    true,
    reason: 'the list keeps its scroll position, not a new one',
  );
  expect(
    identical(t.element(find.byKey(ValueKey(held))), element),
    true,
    reason: 'a row that did not change keeps its element',
  );
}

void _agentCreated(_DirectoryClient client) {
  final agent = {'id': 'a1', 'name': 'Aardvark'};
  client.agents.add(agent);
  client.stream.add(RaftEvent('agent:created', {'agent': agent}));
}

/// [count] agents created by someone else, every one listed above the
/// reader's agents (`Aardvark …` sorts before `Bot …`).
void _agentsCreated(_DirectoryClient client, int count) {
  for (var i = 0; i < count; i++) {
    final agent = {'id': 'a$i', 'name': 'Aardvark $i'};
    client.agents.add(agent);
    client.stream.add(RaftEvent('agent:created', {'agent': agent}));
  }
}

/// The card a reader of the cards grid reads from: the first card of the
/// topmost row of cards wholly in view.
String _firstCard(WidgetTester t) {
  final view = _surface(t).position().viewportDimension;
  final rows = _surface(t).rows().entries.where(
    (row) => row.value.top >= 0 && row.value.top + row.value.height <= view,
  );
  final top = rows.map((row) => row.value.top).reduce((a, b) => a < b ? a : b);
  return (rows
          .where((row) => row.value.top == top)
          .map((row) => row.key)
          .toList()
        ..sort())
      .first;
}

void main() {
  testWidgets('phone list: an agent created above a resting reader keeps '
      'their rows in place', (t) async {
    final client = await _mount(t, size: const Size(390, 760), mobile: true);
    await _rest(t, 900, 'desktop-directory-agent-b10');
    await _land(
      t,
      'someone creates an agent listed first',
      () => _agentCreated(client),
    );
  });

  testWidgets('desktop agents table: an agent created above a resting reader '
      'keeps their rows in place', (t) async {
    final client = await _mount(t, size: const Size(1040, 760));
    await t.tap(find.byKey(const ValueKey('members-tab-agent')));
    await t.pumpAndSettle();
    await _rest(t, 900, 'desktop-directory-agent-b10');
    await _land(
      t,
      'someone creates an agent listed first',
      () => _agentCreated(client),
    );
  });

  testWidgets('desktop cards: a person joining above a resting reader keeps '
      'their rows in place', (t) async {
    final client = await _mount(t, size: const Size(1040, 760));
    await _rest(t, 900, 'desktop-directory-agent-b10');
    await _land(t, 'a person joins and takes a new band of tiles', () {
      client.members.add({'userId': 'h1', 'name': 'Aaron'});
      client.stream.add(
        RaftEvent('server:member-added', {'serverId': 's', 'userId': 'h1'}),
      );
    });
  });

  // In the same group as the reader. With one card per row the cards are a
  // list, and with a whole row of new cards every card moves down exactly one
  // row: either way every card can keep its painted place.
  for (final (width, columns, count) in [(480.0, 1, 1), (1040.0, 4, 4)]) {
    testWidgets('desktop cards, $columns per row: $count agents created above '
        'a resting reader in the Agents section keep their cards in place', (
      t,
    ) async {
      final client = await _mount(t, size: Size(width, 760));
      await _rest(t, 600, 'desktop-directory-agent-b10');
      await _land(
        t,
        '$count agents created and listed first in Agents',
        () => _agentsCreated(client, count),
      );
    });
  }

  // Fewer new cards than a row holds reflow the grid: every card after them
  // moves one place on, and the last card of each row goes down to the next.
  // A browser grid with scroll anchoring keeps the card the reader reads from
  // at its height and lets the cards beside it move sideways; so does this.
  // One new card keeps it in its row; five carry it on to the next row.
  for (final count in [1, 5]) {
    testWidgets('desktop cards, 4 per row: $count agents created above a '
        'resting reader keep the card they read from at its height', (t) async {
      final client = await _mount(t, size: const Size(1040, 760));
      await _rest(t, 600, 'desktop-directory-agent-b10');
      final first = _firstCard(t);
      final watch = LiveFrameWatch(
        t,
        ListSurface(
          position: () => _position(t),
          rows: () => {
            for (final row in _surface(t).rows().entries)
              if (row.key == first) row.key: row.value,
          },
        ),
      );
      await watch.land(
        '$count agents created and listed first in Agents',
        Pinning.rows,
        () => _agentsCreated(client, count),
      );
      watch.expectSteady();
    });
  }

  testWidgets('computers: a computer attached above a resting reader keeps '
      'their rows in place', (t) async {
    final client = await _mount(t, size: const Size(320, 760), computers: true);
    await _rest(t, 900, 'desktop-directory-computer-m10');
    await _land(t, 'the reader attaches a computer, listed first', () {
      client.machines.add({'id': 'm1', 'name': 'Mine', 'ownerUserId': 'self'});
      client.stream.add(RaftEvent('machine:created', {'machineId': 'm1'}));
    });
  });

  // The other side of the rule: a reader at the top is watching the first
  // rows, so what lands there is theirs to see.
  testWidgets('phone list: a person joining while the reader is at the top is '
      'shown to them', (t) async {
    final client = await _mount(t, size: const Size(390, 760), mobile: true);
    expect(_position(t).pixels, _position(t).minScrollExtent);
    client.members.add({'userId': 'h1', 'name': 'Aaron'});
    client.stream.add(
      RaftEvent('server:member-added', {'serverId': 's', 'userId': 'h1'}),
    );
    // The directory rereads the members after a short debounce.
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(_position(t).pixels, _position(t).minScrollExtent);
    final rows = _surface(t).rows();
    final arrived = rows['desktop-directory-human-h1'];
    expect(arrived, isNotNull, reason: 'the new person is in view');
    expect(
      rows.values.every((row) => row.top >= arrived!.top),
      true,
      reason: 'the new person is the first row the reader sees',
    );
  });
}
