import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/create_channel_dialog.dart';
import 'package:raft_ui/raft_ui.dart' show RaftSheetHandle, RaftSheetPanel;

import 'message_presentation_test.dart' show MessageAdapter;
import 'mounted_message_navigation_test.dart' show mountPage, pageFixture;

final _phone = TargetPlatformVariant.only(TargetPlatform.android);
const _name = 'partner-review';
const _email = 'partner@example.invalid';
const _channel = {
  'id': 'new-channel',
  'name': _name,
  'type': 'private',
  'hasExternalRelation': false,
  'joined': true,
};
const _invitePath = '/channels/new-channel/external-invites';
const _connectPath = '/channels/new-channel/external-connect-servers';
const _accessChanged = 'Server access changed. Reopen this form.';

Finder _key(String value) => find.byKey(ValueKey(value));
Finder get _emails => _key('external-invite-emails');
Finder get _form => find.byType(CreateChannelDialog);

Iterable<String> _writes(MessageAdapter api) => api.calls
    .where((call) => call.method == 'POST' && call.path.startsWith('/channels'))
    .map((call) => call.path)
    .where((path) => !path.endsWith('/read'));

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.pumpAndSettle();
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _openExternalPeople(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  try {
    await _tap(tester, find.bySemanticsLabel('Create Channel').hitTestable());
  } finally {
    semantics.dispose();
  }
  await tester.enterText(_key('create-channel-name'), _name);
  await _tap(
    tester,
    find.descendant(of: _form, matching: find.text('External')),
  );
  await _tap(tester, find.text('Next'));
}

void main() {
  for (final dismissal in ['scrim', 'drag']) {
    testWidgets('External retains the 503 retry on phone $dismissal', (
      tester,
    ) async {
      final (w, api) = await pageFixture(tester);
      w
        ..mobileNavigation = true
        ..channel = null
        ..section = 'home';
      api.routes['GET /channels/external-availability'] = (_) => {};
      api.routes['GET /channels/external-connect-servers'] = (_) => {
        'servers': [],
      };
      api.routes['POST /channels/external-invites/preview'] = (_) => {
        'valid': [_email],
      };
      api.routes['POST /channels'] = (_) => _channel;
      var invites = 0;
      api.routes['POST $_invitePath'] = (_) => ++invites == 1
          ? (503, {'error': 'Temporary failure'})
          : {
              'sent': [
                {'email': _email},
              ],
            };
      api.routes['GET /channels/new-channel'] = (_) => {
        ..._channel,
        'hasExternalRelation': true,
      };
      await mountPage(tester, w, false, width: 390, height: 844);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

      await _openExternalPeople(tester);
      await tester.enterText(_emails, _email);
      await _tap(tester, find.text('Create and invite'));
      await _tap(tester, find.text('Create and invite'));
      final failure = find.textContaining('was created, but');
      expect(failure, findsOneWidget);
      final route = ModalRoute.of(tester.element(failure));

      if (dismissal == 'scrim') {
        final panel = tester.getRect(find.byType(RaftSheetPanel));
        expect(panel.top, greaterThan(24));
        await tester.tapAt(const Offset(16, 16));
      } else {
        await tester.fling(
          find.byType(RaftSheetHandle),
          const Offset(0, 500),
          2000,
        );
      }
      await tester.pumpAndSettle();
      expect(failure, findsOneWidget);
      expect(ModalRoute.of(tester.element(failure)), same(route));
      await _tap(tester, find.text('Invite'));
      expect(_form, findsNothing);
      expect(w.channelById('new-channel')?.hasExternalRelation, true);
      expect(_writes(api), [
        '/channels/external-invites/preview',
        '/channels',
        _invitePath,
        _invitePath,
      ]);
    }, variant: _phone);
  }

  testWidgets('Returning to Public restores ordinary scrim dismissal', (
    tester,
  ) async {
    final (w, api) = await pageFixture(tester);
    w
      ..mobileNavigation = true
      ..channel = null
      ..section = 'home';
    api.routes['GET /channels/external-availability'] = (_) => {};
    api.routes['GET /channels/external-connect-servers'] = (_) => {
      'servers': [],
    };
    await mountPage(tester, w, false, width: 390, height: 844);
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

    await _openExternalPeople(tester);
    await _tap(tester, find.text('Back'));
    await _tap(
      tester,
      find.descendant(of: _form, matching: find.text('Public')),
    );
    await tester.enterText(_key('create-channel-name'), '');
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(RaftSheetPanel)).top, greaterThan(24));
    await tester.tapAt(const Offset(16, 16));
    await tester.pumpAndSettle();
    expect(_form, findsNothing);
    expect(_writes(api), isEmpty);
  }, variant: _phone);

  for (final archived in [true, false]) {
    testWidgets(
      'External recovers from a create collision (archived: $archived)',
      (tester) async {
        final (w, api) = await pageFixture(tester);
        w
          ..mobileNavigation = true
          ..channel = null
          ..section = 'home';
        api.routes['GET /channels/external-availability'] = (_) => {};
        api.routes['GET /channels/external-connect-servers'] = (_) => {
          'servers': [],
        };
        api.routes['POST /channels/external-invites/preview'] = (_) => {
          'valid': [_email],
        };
        const duplicate = 'A channel with that name already exists';
        api.routes['POST /channels'] = (_) => (
          409,
          {
            'error': duplicate,
            if (archived) ...{
              'code': 'archived_name_collision',
              'archivedChannelId': 'archived-1',
              'archivedChannelName': _name,
              'archivedChannelType': 'private',
              'canUnarchiveArchivedChannel': true,
            },
          },
        );
        await mountPage(tester, w, false, width: 390, height: 844);
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

        await _openExternalPeople(tester);
        await tester.enterText(_emails, _email);
        await _tap(tester, find.text('Create and invite'));
        await _tap(tester, find.text('Create and invite'));
        final name = _key('create-channel-name');
        if (archived) {
          expect(_key('archived-name-collision'), findsOneWidget);
          expect(find.text('Unarchive'), findsOneWidget);
        } else {
          expect(find.text(duplicate), findsOneWidget);
          expect(_emails, findsOneWidget);
          await _tap(tester, find.text('Back'));
        }
        expect(tester.widget<TextField>(name).controller?.text, _name);
        await tester.enterText(name, 'corrected-name');
        await _tap(tester, find.text('Next'));
        expect(tester.widget<TextField>(_emails).controller?.text, _email);
        expect(find.text(duplicate), findsNothing);
        expect(_key('archived-name-collision'), findsNothing);
        expect(_writes(api), [
          '/channels/external-invites/preview',
          '/channels',
        ]);

        api.routes['POST /channels'] = (request) {
          expect(request.data['name'], 'corrected-name');
          return {..._channel, 'name': 'corrected-name'};
        };
        api.routes['POST $_invitePath'] = (_) => {'sent': []};
        await _tap(tester, find.text('Create and invite'));
        await _tap(tester, find.text('Create and invite'));
        expect(_form, findsNothing);
        expect(w.channelById('new-channel')?.name, 'corrected-name');
      },
      variant: _phone,
    );
  }

  for (final outcome in [
    'connected',
    'refused',
    'skip',
    'switch during create',
    'switch during connect',
  ]) {
    testWidgets('External classifies the created channel on $outcome', (
      tester,
    ) async {
      final (w, api) = await pageFixture(tester);
      w
        ..mobileNavigation = true
        ..channel = null
        ..section = 'home';
      api.routes['GET /channels/external-availability'] = (_) => {};
      api.routes['GET /channels/external-connect-servers'] = (_) => {
        'servers': [
          if (outcome != 'skip') {'id': 'partner', 'name': 'Partner server'},
        ],
      };
      final switchDuringCreate = outcome == 'switch during create';
      final switchDuringConnect = outcome == 'switch during connect';
      final creation = Completer<Object>();
      addTearDown(() {
        if (!creation.isCompleted) creation.complete({});
      });
      api.routes['POST /channels'] = (_) =>
          switchDuringCreate ? creation.future : _channel;
      final connection = Completer<Object>();
      addTearDown(() {
        if (!connection.isCompleted) connection.complete({});
      });
      if (!switchDuringConnect) {
        connection.complete({
          'servers': [
            {'serverId': 'partner', 'state': outcome},
          ],
        });
      }
      api.routes['POST $_connectPath'] = (_) => connection.future;
      api.routes['POST /channels/external-invites/preview'] = (_) => {
        'valid': [_email],
      };
      api.routes['POST $_invitePath'] = (_) =>
          (503, {'error': 'Temporary failure'});
      api.routes['GET /channels/new-channel'] = (_) => {
        ..._channel,
        'hasExternalRelation': true,
      };
      await mountPage(tester, w, false, width: 390, height: 844);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

      await _openExternalPeople(tester);
      if (outcome == 'skip') {
        await tester.enterText(_emails, _email);
      } else {
        await _tap(tester, find.text('Partner server'));
      }
      await _tap(tester, find.text('Create and invite'));
      await _tap(tester, find.text('Create and invite'));
      if (outcome == 'skip') {
        expect(find.textContaining('was created, but'), findsOneWidget);
        await _tap(tester, find.text('Skip'));
      }
      if (switchDuringCreate || switchDuringConnect) {
        final writes = ['/channels', if (switchDuringConnect) _connectPath];
        expect(_writes(api), writes);
        w.client.selectServer('s2');
        w.server = RaftRecord({'id': 's2', 'role': 'owner'});
        if (switchDuringCreate) {
          creation.complete(_channel);
        } else {
          connection.complete({
            'servers': [
              {'serverId': 'partner', 'state': 'connected'},
            ],
          });
        }
        await tester.pumpAndSettle();
        expect(find.text(_accessChanged), findsOneWidget);
        expect(w.channel, isNull);
        if (switchDuringCreate) expect(w.channelById('new-channel'), isNull);
        expect(_writes(api), writes);
      } else {
        expect(_form, findsNothing);
        expect(
          w.channelById('new-channel')?.hasExternalRelation,
          outcome == 'connected',
        );
      }
      expect(
        api.calls.where((call) => call.path == '/channels/new-channel'),
        hasLength(outcome == 'connected' ? 1 : 0),
      );
    }, variant: _phone);
  }
}
