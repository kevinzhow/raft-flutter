// Web 1.45 McpAppServerSection.tsx: a tool's row is its name and, at the end
// of the line, the first line of what it says it does. A name that needs more
// than half the line (a long name, a phone, a large text size) puts the
// description under it, so nothing overflows.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _long = 'create_or_update_workspace_document_with_metadata_v2';
const _medium = 'update_workspace_page';

Future<void> _pump(
  WidgetTester tester, {
  required String name,
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: RaftMcpAppTools(
            serverName: 'Notion',
            health: RaftMcpHealth.reachable,
            toolCount: 2,
            tools: [
              (
                name: name,
                description: 'Update a page\nLong text for the model.',
                kind: RaftMcpToolKind.writes,
              ),
              (
                name: 'search',
                description: 'Search pages',
                kind: RaftMcpToolKind.readOnly,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final (name, scale) in [
    (_long, 1.0),
    (_medium, 2.0),
    (_medium, 3.1),
    (_long, 3.1),
  ]) {
    testWidgets('a ${name.length}-character tool name fits a 360px phone at '
        '${scale}x', (tester) async {
      await _pump(tester, name: name, scale: scale);
      expect(tester.takeException(), isNull);
      // The description goes under the name.
      expect(
        tester.getTopLeft(find.text('Update a page')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text(name)).dy),
      );
    });
  }

  testWidgets('a short name keeps its description at the end of its line', (
    tester,
  ) async {
    await _pump(tester, name: _medium);
    expect(tester.takeException(), isNull);
    final name = tester.getRect(find.text('search'));
    final description = tester.getRect(find.text('Search pages'));
    expect(description.top, lessThan(name.bottom));
    expect(description.left, greaterThan(name.right));
    final row = tester.getRect(
      find.byKey(const ValueKey('mcp-app-tool')).first,
    );
    expect(description.right, closeTo(row.right - 14, 0.5));
  });
}
