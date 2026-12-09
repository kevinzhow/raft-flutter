import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/channel_settings.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture;

Map<String, dynamic> jointChannel({bool federate = true}) => {
  'id': 'c1',
  'serverId': 's1',
  'name': 'partners',
  'type': 'joint',
  'joined': true,
  'channelCapabilities': {
    'editChannelMetadata': true,
    'archiveChannels': true,
    'deleteChannels': true,
    'federateChannels': federate,
    'addChannelMembers': true,
  },
  'jointServers': [
    {
      'serverId': 's1',
      'serverName': 'Visual Server',
      'serverSlug': 'visual',
      'status': 'active',
      'isCurrentServer': true,
      'role': 'host',
      'plan': 'free',
    },
    {
      'serverId': 's2',
      'serverName': 'Acme Partners',
      'serverSlug': 'acme-partners',
      'status': 'active',
      'plan': 'paid',
    },
    {
      'serverId': 's3',
      'serverName': 'Globex',
      'serverSlug': 'globex',
      'status': 'pending',
      'plan': 'free',
    },
  ],
  'jointPendingInvites': [
    {'id': 'i1', 'fromServerId': 's1', 'serverSlug': 'globex'},
  ],
};

void main() {
  Finder key(String value) => find.byKey(ValueKey(value));
  Future<(WorkspaceController, dynamic)> mount(
    WidgetTester t,
    Map<String, dynamic> row, {
    String role = 'owner',
    List<RaftRecord> servers = const [],
    TargetPlatform? platform,
    Size size = const Size(1280, 2600),
  }) async {
    final (w, api) = (await t.runAsync(() => fixture(role)))!;
    addTearDown(w.dispose);
    w.client.user = RaftRecord({
      'id': 'alice',
      'name': 'alice',
      'email': 'Alice@Example.com',
    });
    w.servers = servers;
    w.server = RaftRecord({
      'id': 's1',
      'slug': 'visual',
      'name': 'Visual Server',
      'role': role,
    });
    final channel = RaftChannel(row);
    w.channels = [channel];
    api.routes['GET /channels/c1'] = (_) => row;
    api.routes['GET /channels/c1/members'] = (_) => {
      'humans': [],
      'agents': [],
    };
    api.routes['GET /servers/s1/sidebar-order'] = (_) => {'pinned': []};
    api.routes['GET /channels/c1/message-display-settings'] = (_) => {
      'collapseLongMessages': true,
    };
    api.routes['GET /channels/c1/notification-settings'] = (_) => {
      'activityMuted': false,
    };
    api.routes['POST /feature-flags/evaluate'] = (_) => {'evaluations': []};
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: platform == null
            ? raftTheme()
            : raftTheme().copyWith(platform: platform),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: const ValueKey('host-open'),
              onPressed: () => ChannelSettings.show(
                context,
                controller: w,
                channel: channel,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(key('host-open'));
    await t.pumpAndSettle();
    return (w, api);
  }

  Iterable<String> calls(dynamic api, String method) => [
    for (final c in api.calls as List)
      if (c.method == method) '${c.method} ${c.path}',
  ];

  testWidgets('joint settings keeps connections without retired invitations', (
    t,
  ) async {
    final (_, api) = await mount(
      t,
      {...jointChannel(), 'jointRole': 'host'},
      servers: [
        RaftRecord({
          'id': 's4',
          'name': 'Studio',
          'slug': 'studio',
          'role': 'admin',
        }),
      ],
    );
    expect(find.text('Connected servers'), findsOneWidget);
    expect(find.text('Globex'), findsOneWidget);
    expect(find.text('pending'), findsOneWidget);
    expect(key('channel-settings-joint-invite-form'), findsNothing);
    expect(key('channel-settings-joint-resend'), findsNothing);
    expect(find.text('Disconnect channel'), findsNothing);

    final disconnect = key('joint-disconnect-s2');
    expect(disconnect, findsOneWidget);
    expect(key('joint-disconnect-s3'), findsNothing);
    api.routes['POST /channels/c1/joint-servers/s2/disconnect'] = (_) => {
      'ok': true,
    };
    await t.tap(disconnect);
    await t.pumpAndSettle();
    expect(find.text('Disconnect Acme Partners?'), findsOneWidget);
    await t.tap(key('channel-settings-joint-server-disconnect-confirm'));
    await t.pumpAndSettle();
    expect(
      calls(api, 'POST'),
      contains('POST /channels/c1/joint-servers/s2/disconnect'),
    );

    await t.tap(key('channel-settings-joint-servers-menu'));
    await t.pumpAndSettle();
    expect(find.text('Connect your servers'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('lists the host and pending servers with their current badges', (
    t,
  ) async {
    await mount(t, jointChannel());
    expect(find.text('Acme Partners'), findsOneWidget);
    expect(find.text('Globex'), findsOneWidget);
    expect(find.textContaining('This server'), findsOneWidget);
    for (final slug in ['visual', 'acme-partners', 'globex']) {
      expect(key('channel-settings-joint-server-row:$slug'), findsOneWidget);
    }
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Paid'), findsNothing);
    expect(find.text('Free'), findsNothing);
    expect(find.text('active'), findsNothing);
    expect(find.text('pending'), findsOneWidget);
  });

  testWidgets('a joint channel offers Disconnect, never Delete', (t) async {
    final (_, api) = await mount(t, jointChannel());
    expect(find.text('Delete channel'), findsNothing);
    final action = key('channel-settings-delete-action');
    expect(action, findsOneWidget);
    expect(find.text('Disconnect channel'), findsOneWidget);
    await t.ensureVisible(action);
    await t.tap(action);
    await t.pumpAndSettle();
    expect(key('channel-settings-confirm-dialog'), findsOneWidget);
    expect(find.text("Disconnect external channel?"), findsOneWidget);
    expect(
      find.text(
        'Your members and agents will leave #partners, and it will be removed from this server. The other servers keep the channel and its history.',
      ),
      findsOneWidget,
    );
    api.routes['POST /channels/c1/disconnect'] = (_) => {'ok': true};
    api.routes['GET /channels'] = (_) => [];
    await t.tap(
      find.descendant(
        of: key('channel-settings-confirm-dialog'),
        matching: find.text('Disconnect'),
      ),
    );
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(calls(api, 'POST'), contains('POST /channels/c1/disconnect'));
    expect(calls(api, 'DELETE'), isEmpty);
    expect(find.byType(RaftOverflowSheet), findsNothing);
  });

  testWidgets('a regular channel keeps Delete Channel', (t) async {
    await mount(t, {...jointChannel(), 'type': 'channel', 'jointServers': []});
    expect(find.text('Delete channel'), findsOneWidget);
    expect(find.text('Disconnect channel'), findsNothing);
    expect(key('channel-settings-joint-section'), findsNothing);
  });

  testWidgets('a joint channel requires projected management grants', (
    t,
  ) async {
    final row = {...jointChannel(), 'jointRole': 'host'}
      ..remove('channelCapabilities');
    await mount(t, row);
    expect(find.text('Acme Partners'), findsOneWidget);
    expect(key('channel-settings-delete-action'), findsNothing);
    expect(key('channel-settings-archive-action'), findsNothing);
    expect(key('joint-disconnect-s2'), findsNothing);
  });

  testWidgets('federation denied by the channel keeps peer rows read-only', (
    t,
  ) async {
    await mount(t, {...jointChannel(federate: false), 'jointRole': 'host'});
    expect(find.text('Acme Partners'), findsOneWidget);
    expect(key('joint-disconnect-s2'), findsNothing);
  });

  testWidgets('a private channel opens the existing connection dialog', (
    t,
  ) async {
    await mount(
      t,
      {...jointChannel(), 'type': 'private', 'jointServers': []},
      servers: [
        RaftRecord({
          'id': 's4',
          'name': 'Studio',
          'slug': 'studio',
          'role': 'admin',
        }),
      ],
    );
    expect(find.text('Connected servers'), findsNothing);
    expect(find.text('Not connected'), findsOneWidget);
    await t.tap(key('channel-settings-other-servers-connect'));
    await t.pumpAndSettle();
    expect(find.text('Studio'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a pending conversion hides Connect until the receipt settles', (
    t,
  ) async {
    final private = {...jointChannel(), 'type': 'private', 'jointServers': []};
    final (w, api) = await mount(
      t,
      {
        ...private,
        'conversionState': {
          'status': 'pending',
          'command': {
            'id': 'start-command',
            'kind': 'start',
            'status': 'pending',
          },
        },
      },
      servers: [
        RaftRecord({
          'id': 's4',
          'name': 'Studio',
          'slug': 'studio',
          'role': 'admin',
        }),
      ],
    );
    final connect = key('channel-settings-other-servers-connect');
    expect(connect, findsNothing);
    api.routes['GET /channels/c1'] = (_) => private;
    await t.runAsync(() => w.refreshChannel('c1'));
    await t.pumpAndSettle();
    expect(connect, findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('open settings reflect current private channel eligibility', (
    t,
  ) async {
    final private = {...jointChannel(), 'type': 'private', 'jointServers': []};
    final (w, api) = await mount(
      t,
      private,
      servers: [
        RaftRecord({
          'id': 's4',
          'name': 'Studio',
          'slug': 'studio',
          'role': 'admin',
        }),
      ],
    );
    try {
      final connectButton = key('channel-settings-other-servers-connect');
      expect(connectButton, findsOneWidget);
      for (final unavailable in [
        {...private, 'type': 'channel'},
        {...private, 'archivedAt': '2026-12-10T00:00:00Z'},
        {...private, 'joined': false},
      ]) {
        api.routes['GET /channels/c1'] = (_) => unavailable;
        await t.runAsync(() => w.refreshChannel('c1'));
        await t.pumpAndSettle();
        expect(connectButton, findsNothing);

        api.routes['GET /channels/c1'] = (_) => private;
        await t.runAsync(() => w.refreshChannel('c1'));
        await t.pumpAndSettle();
        expect(connectButton, findsOneWidget);
      }
    } finally {
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('open settings pick current servers after a directory receipt', (
    t,
  ) async {
    final (w, api) = await mount(
      t,
      {...jointChannel(), 'type': 'private', 'jointServers': []},
      servers: [
        RaftRecord({
          'id': 's4',
          'name': 'Studio',
          'slug': 'studio',
          'role': 'admin',
        }),
      ],
    );
    try {
      final connect = key('channel-settings-other-servers-connect');
      expect(connect, findsOneWidget);

      api.routes['GET /servers'] = (_) => [
        w.server!.json,
        {
          'id': 's5',
          'name': 'Design Lab',
          'slug': 'design-lab',
          'role': 'owner',
        },
      ];
      expect(await t.runAsync(() => w.loadServerDirectory()), isTrue);
      await t.pumpAndSettle();
      await t.tap(connect);
      await t.pumpAndSettle();
      expect(find.text('Design Lab'), findsOneWidget);
      expect(find.text('Studio'), findsNothing);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();

      expect(connect, findsOneWidget);
      w.revokeServer('s5');
      await t.pumpAndSettle();
      expect(connect, findsNothing);
    } finally {
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a clean joint drawer closes straight from the scrim', (t) async {
    await mount(t, jointChannel());
    await t.tap(key('channel-overflow-scrim'));
    await t.pumpAndSettle();
    expect(find.byType(RaftOverflowSheet), findsNothing);
  });

  testWidgets(
    'disconnect action hides until row hover on desktop and stays visible on touch/phone',
    (t) async {
      bool disconnectVisible() => t
          .widget<Visibility>(
            find.ancestor(
              of: key('joint-disconnect-s2'),
              matching: find.byType(Visibility),
            ),
          )
          .visible;

      final (_, api) = await mount(
        t,
        {...jointChannel(), 'jointRole': 'host'},
        platform: TargetPlatform.linux,
        size: const Size(1280, 2600),
      );
      expect(disconnectVisible(), isFalse);
      final pointer = await t.createGesture(kind: PointerDeviceKind.mouse);
      await pointer.addPointer(location: Offset.zero);
      addTearDown(pointer.removePointer);
      await pointer.moveTo(
        t.getCenter(key('channel-settings-joint-server-row:acme-partners')),
      );
      await t.pumpAndSettle();
      expect(disconnectVisible(), isTrue);
      api.routes['POST /channels/c1/joint-servers/s2/disconnect'] = (_) => {
        'ok': true,
      };
      await t.tap(key('joint-disconnect-s2'));
      await t.pumpAndSettle();
      expect(find.text('Disconnect Acme Partners?'), findsOneWidget);
      await t.pumpWidget(const SizedBox());

      await mount(
        t,
        {...jointChannel(), 'jointRole': 'host'},
        platform: TargetPlatform.android,
        size: const Size(1280, 2600),
      );
      expect(disconnectVisible(), isTrue);
      await t.pumpWidget(const SizedBox());

      await mount(
        t,
        {...jointChannel(), 'jointRole': 'host'},
        platform: TargetPlatform.linux,
        size: const Size(390, 844),
      );
      expect(disconnectVisible(), isTrue);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'desktop unhovered disconnect button remains discoverable via semantics and keyboard Tab',
    (t) async {
      final semantics = t.ensureSemantics();
      try {
        Visibility disconnectVisibility() => t.widget<Visibility>(
          find.ancestor(
            of: key('joint-disconnect-s2'),
            matching: find.byType(Visibility),
          ),
        );

        await mount(
          t,
          {...jointChannel(), 'jointRole': 'host'},
          platform: TargetPlatform.linux,
          size: const Size(1280, 2600),
        );

        final initial = disconnectVisibility();
        expect(initial.visible, isFalse);
        expect(initial.maintainSemantics, isTrue);
        expect(initial.maintainFocusability, isTrue);
        expect(find.bySemanticsLabel('Disconnect server'), findsOneWidget);

        // Focus the preceding Connected servers info button, then Tab into the row.
        final infoNode = Focus.of(
          t.element(
            find
                .descendant(
                  of: key('channel-settings-joint-servers-rule'),
                  matching: find.byType(Focus),
                )
                .first,
          ),
        );
        infoNode.requestFocus();
        await t.pump();
        expect(disconnectVisibility().visible, isFalse);

        var revealedByTab = false;
        for (var i = 0; i < 6; i++) {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump();
          if (disconnectVisibility().visible) {
            revealedByTab = true;
            break;
          }
        }
        expect(revealedByTab, isTrue);

        await t.pumpWidget(const SizedBox());
      } finally {
        semantics.dispose();
      }
    },
  );
}
