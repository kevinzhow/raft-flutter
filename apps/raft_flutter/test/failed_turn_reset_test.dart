import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  testWidgets('failed-turn reset opens session mode and submits it', (t) async {
    String? mode;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: RaftResetAgentDialog(
            agentName: 'Niko',
            canFullReset: false,
            initialMode: 'session',
            onConfirm: (v) async {
              mode = v;
            },
          ),
        ),
      ),
    );
    await t.tap(find.text('Reset session & restart').last);
    await t.pumpAndSettle();
    expect(mode, 'session');
  });
}
