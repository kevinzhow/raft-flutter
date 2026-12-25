import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/agent_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../../tool/testing/tap_target_audit.dart';
import 'app_global_server_selector_test.dart' show RootFixture;
import 'support/agent_panel_fixture.dart';

/// Kevin, #raft-flutter 1879d81c: the pencils beside the section titles on the
/// Agent page answered only on their 12 px glyph.
void main() {
  testWidgets('Agent profile: every control takes a finger-sized touch', (
    tester,
  ) async {
    await pumpAgentPanel(
      tester,
      size: const Size(390, 844),
      platform: TargetPlatform.android,
      actions: AgentDetailActions(onEditRuntime: () {}),
    );
    final pencil = find.byWidgetPredicate(
      (w) => w is RaftIcon && w.glyph == RaftGlyph.pencil,
    );
    expect(pencil, findsWidgets);
    final findings = <String>{};
    final page = tester.state<ScrollableState>(find.byType(Scrollable).last);
    while (true) {
      findings.addAll(tapTargetFindings(tester, surface: 'agent profile'));
      if (page.position.extentAfter == 0) break;
      page.position.jumpTo(
        (page.position.pixels + 300).clamp(0, page.position.maxScrollExtent),
      );
      await tester.pumpAndSettle();
    }
    expect(findings, isEmpty);
  });

  testWidgets('Agent profile: a touch beside the Runtime Config pencil', (
    tester,
  ) async {
    var edits = 0;
    await pumpAgentPanel(
      tester,
      size: const Size(390, 844),
      platform: TargetPlatform.android,
      actions: AgentDetailActions(onEditRuntime: () => edits++),
    );
    final pencil = find.byKey(const ValueKey('agent-edit-runtime'));
    await tester.ensureVisible(pencil);
    await tester.pumpAndSettle();
    for (final by in const [
      Offset.zero,
      Offset(20, 0),
      // Further down the chip below is nearer.
      Offset(0, 16),
      Offset(0, -20),
    ]) {
      edits = 0;
      await tester.tapAt(tester.getCenter(pencil) + by);
      await tester.pumpAndSettle();
      expect(edits, 1, reason: '$by');
    }
  });

  // The tests above get their host from flutter_test_config.dart.
  testWidgets('the app has the touch host above its navigator', (tester) async {
    await RootFixture().mount(
      tester,
      'light',
      390,
      uri: Uri.parse('/s/alpha/channel/ca'),
    );
    final host = find.descendant(
      of: find.byType(MaterialApp),
      matching: find.byType(RaftTapSlopHost),
    );
    expect(tester.widget<RaftTapSlopHost>(host.first).enabled, isTrue);
    expect(
      find.descendant(of: host.first, matching: find.byType(Navigator)),
      findsWidgets,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
