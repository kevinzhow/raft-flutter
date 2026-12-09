import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_flutter/features/composer_directory.dart';
import 'package:raft_flutter/features/member_origin.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture;

const _originKey = ValueKey('avatar-origin-corner');
const _rosterLogo = '/api/avatars/servers/roster.webp';
const _channelLogo = '/api/avatars/servers/channel.webp';
const _joinedLogo = '/api/avatars/servers/joined.webp';
const _rosterPath = 'GET /channels/c1/members';

RaftChannel _channel() => RaftChannel({
  'id': 'c1',
  'name': 'project',
  'type': 'joint',
  'serverId': 's1',
  'joined': true,
  'jointServers': [
    {'serverId': 's2', 'serverName': 'Acme', 'serverAvatarUrl': _channelLogo},
    {'serverId': 's3', 'serverName': 'Beta'},
  ],
});

const _remote = {
  'id': 'u2',
  'userId': 'u2',
  'name': 'outside',
  'displayName': 'Outside',
  'role': 'guest',
  'serverId': 's2',
  'inViewerServer': false,
  'servers': [
    {'id': 's2', 'name': 'Acme', 'avatarUrl': _rosterLogo},
    {'id': 's3', 'name': 'Beta'},
  ],
};

const _local = {
  'id': 'u3',
  'userId': 'u3',
  'name': 'inside',
  'displayName': 'Inside',
  'role': 'guest',
  'serverId': 's2',
  'inViewerServer': true,
  'servers': [
    {'id': 's2', 'name': 'Acme'},
  ],
};

Widget _app(Widget body, TargetPlatform platform) => MaterialApp(
  theme: raftTheme().copyWith(platform: platform),
  home: Scaffold(body: body),
);

void main() {
  test('a whitespace name falls back to the visible server slug', () {
    final origin = memberOrigin(
      {
        ..._remote,
        'servers': [
          {'id': 's2', 'name': '  ', 'slug': 'acme-slug'},
          {'id': 's3', 'name': '  '},
        ],
      },
      's1',
      channel: _channel(),
      apiOrigin: 'https://example.invalid',
      joinedServers: const [],
    );

    expect(origin.badge?.name, 'acme-slug');
    expect(origin.servers, ['acme-slug', 'Beta']);
  });

  testWidgets('an open roster refreshes the joined server logo in place', (
    tester,
  ) async {
    final (workspace, api) = (await tester.runAsync(fixture))!;
    addTearDown(workspace.dispose);
    final channel = _channel();
    workspace.channels = [channel];
    workspace.servers = [
      workspace.server!,
      RaftRecord({'id': 's4'}),
    ];
    api.routes[_rosterPath] = (_) => {
      'humans': [
        {
          ..._remote,
          'serverId': 's4',
          'servers': [
            {'id': 's4', 'name': 'Delta'},
          ],
        },
      ],
      'agents': [],
    };

    await tester.pumpWidget(
      _app(
        ChannelMembers(controller: workspace, channel: channel, page: true),
        TargetPlatform.linux,
      ),
    );
    try {
      await tester.pumpAndSettle();
      String? logo() => tester
          .widget<RaftAvatarContent>(
            find.descendant(
              of: find.byKey(_originKey),
              matching: find.byType(RaftAvatarContent),
            ),
          )
          .uploadedUrl;
      final reads = api.calls.where(
        (call) => call.path == '/channels/c1/members',
      );
      expect(logo(), isNull);
      final countBefore = reads.length;

      workspace.applyServerAvatar('s4', _joinedLogo);
      await tester.pumpAndSettle();
      expect(logo(), 'https://example.invalid$_joinedLogo');
      expect(reads, hasLength(countBefore));

      workspace.applyServerAvatar('s4', null);
      await tester.pumpAndSettle();
      expect(logo(), isNull);
      expect(find.text('Delta'), findsOneWidget);
      expect(reads, hasLength(countBefore));
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    }
  });

  for (final (size, platform) in [
    (const Size(856, 944), TargetPlatform.android),
    (const Size(944, 856), TargetPlatform.android),
    (const Size(390, 844), TargetPlatform.linux),
  ]) {
    testWidgets('joint roster shows projected origins at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final (workspace, api) = (await tester.runAsync(fixture))!;
      addTearDown(workspace.dispose);
      final channel = _channel();
      workspace.channels = [channel];
      workspace.servers = [
        workspace.server!,
        RaftRecord({'id': 's2', 'avatarUrl': _joinedLogo}),
      ];
      api.routes[_rosterPath] = (_) => {
        'humans': [_remote, _local],
        'agents': [],
      };
      await tester.pumpWidget(
        _app(
          ChannelMembers(controller: workspace, channel: channel, page: true),
          platform,
        ),
      );
      try {
        await tester.pumpAndSettle();
        Finder row(String id) =>
            find.byKey(ValueKey('member-page-row-human-$id'));
        final remoteBadge = find.descendant(
          of: row('u2'),
          matching: find.byKey(_originKey),
        );
        expect(remoteBadge, findsOneWidget);
        final tooltip = tester.widget<RaftTooltip>(remoteBadge);
        expect(tooltip.message, 'Acme, Beta');
        expect(tooltip.excludeDescription, true);
        expect(
          find.descendant(of: row('u2'), matching: find.text('Guest')),
          findsNothing,
        );
        expect(
          find.descendant(of: row('u2'), matching: find.text('Acme, Beta')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row('u3'), matching: find.byKey(_originKey)),
          findsNothing,
        );
        expect(
          find.descendant(of: row('u3'), matching: find.text('Guest')),
          findsOneWidget,
        );
        final face = find.descendant(
          of: row('u2'),
          matching: find.byKey(const ValueKey('mounted-avatar-frame')),
        );
        expect(
          tester.getTopLeft(remoteBadge).dx,
          lessThan(tester.getTopLeft(face).dx),
        );
        expect(
          tester.getTopLeft(remoteBadge).dy,
          lessThan(tester.getTopLeft(face).dy),
        );
        expect(tester.getSize(remoteBadge).width, closeTo(14.7, .02));
        final avatar = tester.widget<RaftAvatarContent>(
          find.descendant(
            of: remoteBadge,
            matching: find.byType(RaftAvatarContent),
          ),
        );
        expect(avatar.uploadedUrl, 'https://example.invalid$_rosterLogo');
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets(
    'the actual mention picker uses a circular logo or dot and retains the label',
    (tester) async {
      final (workspace, api) = (await tester.runAsync(fixture))!;
      addTearDown(workspace.dispose);
      final channel = _channel();
      workspace.channels = [channel];
      workspace.channel = channel;
      workspace.servers = [
        workspace.server!,
        RaftRecord({'id': 's4', 'avatarUrl': _joinedLogo}),
      ];
      api.routes[_rosterPath] = (_) => {
        'humans': [
          {
            ..._remote,
            'servers': [
              {'id': 's2'},
            ],
          },
          {'id': 'u4', 'name': 'beta', 'serverId': 's3'},
          {
            'id': 'u5',
            'name': 'delta',
            'serverId': 's4',
            'serverName': 'Delta',
          },
        ],
        'agents': [],
      };
      final directory = ComposerDirectory(workspace);
      addTearDown(directory.dispose);
      directory.request('@');
      for (var i = 0; i < 40 && directory.people.length < 3; i++) {
        await tester.pump(const Duration(milliseconds: 5));
      }
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              const Spacer(),
              RaftComposer(
                suggestions: directory.people,
                onSend: (_) async => false,
              ),
            ],
          ),
          TargetPlatform.linux,
        ),
      );
      try {
        await tester.enterText(find.byType(TextField), '@');
        await tester.pumpAndSettle();
        final corners = tester.widgetList<RaftTooltip>(find.byKey(_originKey));
        expect(
          corners.map((corner) => corner.message),
          unorderedEquals(['Acme', 'Beta', 'Delta']),
        );
        Finder corner(String name) => find.byWidgetPredicate(
          (widget) =>
              widget is RaftTooltip &&
              widget.key == _originKey &&
              widget.message == name,
        );
        final logo = corner('Acme');
        expect(tester.getSize(logo), const Size.square(10));
        expect(
          tester
              .widget<RaftAvatarSlot>(
                find.descendant(
                  of: logo,
                  matching: find.byType(RaftAvatarSlot),
                ),
              )
              .roundServer,
          true,
        );
        expect(
          tester
              .widget<RaftAvatarContent>(
                find.descendant(
                  of: logo,
                  matching: find.byType(RaftAvatarContent),
                ),
              )
              .uploadedUrl,
          'https://example.invalid$_channelLogo',
        );
        expect(
          tester
              .widget<RaftAvatarContent>(
                find.descendant(
                  of: corner('Delta'),
                  matching: find.byType(RaftAvatarContent),
                ),
              )
              .uploadedUrl,
          'https://example.invalid$_joinedLogo',
        );
        final dot = corner('Beta');
        expect(tester.getSize(dot).width, closeTo(7.98, .02));
        expect(
          find.descendant(of: dot, matching: find.byType(RaftAvatarContent)),
          findsNothing,
        );
        expect(find.text('Acme'), findsOneWidget);
        expect(find.text('Beta'), findsOneWidget);
        await tester.tap(find.text('Outside'));
        await tester.pumpAndSettle();
        expect(find.textContaining('@outside'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );
}
