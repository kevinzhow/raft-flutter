import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/external_invite_channel_members.dart';
import 'package:raft_ui/raft_ui.dart';

const _betaReason = 'Beta admins must enable external connections first.';
const _gammaReason = 'Gamma has no room left on its current plan.';
const _refusedCount = "2 servers weren't connected";

Map<String, Object> _refused(String id, String reason) => {
  'serverId': id,
  'state': 'refused',
  'status': 403,
  'error': reason,
};

Future<void> _showReceipt(
  WidgetTester tester, {
  bool mixed = false,
  String betaReason = _betaReason,
  bool gamma = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
                  if (mixed) ...[
                    {'serverId': 'alpha', 'state': 'connected'},
                    {'serverId': 'delta', 'state': 'connected'},
                    {'serverId': 'epsilon', 'state': 'connecting'},
                  ],
                  _refused('beta', betaReason),
                  if (gamma) _refused('gamma', _gammaReason),
                ],
              },
              [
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
  await tester.tap(find.text('Show connection result'));
  await tester.pumpAndSettle();
}

Future<void> _clear(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  testWidgets('connection receipt renders a neutral Details dialog', (
    tester,
  ) async {
    await _showReceipt(tester, mixed: true);
    try {
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      final dialog = find.byType(RaftConfirmDialog);
      expect(dialog, findsOneWidget);
      expect(
        tester.widget<RaftConfirmDialog>(dialog).confirmVariant,
        isNot(RaftButtonRecipeVariant.danger),
      );
      expect(
        find.descendant(of: dialog, matching: find.byType(RaftBanner)),
        findsNothing,
      );
      expect(find.text('Connected 2 servers'), findsOneWidget);
      expect(
        find.text('Connecting 1 server. This takes a few minutes.'),
        findsOneWidget,
      );
      expect(find.text("Beta wasn't connected"), findsOneWidget);
      expect(find.text(_betaReason), findsOneWidget);
      expect(find.text("Gamma wasn't connected"), findsOneWidget);
      expect(find.text(_gammaReason), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
    } finally {
      await _clear(tester);
    }
  });

  for (final mixed in [false, true]) {
    testWidgets(
      '${mixed ? 'mixed' : 'all-refused'} toast reports every refusal',
      (tester) async {
        await _showReceipt(tester, mixed: mixed);
        try {
          expect(find.textContaining(_refusedCount), findsOneWidget);
          expect(find.textContaining("Beta wasn't connected"), findsOneWidget);
          expect(find.textContaining(_betaReason), findsOneWidget);
          expect(find.text('Details').hitTestable(), findsOneWidget);
          if (mixed) {
            expect(find.text('Connected 2 servers'), findsOneWidget);
            expect(
              find.textContaining(
                'Connecting 1 server. This takes a few minutes.',
              ),
              findsOneWidget,
            );
          }
          expect(tester.takeException(), isNull);
        } finally {
          await _clear(tester);
        }
      },
    );
  }

  testWidgets('a long single refusal previews its reason and keeps it intact', (
    tester,
  ) async {
    final reason =
        'Beta admins denied this request. '
        '${List.filled(12, 'The server requires approval.').join(' ')}';
    await _showReceipt(tester, betaReason: reason, gamma: false);
    try {
      final toast = tester.widget<RaftToast>(find.byType(RaftToast));
      expect(toast.title, "Beta wasn't connected");
      expect(toast.description, startsWith('Beta admins denied this request.'));
      expect(toast.description, endsWith('…'));
      expect(toast.description!.length, lessThan(reason.length));

      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text(reason), findsOneWidget);
    } finally {
      await _clear(tester);
    }
  });
}
