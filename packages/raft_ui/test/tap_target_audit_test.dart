// Every preview at phone width, in touch mode: a finger must really reach each
// control within 44 px (see tool/testing/tap_target_audit.dart). The semantics
// guideline tests cannot see this: they read the announced rectangle, which was
// 48 px while the control's parents rejected every touch beside it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../../tool/testing/tap_target_audit.dart';
import '../../../tool/testing/text_scale_audit.dart';
import 'text_scale_audit_surfaces.dart';

void main() {
  final phone = [
    for (final s in auditSurfaces)
      if (s.size.width <= 500) s,
  ];
  const group = 20;
  for (var from = 0; from < phone.length; from += group) {
    final part = phone.skip(from).take(group).toList();
    testWidgets('phone previews ${part.first.fn} to ${part.last.fn}', (
      t,
    ) async {
      await loadAuditFonts(t, AuditFonts.real);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final findings = <String>[];
      for (final surface in part) {
        t.view.physicalSize = surface.size;
        await t.pumpWidget(
          MaterialApp(
            key: ValueKey(surface.fn),
            theme: raftTheme(platform: TargetPlatform.android),
            home: Material(child: surface.build()),
          ),
        );
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 250));
        }
        findings.addAll(tapTargetFindings(t, surface: surface.fn));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      }
      expect(findings, isEmpty);
    });
  }
}
