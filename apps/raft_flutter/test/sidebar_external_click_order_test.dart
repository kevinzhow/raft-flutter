import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'mounted_message_navigation_test.dart' show pageFixture, mountPage;

/// An external channel, as the External group lists it
/// (`sidebarExternalOnlyChannel`).
RaftChannel external(String id, String name, {String? lastMessageAt}) =>
    RaftChannel({
      'id': id,
      'name': name,
      'type': 'channel',
      'joined': true,
      'hasExternalRelation': true,
      'createdAt': '2026-01-01T00:00:00Z',
      'lastMessageAt': ?lastMessageAt,
    });

RaftChannel plain(String id, String name, {String? lastMessageAt}) =>
    RaftChannel({
      'id': id,
      'name': name,
      'type': 'channel',
      'joined': true,
      'createdAt': '2026-01-01T00:00:00Z',
      'lastMessageAt': ?lastMessageAt,
    });

RaftChannel dm(String id, String peer, {String? lastMessageAt}) => RaftChannel({
  'id': id,
  'name': peer,
  'type': 'dm',
  'peerType': 'user',
  'peerId': 'u-$id',
  'peerName': peer,
  'createdAt': '2026-01-01T00:00:00Z',
  'lastMessageAt': ?lastMessageAt,
});

/// Answers the page each of [ids] reads when it is opened, one message
/// stamped [history]. A channel whose row carries no `lastMessageAt`, or one
/// behind [history], gains a newer stamp the moment that page lands.
void routeHistory(
  MessageAdapter api,
  List<String> ids, {
  String history = '2026-11-30T00:00:00Z',
}) {
  for (final id in ids) {
    api.routes['GET /messages/channel/$id'] = (_) => {
      'messages': [
        {
          'id': 'm-$id',
          'channelId': id,
          'seq': '5',
          'senderId': 'bob',
          'content': 'hi',
          'createdAt': history,
        },
      ],
    };
    api.routes['POST /channels/$id/read'] = (_) => {};
  }
}

void main() {
  // Web `useSidebarItems` sorts each section by the `channelActivity` slice,
  // which holds the server's `lastMessageAt` and live message events only
  // (store/channelDomain.ts). Reading a conversation's history writes nothing
  // there, so opening a row never moves it. The Flutter sidebar read the local
  // message ledger instead, so every first open published a brand-new
  // activity stamp for that channel.
  group('opening a conversation leaves its section in order', () {
    for (final mode in ['manual', 'recent', 'az']) {
      testWidgets('External, $mode sort', (t) async {
        final (w, api) = await pageFixture(t);
        routeHistory(api, ['x1', 'x2', 'x3']);
        w.channels = [
          w.channel!,
          external('x1', 'alpha-ext'),
          external('x2', 'beta-ext'),
          external('x3', 'gamma-ext'),
        ];
        w.sidebarOrder = {'jointChannelSortMode': mode};
        await mountPage(t, w, false);
        final before = rowOrder(t, ['x1', 'x2', 'x3']);
        await t.tap(sidebarRow('x3'));
        await t.pumpAndSettle();
        expect(rowOrder(t, ['x1', 'x2', 'x3']), before);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }

    testWidgets('External, recent sort, row stamp behind the loaded tail', (
      t,
    ) async {
      final (w, api) = await pageFixture(t);
      routeHistory(api, ['x1', 'x2', 'x3']);
      // What the list read saw. The tail that lands on open is newer, as it is
      // for any channel that received a message the client never saw live.
      w.channels = [
        w.channel!,
        external('x1', 'alpha-ext', lastMessageAt: '2026-11-03T00:00:00Z'),
        external('x2', 'beta-ext', lastMessageAt: '2026-11-02T00:00:00Z'),
        external('x3', 'gamma-ext', lastMessageAt: '2026-11-01T00:00:00Z'),
      ];
      w.sidebarOrder = {'jointChannelSortMode': 'recent'};
      await mountPage(t, w, false);
      expect(rowOrder(t, ['x1', 'x2', 'x3']), ['x1', 'x2', 'x3']);
      await t.tap(sidebarRow('x3'));
      await t.pumpAndSettle();
      expect(rowOrder(t, ['x1', 'x2', 'x3']), ['x1', 'x2', 'x3']);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Channels, recent sort', (t) async {
      final (w, api) = await pageFixture(t);
      routeHistory(api, ['p1', 'p2', 'p3']);
      w.channels = [
        w.channel!,
        plain('p1', 'alpha'),
        plain('p2', 'beta'),
        plain('p3', 'gamma'),
      ];
      w.sidebarOrder = {'channelSortMode': 'recent'};
      await mountPage(t, w, false);
      final before = rowOrder(t, ['p1', 'p2', 'p3']);
      await t.tap(sidebarRow('p3'));
      await t.pumpAndSettle();
      expect(rowOrder(t, ['p1', 'p2', 'p3']), before);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Direct messages, recent sort', (t) async {
      final (w, api) = await pageFixture(t);
      routeHistory(api, ['d1', 'd2', 'd3']);
      w.dms = [dm('d1', 'Alice'), dm('d2', 'Bob'), dm('d3', 'Carol')];
      w.sidebarOrder = {'dmSortMode': 'recent'};
      await mountPage(t, w, false);
      final before = rowOrder(t, ['d1', 'd2', 'd3']);
      await t.tap(sidebarRow('d3'));
      await t.pumpAndSettle();
      expect(rowOrder(t, ['d1', 'd2', 'd3']), before);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  });

  // A live message still moves its row: sidebar_activity_mounted_test.dart.
}

Finder sidebarRow(String id) => find.byKey(ValueKey('sidebar-channel-$id'));

/// [ids] top to bottom in the mounted sidebar.
List<String> rowOrder(WidgetTester t, List<String> ids) {
  final rows = [for (final id in ids) (id, t.getTopLeft(sidebarRow(id)).dy)]
    ..sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final row in rows) row.$1];
}
