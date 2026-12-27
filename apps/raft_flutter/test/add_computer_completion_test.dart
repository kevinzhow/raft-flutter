import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/add_computer_dialog.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

/// The waiting banner's spinner never stops animating, so settle by time.
Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

bool _showsCommand(WidgetTester t, String part) => t
    .widgetList<RaftCopyableCode>(find.byType(RaftCopyableCode))
    .any((code) => code.command.contains(part));

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s');
  }
  final stream = StreamController<RaftEvent>.broadcast(sync: true);
  static final pairId = '-${'A' * 42}';
  static final replacementId = 'B' * 43;
  final pairingCalls = <(String, dynamic)>[];
  bool pairingEnabled = false,
      pairingUnavailable = false,
      requestPaired = false,
      alreadyAttached = false,
      alreadyAttachedNamed = true;
  String? pairingMachineName = 'workstation';
  String? pairingHostname = 'workstation.local';
  int approvalFailures = 0;
  int pairingCreates = 0;
  Completer<void>? holdPairCreation;

  @override
  bool get signedIn => pairingEnabled || super.signedIn;

  @override
  Future<dynamic> requestForAccount(
    String method,
    String path, {
    dynamic data,
    bool waitOut429 = true,
  }) async {
    expect(method, 'POST');
    expect(waitOut429, isFalse);
    pairingCalls.add((path, data));
    switch (path) {
      case '/servers/s/computer-pairings':
        if (pairingUnavailable) {
          throw RaftApiException.response(
            'Installer has no pairing support.',
            status: 409,
            body: {'code': 'computer_pairing_unavailable'},
          );
        }
        pairingCreates++;
        await holdPairCreation?.future;
        return {
          'pairingId': pairingCreates == 1 ? pairId : replacementId,
          'pairingRef': 'pair-ref-$pairingCreates',
          'serverId': 's',
          'expiresAt': '2099-01-01T00:00:00Z',
        };
      case '/computer-pairings/status':
        return {
          'pairingRef': data['pairingId'] == pairId
              ? 'pair-ref-1'
              : 'pair-ref-2',
          'serverId': 's',
          'state': requestPaired && data['pairingId'] == pairId
              ? 'requested'
              : alreadyAttached && data['pairingId'] == pairId
              ? 'already_attached'
              : 'waiting',
          if (alreadyAttached &&
              alreadyAttachedNamed &&
              data['pairingId'] == pairId)
            'machine': {'id': 'existing', 'name': 'studio'},
          if (requestPaired && data['pairingId'] == pairId)
            'request': {
              'userCode': 'ABCD-1234',
              'approvalTicket': 'server-ticket',
              'requestedAt': '2026-12-10T00:00:00Z',
              'clientName': 'raft-computer',
              'requester': {'ip': '192.0.2.1'},
              'grant': {
                'kind': 'computer_attach',
                'machineName': pairingMachineName,
                'hostname': pairingHostname,
                'os': 'Linux x64',
              },
            },
        };
      case '/computer-pairings/approve':
        if (approvalFailures > 0) {
          approvalFailures--;
          throw RaftApiException.response('Service unavailable', status: 503);
        }
        return {'ok': true, 'action': 'approved'};
      case '/computer-pairings/cancel':
      case '/computer-pairings/renew':
        return {'ok': true};
    }
    throw StateError('Unexpected pairing request: $path');
  }

  @override
  Stream<RaftEvent> get events => stream.stream;
}

class _Workspace extends WorkspaceController {
  _Workspace(super.client);
  List<Map<String, dynamic>> machines = [];
  final commands = <(String, String, dynamic)>[];
  final reads = <String>[];
  bool failRead = false, failRename = false;
  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    reads.add(path);
    if (path.endsWith('/machines')) {
      if (failRead) throw const RaftApiException('Temporary read failure.');
      return {'machines': machines.map(Map<String, dynamic>.from).toList()};
    }
    return <dynamic>[];
  }

  @override
  Future<dynamic> command(String method, String path, {dynamic data}) async {
    commands.add((method, path, data));
    if (method == 'PATCH' && failRename) {
      throw RaftApiException.response(
        'Could not save computer name.',
        status: 503,
        body: {'error': 'Could not save computer name.'},
      );
    }
    return <String, dynamic>{};
  }
}

Map<String, dynamic> _computer(
  String id, {
  bool online = true,
  bool owned = true,
  bool computer = true,
}) => {
  'id': id,
  'name': id,
  'hostname': '$id-host',
  'os': 'linux',
  'status': online ? 'online' : 'offline',
  'isComputer': computer,
  'computerAttachedByCurrentUser': owned,
};

class _Fixture {
  final c = _Client();
  late final w = _Workspace(c)
    ..server = RaftRecord({'id': 's', 'role': 'owner', 'slug': 'fixture'});

  Future<void> open(
    WidgetTester t, {
    bool dark = false,
    double width = 1280,
    double height = 900,
    Locale locale = const Locale('en'),
    ValueChanged<String>? onOpen,
  }) async {
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      w.dispose();
      await c.stream.close();
      await c.dispose();
    });
    await w.entityDirectory.preload();
    await t.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: [locale],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: raftTheme(dark: dark, locale: locale),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: RaftButton(
                label: 'Open computers',
                onPressed: () =>
                    showAddComputerDialog(context, w, onOpenComputer: onOpen),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open computers'));
    await _settle(t);
  }

  Future<void> event(WidgetTester t) async {
    c.stream.add(const RaftEvent('machine:created', {'machineId': 'actual'}));
    await t.pump(const Duration(milliseconds: 200));
    await _settle(t);
  }

  Future<void> requestPairingReview(WidgetTester t) async {
    c.requestPaired = true;
    c.stream.add(
      const RaftEvent('computer_pairing:requested', {
        'pairingRef': 'pair-ref-1',
      }),
    );
    await _settle(t);
  }

  int get computerReads => w.reads.where((p) => p.endsWith('/machines')).length;
}

void main() {
  final review = find.byKey(const ValueKey('add-computer-pairing-review'));
  final approve = find.byKey(const ValueKey('add-computer-pairing-approve'));
  final deny = find.byKey(const ValueKey('add-computer-pairing-deny'));

  for (final (locale, labels) in const [
    (Locale('en'), ['Computer', 'OS', 'Server', 'Code', 'From']),
    (Locale('zh', 'CN'), ['计算机', 'OS', '服务器', '代码', '来自']),
    (Locale('zh', 'TW'), ['電腦', '作業系統', '伺服器', '驗證碼', '來自']),
    (Locale('ko'), ['컴퓨터', 'OS', '서버', '코드', '접속 위치']),
    (Locale('ja'), ['コンピューター', 'OS', 'サーバー', 'コード', '接続元']),
    (Locale('ru'), ['Компьютер', 'ОС', 'Сервер', 'Код', 'Откуда']),
    (
      Locale('es'),
      ['Computadora', 'Sistema operativo', 'Servidor', 'Código', 'Desde'],
    ),
    (Locale('pt', 'BR'), ['Computador', 'SO', 'Servidor', 'Código', 'De']),
  ]) {
    testWidgets('pairing review renders localized facts ($locale)', (t) async {
      final f = _Fixture()..c.pairingEnabled = true;
      await f.open(t, locale: locale);
      await f.requestPairingReview(t);
      for (final label in labels) {
        expect(
          find.descendant(of: review, matching: find.text(label)),
          findsOneWidget,
        );
      }
      expect(find.text('workstation · workstation.local'), findsOneWidget);
      expect(find.text('192.0.2.1'), findsOneWidget);
    });
  }

  testWidgets('unnamed pairing can still be reviewed and approved', (t) async {
    final f = _Fixture();
    f.c
      ..pairingEnabled = true
      ..pairingMachineName = null
      ..pairingHostname = null;
    await f.open(t, locale: const Locale('zh', 'TW'));
    await f.requestPairingReview(t);

    expect(
      find.descendant(of: review, matching: find.text('未提供')),
      findsOneWidget,
    );
    expect(deny.hitTestable(), findsOneWidget);
    await t.tap(approve);
    await _settle(t);
    expect(
      f.c.pairingCalls.singleWhere((call) => call.$1.endsWith('/approve')).$2,
      {
        'pairingId': _Client.pairId,
        'approve': true,
        'approvalTicket': 'server-ticket',
      },
    );
  });

  for (final (width, height, dark, locale, refusalLabel) in const [
    (390.0, 844.0, false, Locale('en'), 'Device login could not be approved.'),
    (390.0, 844.0, true, Locale('zh', 'CN'), '无法批准设备登录。'),
    (1280.0, 900.0, false, Locale('en'), 'Device login could not be approved.'),
  ]) {
    testWidgets(
      'pairing refusal stays readable beside retry ($width, $locale)',
      (t) async {
        final f = _Fixture();
        f.c
          ..pairingEnabled = true
          ..approvalFailures = 1;
        await f.open(
          t,
          width: width,
          height: height,
          dark: dark,
          locale: locale,
        );
        await f.requestPairingReview(t);
        await t.ensureVisible(approve);
        await _settle(t);
        expect(approve.hitTestable(), findsOneWidget);
        await t.tap(approve);
        await _settle(t);

        final refusal = find.descendant(
          of: review,
          matching: find.text(refusalLabel),
        );
        final banner = find.ancestor(
          of: refusal,
          matching: find.byType(RaftBanner),
        );
        final rows = find.descendant(
          of: review,
          matching: find.byType(RaftKeyValueRow),
        );
        expect(refusal.hitTestable(), findsOneWidget);
        expect(approve.hitTestable(), findsOneWidget);
        expect(deny.hitTestable(), findsOneWidget);
        expect([
          for (var i = 1; i < rows.evaluate().length; i++)
            t.getTopLeft(rows.at(i)).dy - t.getBottomLeft(rows.at(i - 1)).dy,
        ], everyElement(closeTo(12, .1)));
        expect(
          t.getTopLeft(banner).dy - t.getBottomLeft(rows.last).dy,
          closeTo(16, .1),
        );
        await t.tap(approve);
        await _settle(t);
        expect(
          f.c.pairingCalls.where((call) => call.$1.endsWith('/approve')),
          hasLength(2),
        );
        expect(review, findsNothing);
      },
    );
  }

  testWidgets('the one-paste command opens the linked Add Computer approval', (
    t,
  ) async {
    final f = _Fixture();
    f.c.pairingEnabled = true;
    await f.open(t, width: 390);
    expect(f.c.pairingCalls, isNotEmpty);
    expect(f.c.pairingCalls.first.$1, '/servers/s/computer-pairings');
    expect(f.c.pairingCalls.first.$2, {'channel': 'main'});
    final command = '--pair=${_Client.pairId}';
    expect(_showsCommand(t, command), isTrue);

    f.c.requestPaired = true;
    f.c.stream.add(
      const RaftEvent('computer_pairing:requested', {
        'pairingRef': 'some-other-window',
      }),
    );
    await _settle(t);
    const review = ValueKey('add-computer-pairing-review');
    expect(find.byKey(review), findsNothing);

    f.c.stream.add(
      const RaftEvent('computer_pairing:requested', {
        'pairingRef': 'pair-ref-1',
      }),
    );
    await _settle(t);
    expect(find.byKey(review), findsOneWidget);
    expect(find.text('workstation · workstation.local'), findsOneWidget);
    expect(find.text('ABCD-1234'), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(_showsCommand(t, command), isFalse);
    expect(
      f.c.pairingCalls.where((call) => call.$1.endsWith('/approve')),
      isEmpty,
    );

    final approvalButton = find.byKey(
      const ValueKey('add-computer-pairing-approve'),
    );
    await t.ensureVisible(approvalButton);
    await t.tap(approvalButton);
    await _settle(t);
    final approval = f.c.pairingCalls.singleWhere(
      (call) => call.$1.endsWith('/approve'),
    );
    expect(approval.$1, '/computer-pairings/approve');
    expect(approval.$2, {
      'pairingId': _Client.pairId,
      'approve': true,
      'approvalTicket': 'server-ticket',
    });
    expect(find.byKey(review), findsNothing);
    expect(_showsCommand(t, command), isFalse);
  });

  testWidgets(
    'conflict ends the old review and close cancels its replacement',
    (t) async {
      final f = _Fixture();
      f.c.pairingEnabled = true;
      await f.open(t);
      const review = ValueKey('add-computer-pairing-review');
      expect(find.byKey(review), findsNothing);
      f.c.requestPaired = true;
      await t.pump(const Duration(seconds: 10));
      await _settle(t);
      expect(find.byKey(review), findsOneWidget);

      f.c.stream.add(
        const RaftEvent('computer_pairing:voided', {
          'pairingRef': 'pair-ref-1',
          'reason': 'conflict',
        }),
      );
      await _settle(t);
      expect(find.byKey(review), findsNothing);
      expect(
        find.textContaining('This command was used more than once'),
        findsOneWidget,
      );
      expect(_showsCommand(t, '--pair=${_Client.replacementId}'), isTrue);
      expect(_showsCommand(t, '--pair=${_Client.pairId}'), isFalse);

      await t.tap(find.widgetWithText(RaftButton, 'Cancel'));
      await _settle(t);
      final canceled = f.c.pairingCalls.singleWhere(
        (call) => call.$1.endsWith('/cancel'),
      );
      expect(canceled.$1, '/computer-pairings/cancel');
      expect(canceled.$2, {'pairingId': _Client.replacementId});
      expect(
        f.c.pairingCalls.where((call) => call.$1.endsWith('/approve')),
        isEmpty,
      );
    },
  );

  for (final named in [true, false]) {
    testWidgets('a command run on an attached Computer says so and opens it '
        '(named: $named)', (t) async {
      final f = _Fixture();
      f.c
        ..pairingEnabled = true
        ..alreadyAttached = true
        ..alreadyAttachedNamed = named;
      final opened = <String>[];
      await f.open(t, onOpen: opened.add);
      f.c.stream.add(
        const RaftEvent('computer_pairing:already_attached', {
          'pairingRef': 'pair-ref-1',
        }),
      );
      await _settle(t);
      expect(
        find.byKey(const ValueKey('add-computer-already-attached')),
        findsOneWidget,
      );
      expect(find.text('Already connected'), findsOneWidget);
      expect(
        find.text(
          named
              ? 'The Computer you ran the command on is already connected to this server: studio'
              : 'The Computer you ran the command on is already connected to this server.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('add-computer-waiting')), findsNothing);
      await t.tap(find.widgetWithText(RaftButton, 'Done'));
      await _settle(t);
      expect(opened, named ? ['existing'] : isEmpty);
      expect(find.byKey(const ValueKey('computer-dialog')), findsNothing);
    });
  }

  testWidgets('unsupported pairing leaves the existing command', (t) async {
    final f = _Fixture();
    f.c.pairingEnabled = true;
    f.c.pairingUnavailable = true;
    await f.open(t);
    expect(f.c.pairingCalls, hasLength(1));
    expect(_showsCommand(t, 'sh -s -- --setup /fixture'), isTrue);
    expect(_showsCommand(t, '--pair='), isFalse);
  });

  testWidgets('a create that finishes after close is canceled by its owner', (
    t,
  ) async {
    final f = _Fixture();
    f.c.pairingEnabled = true;
    f.c.holdPairCreation = Completer<void>();
    await f.open(t);
    await t.tap(find.widgetWithText(RaftButton, 'Cancel'));
    await _settle(t);
    f.c.holdPairCreation!.complete();
    await _settle(t);
    expect(f.c.pairingCalls.map((call) => call.$1), [
      '/servers/s/computer-pairings',
      '/computer-pairings/cancel',
    ]);
    expect(f.c.pairingCalls.last.$2, {'pairingId': _Client.pairId});
  });

  testWidgets('late computer details replace loading and prefill the name', (
    t,
  ) async {
    final f = _Fixture();
    await f.open(t);
    f.w.machines = [
      _computer('actual')
        ..remove('hostname')
        ..remove('os'),
    ];
    await f.event(t);
    expect(find.textContaining('Unknown OS'), findsNothing);
    expect(
      find.byKey(const ValueKey('add-computer-details-loading')),
      findsOneWidget,
    );
    expect(
      t.widget<TextField>(find.byType(TextField)).decoration!.hintText,
      'Computer name',
    );
    expect(
      t.widget<RaftButton>(find.widgetWithText(RaftButton, 'Done')).disabled,
      isTrue,
    );
    f.c.stream.add(
      const RaftEvent('machine:capabilities', {
        'machineId': 'actual',
        'hostname': 'actual-host',
        'os': 'macOS',
      }),
    );
    await _settle(t);
    expect(find.text('actual-host — macOS'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('add-computer-details-loading')),
      findsNothing,
    );
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'actual-host',
    );
    await t.tap(find.widgetWithText(RaftButton, 'Done'));
    await _settle(t);
    expect(find.byType(RaftAddComputerDialog), findsNothing);
    expect(f.w.commands.where((c) => c.$1 == 'DELETE'), isEmpty);
    expect(f.w.commands.where((c) => c.$1 == 'POST'), isEmpty);
  });

  testWidgets('details recovery preserves a name the user has already typed', (
    t,
  ) async {
    final f = _Fixture();
    await f.open(t);
    f.w.machines = [_computer('actual')..remove('os')];
    await f.event(t);
    await t.enterText(find.byType(TextField), 'My chosen name');
    f.w.machines = [_computer('actual')..['os'] = 'macOS'];
    // No socket event: the incomplete details must keep the recovery poll.
    await t.pump(const Duration(seconds: 3));
    await _settle(t);
    expect(find.text('actual-host — macOS'), findsOneWidget);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'My chosen name',
    );
    await t.tap(find.widgetWithText(RaftButton, 'Done'));
    await _settle(t);
    expect(find.byType(RaftAddComputerDialog), findsNothing);
    expect(f.w.commands.singleWhere((c) => c.$1 == 'PATCH').$3, {
      'name': 'My chosen name',
    });
  });

  for (final dark in raftThemeMatrix([false, true])) {
    for (final width in [390.0, 1280.0]) {
      testWidgets(
        '${dark ? 'dark' : 'light'}/$width the real Computer connects without any registration and Done targets its identity',
        (t) async {
          final f = _Fixture();
          await f.open(t, dark: dark, width: width);
          expect(
            find.text('Waiting for computer to connect...'),
            findsOneWidget,
          );
          f.w.machines = [_computer('actual')];
          await f.event(t);
          expect(find.text('Computer connected'), findsOneWidget);
          expect(find.text('Waiting for computer to connect...'), findsNothing);
          expect(
            find.byKey(const ValueKey('add-computer-confirm-match')),
            findsNothing,
          );
          expect(
            t.widget<TextField>(find.byType(TextField)).controller!.text,
            'actual-host',
          );
          await t.enterText(find.byType(TextField), 'My connected computer');
          await t.tap(find.widgetWithText(RaftButton, 'Done'));
          await _settle(t);
          expect(find.byType(RaftAddComputerDialog), findsNothing);
          final rename = f.w.commands.singleWhere((c) => c.$1 == 'PATCH');
          expect(rename.$2, '/servers/s/machines/actual');
          expect(rename.$3, {'name': 'My connected computer'});
          expect(f.w.commands.where((c) => c.$1 == 'DELETE'), isEmpty);
          expect(f.w.commands.where((c) => c.$1 == 'POST'), isEmpty);
          final reads = f.computerReads;
          await t.pump(const Duration(seconds: 10));
          expect(
            f.computerReads,
            reads,
            reason: 'closed dialog leaves no fallback poll',
          );
          expect(t.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'a dropped event and a failed recovery read retry without inventing success',
    (t) async {
      final f = _Fixture();
      await f.open(t);
      f.w.failRead = true;
      await t.pump(const Duration(seconds: 3));
      await _settle(t);
      expect(find.text('Waiting for computer to connect...'), findsOneWidget);
      f.w.failRead = false;
      f.w.machines = [_computer('actual')];
      await t.pump(const Duration(seconds: 3));
      await _settle(t);
      expect(find.text('Computer connected'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('hidden windows stop polling and resumed windows recover', (
    t,
  ) async {
    final f = _Fixture();
    await f.open(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    final reads = f.computerReads;
    f.w.machines = [_computer('actual')];
    await t.pump(const Duration(seconds: 10));
    expect(f.computerReads, reads);
    expect(find.text('Waiting for computer to connect...'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 3));
    await _settle(t);
    expect(find.text('Computer connected'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'another member or an already-online computer cannot finish this attempt',
    (t) async {
      final f = _Fixture();
      f.w.machines = [_computer('existing')];
      await f.open(t);
      f.w.machines = [
        _computer('existing'),
        _computer('foreign', owned: false),
        _computer('plain-daemon', computer: false),
      ];
      await f.event(t);
      expect(find.text('Computer connected'), findsNothing);
      expect(find.text('Waiting for computer to connect...'), findsOneWidget);
      expect(f.w.commands.where((c) => c.$1 == 'PATCH'), isEmpty);
    },
  );

  testWidgets(
    'a resumed owned computer requires confirmation before naming or completing',
    (t) async {
      final f = _Fixture();
      f.w.machines = [_computer('resumed', online: false)];
      await f.open(t);
      f.w.machines = [_computer('resumed')];
      await f.event(t);
      expect(find.text('Computer connected'), findsOneWidget);
      final confirm = find.byKey(const ValueKey('add-computer-confirm-match'));
      expect(confirm, findsOneWidget);
      final done = find.widgetWithText(RaftButton, 'Done');
      expect(t.widget<RaftButton>(done).disabled, isTrue);
      final semantics = t.ensureSemantics();
      expect(
        t.getSemantics(confirm),
        isSemantics(
          label: 'This is the computer I just set up (resumed-host).',
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
        ),
      );
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
      semantics.dispose();
      expect(t.widget<RaftButton>(done).disabled, isFalse);
      await t.tap(done);
      await _settle(t);
      expect(
        f.w.commands.any((c) => c.$1 == 'PATCH' && c.$2.endsWith('/resumed')),
        isTrue,
      );
      expect(
        f.w.commands.any((c) => c.$1 == 'DELETE' && c.$2.endsWith('/resumed')),
        isFalse,
      );
      expect(find.byType(RaftAddComputerDialog), findsNothing);
    },
  );

  testWidgets(
    'canceling the wait stops recovery reads and late online events',
    (t) async {
      final f = _Fixture();
      await f.open(t);
      await t.tap(find.widgetWithText(RaftButton, 'Cancel'));
      await _settle(t);
      final reads = f.computerReads;
      f.w.machines = [_computer('late')];
      await t.pump(const Duration(seconds: 10));
      expect(f.computerReads, reads);
      expect(find.byType(RaftAddComputerDialog), findsNothing);
      expect(f.w.commands.where((c) => c.$1 == 'PATCH'), isEmpty);
    },
  );

  testWidgets(
    'losing authority closes the wait without sending commands into the next workspace',
    (t) async {
      final f = _Fixture();
      await f.open(t);
      f.c.selectServer('other');
      f.w.server = RaftRecord({'id': 'other', 'role': 'owner'});
      f.w.notifyListeners();
      await _settle(t);
      final reads = f.computerReads;
      f.w.machines = [_computer('actual')];
      await t.pump(const Duration(seconds: 10));
      expect(find.byType(RaftAddComputerDialog), findsNothing);
      expect(f.computerReads, reads);
      expect(
        f.w.commands.where((c) => c.$2.startsWith('/servers/other/')),
        isEmpty,
      );
    },
  );

  testWidgets('opening the dialog registers nothing and opens on the command', (
    t,
  ) async {
    final f = _Fixture();
    await f.open(t);
    expect(find.text('Connect computer'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('add-machine-own-computer-hint')),
      findsOne,
    );
    expect(find.byKey(const ValueKey('add-computer-next')), findsNothing);
    expect(find.text('Cloud Computer'), findsNothing);
    expect(find.text('Experimental'), findsNothing);
    expect(f.w.commands, isEmpty);
    await t.tap(find.widgetWithText(RaftButton, 'Cancel'));
    await _settle(t);
    expect(find.byType(RaftAddComputerDialog), findsNothing);
    expect(f.w.commands, isEmpty, reason: 'Cancel leaves nothing behind');
  });

  testWidgets('a rename failure stays visible and Done retries the same row', (
    t,
  ) async {
    final f = _Fixture();
    await f.open(t);
    f.w.machines = [_computer('actual')];
    await f.event(t);
    await t.enterText(find.byType(TextField), 'Renamed');
    f.w.failRename = true;
    await t.tap(find.widgetWithText(RaftButton, 'Done'));
    await _settle(t);
    expect(find.byType(RaftAddComputerDialog), findsOneWidget);
    expect(find.text('Could not save computer name.'), findsOneWidget);
    f.w.failRename = false;
    await t.tap(find.widgetWithText(RaftButton, 'Done'));
    await _settle(t);
    expect(find.byType(RaftAddComputerDialog), findsNothing);
    expect(f.w.commands.where((c) => c.$1 == 'PATCH').map((c) => c.$2), [
      '/servers/s/machines/actual',
      '/servers/s/machines/actual',
    ]);
  });

  testWidgets('Done opens the connected computer', (t) async {
    final f = _Fixture();
    final opened = <String>[];
    await f.open(t, onOpen: opened.add);
    f.w.machines = [_computer('actual')];
    await f.event(t);
    await t.tap(find.widgetWithText(RaftButton, 'Done'));
    await _settle(t);
    expect(opened, ['actual']);
  });
}
