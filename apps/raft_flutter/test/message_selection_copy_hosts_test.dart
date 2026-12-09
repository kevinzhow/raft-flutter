// A mouse selection inside a rich Markdown message copies its text with
// Cmd+C and with the Quote / Copy pair beside it, in the channel column, the
// thread column beside it, and a phone's thread page.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/tap_target_registry.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/platform/app_window.dart';
import 'package:raft_ui/raft_ui.dart';

import 'task_surface_test.dart' show flush;
import 'tap_target_matrix_test.dart'
    show Ctx, channelMessages, mount, msg, threadReplies;

const _rich = '''
- **9 语种长短音频 + 生产参数全绿**：
  - Miraa 批处理 `B=8`（含 `word_timestamps=True`）：EN `1.20x`、JA `1.25x`；
  - 泰语公开 GT CER（`fleurs`）短音频 `10.3019% → 10.3019%`（`0.00 pp`，`1.13x`），长音频 `B=8` `35.06% → 34.94%`（`-0.12 pp` 更好，`1.35x`）；
  - 其余 5 语种（`ko/de/es/fr/ar`）`B=8` 全部 `0.00 pp` 差。
- 三层 `scripts/perf_regression.py --baseline` 直接过关。

完整验证报告：[the report](https://example.org/report)''';

TapHost _host(String id) =>
    TapTargetRegistry.hosts.firstWhere((h) => h.id == id);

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

/// Global rect of [snippet] in the first paragraph under [scope] showing it.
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

/// Records what reaches the clipboard.
List<String> _clipboard(WidgetTester t) {
  final copied = <String>[];
  final messenger = t.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

/// The macOS runner's Edit > Copy (Cmd+C): it asks Dart to copy only while
/// Dart last reported a copyable selection; otherwise AppKit's own copy runs
/// and Flutter's selection never reaches the clipboard.
class _NativeMenu {
  _NativeMenu(this.t) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      if (call.method == 'setWindowCommandsState') {
        canCopy = (call.arguments as Map)['copy'] == true;
      }
      return null;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _channel,
        null,
      ),
    );
  }
  static const _channel = MethodChannel('app.raft/window');
  final WidgetTester t;
  bool canCopy = false;

  Future<void> cmdC() async {
    await t.pump();
    if (!canCopy) return;
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      _channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('copyRequested'),
      ),
      (_) {},
    );
    await t.pump();
  }
}

/// The desktop's one mouse, hovering over the window.
Future<TestGesture> _mouse(WidgetTester t) async {
  final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  return mouse;
}

/// Drags inside a nested list item, over its inline code spans, and leaves
/// the mouse where it let go.
Future<void> _select(
  WidgetTester t,
  TestGesture mouse,
  Finder scope, {
  String first = '长音频',
  String last = '34.94%',
}) async {
  final from = _rectOf(t, scope, first).centerLeft + const Offset(1, 0),
      to = _rectOf(t, scope, last).centerRight;
  await mouse.moveTo(from);
  await t.pump(const Duration(milliseconds: 200));
  await mouse.down(from);
  await t.pump();
  await mouse.moveTo(to, timeStamp: const Duration(milliseconds: 100));
  await t.pump();
  await mouse.moveTo(to + const Offset(1, 0));
  await t.pump();
  await mouse.up();
  await t.pump();
  // The Quote / Copy pair appears once the selection settles.
  await t.pump(const Duration(milliseconds: 150));
}

Future<void> _click(WidgetTester t, TestGesture mouse, Finder target) async {
  final at = t.getCenter(target);
  await mouse.moveTo(at);
  await t.pump(const Duration(milliseconds: 100));
  await mouse.down(at);
  await t.pump();
  await mouse.up();
  await t.pump();
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

Finder _composer(Finder view) => find.descendant(
  of: view,
  matching: find.descendant(
    of: find.byType(RaftComposer),
    matching: find.byType(EditableText),
  ),
);

const _selected = '长音频 B=8 35.06% → 34.94%';

/// The agent's Markdown reply in the thread, or its message in the channel.
Future<Ctx> _mountRich(WidgetTester t, String host, {required bool thread}) {
  final agent = {'senderType': 'agent', 'senderName': 'Codex'};
  final message = thread
      ? (threadReplies['messages']! as List).cast<Map<String, dynamic>>().first
      : channelMessages.firstWhere((m) => m['id'] == 'tref');
  message
    ..['content'] = _rich
    ..addAll(agent);
  return mount(
    t,
    _host(host),
    builder: (context, child) => AppWindowCommands(
      navigatorKey: GlobalKey<NavigatorState>(),
      child: child!,
    ),
  );
}

void main() {
  testWidgets('desktop Quote inserts two selections at their separate carets', (
    t,
  ) async {
    const firstId = '1234abcd-0000-4000-8000-000000000001';
    const secondId = '8765dcba-0000-4000-8000-000000000002';
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final c = await mount(
      t,
      _host('chat-1280'),
      channelSeed: [
        msg(firstId, 'c1', 1, 'First excerpt'),
        msg(secondId, 'c1', 2, 'Second excerpt continues beyond the selection'),
      ],
    );
    final view = find.byWidgetPredicate((w) => w is RaftChatView && !w.thread);
    final mouse = await _mouse(t);
    await t.enterText(_composer(view), 'Intro Middle Tail');
    await t.pump();

    Future<void> quoteAt(String caret, String id, String first) async {
      final field = find.descendant(
        of: _composer(view),
        matching: find.byWidgetPredicate(
          (w) => w is EditableText && w.controller.text.contains(caret),
        ),
        matchRoot: true,
      );
      await t.showKeyboard(field);
      final value = t.widget<EditableText>(field).controller.value;
      t.testTextInput.updateEditingValue(
        value.copyWith(
          selection: TextSelection.collapsed(offset: value.text.indexOf(caret)),
        ),
      );
      await t.pump();
      await _select(t, mouse, c.row(id), first: first, last: 'excerpt');
      final quote = find.byKey(const Key('selection-shortcut-quote'));
      expect(quote.hitTestable(), findsOneWidget);
      await _click(t, mouse, quote);
    }

    await quoteAt('Middle', firstId, 'First');
    await quoteAt('Tail', secondId, 'Second');
    const expected =
        'Intro\n\n> First excerpt\n> msg=1234abcd\n\n'
        'Middle\n\n> Second excerpt\n> msg=8765dcba\n\nTail';
    expect(c.w.drafts['c1'], expected);

    Finder chip(String excerpt) => find.descendant(
      of: find.byType(RaftComposer),
      matching: find.text(excerpt),
    );
    c.api.routes['GET /messages/channel/c2'] = (_) => {
      'messages': [],
      'hasMore': false,
    };
    await t.runAsync(() => c.w.selectChannel(c.w.channels[1]));
    await flush(t);
    await t.pumpAndSettle();
    expect(chip('First excerpt'), findsNothing);
    await t.runAsync(() => c.w.selectChannel(c.w.channels[0]));
    await flush(t);
    await t.pumpAndSettle();
    expect(chip('First excerpt'), findsOneWidget);
    expect(chip('…Second excerpt'), findsOneWidget);
    expect(
      t.widgetList<EditableText>(_composer(view)).map((w) => w.controller.text),
      ['Intro', 'Middle', 'Tail'],
    );

    final sent = <String>[];
    c.api.routes['POST /v2/messages'] = (request) {
      final content = (request.data as Map)['content'] as String;
      sent.add(content);
      if (sent.length == 1) return (503, {'error': 'Fixture unavailable'});
      return {'message': msg('posted', 'c1', 3, content)};
    };
    final submit = find.byKey(const Key('composer-submit'));
    expect(submit.hitTestable(), findsOneWidget);
    await t.tap(submit);
    await flush(t);
    await t.pumpAndSettle();
    expect(sent, [expected]);
    expect(c.w.drafts['c1'], expected, reason: 'Reject restores one draft');
    expect(chip('First excerpt'), findsOneWidget);
    expect(chip('…Second excerpt'), findsOneWidget);
    await t.tap(submit);
    await flush(t);
    await t.pumpAndSettle();
    expect(sent, [expected, expected]);
    expect(chip('First excerpt'), findsNothing);
    await _end(t);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets('Whole-message actions quote and open a reply between chips', (
    t,
  ) async {
    const firstId = '1234abcd-0000-4000-8000-000000000001';
    const secondId = '8765dcba-0000-4000-8000-000000000002';
    final c = await mount(
      t,
      _host('chat-1280'),
      channelSeed: [
        msg(firstId, 'c1', 1, 'First excerpt'),
        msg(secondId, 'c1', 2, 'Second excerpt'),
      ],
    );
    final secondary = await t.startGesture(
      t.getCenter(find.text('First excerpt')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await secondary.up();
    await secondary.removePointer();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('message-menu-quote')));
    await t.pumpAndSettle();

    final mouse = await _mouse(t);
    await mouse.moveTo(t.getCenter(c.row(secondId)));
    await t.pump(const Duration(milliseconds: 200));
    final toolbarQuote = find.byKey(const Key('message-quote-$secondId'));
    expect(toolbarQuote.hitTestable(), findsOneWidget);
    await _click(t, mouse, toolbarQuote);

    const stacked =
        '> First excerpt\n> msg=1234abcd\n\n'
        '> Second excerpt\n> msg=8765dcba';
    expect(c.w.drafts['c1'], stacked);
    final submit = find.byKey(const Key('composer-submit'));
    expect(t.widget<RaftComposerAction>(submit).onPressed, isNull);
    await t.tap(find.byTooltip('Insert reply below'));
    await t.pump();
    final view = find.byWidgetPredicate((w) => w is RaftChatView && !w.thread);
    final reply = _composer(view).first;
    expect(t.widget<EditableText>(reply).focusNode.hasFocus, isTrue);
    await t.enterText(reply, 'Between');
    await t.pump();
    expect(
      c.w.drafts['c1'],
      '> First excerpt\n> msg=1234abcd\n\nBetween\n\n'
      '> Second excerpt\n> msg=8765dcba',
    );
    expect(t.widget<RaftComposerAction>(submit).onPressed, isNotNull);
    await t.tap(find.byTooltip('Remove quote').last);
    await t.pump();
    expect(c.w.drafts['c1'], '> First excerpt\n> msg=1234abcd\n\nBetween');
    await _end(t);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  for (final (host, thread) in [
    ('chat-thread-1280', true),
    ('chat-1280', false),
  ]) {
    final where = thread ? 'the thread column' : 'the channel column';
    testWidgets('$host: Cmd+C, Copy and Quote take a mouse selection in '
        '$where', (t) async {
      // A running app: SelectableRegion drops its selection on blur only then.
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final menu = _NativeMenu(t);
      final c = await _mountRich(t, host, thread: thread);
      final view = find.byWidgetPredicate(
        (x) => x is RaftChatView && x.thread == thread,
      );
      final scope = thread ? c.threadView : c.row('tref');
      final copied = _clipboard(t);

      final mouse = await _mouse(t);
      await _select(t, mouse, scope);
      await menu.cmdC();
      expect(copied, [_selected], reason: 'Cmd+C copies the selection');

      await _select(t, mouse, scope);
      await _click(t, mouse, find.byKey(const Key('selection-shortcut-copy')));
      expect(copied, [_selected, _selected], reason: 'Copy copies it');
      expect(find.byKey(const Key('selection-shortcut-copy')), findsNothing);

      await _select(t, mouse, scope);
      await _click(t, mouse, find.byKey(const Key('selection-shortcut-quote')));
      expect(
        t.widget<EditableText>(_composer(view)).controller.text,
        '> $_selected\n\n',
        reason: "Quote puts the selection in this surface's composer",
      );
      expect(c.w.drafts[c.w.draftScope(thread: !thread)] ?? '', isEmpty);
      await _end(t);
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  }

  testWidgets('archived channel selection still offers explicit Copy', (
    t,
  ) async {
    const id = 'd15c0000-0000-4000-8000-000000000001';
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final copied = _clipboard(t);
    final c = await mount(
      t,
      _host('chat-1280'),
      channelSeed: [msg(id, 'c1', 1, _rich)],
    );
    final archived = RaftChannel({
      ...c.w.channels.first.json,
      'archivedAt': '2026-11-20T10:42:00.000Z',
    });
    c.w.channels = [archived, ...c.w.channels.skip(1)];
    await t.runAsync(() => c.w.selectChannel(archived));
    await flush(t);
    await t.pumpAndSettle();
    expect(c.w.channel?.archived, isTrue);
    expect(find.byType(RaftComposer), findsNothing);
    final mouse = await _mouse(t);
    await _select(t, mouse, c.row(id));
    expect(find.byKey(const Key('selection-shortcut-quote')), findsNothing);
    final copy = find.byKey(const Key('selection-shortcut-copy')).hitTestable();
    expect(copy, findsOneWidget);
    await _click(t, mouse, copy);
    expect(copied, [_selected]);
    await _end(t);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets('chat-390: the thread page copies a long-press selection', (
    t,
  ) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final c = await _mountRich(t, 'chat-390', thread: true);
    final badge = find.byKey(
      const ValueKey('thread-replies-badge-badge'),
      skipOffstage: false,
    );
    await t.ensureVisible(badge);
    await t.pumpAndSettle();
    await t.tap(badge);
    await flush(t);
    await t.pumpAndSettle();
    final copied = _clipboard(t);

    await t.longPressAt(_rectOf(t, c.threadView, '长音频').center);
    await t.pumpAndSettle();
    await t.tap(find.text('Copy'));
    await t.pump();
    expect(copied, hasLength(1));
    expect(_selected, contains(copied.single));
    await _end(t);
  });
}
