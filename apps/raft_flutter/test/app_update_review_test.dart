// An installed app's update that waits on an admin (Web 1.45
// features/apps/AppUpdateReviewDialog.tsx, appUpdateReview.ts): the review
// shows a section per kind of change (login scopes, data groups, the agent
// text, the card buttons' address) at once, and Approve update sends every
// expectation Web sends (components/settings/AppNotificationsControls.tsx
// `save`: expected_scopes, expected_groups, expected_text_revision_id and
// expected_action_endpoint, lib/appPermissionExpectation.ts
// `expectedActionEndpointBody`).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/app_install_expectation.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/app_update_review.dart';
import 'package:raft_flutter/features/installed_app_permissions.dart';
import 'package:raft_flutter/features/management_support.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

const _path = '/integrations/marketplace/app-1/install/app-notifications';
const _old = 'https://garden.example/actions';
const _new = 'https://garden.example/actions/v2';
const _newer = 'https://garden.example/actions/v3';

/// The server's 409: the card-button address changed again, to [_newer].
final _addressChangedAgain = RaftApiException.response(
  'Conflict',
  status: 409,
  body: {
    'error': "This app's permissions changed",
    'code': 'APP_PERMISSIONS_CHANGED',
    'current_scopes': ['openid', 'agent:read'],
    'current_groups': ['server', 'computer'],
    'current_text_revision_id': 'garden-revision',
    'current_action_endpoint': {
      'current': _newer,
      'allowed': _old,
      'state': 'endpoint_changed',
    },
  },
);
const _addressChangedText =
    'This app changed its card button address just now. Check the new '
    'address, then approve again.';

class _Client extends ScreenFixtureClient {
  _Client(super.route) : super(user: const {'id': 'owner'}, server: 'server');

  final approvals = <Object?>[];
  Object? refusal;

  /// Holds the next grant until it completes, so a test can act while the
  /// approval is in flight.
  Future<void>? hold;

  /// A new value makes the page read the installation again, as allowing the
  /// card buttons does (Web `reloadToken`).
  final reload = ValueNotifier(0);

  /// The workspace the page is mounted on, so a test can move it to another
  /// server.
  late WorkspaceController workspace;

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) {
    if (method == 'PUT' && path == '$_path/grant') {
      approvals.add(data);
      final error = refusal;
      if (error != null) {
        refusal = null;
        return Future<dynamic>.error(error);
      }
      final waiting = hold;
      if (waiting != null) {
        hold = null;
        return waiting.then((_) => const <String, Object?>{});
      }
    }
    return super.request(method, path, data: data, query: query);
  }
}

Map<String, Object?> _state({
  bool approved = false,
  String endpoint = _new,
}) => {
  'approval_required': !approved,
  'requested_scopes': ['openid', 'agent:read'],
  'approved_scopes': approved
      ? ['openid', 'agent:read']
      : ['openid', 'profile'],
  'requested_groups': ['server', 'computer'],
  'approved_groups': approved ? ['server', 'computer'] : ['server', 'channel'],
  'prompt_text': {
    'confirmation_required': !approved,
    'confirmed': {
      'id': 'garden-old',
      'name': 'Garden',
      'when_to_use': 'Answer questions about plants.',
    },
    'current': {
      'id': 'garden-revision',
      'name': 'Garden',
      'when_to_use': 'Answer questions about the greenhouse.',
    },
  },
  'action_endpoint': {
    'current': endpoint,
    'allowed': approved ? endpoint : _old,
    'state': approved ? 'allowed' : 'endpoint_changed',
  },
};

/// The agent text an update changes, as `GET …/install/app-notifications`
/// reads it: [before] is what agents use now, [after] what approving confirms.
Map<String, Object?> _promptText({
  required Map<String, Object?>? before,
  required Map<String, Object?> after,
}) => {
  'confirmation_required': true,
  if (before != null) 'confirmed': {'id': 'garden-old', ...before},
  'current': {'id': 'garden-revision', ...after},
};

/// [state] answers each read of the installation; [shown] is what a revisit
/// paints before the first read lands.
Future<_Client> _mount(
  WidgetTester tester,
  Object? Function() state, {
  List<String?>? errors,
  List<bool>? updated,
  Map<String, Object?>? shown,
  Size size = const Size(1000, 1600),
  double textScale = 1,
}) async {
  final client = _Client((method, path, _) {
    if (path == '/feature-flags/evaluate') {
      return {
        'evaluations': [
          {'key': 'app_prompt_text_consent', 'enabled': true},
        ],
      };
    }
    if (path == _path) return state();
    return const <String, Object?>{};
  });
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 'server', 'role': 'owner'});
  client.workspace = workspace;
  if (shown != null) {
    writePageSnapshot(
      workspace,
      'integrations:installed:app-1',
      pageIdentity(workspace),
      {'state': shown, 'textConsent': true},
    );
  }
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  addTearDown(client.reload.dispose);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ValueListenableBuilder<int>(
            valueListenable: client.reload,
            builder: (_, token, _) => InstalledAppPermissions(
              controller: workspace,
              clientId: 'app-1',
              appName: 'Garden',
              developer: 'Labs',
              service: 'garden',
              topInset: 0,
              groupLabel: (group) => group,
              reloadToken: token,
              onError: (message) => errors?.add(message),
              onUpdated: ({required actionEndpoint}) async =>
                  updated?.add(actionEndpoint),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return client;
}

/// The endpoint to check, in its copyable box (which breaks it anywhere).
Finder _address(String url) => find.byWidgetPredicate(
  (widget) => widget is RaftCopyableCode && widget.command == url,
);

/// An installation whose update changes only what the arguments name, so the
/// banner's sentence names only those kinds.
Map<String, Object?> _changes({
  List<String> addedScopes = const [],
  List<String> droppedScopes = const [],
  List<String> addedGroups = const [],
  bool text = false,
  bool endpoint = false,
}) => {
  'approval_required': true,
  'requested_scopes': ['openid', ...addedScopes],
  'approved_scopes': ['openid', ...droppedScopes],
  'requested_groups': ['server', ...addedGroups],
  'approved_groups': const ['server'],
  'prompt_text': _promptText(
    before: {'name': 'Garden', 'when_to_use': 'Plants.'},
    after: {'name': 'Garden', 'when_to_use': 'The greenhouse.'},
  )..['confirmation_required'] = text,
  'action_endpoint': endpoint
      ? {'current': _new, 'allowed': _old, 'state': 'endpoint_changed'}
      : {'current': _new, 'allowed': _new, 'state': 'allowed'},
};

/// A field near the 160-code-point limit where every other word changed, so
/// the diff is many short runs: the widest a block can get.
String _longText(String mark) => [
  for (var index = 0; index < 20; index++)
    index.isEven ? 'topic$index' : '$mark$index',
].join(' ');

final _reviewButton = find.byKey(const ValueKey('app-update-pending-review'));
final _dialog = find.byKey(const ValueKey('app-update-review-dialog'));
final _approve = find.byKey(const ValueKey('app-update-review-approve'));
final _notNow = find.byKey(const ValueKey('app-update-review-not-now'));

/// Presses Review update on the banner and waits for the dialog. The banner
/// can be below the fold at a large text size, so the page scrolls to it.
Future<void> _openReview(WidgetTester tester) async {
  await tester.ensureVisible(_reviewButton);
  await tester.pumpAndSettle();
  await tester.tap(_reviewButton);
  await tester.pumpAndSettle();
  expect(_dialog, findsOneWidget, reason: 'Review update opens the review');
}

/// One field's word-by-word block as a reader sees it: each run of text with
/// its mark, `+` added (on the soft success tint), `-` removed (struck on the
/// soft danger tint) and empty for a run both versions have.
List<(String, String)> _runs(WidgetTester tester, String field) {
  final block = tester.widget<Text>(
    find.byKey(ValueKey('app-update-text-$field-words')),
  );
  return [
    for (final span in (block.textSpan! as TextSpan).children!.cast<TextSpan>())
      (
        span.style?.decoration == TextDecoration.lineThrough
            ? '-'
            : span.style?.backgroundColor != null
            ? '+'
            : '',
        span.text!,
      ),
  ];
}

void main() {
  group('Approve update expectation', () {
    test('carries the changed card-button address shown, beside the set and '
        'the text revision', () {
      expect(
        const AppInstallExpectation(
          scopes: ['openid'],
          groups: ['server'],
          textRevisionId: 'garden-revision',
          actionEndpoint: _new,
        ).body,
        {
          'expected_scopes': ['openid'],
          'expected_groups': ['server'],
          'expected_text_revision_id': 'garden-revision',
          'expected_action_endpoint': _new,
        },
      );
      expect(const AppInstallExpectation(scopes: ['openid'], groups: []).body, {
        'expected_scopes': ['openid'],
        'expected_groups': <String>[],
      });
    });

    test('sends no text revision the server gave no id for', () {
      final review = AppUpdateReview.read({
        ..._state(),
        'prompt_text': {
          'confirmation_required': true,
          'current': {'id': '', 'name': 'Garden', 'when_to_use': 'Plants.'},
        },
      }, textConsent: true);
      expect(review!.approval.textRevisionId, isNull);
      expect(
        review.approval.body,
        isNot(contains('expected_text_revision_id')),
      );
    });

    test('re-allows an address only while the app changed it', () {
      expect(
        changedActionEndpoint({
          'current': _new,
          'allowed': _old,
          'state': 'endpoint_changed',
        }),
        (current: _new, allowed: _old),
      );
      expect(
        changedActionEndpoint({
          'current': _new,
          'allowed': null,
          'state': 'endpoint_changed',
        }),
        (current: _new, allowed: null),
      );
      for (final raw in [
        {'current': _new, 'allowed': _new, 'state': 'allowed'},
        {'current': _new, 'allowed': null, 'state': 'not_allowed'},
        {'current': null, 'allowed': _old, 'state': 'endpoint_changed'},
        {'current': _new, 'state': 'something_new'},
        null,
        'endpoint_changed',
      ]) {
        expect(changedActionEndpoint(raw), isNull, reason: '$raw');
      }
    });
  });

  testWidgets('the review shows every kind of change at once and Approve '
      'update sends all of it', (tester) async {
    var approved = false;
    final client = await _mount(tester, () => _state(approved: approved));

    // The banner itself is compact: the review is behind Review update.
    expect(
      find.byKey(const ValueKey('app-update-review-scopes')),
      findsNothing,
    );
    await _openReview(tester);
    expect(find.text('By Labs'), findsOneWidget);
    for (final section in ['scopes', 'groups', 'text', 'endpoint']) {
      expect(
        find.byKey(ValueKey('app-update-review-$section')),
        findsOneWidget,
        reason: section,
      );
    }
    final scopes = find.byKey(const ValueKey('app-update-review-scopes'));
    final groups = find.byKey(const ValueKey('app-update-review-groups'));
    Finder change(Finder section, String value, String mark) => find.descendant(
      of: section,
      matching: find.byKey(ValueKey('app-update-item-$mark-$value')),
    );
    expect(change(scopes, 'agent:read', 'added'), findsOneWidget);
    expect(change(scopes, 'profile', 'removed'), findsOneWidget);
    expect(change(groups, 'computer', 'added'), findsOneWidget);
    expect(change(groups, 'channel', 'removed'), findsOneWidget);
    expect(find.text('Newly requested'), findsNWidgets(2));
    expect(find.text('Dropped'), findsNWidgets(2));
    // What it keeps is folded behind one row per kind.
    expect(change(scopes, 'openid', 'unchanged'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('app-update-review-scopes-unchanged-toggle')),
    );
    await tester.pumpAndSettle();
    expect(change(scopes, 'openid', 'unchanged'), findsOneWidget);

    // Reading the kept and added words of a field gives the text approving
    // confirms.
    expect(
      [
        for (final (mark, text) in _runs(tester, 'whenToUse'))
          if (mark != '-') text,
      ].join(),
      'Answer questions about the greenhouse.',
    );
    final endpoint = find.byKey(const ValueKey('app-update-review-endpoint'));
    expect(
      find.descendant(of: endpoint, matching: _address(_new)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: endpoint, matching: find.text(_old)),
      findsOneWidget,
    );
    expect(find.text('New address'), findsOneWidget);
    expect(
      find.text(
        'Removed permissions take effect now, without approval. Until you '
        'approve, agents keep using the current version.',
      ),
      findsOneWidget,
    );

    approved = true;
    await tester.tap(_approve);
    await tester.pumpAndSettle();
    expect(client.approvals, [
      {
        'expected_scopes': ['openid', 'agent:read'],
        'expected_groups': ['server', 'computer'],
        'expected_text_revision_id': 'garden-revision',
        'expected_action_endpoint': _new,
      },
    ]);
    // Approved: the review closes with the banner it was opened from.
    expect(_dialog, findsNothing);
    expect(_reviewButton, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('the banner names the kinds of change', () {
    const tail =
        'Until you approve, none of this takes effect and agents keep '
        'using the current version.';
    for (final (name, state, sentence) in [
      (
        'one more permission',
        _changes(addedScopes: ['agent:read']),
        'Garden asks for one more sign-in permission. $tail',
      ),
      (
        'more permissions, counted',
        _changes(addedScopes: ['agent:read', 'email']),
        'Garden asks for 2 more sign-in permissions. $tail',
      ),
      (
        'more server data',
        _changes(addedGroups: ['computer']),
        'Garden reads more server data. $tail',
      ),
      (
        'new agent text',
        _changes(text: true),
        'Garden changed its text for agents. $tail',
      ),
      (
        'a new card-button address',
        _changes(endpoint: true),
        'Garden changed where its card buttons send presses. $tail',
      ),
      (
        'two kinds',
        _changes(addedGroups: ['computer'], text: true),
        'Garden reads more server data and changed its text for agents. $tail',
      ),
      (
        'every kind, in Web\'s order',
        _changes(
          addedScopes: ['agent:read'],
          addedGroups: ['computer'],
          text: true,
          endpoint: true,
        ),
        'Garden asks for one more sign-in permission, reads more server '
            'data, changed its text for agents, and changed where its card '
            'buttons send presses. $tail',
      ),
      (
        // Dropping a permission takes effect without an approval, so the
        // banner names no kind at all.
        'nothing that waits for an approval',
        _changes(droppedScopes: ['profile']),
        'Garden has an update. Until you approve, agents keep using the '
            'current version.',
      ),
    ]) {
      testWidgets(name, (tester) async {
        await _mount(tester, () => state);
        expect(find.text(sentence), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  });

  testWidgets('the agent text reads field by field, with only the changed '
      'words marked', (tester) async {
    await _mount(
      tester,
      () => {
        ..._state(),
        'prompt_text': _promptText(
          before: {
            'name': 'Garden',
            'description': 'Plant care.',
            'when_to_use': 'Answer questions about plants.',
          },
          after: {
            'name': 'Garden Pro',
            'description': 'Plant care.',
            'when_to_use': 'Answer questions about the greenhouse.',
          },
        ),
      },
    );
    await _openReview(tester);
    expect(find.text('Text for agents · word by word'), findsOneWidget);
    expect(_runs(tester, 'name'), [('', 'Garden'), ('+', ' Pro')]);
    expect(_runs(tester, 'description'), [('', 'Plant care.')]);
    expect(_runs(tester, 'whenToUse'), [
      ('', 'Answer questions about '),
      ('-', 'plants'),
      ('+', 'the greenhouse'),
      ('', '.'),
    ]);
    // When to use has a length limit: how much of it the new text takes.
    expect(find.text('38 / 160'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a field the update fills reads as all new; one empty before '
      'and after is left out', (tester) async {
    await _mount(
      tester,
      () => {
        ..._state(),
        'prompt_text': _promptText(
          before: {'name': 'Garden', 'when_to_use': 'Plants.'},
          after: {
            'name': 'Garden',
            'description': 'Plant care for the greenhouse.',
            'when_to_use': 'Plants.',
          },
        ),
      },
    );
    await _openReview(tester);
    expect(_runs(tester, 'description'), [
      ('+', 'Plant care for the greenhouse.'),
    ]);
    expect(_runs(tester, 'whenToUse'), [('', 'Plants.')]);
    // Nothing changed in When to use, so it carries no length.
    expect(find.text('7 / 160'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('text agents never read is not compared', (tester) async {
    await _mount(tester, () => _state());
    await _openReview(tester);
    expect(find.byKey(const ValueKey('app-update-text-name')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-update-text-description')),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final scale in [1.0, 3.1]) {
    for (final open in [false, true]) {
      testWidgets(
        'the ${open ? 'review' : 'banner'} fits a 360x800 phone at text scale '
        '$scale, with a diff of many changed words',
        (tester) async {
          await _mount(
            tester,
            () => {
              ..._state(),
              'prompt_text': _promptText(
                before: {
                  'name': 'Garden',
                  'description': _longText('was'),
                  'when_to_use': _longText('old'),
                },
                after: {
                  'name': 'Garden of the long and winding greenhouse paths',
                  'description': _longText('now'),
                  'when_to_use': _longText('new'),
                },
              ),
            },
            size: const Size(360, 800),
            textScale: scale,
          );
          if (open) await _openReview(tester);
          expect(tester.takeException(), isNull, reason: 'nothing overflows');
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }

  testWidgets('Not now closes the review and leaves the update waiting', (
    tester,
  ) async {
    final client = await _mount(tester, () => _state());
    await _openReview(tester);
    await tester.tap(_notNow);
    await tester.pumpAndSettle();
    expect(_dialog, findsNothing);
    expect(_reviewButton, findsOneWidget, reason: 'it can be opened again');
    expect(client.approvals, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a review closed with Escape leaves the page reading its '
      'permissions', (tester) async {
    final errors = <String?>[];
    final client = await _mount(
      tester,
      () => _state(),
      errors: errors,
      size: const Size(390, 844),
    );
    await _openReview(tester);
    // Escape closes the review, and on a phone the sheet slides out over
    // 180ms. Something rebuilds it on its way out, as the keyboard going away
    // or a focus change does.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    tester.view.viewInsets = const FakeViewPadding(bottom: 100);
    await tester.pumpAndSettle();
    expect(_dialog, findsNothing);
    errors.clear();
    // The card buttons' change reads the installation again.
    client.reload.value++;
    await tester.pumpAndSettle();
    expect(
      errors.nonNulls,
      isEmpty,
      reason: 'the read after the closed review says nothing failed',
    );
    expect(_reviewButton, findsOneWidget, reason: 'the update still waits');
    await _openReview(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a refusal goes with the review that showed it', (tester) async {
    final client = await _mount(tester, () => _state());
    await _openReview(tester);
    client.refusal = _addressChangedAgain;
    await tester.tap(_approve);
    await tester.pumpAndSettle();
    expect(find.text(_addressChangedText), findsOneWidget);
    await tester.tap(_notNow);
    await tester.pumpAndSettle();
    await _openReview(tester);
    expect(find.text(_addressChangedText), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a second Approve update while the first is in flight sends one '
      'request', (tester) async {
    final gate = Completer<void>();
    var approved = false;
    final client = await _mount(tester, () => _state(approved: approved));
    client.hold = gate.future;
    await _openReview(tester);
    approved = true;
    await tester.tap(_approve);
    await tester.pump();
    expect(find.text('Approving...'), findsOneWidget);
    await tester.tap(_approve, warnIfMissed: false);
    await tester.tap(_notNow, warnIfMissed: false);
    await tester.pump();
    expect(client.approvals, hasLength(1));
    expect(_dialog, findsOneWidget, reason: 'a close in flight is ignored');
    gate.complete();
    await tester.pumpAndSettle();
    expect(client.approvals, hasLength(1));
    expect(_dialog, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the review closes when nothing waits for an admin any more', (
    tester,
  ) async {
    var approved = false;
    final client = await _mount(tester, () => _state(approved: approved));
    await _openReview(tester);
    // Someone else approved it; this page reads the installation again.
    approved = true;
    client.reload.value++;
    await tester.pumpAndSettle();
    expect(_dialog, findsNothing);
    expect(_reviewButton, findsNothing);
    expect(client.approvals, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an approval in flight when the page moves to another server '
      'lands nothing', (tester) async {
    final gate = Completer<void>();
    final updated = <bool>[];
    final client = await _mount(tester, () => _state(), updated: updated);
    client.hold = gate.future;
    await _openReview(tester);
    await tester.tap(_approve);
    await tester.pump();
    client.workspace.server = RaftRecord({'id': 'other', 'role': 'owner'});
    client.workspace.notifyListeners();
    await tester.pump();
    await tester.pump();
    expect(_dialog, findsNothing, reason: 'the review is not this server\'s');
    gate.complete();
    await tester.pump();
    await tester.pump();
    expect(updated, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an address the app changed again after it was shown says so '
      'and the next approval sends the new one', (tester) async {
    var endpoint = _new;
    final errors = <String?>[];
    final client = await _mount(
      tester,
      () => _state(endpoint: endpoint),
      errors: errors,
    );
    await _openReview(tester);
    client.refusal = _addressChangedAgain;
    endpoint = _newer;
    await tester.tap(_approve);
    await tester.pumpAndSettle();
    // The refusal stays where Approve update was pressed, and so does the
    // review: the page's own notice says nothing.
    expect(_dialog, findsOneWidget);
    expect(
      find.descendant(of: _dialog, matching: find.text(_addressChangedText)),
      findsOneWidget,
    );
    expect(errors, isNot(contains(_addressChangedText)));
    expect(_address(_newer), findsOneWidget);
    await tester.tap(_approve);
    await tester.pumpAndSettle();
    expect(
      [
        for (final body in client.approvals)
          (body! as Map)['expected_action_endpoint'],
      ],
      [_new, _newer],
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a read that started before Approve update and lands after it '
      'changes nothing', (tester) async {
    final first = Completer<Object?>();
    var reads = 0, approved = false;
    await _mount(
      tester,
      () => ++reads == 1 ? first.future : _state(approved: approved),
      shown: _state(),
    );
    final waiting = find.text('Update waiting for approval.');
    expect(
      _reviewButton,
      findsOneWidget,
      reason: 'the revisit paints its snapshot',
    );
    await _openReview(tester);
    approved = true;
    await tester.tap(_approve);
    await tester.pumpAndSettle();
    expect(waiting, findsNothing);
    // The first read, from before the approval, answers only now.
    first.complete(_state());
    await tester.pumpAndSettle();
    expect(waiting, findsNothing);
    expect(_dialog, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('when the read after a changed address fails, the address the '
      'server answered with is shown', (tester) async {
    var down = false;
    final errors = <String?>[];
    final client = await _mount(
      tester,
      () => down
          ? Future<Object?>.error(
              RaftApiException.response(
                'Down',
                status: 503,
                body: {'error': 'Down'},
              ),
            )
          : _state(),
      errors: errors,
    );
    await _openReview(tester);
    client.refusal = _addressChangedAgain;
    down = true;
    await tester.tap(_approve);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: _dialog, matching: find.text(_addressChangedText)),
      findsOneWidget,
    );
    expect(_address(_newer), findsOneWidget);
    expect(_address(_new), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a read that takes the review away while an approval is in '
      'flight lets no second approval out', (tester) async {
    final gate = Completer<void>();
    var approved = false;
    final client = await _mount(tester, () => _state(approved: approved));
    await _openReview(tester);
    client.hold = gate.future;
    await tester.tap(_approve);
    await tester.pump();
    expect(client.approvals, hasLength(1));
    // The card buttons' change reads the installation again: one read says
    // nothing waits, so the review goes, and a later one says an update does.
    approved = true;
    client.reload.value++;
    await tester.pumpAndSettle();
    expect(_dialog, findsNothing);
    approved = false;
    client.reload.value++;
    await tester.pumpAndSettle();
    // Opened by hand: the approval still out spins in the review, so the
    // frames never settle.
    await tester.tap(_reviewButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_dialog, findsOneWidget);
    expect(
      find.text('Approving...'),
      findsOneWidget,
      reason: 'the approval it started is still out',
    );
    expect(tester.widget<RaftButton>(_approve).onPressed, isNull);
    await tester.tap(_approve, warnIfMissed: false);
    await tester.pump();
    expect(client.approvals, hasLength(1));
    gate.complete();
    await tester.pumpAndSettle();
    expect(client.approvals, hasLength(1));
    expect(
      _dialog,
      findsOneWidget,
      reason: 'this review\'s update was never approved, so it stays',
    );
    expect(tester.widget<RaftButton>(_approve).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a refusal that lands after a read took its review away does '
      'not show in the next review', (tester) async {
    final gate = Completer<void>();
    var approved = false;
    final client = await _mount(tester, () => _state(approved: approved));
    await _openReview(tester);
    client.hold = gate.future.then((_) => throw _addressChangedAgain);
    await tester.tap(_approve);
    await tester.pump();
    // Someone else approved it; this page's next read takes the review away.
    approved = true;
    client.reload.value++;
    await tester.pumpAndSettle();
    expect(_dialog, findsNothing);
    // Only now does the server refuse the approval that review asked for.
    gate.complete();
    await tester.pumpAndSettle();
    // A later, different update arrives and the admin opens its review.
    approved = false;
    client.reload.value++;
    await tester.pumpAndSettle();
    await _openReview(tester);
    expect(
      find.text(_addressChangedText),
      findsNothing,
      reason: 'the refusal belongs to the review that asked for it',
    );
    expect(find.text('Approving...'), findsNothing, reason: 'no stuck label');
    expect(tester.widget<RaftButton>(_approve).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
