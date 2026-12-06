import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

/// The Raft toast enters and leaves over 220ms (raft-ui toast.mjs): the first
/// frame after a change starts the motion, the second completes it.
Future<void> _motion(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 240));
}

void main() {
  for (final dark in raftThemeMatrix([false, true])) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '${dark ? 'dark' : 'light'}/$scale action precedes trailing close',
        (t) async {
          t.view
            ..physicalSize = const Size(390, 900)
            ..devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final controller = RaftToastController();
          addTearDown(controller.dispose);
          var copied = 0;
          await t.pumpWidget(
            MaterialApp(
              theme: raftTheme(dark: dark),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(body: RaftToastPortal(controller: controller)),
            ),
          );
          void show() => controller.show(
            'Local save failed',
            actionLabel: 'Copy',
            dismissible: true,
            onAction: () => copied++,
          );
          show();
          await _motion(t);
          final action = find.byKey(const Key('toast-action'));
          final close = find.byKey(const Key('toast-close'));
          // Raft HUD: the bare X and the underlined link are two separate,
          // non-overlapping targets inside the toast.
          expect(t.getRect(close).overlaps(t.getRect(action)), isFalse);
          final toastRect = t.getRect(find.byType(RaftToast));
          expect(toastRect.contains(t.getRect(action).center), isTrue);
          expect(toastRect.contains(t.getRect(close).center), isTrue);
          expect(t.takeException(), isNull);
          await t.tap(action);
          await _motion(t);
          expect(copied, 1);
          expect(find.byType(RaftToast), findsNothing);
          show();
          await _motion(t);
          await t.tap(close);
          await _motion(t);
          expect(copied, 1);
          expect(find.byType(RaftToast), findsNothing);
        },
      );
    }
    testWidgets(
      '${dark ? 'dark' : 'light'} title-only source recipe and bounded portal',
      (t) async {
        t.view.physicalSize = const Size(320, 720);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final controller = RaftToastController();
        addTearDown(controller.dispose);
        final focus = FocusNode();
        addTearDown(focus.dispose);
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: Scaffold(
              body: Column(
                children: [
                  TextField(focusNode: focus),
                  RaftToastPortal(controller: controller),
                ],
              ),
            ),
          ),
        );
        focus.requestFocus();
        await t.pump();
        controller.show('Copied', dismissible: false);
        await _motion(t);
        expect(
          focus.hasFocus,
          isTrue,
          reason: 'Feedback must not capture input focus.',
        );
        final toast = find.byType(RaftToast);
        expect(toast, findsOneWidget);
        final title = t.widget<Text>(find.text('Copied'));
        expect(title.style!.fontSize, 14);
        expect(title.style!.height, 20 / 14);
        expect(title.style!.fontWeight, FontWeight.w400);
        expect(t.getRect(toast).left, greaterThanOrEqualTo(16));
        expect(t.getRect(toast).right, lessThanOrEqualTo(304));
        expect(t.getRect(toast).bottom, 704);
        final live = t.widget<Semantics>(
          find.descendant(of: toast, matching: find.byType(Semantics)).first,
        );
        expect(live.properties.liveRegion, isTrue);
        await t.pump(const Duration(milliseconds: 4999 - 240));
        expect(toast, findsOneWidget);
        await t.pump(const Duration(milliseconds: 1));
        await _motion(t);
        expect(toast, findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'hover pause, replacement and owner removal retain no stale overlay',
    (t) async {
      final controller = RaftToastController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RaftToastPortal(controller: controller)),
        ),
      );
      controller.show('First');
      await t.pump();
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(t.getCenter(find.byType(RaftToast)));
      await t.pump();
      await t.pump(const Duration(seconds: 6));
      expect(find.text('First'), findsOneWidget);
      controller.show('Latest');
      await t.pump();
      expect(find.text('First'), findsNothing);
      await mouse.moveTo(Offset.zero);
      await t.pump(const Duration(seconds: 4));
      expect(find.text('Latest'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      await _motion(t);
      expect(find.byType(RaftToast), findsNothing);
      controller.show('Clear hovered notice');
      await t.pump();
      await mouse.moveTo(t.getCenter(find.byType(RaftToast)));
      await t.pump();
      controller.clear();
      await t.pump();
      await mouse.moveTo(Offset.zero);
      await t.pump();
      controller.show('New scope notice');
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      await _motion(t);
      expect(find.byType(RaftToast), findsNothing);
      controller.show('Scope feedback');
      await t.pump();
      await t.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(find.text('Scope feedback'), findsNothing);
      controller.clear();
      await t.pump();
      expect(t.takeException(), isNull);
      await mouse.removePointer();
    },
  );

  testWidgets('a dismissible toast shows the icon and a close that clears it', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final controller = RaftToastController();
    addTearDown(controller.dispose);
    var undone = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftToastPortal(controller: controller)),
      ),
    );
    controller.show(
      'Removed',
      actionLabel: 'Undo',
      dismissible: true,
      onAction: () => undone++,
    );
    await _motion(t);
    expect(find.byKey(const Key('toast-close')), findsOneWidget);
    expect(find.byKey(const Key('toast-action')), findsOneWidget);
    expect(t.getRect(find.byType(RaftToast)).right, lessThanOrEqualTo(304));
    await t.tap(find.byKey(const Key('toast-action')));
    await _motion(t);
    expect(undone, 1);
    expect(find.byType(RaftToast), findsNothing);
    controller.show('Saved', dismissible: true);
    await _motion(t);
    await t.tap(find.byKey(const Key('toast-close')));
    await _motion(t);
    expect(find.byType(RaftToast), findsNothing);
    controller.show('Copied', dismissible: false, icon: true);
    await _motion(t);
    expect(find.byKey(const Key('toast-close')), findsNothing);
    expect(
      t.getRect(find.byType(RaftToast)).right -
          t.getRect(find.text('Copied')).right,
      closeTo(28, 1),
    );
    controller.clear();
  });

  testWidgets('an iconless bottom toast keeps both gaps before its action', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Center(
            child: RaftToast(
              title: 'Archived',
              icon: false,
              actionLabel: 'Undo',
              onAction: () {},
            ),
          ),
        ),
      ),
    );
    final title = t.getRect(find.text('Archived'));
    final action = t.getRect(find.text('Undo'));
    await t.pumpWidget(const SizedBox.shrink());
    expect(action.left - title.right, 24);
  });

  testWidgets(
    'a toast from the root host renders without the debug underline',
    (t) async {
      // The host sits in MaterialApp.builder, above the Navigator: its overlay
      // has no Material or Scaffold ancestor, so an unstyled Text would get the
      // WidgetsApp fallback (yellow double underline, monospace).
      final controller = RaftToastController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (context, child) =>
              RaftToastHost(controller: controller, child: child!),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      controller.show('Could not complete that. Try again.', dismissible: true);
      await t.pump();
      final title = find.text('Could not complete that. Try again.');
      expect(title, findsOneWidget);
      final style = DefaultTextStyle.of(t.element(title)).style
          .merge(t.widget<Text>(title).style);
      expect(style.decoration, anyOf(isNull, TextDecoration.none));
      expect(style.decorationColor, isNull);
      expect(style.fontFamily, isNot('monospace'));
      expect(style.fontSize, 14);
      // The action label and close button inherit the same base.
      controller.show(
        'Removed',
        dismissible: true,
        actionLabel: 'Undo',
        onAction: () {},
      );
      await _motion(t);
      for (final text in t.widgetList<Text>(
        find.descendant(
          of: find.byType(RaftToast),
          matching: find.byType(Text),
        ),
      )) {
        final merged = DefaultTextStyle.of(t.element(find.byWidget(text))).style
            .merge(text.style);
        // raft-ui 0.95.3 `hudTextAction`: the link underlines on hover only,
        // so no text carries a decoration at rest.
        expect(
          merged.decoration,
          anyOf(isNull, TextDecoration.none),
          reason: '"${text.data}"',
        );
      }
      controller.clear();
    },
  );

  group('toast against the composer', () {
    Future<void> mount(
      WidgetTester t,
      Size size, {
      double keyboard = 0,
      bool strip = false,
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (context, child) => RaftToastHost(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: SizedBox.expand()),
                RaftComposer(
                  onSend: (_) async => true,
                  hasAttachments: strip,
                  attachments: strip
                      ? const SizedBox(key: Key('strip'), height: 72)
                      : null,
                ),
              ],
            ),
          ),
        ),
      );
      await t.pump();
    }

    Future<void> toast(WidgetTester t) async {
      final context = t.element(find.byType(RaftComposer));
      showRaftToast(context, 'Channel ID and content are required');
      await _motion(t);
    }

    final send = find.byKey(const ValueKey('composer-submit'));
    testWidgets('a visible toast follows the keyboard off screen', (t) async {
      await mount(t, const Size(390, 844), keyboard: 300);
      await toast(t);
      final message = find.text('Channel ID and content are required');
      final raised = t.getRect(message).bottom;
      t.view.viewInsets = const FakeViewPadding();
      await t.pump();
      await t.pump();
      await t.pump();
      expect(t.getRect(message).bottom, greaterThan(raised + 250));
      expect(t.getRect(message).bottom, lessThan(t.getTopLeft(send).dy));
    });

    for (final (name, size, keyboard, strip) in [
      ('phone', const Size(390, 844), 0.0, false),
      ('phone with an attachment strip', const Size(390, 844), 0.0, true),
      ('phone with the keyboard open', const Size(390, 844), 300.0, false),
      ('narrow window', const Size(700, 700), 0.0, false),
    ]) {
      testWidgets('$name: the toast clears the composer', (t) async {
        await mount(t, size, keyboard: keyboard, strip: strip);
        await toast(t);
        final toastRect = t.getRect(find.byType(RaftToast));
        final composer = t.getRect(find.byType(RaftComposer));
        expect(toastRect.overlaps(composer), isFalse);
        expect(toastRect.overlaps(t.getRect(send)), isFalse);
        expect(
          toastRect.overlaps(
            t.getRect(
              find.descendant(
                of: find.byType(RaftComposer),
                matching: find.byType(TextField),
              ),
            ),
          ),
          isFalse,
        );
        expect(toastRect.bottom, lessThanOrEqualTo(size.height - keyboard));
      });
    }

    testWidgets('a wide layout lifts the toast above a docked composer', (
      t,
    ) async {
      // Web v1.24 `--toast-viewport-bottom` (toastViewportBottom.ts) applies at
      // every width: 1rem above the top edge of the composer at the page floor.
      await mount(t, const Size(1280, 800));
      await toast(t);
      expect(
        t.getRect(find.byType(RaftToast)).bottom,
        t.getRect(find.byType(RaftComposer)).top - 16,
      );
    });

    testWidgets('a composer on a covered route does not lift the toast', (
      t,
    ) async {
      await mount(t, const Size(390, 844));
      final context = t.element(find.byType(RaftComposer));
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await t.pumpAndSettle();
      showRaftToast(t.element(find.byType(Scaffold).last), 'Saved');
      await _motion(t);
      expect(t.getRect(find.byType(RaftToast)).bottom, 844 - 16);
    });
  });

  // A download toast on a narrow phone: the long title, the progress line and
  // Cancel (plus the close mark) fit at every text size.
  // matrix: nightly-full -- the gate runs the two narrow phones at the
  // default and the largest text size (where the stacked controls overflowed);
  // RAFT_TEST_TIER=full adds 360 wide and the 1.3x and 2.0x steps.
  for (final width in [360.0, 320.0, 280.0]) {
    for (final scale in [1.0, 1.3, 2.0, 3.1]) {
      if (!raftFullMatrix && (width == 360 || scale == 1.3 || scale == 2.0)) {
        continue;
      }
      for (final withAction in [true, false]) {
        testWidgets('${width.toInt()}x800 at ${scale}x '
            '${withAction ? 'with' : 'without'} an action stays inside', (
          t,
        ) async {
          t.view
            ..physicalSize = Size(width, 800)
            ..devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final controller = RaftToastController();
          addTearDown(controller.dispose);
          await t.pumpWidget(
            MaterialApp(
              theme: raftTheme(dark: false),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(body: RaftToastPortal(controller: controller)),
            ),
          );
          controller.show(
            'Downloading quarterly-report-with-a-long-name-final-v2.zip',
            description: '12.3 / 45.6 MB · 27%',
            dismissible: true,
            actionLabel: withAction ? 'Cancel' : null,
            onAction: withAction ? () {} : null,
          );
          await _motion(t);
          expect(t.takeException(), isNull);
          final toast = t.getRect(find.byType(RaftToast));
          expect(toast.left, greaterThanOrEqualTo(0));
          expect(toast.right, lessThanOrEqualTo(width));
          final parts = [
            find.byKey(const Key('toast-close')),
            if (withAction) find.byKey(const Key('toast-action')),
          ];
          for (final part in parts) {
            final rect = t.getRect(part);
            expect(toast.left, lessThanOrEqualTo(rect.left + .5));
            expect(toast.right, greaterThanOrEqualTo(rect.right - .5));
          }
          controller.clear();
          await _motion(t);
        });
      }
    }
  }

  // The Forward toast (an action), with and without the close mark, on narrow
  // phones at the default and the largest text size: the close mark and the
  // action stay inside the toast, and the toast stays on the screen.
  for (final width in [360.0, 320.0, 280.0]) {
    for (final scale in [1.0, 3.1]) {
      for (final closable in [false, true]) {
        testWidgets('${closable ? 'a closable' : 'an'} action toast fits a '
            '${width.toInt()}x800 phone at ${scale}x', (t) async {
          t.view
            ..physicalSize = Size(width, 800)
            ..devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final controller = RaftToastController();
          addTearDown(controller.dispose);
          await t.pumpWidget(
            MaterialApp(
              theme: raftTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(body: RaftToastPortal(controller: controller)),
            ),
          );
          controller.show(
            'Forwarded to #general.',
            tone: RaftToastRecipeTone.success,
            actionLabel: 'View in chat',
            onAction: () {},
            dismissible: closable,
          );
          await _motion(t);
          expect(t.takeException(), isNull);
          final toast = t.getRect(find.byKey(const ValueKey('raft-toast')));
          expect(toast.left, greaterThanOrEqualTo(16));
          expect(toast.right, lessThanOrEqualTo(width - 16));
          expect(toast.top, greaterThanOrEqualTo(0));
          expect(toast.bottom, lessThanOrEqualTo(800 - 16));
          for (final part in [
            find.byKey(const Key('toast-action')),
            if (closable) find.byKey(const Key('toast-close')),
          ]) {
            final rect = t.getRect(part);
            expect(toast.contains(rect.topLeft), isTrue);
            expect(
              toast.contains(rect.bottomRight - const Offset(1, 1)),
              isTrue,
            );
          }
          controller.clear();
          await _motion(t);
        });
      }
    }
  }
}
