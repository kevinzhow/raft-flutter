// Regression for PR #1059 review: Rescan only acknowledges the request; the
// Computer reports the new runtime list in a later capabilities push. The
// dialog must wait for that answer (or ten seconds on an older Computer that
// reports no detection) before reloading the runtime rows and model source.
import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/runtime_editor_harness.dart';

void main() {
  testWidgets(
    'a runtime the Computer reports after the rescan answer shows up',
    (t) async {
      final c = await openRuntimeEditor(t, editorAgent());
      final btn = find.byKey(const Key('runtime-editor-rescan-runtimes'));
      expect(btn, findsOneWidget);
      final before = c.calls.length;
      await t.tap(btn);
      await t.pump();
      // The server has answered {requested: true}; the Computer reports 2 s later.
      await t.pump(const Duration(seconds: 2));
      c.options = [
        ...c.options,
        {
          'runtimeId': 'gemini',
          'canSelectInThisContext': true,
          'runtimeFormV2': {'protocolVersion': 2},
        },
      ];
      c.machineRuntimes = [...c.machineRuntimes, 'gemini'];
      c.stream.add(
        const RaftEvent('machine:capabilities', {
          'machineId': 'm1',
          'runtimes': ['codex', 'claude', 'opencode', 'gemini'],
          'runtimeDetection': {'status': 'complete', 'updatedAtMs': 1},
        }),
      );
      await t.pump();
      await t.pumpAndSettle();
      final after = c.calls.skip(before).map((x) => x.$2).toList();
      expect(after.where((p) => p.endsWith('/runtimes/rescan')), hasLength(1));
      expect(
        after.where((p) => p == '/agents/a1/runtime-options'),
        isNotEmpty,
        reason: 'the runtime rows are read again after the rescan answer',
      );
      expect(
        after.where((p) => p.endsWith('/option-sources/model')),
        isNotEmpty,
        reason: 'the model source is asked again after the rescan answer',
      );
      await t.tap(editorKey('runtime-editor-runtime'));
      await t.pumpAndSettle();
      expect(find.textContaining('Gemini'), findsWidgets);
    },
  );
}
