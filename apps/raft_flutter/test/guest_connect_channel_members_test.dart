import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture;

const _channelData = {
  'id': 'c1',
  'name': 'project',
  'type': 'private',
  'serverId': 's1',
  'joined': true,
  'channelCapabilities': {'addChannelMembers': false, 'viewChannel': true},
};
const _host = {'id': 's1', 'name': 'Host', 'role': 'guest'};
const _newServer = {
  'id': 'new',
  'name': 'Fixture Team',
  'slug': 'fixture-team',
  'role': 'owner',
};
const _connect = '/channels/c1/connect-my-servers';
final _dialog = find.byKey(const ValueKey('member-connect-dialog'));
final _newForm = find.byKey(const ValueKey('member-connect-new-server'));
final _inputs = find.descendant(
  of: _newForm,
  matching: find.byType(EditableText),
);
final _create = find.descendant(
  of: _newForm,
  matching: find.widgetWithText(RaftButton, 'Create'),
);
final _connectButton = find.widgetWithText(RaftButton, 'Connect');

Future<void> _openGuestConnect(
  WidgetTester tester,
  WorkspaceController workspace, {
  Size size = const Size(856, 944),
  TargetPlatform platform = TargetPlatform.linux,
}) async {
  addTearDown(workspace.dispose);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final channel = RaftChannel(_channelData);
  workspace.server = RaftRecord(_host);
  workspace.channels = [channel];
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: platform),
      home: Scaffold(
        body: RaftToastHost(
          child: ChannelMembers(
            controller: workspace,
            channel: channel,
            page: true,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final entry = find.byKey(const ValueKey('add-member-open')).hitTestable();
  expect(entry, findsOneWidget);
  await tester.tap(entry);
  await tester.pumpAndSettle();
  expect(_dialog, findsOneWidget);
}

Future<void> _openCreate(WidgetTester tester) async {
  await tester.tap(find.text('Create a server and connect'));
  await tester.pumpAndSettle();
}

void _guestConnectTest(
  String description,
  Future<void> Function(WidgetTester) body,
) => testWidgets(description, (tester) async {
  try {
    await body(tester);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }
});

void main() {
  for (final (size, platform, refusedAfterCreate) in [
    (const Size(856, 944), TargetPlatform.android, false),
    (const Size(944, 856), TargetPlatform.android, false),
    (const Size(390, 844), TargetPlatform.linux, false),
    (const Size(390, 844), TargetPlatform.linux, true),
  ]) {
    testWidgets(
      'guest creates and connects from the member entry ($size, $platform, partial: $refusedAfterCreate)',
      (tester) async {
        final (workspace, api) = (await tester.runAsync(
          () => fixture('guest'),
        ))!;
        api.routes['GET /channels/c1/members'] = (_) => {
          'humans': [],
          'agents': [],
        };
        final directory = Completer<List<Map<String, Object>>>();
        api.routes['GET $_connect'] = (_) => {'servers': []};
        if (refusedAfterCreate) api.statuses['GET $_connect'] = 404;
        api.routes['GET /servers'] = (_) =>
            refusedAfterCreate ? directory.future : [_host, _newServer];
        const createPath = 'POST /channels/c1/connect-new-server';
        const refusal = 'The host no longer has room for another server.';
        if (refusedAfterCreate) api.statuses[createPath] = 409;
        api.routes[createPath] = (_) => {
          'serverId': 'new',
          if (refusedAfterCreate) ...{
            'error': refusal,
            'code': 'joint_party_limit',
          } else
            'servers': [
              {'serverId': 'new', 'state': 'connecting'},
            ],
        };

        try {
          await _openGuestConnect(
            tester,
            workspace,
            size: size,
            platform: platform,
          );
          expect(
            find.byKey(const ValueKey('add-member-confirm')),
            findsNothing,
          );
          expect(
            find.textContaining("You're a guest in this channel"),
            findsOneWidget,
          );
          await _openCreate(tester);
          await tester.enterText(_inputs.first, 'Fixture Team');
          await tester.pumpAndSettle();
          await tester.tap(_create);
          await tester.pumpAndSettle();
          final requests = api.calls.where(
            (request) => request.path.endsWith('/connect-new-server'),
          );
          expect(requests.single.method, 'POST');
          expect(requests.single.data, {
            'name': 'Fixture Team',
            'slug': 'fixture-team',
          });
          if (refusedAfterCreate) {
            expect(
              find.text('Your new server Fixture Team was created.'),
              findsOneWidget,
            );
            expect(find.text(refusal), findsOneWidget);
            expect(tester.widget<RaftButton>(_create).onPressed, isNull);
            expect(_newForm, findsOneWidget);
            await tester.tap(find.text('Back'));
            await tester.pumpAndSettle();
            expect(find.text('Fixture Team'), findsNothing);
            directory.complete([_host, _newServer]);
            await tester.pumpAndSettle();
            expect(
              workspace.servers.map((server) => server.id),
              contains('new'),
            );
            expect(find.text('Fixture Team'), findsOneWidget);
            await tester.tap(find.text('Fixture Team'));
            await tester.pumpAndSettle();
            expect(
              tester.widget<RaftButton>(_connectButton).onPressed,
              isNotNull,
            );
            api.routes['POST $_connect'] = (_) => {
              'servers': [
                {'serverId': 'new', 'state': 'connected'},
              ],
            };
            await tester.tap(_connectButton);
            await tester.pumpAndSettle();
            expect(
              api.calls
                  .singleWhere((r) => r.method == 'POST' && r.path == _connect)
                  .data,
              {
                'serverIds': ['new'],
              },
            );
          } else {
            expect(_newForm, findsNothing);
            expect(
              find.byKey(const ValueKey('add-member-confirm')),
              findsNothing,
            );
          }
          expect(requests, hasLength(1));
        } finally {
          if (!directory.isCompleted) directory.complete([]);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      },
    );
  }

  _guestConnectTest(
    'narrow new-server sheet places its description above the fields',
    (tester) async {
      final (workspace, _) = (await tester.runAsync(() => fixture('guest')))!;
      await _openGuestConnect(
        tester,
        workspace,
        size: const Size(390, 844),
        platform: TargetPlatform.android,
      );
      await _openCreate(tester);
      final description = tester.getRect(
        find.text(
          "You'll own the new server, and it will connect to #project in Host.",
        ),
      );
      final input = tester.getRect(_inputs.first);
      expect(
        description.bottom,
        lessThan(input.top),
        reason: 'description=$description, nameInput=$input',
      );
    },
  );

  _guestConnectTest(
    'new-server slug normalizes the name until the slug is edited',
    (tester) async {
      final (workspace, _) = (await tester.runAsync(() => fixture('guest')))!;
      await _openGuestConnect(tester, workspace);
      await _openCreate(tester);
      await tester.enterText(_inputs.first, '  Alpha Team!  ');
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(_inputs.last).controller.text,
        'alpha-team',
      );
      await tester.enterText(_inputs.last, 'alpha-');
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(_inputs.last).controller.text,
        'alpha-',
      );
      await tester.enterText(_inputs.last, 'alpha-custom');
      await tester.enterText(_inputs.first, 'Different Team');
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(_inputs.last).controller.text,
        'alpha-custom',
      );
    },
  );

  _guestConnectTest('guest connect uses a secondary cancel action', (
    tester,
  ) async {
    final (workspace, _) = (await tester.runAsync(() => fixture('guest')))!;
    await _openGuestConnect(tester, workspace);
    expect(
      tester.widget<RaftButton>(find.widgetWithText(RaftButton, 'Cancel')).tone,
      RaftButtonRecipeVariant.ghost,
    );
    expect(
      tester.widget<RaftButton>(_connectButton).tone,
      RaftButtonRecipeVariant.accent,
    );
    final lastNote = tester.getRect(find.byType(RaftAuthNote).last);
    final connect = tester.getRect(_connectButton);
    expect(connect.top - lastNote.bottom, greaterThanOrEqualTo(12));
  });

  for (final (status, error, notice) in [
    (409, 'Channel is full right now.', 'Channel is full right now.'),
    (429, 'rate_limited', 'Too many attempts. Wait a minute and try again.'),
    (
      429,
      'Please wait before trying again.',
      'Please wait before trying again.',
    ),
    (500, 'Something internal went wrong.', 'Something went wrong. Try again.'),
  ]) {
    _guestConnectTest(
      'guest connect displays the refusal for $status $error and retains retry',
      (tester) async {
        final (workspace, api) = (await tester.runAsync(
          () => fixture('guest'),
        ))!;
        workspace.servers = [RaftRecord(_newServer)];
        api.routes['POST $_connect'] = (_) => {'error': error};
        api.statuses['POST $_connect'] = status;
        if (status == 429) {
          // A server delay above the client's wait limit surfaces the refusal.
          api.responseHeaders['POST $_connect'] = {
            'retry-after': ['120'],
          };
        }
        await _openGuestConnect(tester, workspace);
        await tester.tap(find.text('Fixture Team'));
        await tester.pumpAndSettle();
        await tester.tap(_connectButton);
        await tester.pumpAndSettle();
        expect(
          api.calls.where((r) => r.method == 'POST' && r.path == _connect),
          hasLength(1),
        );
        expect(find.text(notice), findsOneWidget);
        expect(tester.widget<RaftButton>(_connectButton).onPressed, isNotNull);
      },
    );
  }

  _guestConnectTest(
    'an open guest dialog follows destination demotion and channel archival',
    (tester) async {
      final (workspace, api) = (await tester.runAsync(() => fixture('guest')))!;
      workspace.servers = [RaftRecord(_newServer)];
      api.routes['GET /servers'] = (_) => [
        _host,
        {..._newServer, 'role': 'member'},
      ];
      await _openGuestConnect(tester, workspace);
      await tester.tap(find.text('Fixture Team'));
      await tester.pumpAndSettle();
      expect(tester.widget<RaftButton>(_connectButton).onPressed, isNotNull);
      final refreshed = workspace.loadServerDirectory();
      await tester.pumpAndSettle();
      expect(await refreshed, isTrue);
      expect(
        find.text('Only an owner or admin can connect it'),
        findsOneWidget,
      );
      expect(tester.widget<RaftButton>(_connectButton).onPressed, isNull);
      await tester.tap(_connectButton, warnIfMissed: false);
      expect(
        api.calls.where((r) => r.method == 'POST' && r.path == _connect),
        isEmpty,
      );
      final createEntry = find.byKey(
        const ValueKey('member-connect-create-server'),
      );
      expect(tester.widget<RaftButton>(createEntry).onPressed, isNotNull);
      api.routes['GET /channels/c1'] = (_) => {
        ..._channelData,
        'archivedAt': '2026-01-01T00:00:00Z',
      };
      final archived = workspace.refreshChannel('c1');
      await tester.pumpAndSettle();
      await archived;
      expect(workspace.channels.single.archived, isTrue);
      expect(tester.widget<RaftButton>(createEntry).onPressed, isNull);
    },
  );
}
