// Official Web v1.45 Guest cases (#triage:#551):
//   screens.guest.rail.channel(.dark)
//   screens.guest.rail.saved(.dark)
//   screens.guest.saved.empty
//   screens.guest.phone.server-tab
//   screens.guest.phone.saved(.empty)
//
// React (packages/web/visual-testing/GuestSavedCases.tsx) mounts the real
// MainLayout as a Guest of the fixture server, bound to its one channel
// (channel-home), at the channel or at /saved, primed by
// primeNavigationVisualStores (VisualTestingCases.tsx): the Visual Server and
// Android Lab, channel-home with 24 unread. The playwright stubs
// (packages/visual-testing/tests/react-provider.spec.ts, `guestCase`) answer
// /api/channels with the bound channel, no DMs, and /api/channels/saved with
// savedMessagesFixture.json, or nothing for the `.empty` cases. No message
// loads are served, so the channel is empty.
//
// Flutter mounts the real WorkspaceView on the same shell at the same
// location, with a fixture client answering the same routes from the same
// fixture files. The whole viewport is the capture.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' show addTearDown, find;
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/workspace_history_controls.dart'
    show restoreAcceptedConversation;
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_services_fixture.dart';
import '../../support/server_tab.dart';
import '../parity_harness.dart';
import 'screens/screen_fixture.dart';

/// GuestSavedCases.tsx GUEST_BOUND_CHANNEL_ID.
const _boundChannelId = 'channel-home';

bool _onSaved(ParityContext ctx) => ctx.id.contains('.saved');

bool _empty(ParityContext ctx) => ctx.id.endsWith('.empty');

bool _phone(ParityContext ctx) => ctx.id.startsWith('screens.guest.phone.');

WorkspaceController _workspace(ParityContext ctx) {
  SharedPreferences.setMockInitialValues({});
  // The React provider pins its clock to the fixture instant.
  final now = DateTime.fromMillisecondsSinceEpoch(
    (ctx.fixtureData['locale']['nowEpochMillis'] as num).toInt(),
  );
  sourceTimeNow = () => now;
  addTearDown(() => sourceTimeNow = DateTime.now);
  final fx = ctx.fixtureData;
  final wire = ScreenWire(fx);
  final serverId = fx['server']['id'] as String;
  final slug = fx['server']['slug'] as String;
  // primeNavigationVisualStores: the fixture server and Android Lab;
  // GuestSavedCases.tsx prime makes the fixture server's role guest.
  final guestServer = {...wire.server(), 'role': 'guest'};
  final altServer = {
    ...wire.server(),
    'id': 'visual-alt-server',
    'name': 'Android Lab',
    'slug': 'android-lab',
  };
  // react-provider.spec.ts `guestCase` /api/channels: the bound channel.
  final channel = {
    'id': _boundChannelId,
    'serverId': serverId,
    'name': '首页专修',
    'description': 'Home shell, server badge, and bottom dock polish',
    'type': 'channel',
    'createdAt': fx['times']['entityCreatedAtIso'],
    'joined': true,
  };
  final saved = Map<String, dynamic>.from(
    ctx.fixtures['savedMessagesFixture'] as Map,
  );
  final savedAnswer = _empty(ctx)
      ? {...saved, 'saved': const <Object>[], 'hasMore': false, 'total': 0}
      : saved;
  final client = ScreenFixtureClient(
    (method, path, query) {
      if (method != 'GET') return wire.common(method, path, query);
      if (path == '/servers/$serverId') return guestServer;
      return switch (path) {
        '/servers' => [guestServer],
        '/channels' => [channel],
        '/channels/dm' => const <Object>[],
        '/channels/$_boundChannelId' => channel,
        '/channels/saved' =>
          // The next page past the fixture window is empty, as the spec's.
          (query?['offset'] as num? ?? 0) > 0
              ? {...saved, 'saved': const <Object>[], 'hasMore': false}
              : savedAnswer,
        '/channels/saved/count' => {'count': savedAnswer['total']},
        // The spec's catch-all answers the message load with no `messages`
        // field; the React capture shows the empty channel ("No messages
        // yet"), not a loading row, so it is an empty first page here too.
        '/messages/channel/$_boundChannelId' => {
          'messages': const <Object>[],
          'historyLimited': false,
          'threadSummaries': const <String, Object>{},
        },
        '/tasks/channel/$_boundChannelId' => {'tasks': const <Object>[]},
        _ => wire.common(method, path, query),
      };
    },
    user: wire.me(),
    server: serverId,
  );
  final w = WorkspaceController(client, mobileNavigation: _phone(ctx))
    ..servers = [RaftRecord(guestServer), RaftRecord(altServer)]
    ..server = RaftRecord(guestServer)
    ..channels = [RaftChannel(channel)]
    ..dms = const []
    ..loading = false;
  w.messageDomain.ledger.switchServer(serverId);
  // primeNavigationVisualStores unreadCounts: channel-home 24 (the open
  // channel is read, as opening it makes it).
  if (_onSaved(ctx)) {
    w.conversationReads.unread = {_boundChannelId: 24};
  }
  w.bindNavigation();
  // A phone Guest's Home is its channel, under the tab bar (guestShell.ts
  // isGuestHomePath): the server tab case opens from there.
  final location = _onSaved(ctx)
      ? '/s/$slug/saved'
      : '/s/$slug/channel/$_boundChannelId';
  w.navigation.navigate(
    RaftLocation.parse(location),
    kind: RaftNavigationKind.replace,
  );
  return w;
}

final ParityCase _guestSaved = ParityCase(
  widgets: const [
    'raft_flutter:WorkspaceView',
    'raft_flutter:MobileServerTab',
    'raft_ui:RaftRail',
  ],
  notes:
      'GuestSavedCases.tsx: the real WorkspaceView as a Guest of the fixture '
      'server bound to channel-home, at the channel or at /saved, with '
      'savedMessagesFixture.json rows (none for `.empty`); '
      '`phone.server-tab` opens the server tab popover.',
  settle: const Duration(milliseconds: 1200),
  interact: (t, ctx) async {
    final w = t.widget<WorkspaceView>(find.byType(WorkspaceView)).controller;
    // The case location arrived without a click, like a link.
    restoreAcceptedConversation(w, w.location, routeChanged: true);
    await t.pump(const Duration(milliseconds: 300));
    if (ctx.id == 'screens.guest.phone.server-tab') {
      await openServerPopover(t);
      // The case waits 400ms after the click.
      await t.pump(const Duration(milliseconds: 400));
    }
  },
  build: (ctx) => ScreenWorkspaceHost(
    create: () => _workspace(ctx),
    builder: (context, w) => withAppServices(
      WorkspaceView(
        controller: w,
        appearance: RaftAppearance(
          mode: ctx.dark ? ThemeMode.dark : ThemeMode.light,
        ),
        onAppearance: (_) async {},
        onLogout: () async {},
        // The app passes the server chooser; it leaves the popover's
        // Switch or create server enabled, as Web's.
        onChooseServer: () {},
      ),
    ),
  ),
);

final Map<String, ParityCase> officialGuestSavedCases = {
  for (final id in const [
    'screens.guest.phone.saved',
    'screens.guest.phone.saved.empty',
    'screens.guest.phone.server-tab',
    'screens.guest.rail.channel',
    'screens.guest.rail.channel.dark',
    'screens.guest.rail.saved',
    'screens.guest.rail.saved.dark',
    'screens.guest.saved.empty',
  ])
    id: _guestSaved,
};
