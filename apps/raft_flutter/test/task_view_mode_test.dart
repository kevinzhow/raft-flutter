import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/task_view_mode_preference.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_flutter/features/tasks_page/tasks_page_model.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_incremental_refresh_test.dart' show ActivityClient;
import 'support/tasks_page_harness.dart';
import 'task_claim_flow_test.dart' show TaskPageWorkspace, row;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> prefs([
    Map<String, Object> initial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    final loaded = await SharedPreferences.getInstance();
    DevicePreferences.adopt(loaded);
    return loaded;
  }

  tearDown(DevicePreferences.reset);

  test('only board and list are remembered modes', () async {
    final p = await prefs();
    expect(TaskViewModePreference.read(), isNull);
    TaskViewModePreference.write('sideways');
    expect(p.getString(TaskViewModePreference.preferenceKey), isNull);
    TaskViewModePreference.write('list');
    expect(TaskViewModePreference.read(), 'list');
    await p.setString(TaskViewModePreference.preferenceKey, 'garbage');
    expect(TaskViewModePreference.read(), isNull);
  });

  group('Tasks page', () {
    late ActivityClient client;
    late TaskPageWorkspace w;
    setUp(() {
      client = ActivityClient()..user = RaftRecord({'id': 'alice'});
      client.selectServer('s1');
      w = TaskPageWorkspace(client)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'})
        ..channels = [
          RaftChannel({'id': 'c1', 'name': 'General', 'joined': true}),
        ]
        ..tasks = [row('a', 'todo')];
    });
    tearDown(() async {
      w.dispose();
      await client.dispose();
    });

    Widget page() => MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: ResourceView(
          controller: w,
          section: 'tasks',
          onMessage: (_, _) async {},
        ),
      ),
    );

    Future<String> mountedLayout(
      WidgetTester tester,
      Size size, {
      Map<String, Object> stored = const {},
    }) async {
      await prefs(stored);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      final dynamic state = tester.state(find.byType(ResourceView));
      return state.taskLayout as String;
    }

    const desktop = Size(1400, 900), phone = Size(390, 844);

    testWidgets('without a choice the viewport decides', (tester) async {
      expect(await mountedLayout(tester, desktop), 'board');
      await tester.pumpWidget(const SizedBox.shrink());
      w.resourceSnapshots.clear();
      expect(await mountedLayout(tester, phone), 'list');
    });

    testWidgets('a remembered List beats the desktop default', (tester) async {
      expect(
        await mountedLayout(
          tester,
          desktop,
          stored: {TaskViewModePreference.preferenceKey: 'list'},
        ),
        'list',
      );
    });

    testWidgets('a remembered Board beats the phone default', (tester) async {
      expect(
        await mountedLayout(
          tester,
          phone,
          stored: {TaskViewModePreference.preferenceKey: 'board'},
        ),
        'board',
      );
    });
  });

  // The Board/List control is the new page's own toolbar (Web TasksPage
  // `TasksPageToolbar`), and the page opens on what was picked last.
  testWidgets('picking a view stores it for the next start', (tester) async {
    await prefs();
    final (first, _) = (await tester.runAsync(
      () => tasksFixture(tasks: [pageTask('a1')]),
    ))!;
    addTearDown(first.dispose);
    await mountPage(tester, first, size: const Size(1400, 900));
    expect(view(tester), TasksPageView.list);
    await tester.tap(find.byKey(const Key('tasks-page-view-board')));
    await settleTasks(tester);
    expect(view(tester), TasksPageView.board);
    expect(
      DevicePreferences.current!.getString(
        TaskViewModePreference.preferenceKey,
      ),
      'board',
    );

    // A new app start reads the same device preference.
    await tester.pumpWidget(const SizedBox.shrink());
    final (next, _) = (await tester.runAsync(
      () => tasksFixture(tasks: [pageTask('a1')]),
    ))!;
    addTearDown(next.dispose);
    await mountPage(tester, next, size: const Size(1400, 900));
    expect(view(tester), TasksPageView.board);
  });
}

TasksPageView view(WidgetTester t) => t
    .widget<RaftSegmentedControl<TasksPageView>>(
      find.byType(RaftSegmentedControl<TasksPageView>),
    )
    .value;
