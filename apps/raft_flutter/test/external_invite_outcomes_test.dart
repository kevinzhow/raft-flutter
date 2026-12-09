import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/external_invite_channel_members.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  testWidgets('connection receipt keeps grouped successes and refusals', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const betaReason = 'Beta admins must enable external connections first.';
    const gammaReason = 'Gamma has no room left on its current plan.';
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        builder: (_, child) => RaftToastHost(child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showExternalConnectionOutcomes(
                context,
                {
                  'servers': [
                    {'serverId': 'alpha', 'state': 'connected'},
                    {'serverId': 'delta', 'state': 'connected'},
                    {'serverId': 'epsilon', 'state': 'connecting'},
                    {
                      'serverId': 'beta',
                      'state': 'refused',
                      'status': 403,
                      'error': betaReason,
                    },
                    {
                      'serverId': 'gamma',
                      'state': 'refused',
                      'status': 409,
                      'error': gammaReason,
                    },
                  ],
                },
                [
                  RaftRecord({'id': 'alpha', 'name': 'Alpha'}),
                  RaftRecord({'id': 'delta', 'name': 'Delta'}),
                  RaftRecord({'id': 'epsilon', 'name': 'Epsilon'}),
                  RaftRecord({'id': 'beta', 'name': 'Beta'}),
                  RaftRecord({'id': 'gamma', 'name': 'Gamma'}),
                ],
              ),
              child: const Text('Show connection result'),
            ),
          ),
        ),
      ),
    );
    try {
      await tester.tap(find.text('Show connection result'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Connected 2 servers'), findsOneWidget);
      expect(
        find.textContaining('Connecting 1 server. This takes a few minutes.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text("Beta wasn't connected"), findsOneWidget);
      expect(find.text(betaReason), findsOneWidget);
      expect(find.text("Gamma wasn't connected"), findsOneWidget);
      expect(find.text(gammaReason), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text(betaReason), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
}
