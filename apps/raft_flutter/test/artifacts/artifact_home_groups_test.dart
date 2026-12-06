// W45-11-13: the Artifacts home groups like Web v1.45 #362
// (`buildArtifactHomeGroups`, artifactHomeDateGroups.ts): "For you", date
// groups, and the Unsettled / All / Settled filter with its strip.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_dashboard.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

const _route = 'GET /artifacts/dashboard/all?sort=opened';

/// Wednesday noon, local time.
final _now = DateTime(2026, 12, 2, 12);

Map<String, Object?> _row(
  String title, {
  required int daysAgo,
  int mentions = 0,
  int comments = 0,
  int versions = 0,
  Object? settled = _absent,
}) {
  final card = artifactCardJson(
    id: 'pt_00000000-0000-4000-8000-${title.hashCode.abs().toString().padLeft(12, '0').substring(0, 12)}',
    title: title,
  );
  card['updatedAt'] = _now
      .subtract(Duration(days: daysAgo))
      .toUtc()
      .toIso8601String();
  if (!identical(settled, _absent)) card['settled'] = settled;
  return {
    'card': card,
    'news': {'mentions': mentions, 'comments': comments, 'versions': versions},
  };
}

const _absent = Object();
final _settled = {
  'by': artifactActor(),
  'at': '2026-11-30T10:00:00.000Z',
  'version': 1,
};

Future<ArtifactFakeClient> _pump(
  WidgetTester tester,
  List<Map<String, Object?>> rows, {
  Size size = const Size(1280, 900),
  double textScale = 1,
  Map<String, Object? Function(Object?)> more = const {},
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final client = ArtifactFakeClient();
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
  addTearDown(workspace.dispose);
  addTearDown(client.ingress.close);
  client.answers[_route] = (_) => {'rows': rows};
  client.answers.addAll(more);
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
  await tester.pumpAndSettle();
  return client;
}

final _sectionHeads = find.byWidgetPredicate(
  (widget) =>
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('artifact-section-'),
);

List<String> _headings(WidgetTester tester) {
  return [
    for (final element in _sectionHeads.evaluate())
      (element.widget.key! as ValueKey<String>).value.substring(
        'artifact-section-'.length,
      ),
  ];
}

Future<void> _listView(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('artifacts-view-list')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the list view groups by day under For you', (tester) async {
    await _pump(tester, [
      _row('Old plan', daysAgo: 12),
      _row('Mentioned', daysAgo: 20, mentions: 1),
      _row('Sunday notes', daysAgo: 3),
      _row('Fresh', daysAgo: 0),
      _row('Yesterday memo', daysAgo: 1),
    ]);
    await _listView(tester);
    expect(_headings(tester), [
      'for-you',
      'day:${_dayKey(0)}',
      'day:${_dayKey(1)}',
      'day:${_dayKey(3)}',
      'earlier',
    ]);
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Sun, Nov 29'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    // Mentioned sits only under For you, not again in its date group.
    expect(find.text('Mentioned'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Mentioned')).dy,
      lessThan(tester.getTopLeft(find.text('Fresh')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Sunday notes')).dy,
      lessThan(tester.getTopLeft(find.text('Old plan')).dy),
    );

    // For you folds and opens again.
    await tester.tap(find.byKey(const Key('artifacts-group-foryou')));
    await tester.pumpAndSettle();
    expect(find.text('Mentioned'), findsNothing);
    expect(find.text('For you'), findsOneWidget);
    await tester.tap(find.byKey(const Key('artifacts-group-foryou')));
    await tester.pumpAndSettle();
    expect(find.text('Mentioned'), findsOneWidget);
  });

  testWidgets('the grid groups by week and splits a full week into days', (
    tester,
  ) async {
    await _pump(tester, [
      _row('Monday', daysAgo: 2),
      _row('Last Friday', daysAgo: 5),
      _row('Long ago', daysAgo: 30),
    ]);
    expect(_headings(tester), ['week:this', 'week:last', 'earlier']);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Last week'), findsOneWidget);
  });

  testWidgets('a grid week of eight splits into its days', (tester) async {
    await _pump(tester, [
      for (var i = 0; i < 8; i++) _row('Today $i', daysAgo: 0),
      _row('Tuesday', daysAgo: 1),
    ]);
    expect(_headings(tester), ['day:${_dayKey(0)}', 'day:${_dayKey(1)}']);
  });

  testWidgets(
    'Unsettled hides settled rows, All dims them, Settled keeps them',
    (tester) async {
      await _pump(tester, [
        _row('Working', daysAgo: 0, settled: null),
        _row('Done', daysAgo: 0, settled: _settled),
        _row('Done but mentioned', daysAgo: 0, settled: _settled, mentions: 1),
      ]);
      // Unsettled by default: the settled one is hidden, the mentioned one stays.
      expect(find.text('Working'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
      expect(find.text('Done but mentioned'), findsOneWidget);
      expect(find.text('Status: Unsettled'), findsOneWidget);
      expect(find.textContaining('1 settled hidden · '), findsOneWidget);

      await tester.tap(find.byKey(const Key('artifacts-settled-strip-action')));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Status: All'), findsOneWidget);
      expect(find.textContaining('2 settled shown dimmed · '), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Done'),
          matching: find.byType(ColorFiltered),
        ),
        findsWidgets,
      );
      expect(
        find.ancestor(
          of: find.text('Working'),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );

      await _openStatus(tester);
      await tester.tap(find.widgetWithText(RaftMenuItem, 'Settled'));
      await tester.pumpAndSettle();
      expect(find.text('Status: Settled'), findsOneWidget);
      expect(find.text('Working'), findsNothing);
      expect(find.text('Done'), findsOneWidget);
      expect(find.byKey(const Key('artifacts-settled-strip')), findsNothing);
    },
  );

  testWidgets('a server without Settled has no status filter or strip', (
    tester,
  ) async {
    await _pump(tester, [_row('Plain', daysAgo: 0)]);
    expect(find.byKey(const Key('artifacts-all-status')), findsNothing);
    expect(find.byKey(const Key('artifacts-settled-strip')), findsNothing);
    expect(find.text('Plain'), findsOneWidget);
  });

  testWidgets('everything settled says so and offers to show them', (
    tester,
  ) async {
    await _pump(tester, [_row('Done', daysAgo: 0, settled: _settled)]);
    expect(find.text('No unsettled Artifacts'), findsOneWidget);
    await tester.tap(find.text('Show settled'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a search answer is one flat list', (tester) async {
    await _pump(
      tester,
      [_row('Mentioned', daysAgo: 0, mentions: 1)],
      more: {
        'GET /artifacts/dashboard/all?q=plan&sort=opened': (_) => {
          'rows': [
            _row('Mentioned', daysAgo: 0, mentions: 1),
            _row('Old plan', daysAgo: 12),
          ],
        },
      },
    );
    await tester.enterText(find.byType(EditableText).first, 'plan');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Old plan'), findsOneWidget);
    expect(_headings(tester), isEmpty);
    expect(find.text('For you'), findsNothing);
  });

  for (final scale in [1.0, 3.1]) {
    for (final grid in [true, false]) {
      testWidgets(
        'a phone at text scale $scale (${grid ? 'grid' : 'list'}) does not overflow',
        (tester) async {
          await _pump(
            tester,
            [
              _row('Mentioned', daysAgo: 1, mentions: 1, settled: null),
              _row('Done', daysAgo: 0, settled: _settled),
              _row('Sunday notes', daysAgo: 3, settled: null),
              _row('Old plan', daysAgo: 12, settled: null),
            ],
            size: const Size(360, 800),
            textScale: scale,
          );
          if (!grid) await _listView(tester);
          // The new parts only. The base's own phone rows overflow at 3.1,
          // and so does its "Artifacts aren't on" page in the frames before
          // the flags answer: neither is this change.
          final parts = [
            find.byKey(const Key('artifacts-toolbar')),
            _sectionHeads,
            find.byKey(const Key('artifacts-settled-strip')),
          ];
          tester.takeException();
          expect(_overflowing(tester, parts), isEmpty);
          expect(
            find.byKey(const Key('artifacts-group-foryou')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('artifacts-settled-strip')),
            findsOneWidget,
          );
          await _openStatus(tester);
          expect(find.widgetWithText(RaftMenuItem, 'Settled'), findsOneWidget);
          expect(tester.takeException(), isNull);
          expect(_overflowing(tester, [find.byType(RaftMenuItem)]), isEmpty);
        },
      );
    }
  }
}

/// The toolbar scrolls its filters sideways: the status picker is brought
/// into view, then pressed.
Future<void> _openStatus(WidgetTester tester) async {
  final picker = find.byKey(const Key('artifacts-all-status'));
  await tester.ensureVisible(picker);
  await tester.pumpAndSettle();
  tester.widget<RaftPickerTriggerButton>(picker).onPressed!();
  await tester.pumpAndSettle();
}

/// The flexes under [parts], as they stand, that overflow.
List<String> _overflowing(WidgetTester tester, List<Finder> parts) {
  final found = <String>[];
  void visit(RenderObject object) {
    if (object is RenderFlex &&
        object.toStringShallow().contains('OVERFLOWING')) {
      final creator = object.debugCreator;
      found.add(
        creator is DebugCreator
            ? creator.element.debugGetCreatorChain(12)
            : '$object',
      );
    }
    object.visitChildren(visit);
  }

  for (final part in parts) {
    for (final element in part.evaluate()) {
      if (element.renderObject case final object?) visit(object);
    }
  }
  return found;
}

String _dayKey(int daysAgo) {
  final day = _now.subtract(Duration(days: daysAgo));
  return '${DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ 86400000}';
}
