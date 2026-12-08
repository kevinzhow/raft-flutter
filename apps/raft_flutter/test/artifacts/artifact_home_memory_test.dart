// W45-11-13: what the Artifacts home keeps across launches, and its rows'
// menu (Web v1.45 artifactDashboardFilters.ts `raft:artifacts:filters:v1`,
// useArtifactHomeGroups.ts `raft:artifacts:settled-seen:v1`,
// ArtifactHomeMenu.tsx).
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_dashboard.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/artifact_fake_client.dart';

const _route = 'GET /artifacts/dashboard/all?sort=opened';
const _relevantRoute = 'GET /artifacts/dashboard/all?relevant=1';
final _now = DateTime(2026, 12, 2, 12);

const _working = 'pt_00000000-0000-4000-8000-000000000001';
const _done = 'pt_00000000-0000-4000-8000-000000000002';

Map<String, Object?> _row(
  String id,
  String title, {
  Object? settled = _absent,
  bool? following = true,
}) {
  final card = artifactCardJson(id: id, title: title);
  card['updatedAt'] = _now.toUtc().toIso8601String();
  if (!identical(settled, _absent)) card['settled'] = settled;
  if (following != null) card['following'] = following;
  return {
    'card': card,
    'news': {'mentions': 0, 'comments': 0, 'versions': 0},
  };
}

const _absent = Object();
final _settled = {
  'by': artifactActor(),
  'at': '2026-11-30T10:00:00.000Z',
  'version': 1,
};

/// The workspace of the last [_launch].
late WorkspaceController _workspace;

/// One launch of the home: a fresh workspace and dashboard over the same
/// device preferences.
Future<ArtifactFakeClient> _launch(
  WidgetTester tester,
  List<Map<String, Object?>> rows, {
  Size size = const Size(1280, 900),
  Map<String, Object? Function(Object?)> more = const {},
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final client = ArtifactFakeClient();
  final workspace = _workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
  addTearDown(workspace.dispose);
  addTearDown(client.ingress.close);
  client.answers[_route] = (_) => {'rows': rows};
  client.answers[_relevantRoute] = (_) => {'rows': rows};
  client.answers.addAll(more);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => RaftToastHost(child: child!),
      home: Scaffold(
        body: ArtifactDashboard(workspace: workspace, clock: () => _now),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return client;
}

Future<void> _openStatus(WidgetTester tester) async {
  final picker = find.byKey(const Key('artifacts-all-status'));
  await tester.ensureVisible(picker);
  await tester.pumpAndSettle();
  tester.widget<RaftPickerTriggerButton>(picker).onPressed!();
  await tester.pumpAndSettle();
}

Future<void> _rightClick(WidgetTester tester, String title) async {
  await tester.tap(find.text(title), buttons: kSecondaryButton);
  await tester.pumpAndSettle();
}

Finder _item(String id) => find.byKey(Key('artifacts-home-menu-$id'));

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DevicePreferences.load();
  });
  tearDown(DevicePreferences.reset);

  testWidgets('the status filter and Relevant to me are kept across launches', (
    tester,
  ) async {
    final rows = [
      _row(_working, 'Working', settled: null),
      _row(_done, 'Done', settled: _settled),
    ];
    await _launch(tester, rows);
    expect(find.text('Status: Unsettled'), findsOneWidget);
    await _openStatus(tester);
    await tester.tap(find.widgetWithText(RaftMenuItem, 'Settled'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Relevant to me'));
    await tester.pumpAndSettle();

    final again = await _launch(tester, rows);
    expect(find.text('Status: Settled'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Working'), findsNothing);
    expect(again.requests, contains(_relevantRoute));
    expect(again.requests, isNot(contains(_route)));
  });

  testWidgets('a server seen with Settled keeps its filter when none load', (
    tester,
  ) async {
    await _launch(tester, [_row(_done, 'Done', settled: _settled)]);
    expect(find.byKey(const Key('artifacts-all-status')), findsOneWidget);
    // The next launch reads no rows: the server's Settled is remembered.
    await _launch(tester, const []);
    expect(find.byKey(const Key('artifacts-all-status')), findsOneWidget);
  });

  testWidgets('a row menu opens, copies, settles and follows', (tester) async {
    final client = await _launch(
      tester,
      [
        _row(_working, 'Working', settled: null),
        _row(_done, 'Other', settled: null),
      ],
      more: {
        'POST /artifacts/$_working/settle': (_) => {
          'settled': _settled,
          'changed': true,
        },
        'DELETE /artifacts/$_working/subscription': (_) => {'following': false},
        'PUT /artifacts/$_working/subscription': (_) => {'following': true},
      },
    );
    await _rightClick(tester, 'Working');
    expect(_item('open'), findsOneWidget);
    expect(_item('copy-link'), findsOneWidget);
    expect(find.text('Unfollow'), findsOneWidget);
    expect(find.text('Settle'), findsOneWidget);

    await tester.tap(_item('follow'));
    await tester.pumpAndSettle();
    expect(
      client.requests,
      contains('DELETE /artifacts/$_working/subscription'),
    );
    expect(find.text('Unfollowed'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(client.requests, contains('PUT /artifacts/$_working/subscription'));

    await _rightClick(tester, 'Working');
    expect(find.text('Unfollow'), findsOneWidget);
    await tester.tap(_item('settle'));
    await tester.pumpAndSettle();
    expect(client.requests, contains('POST /artifacts/$_working/settle'));
    // Settled now, so Unsettled hides it at once.
    expect(find.text('Working'), findsNothing);
    expect(find.textContaining('1 settled hidden · '), findsOneWidget);
  });

  testWidgets('a long press opens it on a phone; Open opens the Artifact', (
    tester,
  ) async {
    await _launch(tester, [
      _row(_working, 'Working', following: null),
    ], size: const Size(390, 800));
    await tester.longPress(find.text('Working'));
    await tester.pumpAndSettle();
    expect(_item('open'), findsOneWidget);
    // No follow state on the card: no Follow; no Settled: no Settle.
    expect(_item('follow'), findsNothing);
    expect(_item('settle'), findsNothing);
    await tester.tap(_item('open'));
    await tester.pumpAndSettle();
    expect(_item('open'), findsNothing);
    expect(find.byKey(const ValueKey(_working)), findsOneWidget);
  });

  testWidgets('Relevant to me: Undo keeps the unfollowed row where it was', (
    tester,
  ) async {
    var rows = [
      _row(_working, 'Working', settled: null),
      _row(_done, 'Other', settled: null),
    ];
    final client = await _launch(
      tester,
      rows,
      more: {
        _relevantRoute: (_) => {'rows': rows},
        'DELETE /artifacts/$_working/subscription': (_) {
          // The server leaves it out of Relevant to me from now on.
          rows = [rows.last];
          return {'following': false};
        },
        'PUT /artifacts/$_working/subscription': (_) => {'following': true},
        'POST /artifacts/$_done/settle': (_) => {
          'settled': _settled,
          'changed': true,
        },
      },
    );
    tester
        .widget<RaftPickerTriggerButton>(
          find.ancestor(
            of: find.text('Relevant to me'),
            matching: find.byType(RaftPickerTriggerButton),
          ),
        )
        .onPressed!();
    await tester.pumpAndSettle();
    expect(client.requests, contains(_relevantRoute));
    await _rightClick(tester, 'Working');
    await tester.tap(_item('follow'));
    await tester.pumpAndSettle();
    expect(find.text('Unfollowed'), findsOneWidget);
    // Settling the other reads the rows again; the server's have no Working
    // now, the page keeps it in place.
    await _rightClick(tester, 'Other');
    await tester.tap(_item('settle'));
    await tester.pumpAndSettle();
    expect(
      client.requests.where((r) => r == _relevantRoute).length,
      greaterThan(1),
    );
    expect(find.text('Working'), findsOneWidget);
    // Web useArtifactHomeGroups.ts:60-71: a row followed again stays too.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(client.requests, contains('PUT /artifacts/$_working/subscription'));
    expect(find.text('Working'), findsOneWidget);
    await _rightClick(tester, 'Working');
    expect(find.text('Unfollow'), findsOneWidget);
  });

  testWidgets("the viewer's follow is the row's after the viewer closes", (
    tester,
  ) async {
    var following = true;
    final client = await _launch(
      tester,
      const [],
      more: {
        _route: (_) => {
          'rows': [_row(_working, 'Working', following: following)],
        },
        'DELETE /artifacts/$_working/subscription': (_) {
          following = false;
          return {'following': false};
        },
        'PUT /artifacts/$_working/subscription': (_) {
          following = true;
          return {'following': true};
        },
        'GET /artifacts/$_working': (_) => artifactViewerJson(
          card: artifactCardJson(id: _working, title: 'Working', kind: 'text'),
          frame: false,
          following: following,
          files: [
            {'path': 'probe.txt', 'kind': 'text', 'entry': true},
          ],
        ),
        'GET /artifacts/$_working/files/probe.txt?version=1': (_) => 'Text',
      },
    );
    await _rightClick(tester, 'Working');
    await tester.tap(_item('follow'));
    await tester.pumpAndSettle();
    expect(
      client.requests,
      contains('DELETE /artifacts/$_working/subscription'),
    );

    // Followed again in the viewer (Web reportOwnFollow), then closed: the
    // rows are read again and the server says it is followed.
    await tester.tap(find.text('Working'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow'));
    await tester.pumpAndSettle();
    expect(client.requests, contains('PUT /artifacts/$_working/subscription'));
    await tester.tap(find.byKey(const Key('artifact-viewer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('artifact-workspace-viewer')), findsNothing);

    await _rightClick(tester, 'Working');
    expect(find.text('Unfollow'), findsOneWidget);
    expect(find.text('Follow'), findsNothing);
  });

  testWidgets("another server's Undo is gone with the server", (tester) async {
    final client = await _launch(
      tester,
      [_row(_working, 'Working', settled: null)],
      more: {
        'DELETE /artifacts/$_working/subscription': (_) => {'following': false},
        'PUT /artifacts/$_working/subscription': (_) => {'following': true},
      },
    );
    await _rightClick(tester, 'Working');
    await tester.tap(_item('follow'));
    await tester.pumpAndSettle();
    expect(find.text('Unfollowed'), findsOneWidget);

    client.selectServer('s2');
    _workspace
      ..server = RaftRecord({'id': 's2', 'role': 'owner'})
      ..notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Unfollowed'), findsNothing);
    if (find.text('Undo').evaluate().isNotEmpty) {
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
    }
    expect(
      client.requests,
      isNot(contains('PUT /artifacts/$_working/subscription')),
    );
  });

  testWidgets('a closed home takes its Undo with it', (tester) async {
    final client = await _launch(
      tester,
      [_row(_working, 'Working', settled: null)],
      more: {
        'DELETE /artifacts/$_working/subscription': (_) => {'following': false},
        'PUT /artifacts/$_working/subscription': (_) => {'following': true},
      },
    );
    await _rightClick(tester, 'Working');
    await tester.tap(_item('follow'));
    await tester.pumpAndSettle();
    expect(find.text('Unfollowed'), findsOneWidget);

    // The same app and toasts, the home gone.
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        builder: (context, child) => RaftToastHost(child: child!),
        home: const Scaffold(body: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unfollowed'), findsNothing);
    expect(
      client.requests,
      isNot(contains('PUT /artifacts/$_working/subscription')),
    );
  });
}
