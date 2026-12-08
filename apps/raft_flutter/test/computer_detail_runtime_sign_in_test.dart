import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_auth_fixture.dart';

/// Web MachineRuntimeChips: on the Computer page every detected runtime with
/// usage or a sign-in from here opens its card (not only usage runtimes);
/// one with neither stays a plain chip.
class _Workspace extends FixtureWorkspace {
  _Workspace(super.client);
  Map<String, dynamic> view = authView();
  Future<List<Map<String, dynamic>>> Function(String, Map<String, dynamic>?)?
  readWorkspaces;

  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    if (path.endsWith('/runtime-auth')) return view;
    final read = readWorkspaces;
    if (path.endsWith('/workspaces') && read != null) {
      return read(path, query);
    }
    return super.query(path, query: query);
  }
}

Map<String, dynamic> machine({bool attached = true}) => {
  'id': 'c',
  'name': 'build-box',
  'isComputer': true,
  'status': 'online',
  'computerVersion': '1.4.0',
  'runtimes': ['pi', 'cursor', 'claude'],
  'computerAttachedByCurrentUser': attached,
};

void main() {
  late _Workspace w;
  Finder chip(String id) => find.byKey(ValueKey('runtime-usage-c-$id'));

  Future<void> mount(
    WidgetTester t, {
    bool attached = true,
    bool canAct = true,
    ValueNotifier<String>? computerId,
    Future<List<Map<String, dynamic>>> Function(String, Map<String, dynamic>?)?
    readWorkspaces,
  }) async {
    final client = FixtureClient();
    w = _Workspace(client)
      ..readWorkspaces = readWorkspaces
      ..view = authView(
        canAct: canAct,
        supported: ['claude', 'codex', 'pi'],
        runtimes: {
          'pi': {'kind': 'logged_out'},
          'claude': {'kind': 'logged_in'},
        },
      );
    addTearDown(() async {
      w.dispose();
      await client.stream.close();
      await client.dispose();
    });
    await w.entityDirectory.preload();
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Widget panel(String id) => ComputerDetailPanel(
      controller: w,
      machine: {
        ...machine(attached: attached),
        'id': id,
      },
    );
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(
          body: computerId == null
              ? panel('c')
              : ValueListenableBuilder<String>(
                  valueListenable: computerId,
                  builder: (_, id, _) => panel(id),
                ),
        ),
      ),
    );
    await settle(t, 8);
  }

  Future<void> hover(WidgetTester t, Finder at) async {
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(t.getCenter(at));
    await t.pump(const Duration(milliseconds: 210));
    await settle(t);
  }

  testWidgets('a detected Pi opens the sign-in card for a person who may '
      'act, with its action', (t) async {
    await mount(t);
    expect(chip('pi'), findsOneWidget);
    await hover(t, chip('pi'));
    expect(find.byKey(const ValueKey('runtime-usage-card')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('runtime-auth-add-provider')),
      findsOneWidget,
    );
  });

  testWidgets('a detected runtime with neither usage nor a sign-in stays a '
      'plain chip', (t) async {
    await mount(t);
    // Web v1.45 shared runtimeCatalog.ts:64 names it "Cursor".
    expect(find.text('Cursor'), findsOneWidget);
    expect(chip('cursor'), findsNothing);
    await hover(t, find.text('Cursor'));
    expect(find.byKey(const ValueKey('runtime-usage-card')), findsNothing);
  });

  testWidgets('a person who may not see the Computer\'s runtimes gets plain '
      'chips', (t) async {
    await mount(t, attached: false);
    expect(chip('pi'), findsNothing);
    expect(find.text('Pi'), findsOneWidget);
  });

  testWidgets('usage runtimes still open theirs', (t) async {
    await mount(t);
    expect(chip('claude'), findsOneWidget);
  });

  testWidgets(
    'manual workspace scans bypass the Computer cache and keep prior rows while loading',
    (t) async {
      final queries = <Map<String, dynamic>?>[];
      final fresh = Completer<List<Map<String, dynamic>>>();
      List<Map<String, dynamic>> rows(String name) => [
        {'directoryName': name, 'agentName': name, 'status': 'active'},
      ];
      await mount(
        t,
        readWorkspaces: (_, query) async {
          queries.add(query);
          return queries.length == 1 ? rows('Previous Agent') : fresh.future;
        },
      );
      final scan = find.byKey(const ValueKey('computer-workspaces-scan'));
      await t.ensureVisible(scan);
      expect(queries, isEmpty);
      await t.tap(scan);
      await settle(t);
      expect(queries, [
        {'refresh': '1'},
      ]);
      expect(find.text('Previous Agent'), findsOneWidget);

      await t.tap(scan);
      await t.pump();
      final waitedForRefresh = t.widget<RaftButton>(scan).onPressed == null;
      final keptPreviousRow = find.text('Previous Agent').evaluate().isNotEmpty;
      fresh.complete(rows('Fresh Agent'));
      await settle(t);
      final showFresh = find.text('Fresh Agent').evaluate().isNotEmpty;
      final showPrevious = find.text('Previous Agent').evaluate().isNotEmpty;

      expect(queries, [
        {'refresh': '1'},
        {'refresh': '1'},
      ]);
      expect(waitedForRefresh, isTrue);
      expect(keptPreviousRow, isTrue);
      expect(showFresh, isTrue);
      expect(showPrevious, isFalse);
    },
  );
  testWidgets('switching Computers retires the previous workspace scan', (
    t,
  ) async {
    final computerId = ValueNotifier('c');
    addTearDown(computerId.dispose);
    final previous = Completer<List<Map<String, dynamic>>>();
    final current = Completer<List<Map<String, dynamic>>>();
    final calls = <String>[];
    List<Map<String, dynamic>> rows(String name) => [
      {'directoryName': name, 'agentName': name, 'status': 'active'},
    ];
    await mount(
      t,
      computerId: computerId,
      readWorkspaces: (path, _) async {
        calls.add(path);
        if (path.contains('/machines/other/')) return current.future;
        return calls.length == 1 ? rows('Original Computer') : previous.future;
      },
    );
    try {
      final scan = find.byKey(const ValueKey('computer-workspaces-scan'));
      await t.ensureVisible(scan);
      await t.tap(scan);
      await settle(t);
      expect(find.text('Original Computer'), findsOneWidget);

      await t.tap(scan);
      await t.pump();
      expect(t.widget<RaftButton>(scan).onPressed, isNull);

      computerId.value = 'other';
      await settle(t);
      expect(find.text('Original Computer'), findsNothing);
      expect(t.widget<RaftButton>(scan).onPressed, isNotNull);
      await t.tap(scan);
      await t.pump();

      previous.complete(rows('Late Original Computer'));
      await settle(t);
      expect(find.text('Late Original Computer'), findsNothing);
      expect(t.widget<RaftButton>(scan).onPressed, isNull);

      current.complete(rows('Other Computer'));
      await settle(t);
      expect(find.text('Other Computer'), findsOneWidget);
      expect(t.widget<RaftButton>(scan).onPressed, isNotNull);
      expect(calls, [
        '/servers/s/machines/c/workspaces',
        '/servers/s/machines/c/workspaces',
        '/servers/s/machines/other/workspaces',
      ]);
    } finally {
      if (!previous.isCompleted) previous.complete([]);
      if (!current.isCompleted) current.complete([]);
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
