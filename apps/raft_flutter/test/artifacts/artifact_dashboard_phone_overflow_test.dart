// The Artifacts home on a 360x800 phone, at text scale 1.0 and 3.1: its rows
// and its "Artifacts aren't on" page fit (Martin's phone check).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_dashboard.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

const _route = 'GET /artifacts/dashboard/all?sort=opened';
final _now = DateTime(2026, 12, 2, 12);

Map<String, Object?> _row(
  String id,
  String title, {
  int mentions = 0,
  int comments = 0,
  int versions = 0,
  bool settled = false,
  int daysAgo = 0,
}) {
  final card = artifactCardJson(
    id: 'pt_00000000-0000-4000-8000-00000000000$id',
    title: title,
  );
  card['updatedAt'] = _now
      .subtract(Duration(days: daysAgo))
      .toUtc()
      .toIso8601String();
  card['commentCount'] = 12;
  card['author'] = {
    ...artifactActor('Peer Reviewer With A Long Name'),
    'id': 'u2',
  };
  card['settled'] = settled
      ? {'by': artifactActor(), 'at': '2026-11-30T10:00:00.000Z', 'version': 1}
      : null;
  return {
    'card': card,
    'news': {'mentions': mentions, 'comments': comments, 'versions': versions},
  };
}

Future<void> _pump(
  WidgetTester tester, {
  required double textScale,
  bool enabled = true,
  List<Map<String, Object?>>? rows,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.reset);
  final client = ArtifactFakeClient(enabled: enabled);
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
  addTearDown(workspace.dispose);
  addTearDown(client.ingress.close);
  client.answers[_route] = (_) => {
    'rows': ?rows,
    if (rows == null)
      'rows': [
        _row('1', 'Launch plan', mentions: 1, comments: 3, versions: 1),
        _row('2', 'Settled but mentioned', mentions: 1, settled: true),
        _row('3', 'Quiet notes', daysAgo: 1),
        _row('4', 'Older plan', daysAgo: 12),
        _row('5', 'Last year', daysAgo: 400),
      ],
  };
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ArtifactDashboard(workspace: workspace, clock: () => _now),
      ),
    ),
  );
}

void main() {
  for (final scale in [1.0, 3.1]) {
    testWidgets('"No unsettled Artifacts" fits at text scale $scale', (
      tester,
    ) async {
      await _pump(
        tester,
        textScale: scale,
        rows: [_row('1', 'Done', settled: true)],
      );
      await tester.pumpAndSettle();
      expect(find.text('No unsettled Artifacts'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(_overflowing(), isEmpty);
      await tester.ensureVisible(
        find.byKey(const Key('artifacts-all-show-settled')),
      );
      expect(find.text('Show settled').hitTestable(), findsOneWidget);
    });

    testWidgets('"No settled Artifacts" fits at text scale $scale', (
      tester,
    ) async {
      await _pump(tester, textScale: scale, rows: [_row('1', 'Working')]);
      await tester.pumpAndSettle();
      final picker = find.byKey(const Key('artifacts-all-status'));
      await tester.ensureVisible(picker);
      await tester.pumpAndSettle();
      tester.widget<RaftPickerTriggerButton>(picker).onPressed!();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(RaftMenuItem, 'Settled'));
      await tester.pumpAndSettle();
      expect(find.text('No settled Artifacts'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(_overflowing(), isEmpty);
      await tester.ensureVisible(
        find.byKey(const Key('artifacts-all-show-settled')),
      );
      expect(find.text('See all').hitTestable(), findsOneWidget);
    });

    testWidgets('phone rows fit at text scale $scale', (tester) async {
      await _pump(tester, textScale: scale);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('artifacts-view-list')));
      await tester.pumpAndSettle();
      expect(find.text('Launch plan'), findsOneWidget);
      expect(
        find.text('Mentions you · Updated · 3 new comments'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
      expect(_overflowing(), isEmpty);
      // Down the list to its last row, the oldest with the longest date.
      await tester.scrollUntilVisible(
        find.text('Last year'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_overflowing(), isEmpty);
    });

    testWidgets('"Artifacts aren\'t on" fits at text scale $scale', (
      tester,
    ) async {
      await _pump(tester, textScale: scale, enabled: false);
      // Each frame, from the first: before the flags answer and after.
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'frame $frame');
        expect(_overflowing(), isEmpty, reason: 'frame $frame');
      }
      await tester.pumpAndSettle();
      expect(find.text("Artifacts aren't on for this server"), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(_overflowing(), isEmpty);
    });
  }
}

/// Every flex on screen that overflows, with where it was made.
List<String> _overflowing() {
  final found = <String>[];
  void visit(RenderObject object) {
    if (object is RenderFlex &&
        object.toStringShallow().contains('OVERFLOWING')) {
      final creator = object.debugCreator;
      found.add(
        creator is DebugCreator
            ? creator.element.debugGetCreatorChain(8)
            : '$object',
      );
    }
    object.visitChildren(visit);
  }

  final root = WidgetsBinding.instance.rootElement?.renderObject;
  if (root != null) visit(root);
  return found;
}
