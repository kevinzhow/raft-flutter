import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_auth_fixture.dart';

/// Web v1.45 RuntimeVersionLine + useRuntimeUpgrade (W45-07-09): where the
/// server offers Upgrade for a runtime (runtime_upgrade_button, evaluated by
/// the server: `runtimeUpgrade` on the runtime-auth read), its card's version
/// line shows the Computer's update check, and Upgrade runs the runtime's own
/// updater there (POST …/runtimes/:runtime/upgrade), not the Computer's.
class _Workspace extends FixtureWorkspace {
  _Workspace(super.client);
  Map<String, dynamic> view = authView();
  final posts = <(String, Object?)>[];
  final answers = <String, FutureOr<Object?> Function()>{};

  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async =>
      path.endsWith('/runtime-auth') ? view : super.query(path, query: query);

  @override
  Future<dynamic> command(String method, String path, {dynamic data}) async {
    posts.add((path, data));
    for (final entry in answers.entries) {
      if (path.endsWith(entry.key)) return entry.value();
    }
    return <String, dynamic>{};
  }

  bool posted(String suffix) => posts.any((p) => p.$1.endsWith(suffix));
}

Map<String, dynamic> machine({String version = '1.0.0'}) => {
  'id': 'c',
  'name': 'build-box',
  'isComputer': true,
  'status': 'online',
  'computerVersion': '1.4.0',
  'runtimes': ['claude'],
  'runtimeVersions': {'claude': version},
  'computerAttachedByCurrentUser': true,
};

Map<String, dynamic> _view({
  bool upgrade = true,
  Map<String, dynamic>? update,
  Map<String, dynamic> status = const {'kind': 'logged_in'},
}) => {
  ...authView(supported: ['claude'], runtimes: {'claude': status}),
  if (upgrade) 'runtimeUpgrade': true,
  if (upgrade) 'upgradableRuntimes': ['claude'],
  if (upgrade && update != null) 'runtimeUpdates': {'claude': update},
};

Map<String, dynamic> _check({bool available = true}) => {
  'kind': 'ok',
  'installed': '1.0.0',
  'latest': available ? '1.1.0' : '1.0.0',
  'updateAvailable': available,
  'checkedAt': DateTime.now()
      .subtract(const Duration(hours: 1))
      .toUtc()
      .toIso8601String(),
};

void main() {
  late _Workspace w;
  Finder key(String k) => find.byKey(ValueKey(k));
  Finder rich(String text) => find.text(text, findRichText: true);

  Future<void> mount(
    WidgetTester t,
    Map<String, dynamic> view, {
    Size size = const Size(900, 1800),
    double textScale = 1,
    bool touch = false,
    String version = '1.0.0',
  }) async {
    final client = FixtureClient();
    w = _Workspace(client)..view = view;
    addTearDown(() async {
      w.dispose();
      await client.stream.close();
      await client.dispose();
    });
    await w.entityDirectory.preload();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(
          platform: touch ? TargetPlatform.android : TargetPlatform.linux,
        ),
        home: Scaffold(
          body: ComputerDetailPanel(
            controller: w,
            machine: machine(version: version),
          ),
        ),
      ),
    );
    await settle(t, 8);
  }

  Future<void> openCard(WidgetTester t) async {
    await t.ensureVisible(key('runtime-usage-c-claude'));
    await t.tap(key('runtime-usage-c-claude'));
    await settle(t, 8);
  }

  testWidgets('the version line shows the update check, and Upgrade runs '
      "the runtime's own updater", (t) async {
    await mount(t, _view(update: _check()));
    w.answers['/runtimes/claude/upgrade'] = () => {
      'result': {'kind': 'upgraded', 'from': '1.0.0', 'to': '1.1.0'},
    };
    await openCard(t);
    expect(rich('1.0.0 → 1.1.0 available'), findsOneWidget);
    expect(key('runtime-upgrade-action'), findsOneWidget);
    expect(w.posted('/upgrade'), isFalse);

    await t.tap(key('runtime-upgrade-action'));
    await settle(t, 8);
    final upgrade = w.posts.singleWhere((p) => p.$1.endsWith('/upgrade'));
    expect(upgrade.$1, '/servers/s/machines/c/runtimes/claude/upgrade');
    expect(upgrade.$2, {'respondAsync': true});
    // Not the Computer's own upgrade.
    expect(w.posted('/computer/upgrade'), isFalse);
    expect(rich('Upgraded Claude Code from 1.0.0 to 1.1.0.'), findsOneWidget);
    // An outcome leaves no button.
    expect(key('runtime-upgrade-action'), findsNothing);
  });

  testWidgets('the latest version leaves no Upgrade', (t) async {
    await mount(t, _view(update: _check(available: false)));
    await openCard(t);
    expect(rich('1.0.0 · Latest'), findsOneWidget);
    expect(key('runtime-upgrade-action'), findsNothing);
  });

  testWidgets('a check older than a day counts as none: the bare version '
      'and Upgrade, as before', (t) async {
    await mount(
      t,
      _view(
        update: {
          ..._check(available: false),
          'checkedAt': DateTime.now()
              .subtract(const Duration(days: 2))
              .toUtc()
              .toIso8601String(),
        },
      ),
    );
    await openCard(t);
    expect(rich('1.0.0'), findsOneWidget);
    expect(key('runtime-upgrade-action'), findsOneWidget);
  });

  testWidgets('a blank version reads as none: the check stands alone, '
      'with no stray separator (Web trims it)', (t) async {
    final unavailable = {
      'kind': 'unavailable',
      'reason': 'network',
      'checkedAt': DateTime.now()
          .subtract(const Duration(hours: 1))
          .toUtc()
          .toIso8601String(),
    };
    await mount(t, _view(update: unavailable), version: '   ');
    await openCard(t);
    expect(rich("Couldn't check for updates"), findsOneWidget);
    expect(find.textContaining('·', findRichText: true), findsNothing);
  });

  testWidgets('a padded version is trimmed in the check line', (t) async {
    final managed = {
      'kind': 'unavailable',
      'reason': 'package_manager',
      'checkedAt': DateTime.now()
          .subtract(const Duration(hours: 1))
          .toUtc()
          .toIso8601String(),
    };
    await mount(t, _view(update: managed), version: ' 1.0.0 ');
    await openCard(t);
    expect(rich('1.0.0 · Updates are managed outside Raft'), findsOneWidget);
  });

  testWidgets('where the server does not offer it the card keeps the bare '
      'version and no Upgrade', (t) async {
    await mount(t, _view(upgrade: false));
    await openCard(t);
    expect(key('runtime-usage-version'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
    expect(key('runtime-upgrade-action'), findsNothing);
  });

  testWidgets('a failed request says so and offers Upgrade again', (t) async {
    await mount(t, _view(update: _check()));
    w.answers['/runtimes/claude/upgrade'] = () =>
        throw RaftApiException.response('boom', status: 500, body: {});
    await openCard(t);
    await t.tap(key('runtime-upgrade-action'));
    await settle(t, 8);
    expect(rich("Couldn't upgrade Claude Code. Try again."), findsOneWidget);
    expect(key('runtime-upgrade-action'), findsOneWidget);
  });

  testWidgets('a CLI too old to sign in offers Upgrade in place of the '
      '"update it there" guidance', (t) async {
    await mount(
      t,
      _view(status: {'kind': 'unavailable', 'reason': 'version_unsupported'}),
    );
    await openCard(t);
    expect(
      find.text(
        "This runtime's command-line tool is too old to sign in from here.",
      ),
      findsOneWidget,
    );
    expect(key('runtime-auth-install-line'), findsNothing);
    expect(key('runtime-upgrade-action'), findsOneWidget);
  });

  testWidgets('an answer for an earlier session is dropped', (t) async {
    await mount(t, _view(update: _check()));
    final answer = Completer<Object?>();
    w.answers['/runtimes/claude/upgrade'] = () => answer.future;
    await openCard(t);
    await t.tap(key('runtime-upgrade-action'));
    await settle(t);
    expect(rich('Upgrading…'), findsOneWidget);
    // Another server and back: the same subject, a later session.
    w.client
      ..selectServer('other')
      ..selectServer('s');
    answer.complete({
      'result': {'kind': 'upgraded', 'from': '1.0.0', 'to': '1.1.0'},
    });
    await settle(t, 8);
    expect(rich('Upgraded Claude Code from 1.0.0 to 1.1.0.'), findsNothing);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the version line and its outcome fit a 360x800 phone at '
        'text scale $scale', (t) async {
      await mount(
        t,
        _view(update: _check()),
        size: const Size(360, 800),
        textScale: scale,
        touch: true,
      );
      w.answers['/runtimes/claude/upgrade'] = () => {
        'result': {'kind': 'unchanged', 'version': '1.0.0'},
      };
      await openCard(t);
      expect(key('runtime-upgrade-action'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(key('runtime-upgrade-action'));
      await settle(t, 8);
      expect(
        rich(
          "The updater ran, but Claude Code's version did not change. Update it on the Computer.",
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  }
}
