// The conversion strip's recovery actions must be reachable from the keyboard
// in both themes at a phone width: Retry puts the conversion back on, and
// Cancel connecting restores the channel.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/channel_conversion_previews.dart';
import 'package:raft_ui/raft_ui.dart';

Future<void> pressByLabel(WidgetTester t, String label) async {
  t
      .widget<FocusableActionDetector>(
        find
            .descendant(
              of: find.widgetWithText(RaftButton, label),
              matching: find.byType(FocusableActionDetector),
            )
            .first,
      )
      .focusNode!
      .requestFocus();
  await t.pump();
  await t.sendKeyEvent(LogicalKeyboardKey.enter);
  await t.pump();
}

void main() {
  testWidgets(
    'phone conversion strip keeps recovery keyboard accessible in every theme',
    (t) async {
      t.view.physicalSize = const Size(390, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final semantics = t.ensureSemantics();
      try {
        for (final dark in [false, true]) {
          await t.pumpWidget(
            MaterialApp(
              theme: raftTheme(dark: dark),
              home: Scaffold(body: channelConversionPreview()),
            ),
          );
          await t.tap(find.text('failed'));
          await t.pump();
          expect(
            find.textContaining("Couldn't finish connecting outside."),
            findsOneWidget,
          );
          expect(
            t
                .widgetList<Semantics>(find.byType(Semantics))
                .any((s) => s.properties.liveRegion == true),
            isTrue,
            reason: 'the notice announces itself',
          );
          await pressByLabel(t, 'Retry');
          expect(find.text('Connecting with people outside…'), findsOneWidget);
          await t.tap(find.text('failed'));
          await t.pump();
          await pressByLabel(t, 'Cancel connecting');
          // Cancel connecting asks first.
          for (var i = 0; i < 8; i++) {
            await t.pump(const Duration(milliseconds: 30));
          }
          expect(find.text('Cancel connecting?'), findsOneWidget);
          await t.tap(
            find.byKey(const ValueKey('channel-conversion-cancel-confirm')),
          );
          for (var i = 0; i < 8; i++) {
            await t.pump(const Duration(milliseconds: 30));
          }
          expect(
            find.text(
              'Conversion canceled. The original channel was restored.',
            ),
            findsOneWidget,
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        }
      } finally {
        semantics.dispose();
      }
    },
  );
}
