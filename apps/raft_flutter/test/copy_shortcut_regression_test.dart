import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/app_window.dart';
import 'package:raft_ui/raft_ui.dart';

List<RenderParagraph> _paragraphs(WidgetTester t, Finder scope) {
  final out = <RenderParagraph>[];
  void visit(RenderObject o) {
    if (o is RenderParagraph) out.add(o);
    o.visitChildren(visit);
  }

  for (final e in scope.evaluate()) {
    visit(e.renderObject!);
  }
  return out;
}

Rect _rectOf(WidgetTester t, Finder scope, String snippet) {
  for (final p in _paragraphs(t, scope)) {
    final text = p.text.toPlainText();
    final at = text.indexOf(snippet);
    if (at < 0) continue;
    final boxes = p.getBoxesForSelection(
      TextSelection(baseOffset: at, extentOffset: at + snippet.length),
    );
    final origin = p.localToGlobal(Offset.zero);
    return boxes
        .map((b) => b.toRect().shift(origin))
        .reduce((a, b) => a.expandToInclude(b));
  }
  throw StateError('no paragraph shows "$snippet"');
}

String _visibleSelection(WidgetTester t, Finder scope) {
  final parts = <String>[];
  for (final p in _paragraphs(t, scope)) {
    final text = p.text.toPlainText();
    for (final s in p.selections) {
      if (!s.isCollapsed) {
        parts.add(text.substring(s.start, s.end));
      }
    }
  }
  return parts.join('|');
}

class _CopyHarness {
  _CopyHarness(this.t) {
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_windowChannel, (call) async {
      if (call.method == 'setWindowCommandsState') {
        copyStates.add((call.arguments as Map)['copy'] == true);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_windowChannel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
  }

  static const _windowChannel = MethodChannel('app.raft/window');
  final WidgetTester t;
  final List<bool> copyStates = <bool>[];
  final List<String> copied = <String>[];

  bool get canCopy => copyStates.isNotEmpty && copyStates.last;

  Future<bool> invokeNativeCopy() async {
    bool? result;
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      _windowChannel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('copyRequested'),
      ),
      (data) {
        if (data != null) {
          result = const StandardMethodCodec().decodeEnvelope(data) as bool?;
        }
      },
    );
    await t.pump();
    return result == true;
  }

  Future<void> sendCopyShortcut({required bool mac}) async {
    final mod = mac
        ? LogicalKeyboardKey.metaLeft
        : LogicalKeyboardKey.controlLeft;
    await t.sendKeyDownEvent(mod);
    await t.sendKeyEvent(LogicalKeyboardKey.keyC);
    await t.sendKeyUpEvent(mod);
    await t.pump();
  }
}

Future<void> _dragSelectParagraph(
  WidgetTester t,
  Finder scope,
  String snippet,
) async {
  final rect = _rectOf(t, scope, snippet);
  final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
  addTearDown(mouse.removePointer);
  await mouse.addPointer(location: rect.centerLeft);
  await t.pump();
  await mouse.down(rect.centerLeft);
  await t.pump();
  await mouse.moveTo(rect.centerRight);
  await t.pump();
  await mouse.moveTo(rect.centerRight + const Offset(1, 0));
  await t.pump();
  await mouse.up();
  await t.pumpAndSettle();
}

Future<void> _dragSelectBox(WidgetTester t, Finder target) async {
  final box = t.getRect(target);
  final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
  addTearDown(mouse.removePointer);
  await mouse.addPointer(location: box.topLeft + const Offset(4, 8));
  await mouse.down(box.topLeft + const Offset(4, 8));
  await t.pump();
  await mouse.moveTo(box.bottomRight - const Offset(4, 8));
  await t.pump();
  await mouse.up();
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'RCA-D1a: code-only RaftMessageBody joins RaftSelectionArea and copies via AppWindowCommands',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      const code = '```dart\nfinal answer = 42;\n```';
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: const Scaffold(body: RaftMessageBody(content: code)),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(RaftMessageBody),
            matching: find.byType(RaftSelectionArea),
          ),
          findsOneWidget,
        );

        await _dragSelectParagraph(t, find.byType(RaftMessageBody), 'answer');
        expect(_visibleSelection(t, find.byType(RaftMessageBody)), 'answer');
        expect(h.canCopy, isTrue);
        expect(await h.invokeNativeCopy(), isTrue);
        expect(h.copied, ['answer']);

        final region = t.state<SelectableRegionState>(
          find.byType(SelectableRegion),
        );
        region.clearSelection();
        await t.pump();
        expect(h.canCopy, isFalse);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    'RCA-D1b: standalone SelectableText updates AppWindowCommands live and obscured TextField stays disabled',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      final secret = TextEditingController(text: 'top-secret');
      addTearDown(secret.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SelectableText('Token alpha-beta'),
                  TextField(controller: secret, obscureText: true),
                ],
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();
        expect(h.canCopy, isFalse);

        final selectable = find.descendant(
          of: find.byType(SelectableText),
          matching: find.byType(EditableText),
        );
        await _dragSelectBox(t, selectable);
        final state = t.state<EditableTextState>(selectable);
        final selected = state.textEditingValue.selection.textInside(
          state.textEditingValue.text,
        );
        expect(selected, isNotEmpty);
        expect(h.canCopy, isTrue);
        expect(await h.invokeNativeCopy(), isTrue);
        expect(h.copied, [selected]);

        state.userUpdateTextEditingValue(
          state.textEditingValue.copyWith(
            selection: const TextSelection.collapsed(offset: 0),
          ),
          SelectionChangedCause.tap,
        );
        await t.pump();
        expect(h.canCopy, isFalse);

        final passwordField = find.byType(TextField);
        await t.tap(passwordField);
        await t.pump();
        secret.selection = const TextSelection(baseOffset: 0, extentOffset: 10);
        await t.pump();
        expect(h.canCopy, isFalse);
        expect(await h.invokeNativeCopy(), isFalse);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    'RCA-D2: focus move while inactive clears stale RaftSelectionArea highlight on resume while preserving unbroken background selection',
    (t) async {
      final mac = defaultTargetPlatform == TargetPlatform.macOS;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      final composerFocus = FocusNode(debugLabel: 'composer');
      addTearDown(composerFocus.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const RaftMessageBody(content: 'Alpha Beta Gamma'),
                  TextField(focusNode: composerFocus),
                ],
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        await _dragSelectParagraph(t, find.byType(RaftMessageBody), 'Beta');
        expect(_visibleSelection(t, find.byType(RaftMessageBody)), 'Beta');

        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(_visibleSelection(t, find.byType(RaftMessageBody)), 'Beta');
        await h.sendCopyShortcut(mac: mac);
        expect(h.copied, ['Beta']);
        h.copied.clear();

        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        composerFocus.requestFocus();
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();

        expect(_visibleSelection(t, find.byType(RaftMessageBody)), isEmpty);
        if (mac) {
          expect(h.canCopy, isFalse);
        }
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }),
  );

  testWidgets(
    'RCA-D2 (null lifecycleState): moving focus to composer clears stale highlight even before first resumed event',
    (t) async {
      expect(SchedulerBinding.instance.lifecycleState, isNull);
      final composerFocus = FocusNode(debugLabel: 'composer');
      addTearDown(composerFocus.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const RaftMessageBody(content: 'Alpha Beta Gamma'),
                TextField(focusNode: composerFocus),
              ],
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        await _dragSelectParagraph(t, find.byType(RaftMessageBody), 'Beta');
        expect(_visibleSelection(t, find.byType(RaftMessageBody)), 'Beta');

        composerFocus.requestFocus();
        await t.pumpAndSettle();
        expect(_visibleSelection(t, find.byType(RaftMessageBody)), isEmpty);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }),
  );

  testWidgets(
    'RCA-D3a: tapping Mermaid Source SelectableText inside RaftMessageBody clears outer prose highlight and disables copy',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      const mixed = 'Outer prose text\n\n```mermaid\ngraph LR\n  A --> B\n```';
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: const Scaffold(
              body: SingleChildScrollView(
                child: RaftMessageBody(content: mixed),
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        await t.tap(find.text('Code'));
        await t.pumpAndSettle();
        expect(find.byType(SelectableText), findsOneWidget);

        await _dragSelectParagraph(t, find.byType(RaftMessageBody), 'prose');
        expect(_visibleSelection(t, find.byType(RaftMessageBody)), 'prose');
        expect(h.canCopy, isTrue);

        await t.tap(find.byType(SelectableText));
        await t.pumpAndSettle();

        expect(_visibleSelection(t, find.byType(RaftMessageBody)), isEmpty);
        expect(h.canCopy, isFalse);
        expect(await h.invokeNativeCopy(), isFalse);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    'RCA-D3b: selecting text inside Mermaid Source SelectableText reports copy:true and copies via AppWindowCommands',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      const mixed = 'Outer prose text\n\n```mermaid\ngraph LR\n  A --> B\n```';
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: const Scaffold(
              body: SingleChildScrollView(
                child: RaftMessageBody(content: mixed),
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        await t.tap(find.text('Code'));
        await t.pumpAndSettle();

        final editable = find.byType(EditableText);
        await _dragSelectBox(t, editable);
        final state = t.state<EditableTextState>(editable);
        final selected = state.textEditingValue.selection.textInside(
          state.textEditingValue.text,
        );
        expect(selected, isNotEmpty);

        expect(h.canCopy, isTrue);
        expect(await h.invokeNativeCopy(), isTrue);
        expect(h.copied, [selected]);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    'RCA-D3c: AppWindowCommands resolves nearest EditableText and never falls through to an outer SelectableRegion',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      final innerController = TextEditingController(text: 'Inner field');
      addTearDown(innerController.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: Scaffold(
              body: RaftSelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Outer prose'),
                    SelectionContainer.disabled(
                      child: TextField(controller: innerController),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        await _dragSelectParagraph(t, find.byType(RaftSelectionArea), 'prose');
        expect(_visibleSelection(t, find.byType(RaftSelectionArea)), 'prose');
        expect(h.canCopy, isTrue);

        await t.tap(find.byType(TextField));
        await t.pumpAndSettle();

        expect(_visibleSelection(t, find.byType(RaftSelectionArea)), isEmpty);
        expect(h.canCopy, isFalse);
        expect(await h.invokeNativeCopy(), isFalse);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    'RCA-D1c: AppWindowCommands tracks SelectableText selection after controller replacement while focused',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final h = _CopyHarness(t);
      final label = ValueNotifier<String>('Initial token');
      addTearDown(label.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: AppWindowCommands(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: Scaffold(
              body: ValueListenableBuilder<String>(
                valueListenable: label,
                builder: (_, text, _) => SelectableText(text),
              ),
            ),
          ),
        ),
      );
      try {
        await t.pumpAndSettle();

        await t.tap(find.byType(SelectableText));
        await t.pump();
        expect(h.canCopy, isFalse);

        label.value = 'Updated token';
        await t.pumpAndSettle();

        final editable = find.descendant(
          of: find.byType(SelectableText),
          matching: find.byType(EditableText),
        );
        await _dragSelectBox(t, editable);
        final state = t.state<EditableTextState>(editable);
        final selected = state.textEditingValue.selection.textInside(
          state.textEditingValue.text,
        );
        expect(selected, isNotEmpty);
        expect(h.canCopy, isTrue);
        expect(await h.invokeNativeCopy(), isTrue);
        expect(h.copied, [selected]);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );
}
