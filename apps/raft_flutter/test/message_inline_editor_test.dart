import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/message_menu_targets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'parity/parity_harness.dart' show loadParityFonts;

/// A client whose live events the test sends.
class _Client extends RaftClient {
  _Client(MessageAdapter api)
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = api,
      );

  final live = StreamController<RaftEvent>.broadcast(sync: true);

  @override
  Stream<RaftEvent> get events => live.stream;
}

/// Editing your own message in its row on a desktop (#proj-chat:#55, design
/// 2b): the menu's Edit, above Delete, and the box Web's
/// InlineMessageEditor.tsx puts in place of the text, with
/// useMessageEditor.tsx's notices. What the edit does underneath is
/// MessageEditSession (message_edit_session_test.dart).
void main() {
  const desktop = Size(1200, 900);
  // An unfolded phone: touch, and wide enough for the desktop layout.
  const foldable = Size(856, 944);
  late DateTime now;
  late _Client client;
  late MessageAdapter api;
  late WorkspaceController w;
  late RaftToastController toasts;
  late bool touch;
  final capture = GlobalKey();
  final shots = Platform.environment['RAFT_PR6_SHOTS'];

  /// A chat message sent by [senderId] 30 s ago, its window ending [left]
  /// from now (the server's 2 minutes).
  Map<String, dynamic> row(
    String id,
    int seq, {
    String senderId = 'alice',
    String senderName = 'Alice',
    Duration left = const Duration(seconds: 90),
    String? content,
  }) {
    final until = now.add(left);
    return {
      'id': id,
      'channelId': 'c1',
      'seq': seq,
      'senderId': senderId,
      'senderType': 'user',
      'senderName': senderName,
      'messageType': 'chat',
      'createdAt': until
          .subtract(const Duration(minutes: 2))
          .toUtc()
          .toIso8601String(),
      'mutableUntil': until.toUtc().toIso8601String(),
      'content': content ?? 'Body $id',
    };
  }

  /// The server's copy as an edit opens.
  Map<String, dynamic> copy(String content, int revision) => {
    'content': content,
    'bodyRevision': '$revision',
    'mutableUntil': now
        .add(const Duration(seconds: 90))
        .toUtc()
        .toIso8601String(),
  };

  /// A saved edit's answer.
  Map<String, dynamic> saved(String id, int revision) => {
    'messageId': id,
    'bodyRevision': '$revision',
    'editedAt': now.toUtc().toIso8601String(),
    'readBefore': {'agents': 0},
    'mutationWindowMs': 120000,
  };

  (int, Object?) refused(int status, String code) =>
      (status, {'code': code, 'error': code});

  /// Alice's own m1 and Carol's m2 in the presented channel, with
  /// message_edit_delete_v0 on. [thread]: m1 is also open as a thread, its
  /// panel beside the channel. [m1] is m1's visible text, [serverCopy] the
  /// text the server answers an edit of it with.
  Future<void> open(
    WidgetTester t, {
    bool flag = true,
    Size size = desktop,
    TargetPlatform? platform,
    List<Map<String, dynamic>> Function()? extra,
    Locale? locale,
    bool dark = false,
    RaftComposerSendKey sendKey = RaftComposerSendKey.enter,
    bool thread = false,
    String m1 = 'Body m1',
    String? serverCopy,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    api = MessageAdapter();
    api.routes['POST /auth/login'] = (_) => {
      'accessToken': 'fixture-only',
      'refreshToken': 'fixture-only',
      'user': {'id': 'alice'},
    };
    await t.runAsync(() async {
      client = _Client(api);
      await client.login('fixture', 'fixture');
      client.selectServer('s1');
      w = WorkspaceController(client);
    });
    addTearDown(client.live.close);
    addTearDown(w.dispose);
    w.server = RaftRecord({'id': 's1', 'role': 'member'});
    w.channel = RaftChannel({'id': 'c1', 'name': 'test', 'joined': true});
    w.channels = [w.channel!];
    Map<String, dynamic> human(String id) => {
      'id': id,
      'userId': id,
      'name': id,
    };
    api.routes['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': flag},
      ],
    };
    api.routes['GET /agents'] = (_) => [];
    api.routes['GET /servers/s1/members'] = (_) => [
      human('alice'),
      human('carol'),
    ];
    api.routes['GET /channels/c1/members'] = (_) => {
      'humans': [human('alice'), human('carol')],
      'agents': [],
    };
    api.routes['GET /tasks'] = (_) => [];
    api.routes['GET /messages/m1/edit'] = (_) => copy(serverCopy ?? m1, 1);
    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 2);
    final rows = [
      row('m1', 1, content: m1),
      row('m2', 2, senderId: 'carol', senderName: 'Carol'),
      ...?extra?.call(),
    ];
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      ...rows,
      if (thread)
        {
          ...row('r1', 1, senderId: 'carol', senderName: 'Carol'),
          'channelId': 't1',
          'threadId': 'm1',
        },
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {for (final r in rows) r['id']};
    if (thread) {
      w.messageDomain.visibleIds['t1'] = {'r1'};
      w.messageDomain.state.threadParent = RaftMessage(rows.first);
      w.threadChannelId = 't1';
    }
    toasts = RaftToastController();
    addTearDown(toasts.dispose);
    final wide = size.width >= 768;
    platform ??= wide ? TargetPlatform.linux : null;
    touch = platform == null || platform == TargetPlatform.android;
    if (shots != null) await t.runAsync(loadParityFonts);
    await t.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          theme: platform == null
              ? raftTheme(dark: dark)
              : raftTheme(dark: dark).copyWith(platform: platform),
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: RaftComposerSendKeyScope(
            sendKey: sendKey,
            child: RaftToastHost(
              controller: toasts,
              child: Scaffold(
                body: thread
                    ? Row(
                        children: [
                          Expanded(child: RaftChatView(controller: w)),
                          Expanded(
                            child: RaftChatView(controller: w, thread: true),
                          ),
                        ],
                      )
                    : RaftChatView(controller: w),
              ),
            ),
          ),
        ),
      ),
    );
    addTearDown(() => t.pumpWidget(const SizedBox()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
  }

  /// The request's own turn through the client, and the frames after it.
  Future<void> answer(WidgetTester t) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pumpAndSettle();
  }

  Future<void> wait(WidgetTester t, Duration d) async {
    await t.pump(d);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump();
  }

  Finder chatView({required bool thread}) => find.byWidgetPredicate(
    (widget) => widget is RaftChatView && widget.thread == thread,
  );

  /// Opens the message menu as the device does it: right-click with a
  /// mouse, a long press with a finger (on the row beside its text, which
  /// the selection area answers). [at]: where the message's text is.
  Future<void> menu(WidgetTester t, String id, {Finder? at}) async {
    final body = at ?? find.text('Body $id');
    if (touch) {
      final rect = t.getRect(
        find.ancestor(of: body, matching: find.byType(RaftMessageRow)).first,
      );
      // The free end of the row: the space around the avatar is the avatar's.
      await t.longPressAt(Offset(rect.right - 4, rect.center.dy));
    } else {
      await t.tapAt(
        t.getCenter(body),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
    }
    await t.pumpAndSettle();
  }

  Finder menuEdit() => find.byKey(const ValueKey('message-menu-edit'));
  Finder menuDelete() => find.byKey(const ValueKey('message-menu-delete'));
  Finder menuCopyLink() => find.byKey(const ValueKey('message-menu-copy-link'));

  Finder editor(String id) => find.byKey(ValueKey('message-edit-inline-$id'));
  Finder box(String id) =>
      find.descendant(of: editor(id), matching: find.byType(EditableText));
  Finder hint(String id) => find.byKey(ValueKey('message-edit-hint-$id'));
  Finder cancelLink(String id) =>
      find.byKey(ValueKey('message-edit-hint-cancel-$id'));
  Finder saveLink(String id) =>
      find.byKey(ValueKey('message-edit-hint-save-$id'));
  Finder conflict() => find.byKey(const ValueKey('message-edit-conflict'));
  Finder showCurrent() =>
      find.byKey(const ValueKey('message-edit-show-current'));
  Finder overwrite() => find.byKey(const ValueKey('message-edit-overwrite'));
  Finder tile(String id) => find.byKey(ValueKey('message-$id'));

  String boxText(WidgetTester t, String id) =>
      t.widget<EditableText>(box(id)).controller.text;
  bool boxFocused(WidgetTester t, String id) =>
      t.widget<EditableText>(box(id)).focusNode.hasFocus;
  RaftComposerAction saveButton(WidgetTester t, String id) =>
      t.widget<RaftComposerAction>(
        find.descendant(
          of: editor(id),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
  String hintText(WidgetTester t, String id) => t
      .widget<RichText>(
        find.descendant(of: hint(id), matching: find.byType(RichText)).first,
      )
      .text
      .toPlainText();

  /// Picks Edit in [id]'s menu; [answered]: and lets the server's copy in.
  Future<void> pickEdit(
    WidgetTester t,
    String id, {
    Finder? at,
    bool answered = true,
  }) async {
    await menu(t, id, at: at);
    await t.tap(menuEdit());
    await t.pumpAndSettle();
    if (answered) await answer(t);
  }

  Future<void> type(WidgetTester t, String id, String text) async {
    await t.enterText(box(id), text);
    await t.pump();
  }

  Future<void> enter(WidgetTester t) async {
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await answer(t);
  }

  /// The mutation requests sent so far, in order.
  List<String> sent() => [
    for (final call in api.calls)
      if (call.path.startsWith('/messages/')) '${call.method} ${call.path}',
  ];

  List<Map> patches() => [
    for (final call in api.calls)
      if (call.method == 'PATCH') call.data as Map,
  ];

  /// Another device saved [content] as m1's [revision]: its live event, which
  /// the workspace reads off the client like any other.
  void editedElsewhere(String content, int revision) {
    final change = {
      ...row('m1', 1),
      'content': content,
      'bodyRevision': '$revision',
      'editedAt': now.toUtc().toIso8601String(),
    };
    client.live.add(RaftEvent('message:updated', change));
  }

  /// Writes the current frame to [shots] when RAFT_PR6_SHOTS names a
  /// directory (for review only, not a golden).
  Future<void> shot(WidgetTester t, String name) async {
    final dir = shots;
    if (dir == null) return;
    await t.runAsync(() async {
      final boundary =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('$dir/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
    });
  }

  String? copied;
  void mockClipboard(WidgetTester t) {
    copied = null;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  group('the menu', () {
    testWidgets('Edit sits directly above Delete on your own message in its '
        'window, and nowhere else', (t) async {
      await open(
        t,
        extra: () => [row('m3', 3, left: const Duration(seconds: -1))],
      );
      await menu(t, 'm1');
      expect(menuEdit(), findsOne);
      final items = find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('message-menu-'),
      );
      final order = [
        for (final e
            in items.evaluate().toList()..sort(
              (a, b) => t
                  .getTopLeft(find.byWidget(a.widget))
                  .dy
                  .compareTo(t.getTopLeft(find.byWidget(b.widget)).dy),
            ))
          (e.widget.key! as ValueKey<String>).value,
      ];
      expect(order.sublist(order.length - 2), [
        'message-menu-edit',
        'message-menu-delete',
      ]);
      // In Delete's own section: nothing between them.
      expect(t.getRect(menuDelete()).top - t.getRect(menuEdit()).bottom, 0);
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();

      // Someone else's message, and your own past its window: Delete (for
      // you only), no Edit.
      for (final id in ['m2', 'm3']) {
        await menu(t, id);
        expect(menuDelete(), findsOne, reason: id);
        expect(menuEdit(), findsNothing, reason: id);
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
      }
      expect(sent(), isEmpty);
    });

    testWidgets('with the flag off the menu has no Edit', (t) async {
      await open(t, flag: false);
      await menu(t, 'm1');
      expect(menuCopyLink(), findsOne);
      expect(menuEdit(), findsNothing);
    });

    testWidgets('what the menu offers to edit, by row and by state', (t) async {
      await open(t);
      final context = t.element(find.byType(RaftChatView));
      String? offer(
        Map<String, dynamic> json, {
        bool active = true,
        bool threadPanel = false,
      }) => MessageMenuTargets.of(
        context,
        w,
        RaftMessage(json),
        threadPanel: threadPanel,
        parentTile: false,
        summary: null,
        active: active,
      ).edit;
      // The conversation's composer, where text that can't be saved goes.
      expect(offer(row('o', 1)), 'c1');
      expect(offer(row('o', 1, senderId: 'carol')), isNull);
      expect(offer(row('o', 1, left: const Duration(seconds: -1))), isNull);
      expect(offer({...row('s', 1), 'messageType': 'system'}), isNull);
      for (final kind in ['message-card', 'action-card']) {
        expect(
          offer({
            ...row('k', 1),
            'actionMetadata': {'kind': kind},
          }),
          isNull,
          reason: kind,
        );
      }
      expect(offer({...row('d', 1), 'delegatedByAgentId': 'a1'}), isNull);
      expect(
        offer({
          ...row('x', 1),
          'deletedAt': now.toUtc().toIso8601String(),
          'deletedBy': 'author',
        }),
        isNull,
      );
      // Edited to the limit (10 edits): the server would refuse the next.
      expect(offer({...row('l', 1), 'bodyRevision': '11'}), isNull);
      expect(offer({...row('l', 1), 'bodyRevision': '10'}), 'c1');
      expect(offer(row('o', 1), active: false), isNull);
      // A thread panel with no thread open has no composer to hand to.
      expect(offer(row('o', 1), threadPanel: true), isNull);

      // While m1 is edited its menu offers neither Edit nor Delete.
      await pickEdit(t, 'm1');
      final m1 = RaftMessage(w.messageDomain.ledger.message('c1', 'm1')!);
      final targets = MessageMenuTargets.of(
        context,
        w,
        m1,
        threadPanel: false,
        parentTile: false,
        summary: null,
        active: true,
      );
      expect(targets.edit, isNull);
      expect(targets.delete, isNull);

      w.client.restoredOffline = true;
      expect(offer(row('o', 1)), isNull);
    });
  });

  group('the box', () {
    testWidgets('opens on the visible text, focused, Save off until the '
        "server's copy arrives", (t) async {
      await open(t);
      final gate = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => gate.future;
      await pickEdit(t, 'm1', answered: false);
      expect(editor('m1'), findsOne);
      expect(boxText(t, 'm1'), 'Body m1');
      expect(boxFocused(t, 'm1'), isTrue);
      expect(saveButton(t, 'm1').tooltip, 'Save');
      expect(saveButton(t, 'm1').onPressed, isNull);
      expect(hintText(t, 'm1'), 'Esc to ￼ · Enter to ￼');
      // No hover toolbar over the box's corner, and the row doesn't fold.
      final row = t.widget<RaftMessageTile>(tile('m1'));
      expect(row.hoverToolbar, isNull);
      expect(row.collapseLongMessages, isFalse);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await answer(t);
      expect(sent(), ['GET /messages/m1/edit']);

      gate.complete(copy('Body m1', 1));
      await answer(t);
      expect(saveButton(t, 'm1').onPressed, isNotNull);
      expect(boxText(t, 'm1'), 'Body m1');
    });

    testWidgets("an untouched box takes the server's copy when it differs", (
      t,
    ) async {
      await open(t, serverCopy: 'Body m1, as the server has it');
      await pickEdit(t, 'm1');
      expect(boxText(t, 'm1'), 'Body m1, as the server has it');
      expect(conflict(), findsNothing);
      expect(saveButton(t, 'm1').onPressed, isNotNull);
    });

    testWidgets('Esc cancels: the text is back and nothing is saved', (
      t,
    ) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', 'Body m1 changed');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(editor('m1'), findsNothing);
      expect(find.text('Body m1'), findsOne);
      expect(find.text('Body m1 changed'), findsNothing);
      expect(sent(), ['GET /messages/m1/edit']);
    });

    testWidgets('Enter saves and closes; the row shows the new text, '
        '"(edited)"', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', 'Body m1 fixed');
      await enter(t);
      expect(sent(), ['GET /messages/m1/edit', 'PATCH /messages/m1']);
      final patch = patches().single;
      expect(patch['content'], 'Body m1 fixed');
      expect(patch['expectedRevision'], '1');
      expect(editor('m1'), findsNothing);
      expect(find.text('Body m1 fixed'), findsOne);
      expect(find.text('(edited)'), findsOne);
    });

    testWidgets('with Ctrl+Enter to send, Enter breaks the line and '
        'Ctrl+Enter saves; the line under the box says so, and the box '
        'has no "to send" hint of its own', (t) async {
      await open(t, sendKey: RaftComposerSendKey.modifiedEnter);
      await pickEdit(t, 'm1');
      expect(hintText(t, 'm1'), 'Esc to ￼ · Ctrl+Enter to ￼');
      await type(t, 'm1', 'Body m1 fixed');
      expect(
        find.descendant(
          of: editor('m1'),
          matching: find.textContaining('to send'),
        ),
        findsNothing,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await answer(t);
      expect(patches(), isEmpty);
      expect(boxText(t, 'm1'), 'Body m1 fixed\n');
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await answer(t);
      expect(patches().single['content'], 'Body m1 fixed');
      expect(editor('m1'), findsNothing);
    });

    testWidgets("the line's cancel and save work by mouse and leave the box "
        'focused', (t) async {
      await open(t);
      final gate = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => gate.future;
      await pickEdit(t, 'm1', answered: false);
      // Save is off until the server answers: its word does nothing, and
      // the box keeps the focus (and so Esc).
      await t.tap(saveLink('m1'), kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      expect(sent(), ['GET /messages/m1/edit']);
      expect(boxFocused(t, 'm1'), isTrue);
      // A click on the line's plain words keeps it too.
      await t.tapAt(
        t.getTopLeft(hint('m1')) + const Offset(4, 6),
        kind: PointerDeviceKind.mouse,
      );
      await t.pumpAndSettle();
      expect(boxFocused(t, 'm1'), isTrue);
      gate.complete(copy('Body m1', 1));
      await answer(t);

      await type(t, 'm1', 'Body m1 fixed');
      await t.tap(saveLink('m1'), kind: PointerDeviceKind.mouse);
      await answer(t);
      expect(patches().single['content'], 'Body m1 fixed');
      expect(editor('m1'), findsNothing);
      expect(find.text('Body m1 fixed'), findsOne);

      api.routes['GET /messages/m1/edit'] = (_) => copy('Body m1 fixed', 2);
      await pickEdit(t, 'm1', at: find.text('Body m1 fixed'));
      await t.tap(cancelLink('m1'), kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      expect(editor('m1'), findsNothing);
      expect(patches(), hasLength(1));
    });

    testWidgets('Esc with the mention list open closes the list first, then '
        'cancels', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', 'Body m1 @');
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await t.pump(const Duration(milliseconds: 20));
      }
      final suggestion = find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'composer-suggestion-',
            ),
      );
      expect(suggestion, findsWidgets);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(suggestion, findsNothing);
      expect(editor('m1'), findsOne);
      expect(boxText(t, 'm1'), 'Body m1 @');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(editor('m1'), findsNothing);
      expect(patches(), isEmpty);
    });

    testWidgets('on a touch screen wide enough for the desktop layout, a long '
        "press offers Edit and the box's button saves", (t) async {
      await open(t, size: foldable, platform: TargetPlatform.android);
      await pickEdit(t, 'm1');
      expect(editor('m1'), findsOne);
      await type(t, 'm1', 'Body m1 fixed');
      await t.tap(
        find.descendant(
          of: editor('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
      expect(patches().single['content'], 'Body m1 fixed');
      expect(editor('m1'), findsNothing);
    });
  });

  group('another device', () {
    testWidgets("its edit shows the conflict and leaves the box as typed; "
        'See current version takes its text', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', 'Mine');
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      expect(conflict(), findsOne);
      expect(
        find.text('This message was just edited on another device.'),
        findsOne,
      );
      expect(boxText(t, 'm1'), 'Mine', reason: 'the event does not reset it');
      expect(saveButton(t, 'm1').onPressed, isNull);
      // Under the box and its line (InlineMessageEditor.tsx).
      expect(
        t.getRect(conflict()).top,
        greaterThanOrEqualTo(t.getRect(hint('m1')).bottom),
      );
      await t.tap(showCurrent());
      await t.pumpAndSettle();
      expect(boxText(t, 'm1'), 'Theirs');
      expect(conflict(), findsNothing);
      expect(saveButton(t, 'm1').onPressed, isNotNull);
      expect(boxFocused(t, 'm1'), isTrue);
      expect(patches(), isEmpty);
    });

    testWidgets("Overwrite with mine saves the box's text at the other "
        "device's revision", (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', 'Mine');
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      api.routes['PATCH /messages/m1'] = (_) => saved('m1', 3);
      await t.tap(overwrite());
      await answer(t);
      final patch = patches().single;
      expect(patch['content'], 'Mine');
      expect(patch['expectedRevision'], '2');
      expect(editor('m1'), findsNothing);
      // The save lands off the fake clock (runAsync), so the timeline's sync
      // runs on the next frame and the changed row's text the frame after.
      await wait(t, const Duration(milliseconds: 100));
      await t.pumpAndSettle();
      expect(find.text('Mine'), findsOne);
    });

    testWidgets('an edit heard while the box opens shows the conflict as '
        'soon as the server answers, before any typing', (t) async {
      await open(t);
      final gate = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => gate.future;
      await pickEdit(t, 'm1', answered: false);
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      expect(conflict(), findsNothing);
      gate.complete(copy('Body m1', 1));
      await answer(t);
      expect(conflict(), findsOne);
      expect(boxText(t, 'm1'), 'Body m1');
      expect(saveButton(t, 'm1').onPressed, isNull);
    });

    testWidgets('Overwrite with mine refused as too fast says so in a toast '
        "and keeps the box; with no wait named, Web's 60 seconds", (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', 'Mine');
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      api.routes['PATCH /messages/m1'] = (_) => refused(429, 'rate_limited');
      await t.tap(overwrite());
      await answer(t);
      expect(
        toasts.title,
        "You're editing too fast. Save again in 60 seconds.",
      );
      expect(toasts.tone, RaftToastRecipeTone.warning);
      expect(editor('m1'), findsOne);
      expect(boxText(t, 'm1'), 'Mine');
      expect(conflict(), findsNothing);
      await wait(t, const Duration(seconds: 10));
      expect(toasts.title, isNull);
    });
  });

  group('refusals', () {
    testWidgets('a refused save keeps the box with the reason above it until '
        'the next save starts: a failure, then too fast', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      api.routes['PATCH /messages/m1'] = (_) => refused(500, 'internal');
      await type(t, 'm1', 'Body m1 fixed');
      await enter(t);
      const failed = "Couldn't save your edit. Try again.";
      expect(editor('m1'), findsOne);
      expect(boxText(t, 'm1'), 'Body m1 fixed');
      expect(find.text(failed), findsOne);
      // Web MessageInput's error banner: above the box.
      expect(
        t.getRect(find.text(failed)).bottom,
        lessThanOrEqualTo(t.getRect(box('m1')).top),
      );

      api.routes['PATCH /messages/m1'] = (_) => (
        429,
        {'code': 'rate_limited', 'error': 'Too many edits.'},
        {'retry-after': '7'},
      );
      await enter(t);
      const tooFast = "You're editing too fast. Save again in 7 seconds.";
      expect(find.text(failed), findsNothing);
      expect(find.text(tooFast), findsOne);
      expect(sent().where((s) => s.startsWith('PATCH')), hasLength(2));

      final gate = Completer<Object?>();
      api.routes['PATCH /messages/m1'] = (_) => gate.future;
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(find.text(tooFast), findsNothing);
      gate.complete(saved('m1', 2));
      await answer(t);
      expect(editor('m1'), findsNothing);
      expect(find.text('Body m1 fixed'), findsOne);

      // Opened again, nothing of it is left.
      api.routes['GET /messages/m1/edit'] = (_) => copy('Body m1 fixed', 2);
      await pickEdit(t, 'm1', at: find.text('Body m1 fixed'));
      expect(find.text(tooFast), findsNothing);
      expect(find.text(failed), findsNothing);
    });

    testWidgets("read-only: the toast copies the changed text, goes once "
        "it's used, and doesn't come back when editing again", (t) async {
      await open(t);
      mockClipboard(t);
      await pickEdit(t, 'm1');
      api.routes['PATCH /messages/m1'] = (_) =>
          refused(403, 'channel_read_only');
      await type(t, 'm1', 'Body m1 fixed');
      await enter(t);
      expect(editor('m1'), findsNothing);
      expect(find.text('Body m1'), findsOne);
      expect(
        toasts.title,
        "You can't post here now, so your edit wasn't saved.",
      );
      expect(toasts.tone, RaftToastRecipeTone.warning);
      expect(toasts.actionLabel, 'Copy edited text');
      await t.tap(find.text('Copy edited text'));
      await t.pumpAndSettle();
      expect(copied, 'Body m1 fixed');
      expect(toasts.title, isNull);

      api.routes['PATCH /messages/m1'] = (_) => saved('m1', 2);
      await pickEdit(t, 'm1');
      expect(editor('m1'), findsOne);
      expect(toasts.title, isNull);
      await wait(t, const Duration(seconds: 10));
      expect(find.text('Copy edited text'), findsNothing);
    });

    for (final (label, status, code, title, tone) in [
      (
        'read-only, the box untouched',
        403,
        'channel_read_only',
        "You can't post here now.",
        RaftToastRecipeTone.warning,
      ),
      (
        'not editable',
        409,
        'edit_unavailable',
        "This message can't be edited",
        RaftToastRecipeTone.warning,
      ),
      (
        'failing',
        500,
        'internal',
        "Couldn't start editing. Try again.",
        RaftToastRecipeTone.error,
      ),
    ]) {
      testWidgets('opening refused ($label) closes the box with a toast that '
          'then goes away', (t) async {
        await open(t);
        api.routes['GET /messages/m1/edit'] = (_) => refused(status, code);
        await pickEdit(t, 'm1');
        expect(editor('m1'), findsNothing);
        expect(find.text('Body m1'), findsOne);
        expect(toasts.title, title);
        expect(toasts.tone, tone);
        expect(toasts.actionLabel, isNull);
        await wait(t, const Duration(seconds: 12));
        expect(toasts.title, isNull);
      });
    }
  });

  group('the row', () {
    testWidgets('in the box a right-click, a double-click and a drag only '
        "edit the text, and the line's words open nothing", (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      final text = t.getTopLeft(box('m1')) + const Offset(6, 8);
      final words = t.getTopLeft(hint('m1')) + const Offset(4, 6);
      for (final at in [text, words]) {
        await t.tapAt(
          at,
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await t.pumpAndSettle();
        expect(menuCopyLink(), findsNothing);
        await t.tapAt(text, kind: PointerDeviceKind.mouse);
        await t.pumpAndSettle();
      }
      await t.tapAt(text, kind: PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 60));
      await t.tapAt(text, kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      final gesture = await t.startGesture(
        t.getTopLeft(box('m1')) + const Offset(2, 8),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(40, 0));
      await t.pump();
      await gesture.moveBy(const Offset(40, 0));
      await gesture.up();
      await t.pumpAndSettle();
      final selection = t.widget<EditableText>(box('m1')).controller.selection;
      expect(selection.isCollapsed, isFalse);
      expect(menuCopyLink(), findsNothing);
      expect(w.messageDomain.state.threadParent, isNull);
      expect(editor('m1'), findsOne);
      expect(boxFocused(t, 'm1'), isTrue);
    });

    testWidgets('by touch, a tap, a double tap and a long press on the box '
        "or its line open neither the thread, the reactions nor the menu", (
      t,
    ) async {
      await open(t, size: foldable, platform: TargetPlatform.android);
      await pickEdit(t, 'm1');
      final words = t.getTopLeft(hint('m1')) + const Offset(4, 6);
      await t.tapAt(words);
      await t.pump(const Duration(milliseconds: 400));
      await answer(t);
      expect(w.messageDomain.state.threadParent, isNull);
      await t.tapAt(words);
      await t.pump(const Duration(milliseconds: 80));
      await t.tapAt(words);
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(RaftQuickReactionPicker), findsNothing);
      for (final at in [t.getCenter(box('m1')), words]) {
        await t.longPressAt(at);
        await t.pumpAndSettle();
        expect(menuCopyLink(), findsNothing);
      }
      expect(w.messageDomain.state.threadParent, isNull);
      expect(editor('m1'), findsOne);
    });

    testWidgets('the edit belongs to the row it was started from: a '
        "thread's parent in its panel, not its row in the channel", (t) async {
      await open(t, thread: true);
      final panel = chatView(thread: true), channel = chatView(thread: false);
      Finder inPanel(Finder f) => find.descendant(of: panel, matching: f);
      Finder inChannel(Finder f) => find.descendant(of: channel, matching: f);
      await pickEdit(t, 'm1', at: inPanel(find.text('Body m1')));
      expect(inPanel(editor('m1')), findsOne);
      expect(inChannel(editor('m1')), findsNothing);
      expect(inChannel(find.text('Body m1')), findsOne);
      await type(t, 'm1', 'Body m1 fixed');
      await enter(t);
      expect(editor('m1'), findsNothing);
      expect(inPanel(find.text('Body m1 fixed')), findsOne);
      expect(inChannel(find.text('Body m1 fixed')), findsOne);

      // And from the channel's row, the box is there, not in the panel.
      api.routes['GET /messages/m1/edit'] = (_) => copy('Body m1 fixed', 2);
      await pickEdit(t, 'm1', at: inChannel(find.text('Body m1 fixed')));
      expect(inChannel(editor('m1')), findsOne);
      expect(inPanel(editor('m1')), findsNothing);
      expect(inPanel(find.text('Body m1 fixed')), findsOne);
    });

    testWidgets("a forward's note is the text edited; its card stays under "
        'the box and a save leaves it as it was', (t) async {
      final metadata = {
        'kind': 'forwarded-bundle',
        'version': 1,
        'forwardedItems': [
          {
            'index': 0,
            'sourceServerId': 's1',
            'provenanceState': 'available',
            'contentSnapshot': 'Forwarded snapshot',
          },
        ],
      };
      await open(
        t,
        extra: () => [
          {...row('m4', 4, content: 'My note'), 'actionMetadata': metadata},
        ],
      );
      api.routes['GET /messages/m4/edit'] = (_) => copy('My note', 1);
      api.routes['PATCH /messages/m4'] = (_) => saved('m4', 2);
      await pickEdit(t, 'm4', at: find.text('My note'));
      expect(boxText(t, 'm4'), 'My note');
      final card = find.byKey(const ValueKey('forwarded-m4'));
      expect(card, findsOne);
      expect(
        t.getRect(card).top,
        greaterThanOrEqualTo(t.getRect(box('m4')).bottom),
      );
      await type(t, 'm4', 'New note');
      await enter(t);
      expect(patches().single.keys.toSet(), {
        'content',
        'expectedRevision',
        'requestId',
      });
      expect(editor('m4'), findsNothing);
      expect(find.text('New note'), findsOne);
      expect(card, findsOne);
      expect(find.textContaining('Forwarded snapshot'), findsWidgets);
      expect(
        w.messageDomain.ledger.message('c1', 'm4')!['actionMetadata'],
        metadata,
      );
    });

    testWidgets("quotes whose words the server's copy leaves out keep them "
        'in the box, and a save sends them', (t) async {
      const shown = '> Hello there\n> msg=abcdef12\n\nMy reply';
      await open(
        t,
        m1: shown,
        serverCopy:
            '> (quoted message unavailable)\n> msg=abcdef12\n\nMy reply',
      );
      await pickEdit(
        t,
        'm1',
        at: find.textContaining('My reply', findRichText: true).first,
      );
      expect(boxText(t, 'm1'), shown);
      expect(conflict(), findsNothing);
      expect(saveButton(t, 'm1').onPressed, isNotNull);
      await type(t, 'm1', '> Hello there\n> msg=abcdef12\n\nMy edit');
      await enter(t);
      final patch = patches().single;
      expect(patch['content'], '> Hello there\n> msg=abcdef12\n\nMy edit');
      expect(patch['expectedRevision'], '1');
      expect(editor('m1'), findsNothing);
    });

    testWidgets('rows already drawn do not change, frame by frame, while '
        'the edit begins', (t) async {
      await open(
        t,
        extra: () => [row('m3', 3, senderId: 'carol', senderName: 'Carol')],
      );
      final gate = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => gate.future;
      final before = {
        for (final id in ['m2', 'm3']) id: t.getRect(tile(id)),
      };
      await pickEdit(t, 'm1', answered: false);
      expect(editor('m1'), findsOne);
      final widgets = {
        for (final id in ['m2', 'm3']) id: t.widget(tile(id)),
      };
      final rects = {
        for (final id in ['m1', 'm2', 'm3']) id: t.getRect(tile(id)),
      };
      // The box grows its own row only: the newest rows keep their place.
      expect(rects['m2'], before['m2']);
      expect(rects['m3'], before['m3']);
      gate.complete(copy('Body m1', 1));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await t.pump(const Duration(milliseconds: 16));
        for (final id in ['m2', 'm3']) {
          expect(
            identical(t.widget(tile(id)), widgets[id]),
            isTrue,
            reason: id,
          );
        }
        for (final id in ['m1', 'm2', 'm3']) {
          expect(t.getRect(tile(id)), rects[id], reason: '$id frame $i');
        }
      }
      expect(saveButton(t, 'm1').onPressed, isNotNull);
    });
  });

  group('Martin R1 on #970', () {
    testWidgets('the line\'s save, like the save button, sends nothing for '
        'an empty box (Web requestSubmit)', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await type(t, 'm1', '   ');
      expect(saveButton(t, 'm1').onPressed, isNull);
      await t.tap(saveLink('m1'), kind: PointerDeviceKind.mouse);
      await answer(t);
      expect(patches(), isEmpty);
      expect(editor('m1'), findsOneWidget);
      expect(find.text("Couldn't save your edit. Try again."), findsNothing);
    });

    testWidgets('Save by button or line takes a word still composing; Enter '
        'leaves it to the input method', (t) async {
      for (final byLine in [false, true]) {
        await open(t);
        await pickEdit(t, 'm1');
        t.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: 'On it, thanks',
            selection: TextSelection.collapsed(offset: 13),
            composing: TextRange(start: 7, end: 13),
          ),
        );
        await t.pump();
        await enter(t);
        expect(patches(), isEmpty);
        expect(saveButton(t, 'm1').onPressed, isNotNull);
        await t.tap(
          byLine
              ? saveLink('m1')
              : find.descendant(
                  of: editor('m1'),
                  matching: find.byKey(const ValueKey('composer-submit')),
                ),
          kind: PointerDeviceKind.mouse,
        );
        await answer(t);
        expect(patches().single['content'], 'On it, thanks');
        expect(editor('m1'), findsNothing);
      }
    });

    testWidgets('a row being edited shows no Reply in thread button and '
        'offers no row actions to assistive tech', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      expect(editor('m1'), findsOneWidget);
      expect(find.text('Reply in thread'), findsNothing);
      final tileWidget = t.widget<RaftMessageTile>(tile('m1'));
      expect(tileWidget.onThread, isNull);
      expect(tileWidget.semanticsActions, isEmpty);
    });

    testWidgets('a refused mouse save, and an Overwrite refused as too fast, '
        'give the focus back to the box so Esc still cancels', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      api.routes['PATCH /messages/m1'] = (_) => (500, {'code': 'internal'});
      await type(t, 'm1', 'Body m1 fixed');
      await t.tap(
        find.descendant(
          of: editor('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
        kind: PointerDeviceKind.mouse,
      );
      await answer(t);
      expect(find.text("Couldn't save your edit. Try again."), findsOneWidget);
      expect(boxFocused(t, 'm1'), isTrue);

      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      api.routes['PATCH /messages/m1'] = (_) => (429, {'code': 'rate_limited'});
      await t.tap(overwrite(), kind: PointerDeviceKind.mouse);
      await answer(t);
      expect(
        toasts.title,
        "You're editing too fast. Save again in 60 seconds.",
      );
      expect(boxFocused(t, 'm1'), isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(editor('m1'), findsNothing);
      await wait(t, const Duration(seconds: 12));
    });

    testWidgets('a save\'s refusal goes when See current version gives the '
        'box new text, and when Overwrite starts', (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      api.routes['PATCH /messages/m1'] = (_) => (500, {'code': 'internal'});
      await type(t, 'm1', 'Mine');
      await enter(t);
      expect(find.text("Couldn't save your edit. Try again."), findsOneWidget);
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      await t.tap(showCurrent());
      await t.pumpAndSettle();
      expect(boxText(t, 'm1'), 'Theirs');
      expect(find.text("Couldn't save your edit. Try again."), findsNothing);

      await type(t, 'm1', 'Mine 2');
      await enter(t);
      expect(find.text("Couldn't save your edit. Try again."), findsOneWidget);
      editedElsewhere('Theirs 2', 3);
      await t.pumpAndSettle();
      api.routes['PATCH /messages/m1'] = (_) => (429, {'code': 'rate_limited'});
      await t.tap(overwrite());
      await answer(t);
      expect(
        toasts.title,
        "You're editing too fast. Save again in 60 seconds.",
      );
      expect(find.text("Couldn't save your edit. Try again."), findsNothing);
      await wait(t, const Duration(seconds: 12));
    });

    testWidgets('the line\'s links take their variant\'s disabled and hover '
        'colours', (t) async {
      await open(t);
      final gate = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => gate.future;
      await pickEdit(t, 'm1', answered: false);
      final tokens = RaftTokens.of(t.element(saveLink('m1')));
      Color? colorOf(Finder link) => t
          .widget<Text>(find.descendant(of: link, matching: find.byType(Text)))
          .style
          ?.color;
      expect(t.widget<RaftTextLink>(saveLink('m1')).onPressed, isNull);
      expect(colorOf(saveLink('m1')), tokens.ui.foregroundDisabled);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(t.getCenter(cancelLink('m1')));
      await t.pumpAndSettle();
      expect(colorOf(cancelLink('m1')), tokens.ui.foreground);
      gate.complete(copy('Body m1', 1));
      await answer(t);
    });
  });

  testWidgets('in Chinese the box, its line and the conflict read as Web '
      'zh-cn', (t) async {
    await open(t, locale: const Locale('zh', 'CN'));
    await menu(t, 'm1');
    expect(find.text('编辑'), findsOne);
    await t.tap(menuEdit());
    await t.pumpAndSettle();
    await answer(t);
    expect(hintText(t, 'm1'), 'Esc ￼ · Enter ￼');
    expect(t.widget<RaftTextLink>(cancelLink('m1')).label, '取消');
    expect(t.widget<RaftTextLink>(saveLink('m1')).label, '保存');
    await type(t, 'm1', '');
    expect(find.text('编辑消息'), findsOne);
    await type(t, 'm1', 'Mine');
    editedElsewhere('Theirs', 2);
    await t.pumpAndSettle();
    expect(find.text('这条消息刚在别的设备上改过。'), findsOne);
    expect(find.text('看看现在的版本'), findsOne);
    expect(find.text('用我的覆盖'), findsOne);
  });

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('screens ($theme): the box, the conflict, too fast, the '
        'read-only toast', (t) async {
      await open(t, dark: dark);
      await pickEdit(t, 'm1');
      expect(editor('m1'), findsOne);
      await shot(t, '$theme-editor-open');

      await type(t, 'm1', 'Body m1, mine');
      editedElsewhere('Body m1, theirs', 2);
      await t.pumpAndSettle();
      expect(conflict(), findsOne);
      await shot(t, '$theme-conflict');

      await t.tap(showCurrent());
      await t.pumpAndSettle();
      await type(t, 'm1', 'Body m1, mine again');
      api.routes['PATCH /messages/m1'] = (_) => (
        429,
        {'code': 'rate_limited', 'error': 'Too many edits.'},
        {'retry-after': '7'},
      );
      await enter(t);
      expect(
        find.text("You're editing too fast. Save again in 7 seconds."),
        findsOne,
      );
      await shot(t, '$theme-rate-limited');

      api.routes['PATCH /messages/m1'] = (_) =>
          refused(403, 'channel_read_only');
      await enter(t);
      expect(toasts.actionLabel, 'Copy edited text');
      await shot(t, '$theme-read-only-toast');
      await wait(t, const Duration(seconds: 10));
    });
  }
}
