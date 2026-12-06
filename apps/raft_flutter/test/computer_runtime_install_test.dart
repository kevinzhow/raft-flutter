import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_auth_fixture.dart';

/// Web v1.45 MachineRuntimeChips InstallCard + useRuntimeInstall
/// (W45-07-08): a runtime the Computer does not have and the server offers to
/// install opens a card with Install; Install reads the plan
/// (POST …/runtimes/:runtime/install-plan), shows the exact steps, and only
/// the person's confirm runs it (POST …/install). The outcome, and on a
/// failure the installer's last lines and the steps to run by hand, show
/// under the chips.
class _Workspace extends FixtureWorkspace {
  _Workspace(super.client);
  Map<String, dynamic> view = authView();

  /// Every POST, in order: its path and body.
  final posts = <(String, Object?)>[];

  /// POST answers by path suffix.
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

Map<String, dynamic> machine({String id = 'c'}) => {
  'id': id,
  'name': 'build-box',
  'isComputer': true,
  'status': 'online',
  'computerVersion': '1.4.0',
  'runtimes': ['claude'],
  'computerAttachedByCurrentUser': true,
};

const _plan = {
  'plan': {
    'kind': 'plan',
    'steps': ['curl -fsSL https://chatgpt.com/codex/install.sh | sh'],
    'source': 'https://developers.openai.com/codex/cli',
  },
};

Map<String, dynamic> _offering({bool install = true}) => {
  ...authView(
    supported: ['claude', 'codex'],
    runtimes: {
      'claude': {'kind': 'logged_in'},
    },
  ),
  if (install) 'runtimeInstall': true,
  if (install) 'installableRuntimes': ['codex'],
};

void main() {
  late _Workspace w;
  Finder key(String k) => find.byKey(ValueKey(k));
  Finder rich(String text) => find.text(text, findRichText: true);

  Future<void> mount(
    WidgetTester t, {
    Map<String, dynamic>? view,
    Size size = const Size(900, 1800),
    double textScale = 1,
    bool touch = false,
    ValueNotifier<String>? machineId,
  }) async {
    final client = FixtureClient();
    w = _Workspace(client)..view = view ?? _offering();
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
    final id = machineId ?? ValueNotifier('c');
    addTearDown(id.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(
          platform: touch ? TargetPlatform.android : TargetPlatform.linux,
        ),
        home: Scaffold(
          body: ValueListenableBuilder<String>(
            valueListenable: id,
            // The same panel moves to another Computer (didUpdateWidget).
            builder: (_, id, _) => ComputerDetailPanel(
              controller: w,
              machine: machine(id: id),
            ),
          ),
        ),
      ),
    );
    await settle(t, 8);
  }

  Future<void> showAll(WidgetTester t) async {
    await t.ensureVisible(key('machine-runtime-show-all'));
    await t.tap(key('machine-runtime-show-all'));
    await settle(t);
  }

  /// Opens Codex's card and presses Install.
  Future<void> pressInstall(WidgetTester t) async {
    await showAll(t);
    await t.tap(key('machine-runtime-chip-codex'));
    await settle(t);
    expect(key('machine-runtime-chip-codex-card'), findsOneWidget);
    expect(
      rich('Codex CLI is not installed on this Computer.'),
      findsOneWidget,
    );
    await t.tap(key('machine-runtime-install-codex'));
    await settle(t, 10);
  }

  testWidgets('Install shows the plan first and runs it only on confirm', (
    t,
  ) async {
    await mount(t);
    w.answers['/runtimes/codex/install-plan'] = () => _plan;
    w.answers['/runtimes/codex/install'] = () => {
      'result': {'kind': 'installed', 'version': '0.9.0'},
    };
    await pressInstall(t);

    expect(
      w.posted('/servers/s/machines/c/runtimes/codex/install-plan'),
      isTrue,
    );
    // Nothing runs on the Computer before the person confirms.
    expect(w.posted('/runtimes/codex/install'), isFalse);
    expect(key('runtime-install-dialog'), findsOneWidget);
    expect(rich('Install Codex CLI?'), findsOneWidget);
    expect(
      rich(
        "build-box will run Codex CLI's official installer, which downloads the latest version:",
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: key('runtime-install-steps'),
        matching: rich('curl -fsSL https://chatgpt.com/codex/install.sh | sh'),
      ),
      findsOneWidget,
    );
    expect(key('runtime-install-source'), findsOneWidget);

    await t.tap(key('runtime-install-confirm'));
    await settle(t, 10);
    final install = w.posts.lastWhere(
      (p) => p.$1.endsWith('/runtimes/codex/install'),
    );
    expect(install.$1, '/servers/s/machines/c/runtimes/codex/install');
    // Only the runtime is named; the page reads a failure's reason and tail.
    expect(install.$2, {
      'failureReason': true,
      'outputTail': true,
      'respondAsync': true,
    });
    expect(key('runtime-install-dialog'), findsNothing);
    expect(rich('Installed Codex CLI 0.9.0.'), findsOneWidget);
  });

  testWidgets('Cancel drops the plan and runs nothing', (t) async {
    await mount(t);
    w.answers['/runtimes/codex/install-plan'] = () => _plan;
    await pressInstall(t);
    await t.tap(rich('Cancel'));
    await settle(t);
    expect(key('runtime-install-dialog'), findsNothing);
    expect(w.posted('/runtimes/codex/install'), isFalse);
    expect(key('runtime-install-outcome'), findsNothing);
  });

  testWidgets('a failed install says why, then its last lines of output and '
      'the steps to run by hand', (t) async {
    await mount(t);
    w.answers['/runtimes/codex/install-plan'] = () => _plan;
    w.answers['/runtimes/codex/install'] = () => {
      'result': {
        'kind': 'failed',
        'exitCode': 2,
        'reason': 'installer_failed',
        'outputTail': 'error: permission denied: ~/.local/bin',
      },
    };
    await pressInstall(t);
    await t.tap(key('runtime-install-confirm'));
    await settle(t, 10);
    expect(
      rich(
        "Codex CLI's installer stopped with error code 2, so it is still not installed.",
      ),
      findsOneWidget,
    );
    expect(rich('Last lines of the install output:'), findsOneWidget);
    expect(rich('error: permission denied: ~/.local/bin'), findsOneWidget);
    expect(key('runtime-install-failed-manual'), findsOneWidget);
    expect(
      find.descendant(
        of: key('runtime-install-failed-steps'),
        matching: rich('curl -fsSL https://chatgpt.com/codex/install.sh | sh'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a plan the Computer will not run shows its steps to run by '
      'hand, with Close and no Install', (t) async {
    await mount(t);
    w.answers['/runtimes/codex/install-plan'] = () => {
      'plan': {
        'kind': 'unsupported',
        'reason': 'requires_privileges',
        'steps': ['sudo npm install -g @openai/codex'],
      },
    };
    await pressInstall(t);
    expect(rich('Install Codex CLI yourself'), findsOneWidget);
    expect(
      rich(
        "Codex CLI's installer needs administrator rights, so it can't run from here.",
      ),
      findsOneWidget,
    );
    expect(rich('Cancel'), findsNothing);
    await t.tap(key('runtime-install-confirm'));
    await settle(t);
    expect(key('runtime-install-dialog'), findsNothing);
    expect(w.posted('/runtimes/codex/install'), isFalse);
  });

  testWidgets('a refusal says it under the chips', (t) async {
    await mount(t);
    w.answers['/runtimes/codex/install-plan'] = () =>
        throw RaftApiException.response(
          'Update this Computer',
          status: 409,
          body: {'code': 'computer_upgrade_required'},
        );
    await pressInstall(t);
    expect(key('runtime-install-dialog'), findsNothing);
    expect(
      rich(
        'This Computer is too old to install runtimes from here. Update the Computer first.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('where the server does not offer Install the chip stays a '
      'plain badge', (t) async {
    await mount(t, view: _offering(install: false));
    await showAll(t);
    expect(key('machine-runtime-chip-codex'), findsOneWidget);
    await t.tap(key('machine-runtime-chip-codex'));
    await settle(t);
    expect(key('machine-runtime-chip-codex-card'), findsNothing);
    expect(key('machine-runtime-install-codex'), findsNothing);
    expect(w.posts.where((p) => p.$1.contains('/runtimes/')), isEmpty);
  });

  testWidgets('on a phone a tap on the chip is the Install press', (t) async {
    await mount(t, touch: true, size: const Size(360, 800));
    w.answers['/runtimes/codex/install-plan'] = () => _plan;
    await showAll(t);
    await t.tap(key('machine-runtime-chip-codex'));
    await settle(t, 10);
    expect(key('runtime-install-dialog'), findsOneWidget);
    expect(w.posted('/runtimes/codex/install'), isFalse);
  });

  testWidgets('a plan that arrives after the page moved to another Computer '
      'or session opens nothing', (t) async {
    final id = ValueNotifier('c');
    await mount(t, machineId: id);
    final plan = Completer<Object?>();
    w.answers['/runtimes/codex/install-plan'] = () => plan.future;
    await pressInstall(t);
    id.value = 'd';
    await settle(t);
    plan.complete(_plan);
    await settle(t, 10);
    expect(key('runtime-install-dialog'), findsNothing);

    // The same Computer, but the session changed while the plan was read.
    id.value = 'c';
    await settle(t);
    final again = Completer<Object?>();
    w.answers['/runtimes/codex/install-plan'] = () => again.future;
    await pressInstall(t);
    // Another server and back: the same subject, a later session.
    w.client
      ..selectServer('other')
      ..selectServer('s');
    again.complete(_plan);
    await settle(t, 10);
    expect(key('runtime-install-dialog'), findsNothing);
    expect(w.posted('/runtimes/codex/install'), isFalse);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the row, the dialog and a failed outcome fit a 360x800 '
        'phone at text scale $scale', (t) async {
      await mount(t, touch: true, size: const Size(360, 800), textScale: scale);
      w.answers['/runtimes/codex/install-plan'] = () => _plan;
      w.answers['/runtimes/codex/install'] = () => {
        'result': {
          'kind': 'failed',
          'exitCode': null,
          'outputTail':
              'curl: (6) Could not resolve host: chatgpt.com\n'
              'installer: a-very-long-unbroken-token-${'x' * 120}',
        },
      };
      await showAll(t);
      expect(t.takeException(), isNull);
      await t.tap(key('machine-runtime-chip-codex'));
      await settle(t, 10);
      expect(key('runtime-install-dialog'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.ensureVisible(key('runtime-install-confirm'));
      await t.tap(key('runtime-install-confirm'));
      await settle(t, 10);
      expect(key('runtime-install-failed-output-tail'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
