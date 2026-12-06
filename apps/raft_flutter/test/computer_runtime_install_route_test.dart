// The install dialog's route outlives the widget that pushed it until that
// widget removes it at the end of the frame (and a direct caller may never
// remove it): rebuilding the open dialog after its caller is gone must not
// look anything up through the caller's context.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/runtime_install_upgrade.dart';
import 'package:raft_flutter/features/computer_runtime_install.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  testWidgets('the open install dialog rebuilds after its caller is gone', (
    t,
  ) async {
    final caller = ValueNotifier(true);
    addTearDown(caller.dispose);
    final dark = ValueNotifier(false);
    addTearDown(dark.dispose);
    await t.pumpWidget(
      ValueListenableBuilder<bool>(
        valueListenable: dark,
        builder: (_, isDark, _) => MaterialApp(
          theme: raftTheme(dark: isDark),
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: caller,
              builder: (_, show, _) => show
                  ? Builder(
                      builder: (context) => TextButton(
                        key: const ValueKey('open'),
                        onPressed: () => unawaited(
                          Navigator.of(context, rootNavigator: true).push(
                            runtimeInstallDialogRoute(
                              context,
                              planned: const RuntimeInstallConfirm(
                                'codex',
                                'Codex CLI',
                                RuntimeInstallRunnablePlan(
                                  steps: ['curl -fsSL https://x.test/i | sh'],
                                  source: 'https://x.test/docs',
                                ),
                              ),
                              computer: 'build-box',
                            ),
                          ),
                        ),
                        child: const Text('open'),
                      ),
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('runtime-install-dialog')), findsOne);

    caller.value = false;
    await t.pump();
    // Rebuild the open dialog: a theme switch and a larger text size.
    dark.value = true;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pump();
    await t.pump();

    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('runtime-install-dialog')), findsOne);
    expect(find.text('Install Codex CLI?'), findsOne);
  });
}
