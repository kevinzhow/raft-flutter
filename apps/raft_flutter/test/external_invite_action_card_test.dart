import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/message_action_card.dart';
import 'package:raft_ui/raft_ui.dart';

import 'action_card_spec_test.dart' show copy, metadata, message, node;
import 'support/joint_channel_fixture.dart' show fixture;

Widget host(WorkspaceController w, RaftMessage card, {Locale? locale}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: raftTheme(platform: TargetPlatform.linux, locale: locale),
      home: Scaffold(
        body: RaftToastHost(
          child: MessageActionCard(controller: w, message: card),
        ),
      ),
    );

Map<String, Object> inviteMetadata(int addresses) => metadata(
  {
    'catalog': 'action-card.v1',
    'title': {
      'text': {'en': 'Invite to {channel}', 'zh-cn': '邀请人加入 {channel}'},
      'params': {
        'channel': {'kind': 'channel', 'id': 'c1', 'fallback': '#Help'},
      },
    },
    'spec': {
      'root': 'root',
      'elements': {
        'root': node('Text', {'text': 'Invitation proposal'}),
      },
    },
  },
  extra: {
    'action': {
      'type': 'channel:invite_external',
      'channel': 'c1',
      'addresses': addresses,
    },
  },
);

Map<String, Object> executedMetadata(
  Map<String, Object> initial, {
  required int addresses,
  required String by,
}) => {
  for (final entry in initial.entries)
    if (entry.key != 'confirmationVersion') entry.key: entry.value,
  'state': 'executed',
  'executedAt': '2026-12-09T12:00:00Z',
  'executedByUserId': by,
  'executedByUserName': 'Rory Chen',
  'result': {
    'kind': 'external-invites',
    'channelId': 'c1',
    'addresses': addresses,
  },
};

const availableServers = {
  'servers': [
    {'id': 's2', 'canConnectDirectly': true},
    {'id': 's3', 'canConnectDirectly': true},
    {'id': 's4', 'canConnectDirectly': true},
  ],
};

void configureWorkspace(
  WorkspaceController w, {
  required bool joint,
  bool joined = true,
}) {
  final channel = RaftChannel({
    'id': 'c1',
    'name': 'Help',
    'type': joint ? 'joint' : 'channel',
    'serverId': 's1',
    'joined': joined,
    if (joint) 'jointRole': 'host',
    if (joint)
      'jointServers': [
        {'serverId': 's1', 'role': 'host', 'status': 'active'},
      ],
  });
  w.channel = channel;
  w.channels = [channel];
  w.server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Host'});
  w.messageDomain.ledger.switchServer('s1');
  w.servers = [
    w.server!,
    RaftRecord({'id': 's2', 'role': 'owner', 'name': 'Beta'}),
    RaftRecord({'id': 's3', 'role': 'owner', 'name': 'Gamma'}),
    RaftRecord({'id': 's4', 'role': 'owner', 'name': 'Delta'}),
  ];
}

Future<void> openConnect(WidgetTester tester, {required bool nested}) async {
  await tester.tap(find.text(nested ? 'Invite people' : 'Connect servers'));
  await tester.pumpAndSettle();
  if (nested) {
    await tester.tap(
      find.byKey(const ValueKey('external-invite-connect-servers')),
    );
    await tester.pumpAndSettle();
  }
  expect(find.byKey(const ValueKey('member-connect-dialog')), findsOneWidget);
}

Future<void> teardownCard(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('R2 closed invite uses the localized status and member name', (
    tester,
  ) async {
    final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
    addTearDown(w.dispose);
    configureWorkspace(w, joint: true);
    api.routes['GET /servers/s1/members'] = (_) => [
      {'userId': 'u-rory', 'name': 'rory_name', 'displayName': 'Rory Chen'},
    ];
    await tester.runAsync(
      () => w.entityDirectory.refresh(WorkspaceEntityKind.members),
    );
    final card = message({
      ...inviteMetadata(1),
      'state': 'expired',
      'closedAt': '2026-12-09T12:00:00Z',
      'closedBy': {'userId': 'u-rory', 'handle': 'rory_h'},
    });
    try {
      await tester.pumpWidget(host(w, card, locale: const Locale('zh', 'CN')));
      await tester.pumpAndSettle();
      expect(find.text('已关闭'), findsOneWidget);
      expect(
        find.textContaining('Rory Chen', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('不允许'), findsNothing);
      expect(find.textContaining('rory_h', findRichText: true), findsNothing);
      expect(find.textContaining('Help', findRichText: true), findsWidgets);
      expect(find.textContaining('帮助', findRichText: true), findsNothing);
    } finally {
      await teardownCard(tester);
    }
  });

  for (final (name, addresses, joint) in [
    ('connect-only', 0, true),
    ('nested with email', 1, true),
    ('nested after converting public', 1, false),
  ]) {
    testWidgets(
      'R2 $name retries only pending destinations after its own receipt',
      (tester) async {
        final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
        addTearDown(w.dispose);
        configureWorkspace(w, joint: joint);
        final initial = inviteMetadata(addresses);
        final card = message(initial);
        w.emit(RaftEvent('message:new', card.json));
        api.routes['GET /actions/m1/external-invite-addresses'] = (_) => {
          'emails': [if (addresses > 0) 'invited@example.invalid'],
        };
        api.routes['GET /channels/external-connect-servers'] = (_) =>
            availableServers;
        api.routes['GET /channels/c1/connect-my-servers'] = (_) => {
          'servers': [],
        };
        api.routes['GET /channels/c1'] = (_) => w.channel!.json;
        final requested = <List<String>>[];
        final connect = joint
            ? '/channels/c1/connect-my-servers'
            : '/channels/c1/external-connect-servers';
        api.routes['POST $connect'] = (request) {
          requested.add(
            List<String>.from((request.data as Map)['serverIds'] as List),
          );
          if (requested.length == 1) {
            if (!joint) {
              final converted = RaftChannel({
                ...w.channel!.json,
                'type': 'joint',
                'jointRole': 'host',
                'channelCapabilities': {'federateChannels': true},
                'jointServers': [
                  {'serverId': 's1', 'role': 'host', 'status': 'active'},
                  {'serverId': 's2', 'role': 'member', 'status': 'active'},
                ],
              });
              w.channel = converted;
              w.channels = [converted];
            }
            return {
              'servers': [
                {'serverId': 's2', 'state': 'connected'},
                {
                  'serverId': 's3',
                  'state': 'refused',
                  'code': 'temporary_error',
                },
              ],
            };
          }
          return {
            'servers': [
              {'serverId': 's3', 'state': 'connected'},
            ],
          };
        };
        final receipt = Completer<void>();
        final socketFirst = addresses != 0 && joint;
        final execution = executedMetadata(
          initial,
          addresses: addresses,
          by: 'alice',
        );
        api.routes['POST /actions/m1/mark-executed'] = (_) async {
          if (socketFirst) await receipt.future;
          return {'messageId': 'm1', 'metadata': execution};
        };

        try {
          await tester.pumpWidget(host(w, card));
          await tester.pumpAndSettle();
          await openConnect(tester, nested: addresses != 0);
          await tester.tap(find.text('Beta').hitTestable());
          await tester.tap(find.text('Gamma').hitTestable());
          await tester.pumpAndSettle();
          await tester.tap(find.text('Connect 2 servers').hitTestable());
          await tester.pumpAndSettle();
          if (socketFirst) {
            expect(
              api.calls.where(
                (call) => call.path == '/actions/m1/mark-executed',
              ),
              hasLength(1),
            );
            w.emit(
              RaftEvent('message:updated', {
                ...card.json,
                'actionMetadata': execution,
              }),
            );
            await tester.pumpAndSettle();
            expect(
              w.messageDomain.messages.single.json['actionMetadata'],
              execution,
            );
            expect(
              find.byKey(const ValueKey('member-connect-dialog')),
              findsOneWidget,
            );
            final waiting = find.widgetWithText(RaftButton, 'Connecting…');
            expect(tester.widget<RaftButton>(waiting).onPressed, isNull);
            receipt.complete();
            await tester.pumpAndSettle();
          }
          expect(requested, [
            ['s2', 's3'],
          ]);
          expect(
            find.byKey(const ValueKey('member-connect-dialog')),
            findsOneWidget,
          );
          expect(find.textContaining("Gamma wasn't connected"), findsOneWidget);
          expect(find.text('Close').hitTestable(), findsOneWidget);
          final retry = find
              .widgetWithText(RaftButton, 'Connect')
              .hitTestable();
          expect(retry, findsOneWidget);
          expect(tester.widget<RaftButton>(retry).onPressed, isNotNull);
          final unrelated = find
              .widgetWithText(RaftCheckboxRow, 'Delta')
              .hitTestable();
          expect(tester.widget<RaftCheckboxRow>(unrelated).onChanged, isNull);
          await tester.tap(retry);
          await tester.pumpAndSettle();
          expect(requested, [
            ['s2', 's3'],
            ['s3'],
          ]);
          expect(
            api.calls.where((call) => call.path == '/actions/m1/mark-executed'),
            hasLength(1),
          );
          expect(
            find.byKey(const ValueKey('member-connect-dialog')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('external-invite-emails')),
            findsNothing,
          );
          expect(
            find.textContaining('Handled by', findRichText: true),
            findsOneWidget,
          );
        } finally {
          if (!receipt.isCompleted) receipt.complete();
          await teardownCard(tester);
        }
      },
    );
  }

  testWidgets(
    'R2 an unjoined public channel still opens its read-only connection choice',
    (tester) async {
      final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
      addTearDown(w.dispose);
      configureWorkspace(w, joint: false, joined: false);
      api.routes['GET /actions/m1/external-invite-addresses'] = (_) => {
        'emails': ['invited@example.invalid'],
      };
      api.routes['GET /channels/external-connect-servers'] = (_) =>
          availableServers;
      try {
        await tester.pumpWidget(host(w, message(inviteMetadata(1))));
        await tester.pumpAndSettle();
        await openConnect(tester, nested: true);
        expect(find.textContaining('Join this channel first.'), findsOneWidget);
        expect(
          tester
              .widget<RaftCheckboxRow>(
                find.widgetWithText(RaftCheckboxRow, 'Beta').hitTestable(),
              )
              .onChanged,
          isNull,
        );
        expect(
          api.calls.where(
            (call) =>
                call.path == '/channels/c1/external-connect-servers' &&
                call.method == 'POST',
          ),
          isEmpty,
        );
      } finally {
        await teardownCard(tester);
      }
    },
  );

  for (final revoke in [
    'server switch',
    'role change',
    'channel capability revoked',
    'channel membership revoked',
    'remote execution',
    'another executor while marking',
  ]) {
    testWidgets('R2 $revoke dismisses an open nested invite and its parent', (
      tester,
    ) async {
      final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
      addTearDown(w.dispose);
      configureWorkspace(w, joint: true);
      final initial = inviteMetadata(1);
      final card = message(initial);
      w.emit(RaftEvent('message:new', card.json));
      api.routes['GET /actions/m1/external-invite-addresses'] = (_) => {
        'emails': ['invited@example.invalid'],
      };
      api.routes['GET /channels/external-connect-servers'] = (_) => {
        'servers': [],
      };
      api.routes['GET /channels/c1/connect-my-servers'] = (_) => {
        'servers': [],
      };

      api.routes['GET /channels/c1'] = (_) => w.channel!.json;

      final markPending = revoke == 'another executor while marking';
      final markReply = Completer<void>();
      final remoteExecution = executedMetadata(
        initial,
        addresses: 1,
        by: 'other',
      );
      if (markPending) {
        api.routes['POST /channels/c1/connect-my-servers'] = (_) => {
          'servers': [
            {'serverId': 's2', 'state': 'connected'},
            {'serverId': 's3', 'state': 'refused', 'code': 'temporary_error'},
          ],
        };
        api.routes['POST /actions/m1/mark-executed'] = (_) async {
          await markReply.future;
          return {'messageId': 'm1', 'metadata': remoteExecution};
        };
      }
      try {
        await tester.pumpWidget(host(w, card));
        await tester.pumpAndSettle();
        await openConnect(tester, nested: true);
        if (markPending) {
          await tester.tap(find.text('Beta').hitTestable());
          await tester.tap(find.text('Gamma').hitTestable());
          await tester.pumpAndSettle();
          await tester.tap(find.text('Connect 2 servers').hitTestable());
          await tester.pumpAndSettle();
          expect(
            api.calls.where((call) => call.path == '/actions/m1/mark-executed'),
            hasLength(1),
          );
        }
        if (markPending || revoke == 'remote execution') {
          w.emit(
            RaftEvent('message:updated', {
              ...card.json,
              'actionMetadata': remoteExecution,
            }),
          );
          expect(
            w.messageDomain.messages.single.json['actionMetadata'],
            remoteExecution,
          );
        } else if (revoke.startsWith('channel ')) {
          final channel = RaftChannel({
            ...w.channel!.json,
            if (revoke == 'channel capability revoked')
              'channelCapabilities': {'federateChannels': false},
            if (revoke == 'channel membership revoked') 'joined': false,
          });
          w.channel = channel;
          w.channels = [channel];
          w.notifyListeners();
        } else {
          w.server = RaftRecord({
            'id': revoke == 'server switch' ? 's2' : 's1',
            'role': revoke == 'role change' ? 'member' : 'owner',
          });
          w.notifyListeners();
        }
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('member-connect-dialog')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('external-invite-emails')),
          findsNothing,
        );
        final writes = api.calls
            .where(
              (call) => call.method == 'POST' && call.path != '/auth/login',
            )
            .map((call) => call.path);
        if (markPending) {
          markReply.complete();
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('member-connect-dialog')),
            findsNothing,
          );
          expect(writes, [
            '/channels/c1/connect-my-servers',
            '/actions/m1/mark-executed',
          ]);
        } else {
          expect(writes, isEmpty);
        }
      } finally {
        if (!markReply.isCompleted) markReply.complete();
        await teardownCard(tester);
      }
    });
  }

  for (final (role, addresses, decline, size, platform) in [
    ('owner', 1, false, const Size(856, 944), TargetPlatform.android),
    ('owner', 0, false, const Size(944, 856), TargetPlatform.android),
    ('owner', 1, true, const Size(390, 844), TargetPlatform.linux),
    ('member', 1, false, const Size(390, 844), TargetPlatform.linux),
  ]) {
    testWidgets(
      'external invite card uses a private read and a real receipt ($role, $addresses, $decline)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final (workspace, api) = (await tester.runAsync(() => fixture(role)))!;
        addTearDown(workspace.dispose);
        final channel = RaftChannel({
          'id': 'c1',
          'name': 'project',
          'type': 'joint',
          'serverId': 's1',
          'joined': true,
          'jointRole': 'host',
          'jointServers': [
            {'serverId': 's1', 'role': 'host', 'status': 'active'},
          ],
        });
        workspace.channels = [channel];
        workspace.server = RaftRecord({
          'id': 's1',
          'role': role,
          'name': 'Host',
        });
        workspace.servers = [
          workspace.server!,
          RaftRecord({'id': 's2', 'role': 'owner', 'name': 'Beta'}),
        ];
        const email = 'invited@example.invalid';
        final card = {
          'catalog': 'action-card.v1',
          'title': copy('Invite to project'),
          'spec': {
            'root': 'root',
            'elements': {
              'root': node('Text', {'text': 'Invitation proposal'}),
            },
          },
        };
        final action = {
          'type': 'channel:invite_external',
          'channel': 'c1',
          'addresses': addresses,
        };
        final initial = metadata(card, extra: {'action': action});
        const readPath = '/actions/m1/external-invite-addresses';
        const markPath = '/actions/m1/mark-executed';
        const closePath = '/actions/m1/close';
        api.routes['GET $readPath'] = (_) => {
          'emails': [if (addresses != 0) email],
        };
        api.routes['POST $markPath'] = (_) => {
          'messageId': 'm1',
          'metadata': {
            ...initial,
            'state': 'executed',
            'executedByUserName': 'Rory',
            'result': {
              'kind': 'external-invites',
              'channelId': 'c1',
              'addresses': addresses,
            },
          },
        };
        api.routes['POST $closePath'] = (_) => {
          'messageId': 'm1',
          'metadata': {
            ...initial,
            'state': 'expired',
            'closedAt': '2026-12-09T00:00:00Z',
            'closedBy': {'userId': 'alice', 'handle': 'Rory'},
          },
        };
        api.routes['GET /channels/external-connect-servers'] = (_) => {
          'servers': [],
        };
        api.routes['GET /channels/c1/connect-my-servers'] = (_) => {
          'servers': [],
        };
        api.routes['GET /channels/c1'] = (_) => channel.json;
        api.routes['POST /channels/c1/connect-my-servers'] = (_) => {
          'servers': [
            {'serverId': 's2', 'state': 'connected'},
          ],
        };
        api.routes['POST /channels/c1/external-invites/preview'] = (_) => {
          'valid': [email],
          'slotsLeft': 4,
        };
        api.routes['POST /channels/c1/external-invites'] = (_) => {
          'sent': [
            {'id': 'invite', 'email': email},
          ],
        };

        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: platform),
            home: Scaffold(
              body: MessageActionCard(
                controller: workspace,
                message: message(initial),
              ),
            ),
          ),
        );
        try {
          await tester.pumpAndSettle();
          expect(find.text('Invite to project'), findsOneWidget);
          expect(find.text(email), findsNothing);
          expect(api.calls.where((call) => call.path == readPath), isEmpty);
          final open = find.text(
            addresses == 0 ? 'Connect servers' : 'Invite people',
          );
          final declineButton = find.text('Decline');
          if (role == 'member') {
            expect(open, findsNothing);
            expect(declineButton, findsNothing);
            return;
          }
          if (decline) {
            await tester.tap(declineButton);
            await tester.pumpAndSettle();
            expect(
              api.calls.where((call) => call.path == closePath),
              hasLength(1),
            );
            expect(
              api.calls.where(
                (call) => call.path == readPath || call.path == markPath,
              ),
              isEmpty,
            );
            expect(
              find.textContaining('Declined by', findRichText: true),
              findsOneWidget,
            );
            return;
          }
          await tester.tap(open);
          await tester.pumpAndSettle();
          expect(
            api.calls.where((call) => call.path == readPath),
            hasLength(1),
          );
          expect(api.calls.where((call) => call.path == markPath), isEmpty);
          if (addresses == 0) {
            expect(
              find.byKey(const ValueKey('external-invite-emails')),
              findsNothing,
            );
            await tester.tap(find.text('Beta'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Connect'));
          } else {
            expect(find.text(email), findsOneWidget);
            await tester.tap(find.text('Next'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Invite'));
          }
          await tester.pumpAndSettle();
          expect(api.calls.singleWhere((call) => call.path == markPath).data, {
            'result': {
              'kind': 'external-invites',
              'channelId': 'c1',
              'addresses': addresses,
            },
            'expectedConfirmationVersion': 7,
          });
          expect(find.text(email), findsNothing);
          expect(
            find.textContaining('Handled by', findRichText: true),
            findsOneWidget,
          );
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
