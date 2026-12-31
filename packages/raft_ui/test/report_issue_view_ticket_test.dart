import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  testWidgets('phone: the submitted step keeps View ticket', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRaftForm<void>(
                context,
                builder: (_) => RaftReportIssueDialog(
                  agentName: 'A',
                  hasMachine: true,
                  canIncludeMachineLog: false,
                  onSubmit: (_) async => const RaftReportIssueReceipt(
                    reportId: 'r1',
                    serverId: 's1',
                    serverSlug: 'acme',
                    ticketId: 't1',
                  ),
                  onViewTicket: (id) => opened = id,
                  onClose: () {},
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-issue-consent')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('report-issue-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Report submitted'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('report-issue-view-ticket')));
    expect(opened, 't1');
  });
}
