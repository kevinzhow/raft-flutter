// Whether an App's card buttons may act on this Server (Web 1.45
// features/apps: ownServerCardButtons.ts, useOwnServerCardButtons.ts,
// ConnectedAppCardButtonsSection.tsx; server routes/integrations.ts
// `/clients/:id/action-endpoint`, `.../own-server-actions`). The API is faked
// at the HTTP transport, so the reads and writes are what the tests check.
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/app_card_buttons.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/integ_fixture.dart';

const _path = '/integrations/clients/app1/action-endpoint';
const _endpoint = 'https://acme.example/actions';

Map<String, dynamic> _view(
  String state, {
  String mode = 'allow',
  String? endpoint = _endpoint,
  String? allowed,
  String? pending,
  String? changedAt,
  String? by,
}) => {
  'card_buttons': {
    'mode': mode,
    'state': state,
    'action_endpoint': endpoint,
    'pending_action_endpoint': pending,
    'allowed_action_endpoint': allowed,
    'changed_at': changedAt,
    'changed_by': by == null ? null : {'type': 'human', 'id': 'u1', 'name': by},
  },
};

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  Size size = const Size(1280, 2400),
  double textScale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('reading the answer', () {
    test('an official App on its installed page; nothing in the editor', () {
      expect(
        readCardButtons({'card_buttons': null}, installed: true),
        isA<CardButtonsOfficial>(),
      );
      expect(readCardButtons({'card_buttons': null}), isNull);
    });

    test('a view is drawn only with what its state shows', () {
      final read = readCardButtons(
        _view('allowed', allowed: _endpoint, changedAt: '2026-12-01T12:00:00Z'),
      );
      expect(read, isA<CardButtonsView>());
      final view = read! as CardButtonsView;
      expect(view.state, CardButtonsState.allowed);
      expect(view.mode, CardButtonsMode.allow);
      expect(view.allowedActionEndpoint, _endpoint);
      expect(readCardButtons(_view('not_allowed', endpoint: null)), isNull);
      expect(readCardButtons(_view('endpoint_changed')), isNull);
      expect(readCardButtons(_view('pending_review')), isNull);
      expect(
        readCardButtons({
          'card_buttons': {'mode': 'x'},
        }),
        isNull,
      );
      expect(readCardButtons('nope'), isNull);
    });
  });

  group('the row on an installed App', () {
    Future<(IntegAdapter, List<int>)> open(
      WidgetTester t,
      Object? Function() answer, {
      Size size = const Size(1280, 2400),
      double textScale = 1,
    }) async {
      final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      a.routes['GET $_path'] = (_) => answer();
      final changes = <int>[];
      await _pump(
        t,
        InstalledAppCardButtons(
          workspace: w,
          appId: 'app1',
          appName: 'Acme',
          serverName: 'Test workspace',
          onChanged: () => changes.add(changes.length),
        ),
        size: size,
        textScale: textScale,
      );
      return (a, changes);
    }

    bool on(WidgetTester t) => t
        .widget<RaftSwitch>(
          find.byKey(const ValueKey('connected-app-card-buttons-switch')),
        )
        .value;

    Future<void> flip(WidgetTester t) async {
      await t.tap(
        find.byKey(const ValueKey('connected-app-card-buttons-switch')),
      );
      await t.pumpAndSettle();
    }

    Future<void> confirm(WidgetTester t, String key) async {
      await t.tap(find.byKey(ValueKey(key)));
      await t.pumpAndSettle();
    }

    testWidgets('an App from elsewhere is allowed after its confirmation, '
        'with the endpoint in force', (t) async {
      Object? answer = _view('not_allowed');
      final (a, changes) = await open(t, () => answer);
      expect(find.text('Card buttons'), findsOne);
      expect(
        find.text(
          'Once Acme’s links unfurl into cards, members can press the buttons on them. Once allowed, Raft sends each press, and who pressed it, to Acme.',
        ),
        findsOne,
      );
      expect(
        find.text('Off. Cards still unfurl; their buttons only open links.'),
        findsOne,
      );
      expect(on(t), isFalse);
      final sent = <Object?>[];
      a.routes['PUT $_path/own-server-actions'] = (RequestOptions request) {
        sent.add(request.data);
        answer = _view(
          'allowed',
          allowed: _endpoint,
          changedAt: '2026-12-01T12:00:00Z',
          by: 'Ana',
        );
        return {'ok': true};
      };
      await flip(t);
      expect(sent, isEmpty, reason: 'nothing is allowed before the confirm');
      expect(find.text('Allow card buttons to run actions?'), findsOne);
      expect(
        find.text(
          'When a member presses a button on Acme’s cards in Test workspace, Raft sends the press, and who pressed it, to Acme.',
        ),
        findsOne,
      );
      await confirm(t, 'connected-app-card-buttons-allow-confirm');
      expect(sent, [
        {'action_endpoint': _endpoint},
      ]);
      expect(find.text('Allowed by Ana on Dec 1, 2026'), findsOne);
      expect(on(t), isTrue);
      expect(changes, isNotEmpty);
    });

    testWidgets('an endpoint that changed meanwhile is shown to allow again', (
      t,
    ) async {
      Object? answer = _view('not_allowed');
      final (a, _) = await open(t, () => answer);
      final sent = <Object?>[];
      a.routes['PUT $_path/own-server-actions'] = (RequestOptions request) {
        sent.add(request.data);
        if (sent.length == 1) {
          answer = _view('not_allowed', endpoint: 'https://acme.example/v2');
          return const IntegReply(409, {
            'code': 'action_endpoint_changed',
            'error': 'The action endpoint changed',
          });
        }
        answer = _view(
          'allowed',
          allowed: 'https://acme.example/v2',
          changedAt: '2026-12-01T12:00:00Z',
        );
        return {'ok': true};
      };
      await flip(t);
      await confirm(t, 'connected-app-card-buttons-allow-confirm');
      expect(
        find.text(
          'Acme changed where its card buttons send presses just now. Allow again to turn them on with the change.',
        ),
        findsOne,
      );
      await confirm(t, 'connected-app-card-buttons-allow-confirm');
      expect(sent.last, {'action_endpoint': 'https://acme.example/v2'});
      expect(find.text('Allowed on Dec 1, 2026'), findsOne);
    });

    testWidgets('allowed meanwhile and changed since: only Approve update '
        'approves it, so the dialog closes on the row as it is', (t) async {
      Object? answer = _view('not_allowed');
      final (a, _) = await open(t, () => answer);
      a.routes['PUT $_path/own-server-actions'] = (_) {
        answer = _view(
          'endpoint_changed',
          endpoint: 'https://acme.example/v2',
          allowed: _endpoint,
        );
        return const IntegReply(409, {'error': 'changed'});
      };
      await flip(t);
      await confirm(t, 'connected-app-card-buttons-allow-confirm');
      expect(find.text('Allow card buttons to run actions?'), findsNothing);
      expect(find.text('Waiting for update approval'), findsOne);
      expect(
        find.text(
          'This update changes where the buttons send presses. Until you approve it, they only open links.',
        ),
        findsOne,
      );
      expect(on(t), isTrue);
    });

    testWidgets('a failed allow says so in the dialog', (t) async {
      final (a, _) = await open(t, () => _view('not_allowed'));
      a.routes['PUT $_path/own-server-actions'] = (_) =>
          const IntegReply(500, {'error': 'boom'});
      await flip(t);
      await confirm(t, 'connected-app-card-buttons-allow-confirm');
      expect(find.text("Couldn't save this change. Try again."), findsOne);
    });

    testWidgets('turning an allowed App off revokes it after asking', (
      t,
    ) async {
      Object? answer = _view(
        'allowed',
        allowed: _endpoint,
        changedAt: '2026-12-01T12:00:00Z',
      );
      final (a, changes) = await open(t, () => answer);
      var withdrawn = 0;
      a.routes['DELETE $_path/own-server-actions'] = (_) {
        withdrawn++;
        answer = _view('not_allowed');
        return {'ok': true};
      };
      await flip(t);
      expect(find.text('Revoke card actions?'), findsOne);
      expect(withdrawn, 0);
      await confirm(t, 'connected-app-card-buttons-revoke-confirm');
      expect(withdrawn, 1);
      expect(on(t), isFalse);
      expect(changes, isNotEmpty);
    });

    testWidgets('an App made here switches off after asking, and back on at '
        'once', (t) async {
      Object? answer = _view('on', mode: 'own_server');
      final (a, _) = await open(t, () => answer);
      expect(on(t), isTrue);
      a.routes['DELETE $_path/own-server-actions'] = (_) {
        answer = _view('off', mode: 'own_server');
        return {'ok': true};
      };
      final sent = <Object?>[];
      a.routes['PUT $_path/own-server-actions'] = (RequestOptions request) {
        sent.add(request.data);
        answer = _view('on', mode: 'own_server');
        return {'ok': true};
      };
      await flip(t);
      expect(find.text('Switch off card buttons?'), findsOne);
      await confirm(t, 'connected-app-card-buttons-revoke-confirm');
      expect(on(t), isFalse);
      await flip(t);
      expect(find.text('Allow card buttons to run actions?'), findsNothing);
      expect(sent, [
        {'action_endpoint': _endpoint},
      ]);
      expect(on(t), isTrue);
    });

    testWidgets('an official App: what its buttons are, nothing to switch', (
      t,
    ) async {
      await open(t, () => {'card_buttons': null});
      expect(find.text('Card buttons'), findsOne);
      expect(
        find.byKey(const ValueKey('connected-app-card-buttons-switch')),
        findsNothing,
      );
    });

    testWidgets('no endpoint, or no answer: no row', (t) async {
      final (a, _) = await open(t, () => _view('no_endpoint', endpoint: null));
      expect(find.text('Card buttons'), findsNothing);
      a.routes.remove('GET $_path');
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('the row and its dialog fit a phone at text scale $scale', (
        t,
      ) async {
        await open(
          t,
          () => _view('not_allowed'),
          size: const Size(360, 800),
          textScale: scale,
        );
        expect(t.takeException(), isNull, reason: 'the row fits');
        await t.ensureVisible(
          find.byKey(const ValueKey('connected-app-card-buttons-switch')),
        );
        await flip(t);
        expect(t.takeException(), isNull, reason: 'the dialog fits');
        final allow = find.byKey(
          const ValueKey('connected-app-card-buttons-allow-confirm'),
        );
        await t.ensureVisible(allow);
        await t.pumpAndSettle();
        expect(allow.hitTestable(), findsOne);
      });
    }
  });
  group('beside Approve update on the installed detail', () {
    const notifications =
        '/integrations/marketplace/app1/install/app-notifications';
    const changed = 'https://acme.example/v2';

    /// The update waiting is only the new card-button address; [pending]
    /// says whether it still waits, for both reads.
    Map<String, dynamic> installation(bool pending) => {
      'requested_scopes': ['openid'],
      'approved_scopes': ['openid'],
      'requested_groups': <String>[],
      'approved_groups': <String>[],
      'subscribed_events': <String>[],
      'effective_groups': <String>[],
      'effective_events': <String>[],
      'app_review_pending': false,
      'approval_required': pending,
      'action_endpoint': {
        'current': changed,
        'allowed': pending ? _endpoint : changed,
        'state': pending ? 'endpoint_changed' : 'allowed',
      },
    };

    Future<IntegAdapter> detail(
      WidgetTester t,
      bool Function() pending, {
      Object? Function()? buttons,
    }) async {
      t.view.physicalSize = const Size(1280, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      a.routes['GET /integrations/marketplace'] = (_) => [
        {
          'id': 'app1',
          'clientId': 'client_app1',
          'name': 'Acme',
          'description': 'desc',
          'category': 'Developer Tools',
          'publisherName': 'Labs',
          'homepageUrl': 'https://example.com',
          'returnUrl': 'https://example.com/cb',
          'allowedScopes': ['openid'],
          'installedAt': '2026-12-01T00:00:00.000Z',
          'installationId': 'inst1',
          'privateShared': false,
          'publishStatus': 'published',
          'appNotificationGroups': <String>[],
          'appNotificationEvents': <String>[],
          'permissionApprovalRequired': pending(),
        },
      ];
      a.routes['GET /integrations/clients'] = (_) => <dynamic>[];
      a.routes['GET /integrations/overview'] = (_) => <dynamic>[];
      a.routes['GET $notifications'] = (_) => installation(pending());
      a.routes['GET $_path'] = (_) =>
          buttons?.call() ??
          (pending()
              ? _view('endpoint_changed', endpoint: changed, allowed: _endpoint)
              : _view('allowed', endpoint: changed, allowed: changed));
      await t.pumpWidget(integHost(IntegrationsView(controller: w)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('connected-apps-tab-yours')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('connected-app-item-app1')));
      await t.pumpAndSettle();
      expect(find.text('Update waiting for approval.'), findsOne);
      expect(find.text('Waiting for update approval'), findsOne);
      return a;
    }

    testWidgets('approving the update reads the card buttons again', (t) async {
      var pending = true;
      final a = await detail(t, () => pending);
      a.routes['PUT $notifications/grant'] = (_) {
        pending = false;
        return {'ok': true};
      };
      // Approve update lives in the review now (Web AppUpdateReviewDialog),
      // so Review update opens it first.
      final open = find.byKey(const ValueKey('app-update-pending-review'));
      await t.ensureVisible(open);
      await t.pumpAndSettle();
      await t.tap(open);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('app-update-review-approve')));
      await t.pumpAndSettle();
      expect(find.text('Update waiting for approval.'), findsNothing);
      expect(find.text('Waiting for update approval'), findsNothing);
    });

    testWidgets('revoking the card buttons reads the update again', (t) async {
      var pending = true;
      Object? buttons;
      final a = await detail(t, () => pending, buttons: () => buttons);
      a.routes['DELETE $_path/own-server-actions'] = (_) {
        pending = false;
        buttons = _view('not_allowed', endpoint: changed);
        return {'ok': true};
      };
      await t.ensureVisible(
        find.byKey(const ValueKey('connected-app-card-buttons-switch')),
      );
      await t.tap(
        find.byKey(const ValueKey('connected-app-card-buttons-switch')),
      );
      await t.pumpAndSettle();
      await t.tap(
        find.byKey(const ValueKey('connected-app-card-buttons-revoke-confirm')),
      );
      await t.pumpAndSettle();
      expect(find.text('Waiting for update approval'), findsNothing);
      expect(find.text('Update waiting for approval.'), findsNothing);
    });
  });
}
