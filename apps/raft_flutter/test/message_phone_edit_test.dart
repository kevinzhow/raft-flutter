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
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'parity/parity_harness.dart' show loadParityFonts;
import 'support/app_services_fixture.dart';
import 'support/close_support.dart' show frames, systemBack;
import 'workspace_source_location_contract_test.dart' show pageFixture;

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

/// Editing your own message on a phone (#proj-chat:#55, design 2b): the
/// box takes the conversation composer's place, with Web
/// ConversationMessageInput.tsx's "Editing" bar, while the composer stays
/// mounted and hidden; MessageInput.tsx's hand-off of text that can't be
/// saved. The box itself is MessageInlineEditor (message_inline_editor_test)
/// and the edit underneath MessageEditSession.
void main() {
  const phone = Size(390, 844), desktop = Size(1200, 900);
  late DateTime now;
  late _Client client;
  late MessageAdapter api;
  late WorkspaceController w;
  late RaftToastController toasts;
  final capture = GlobalKey();
  final shots = Platform.environment['RAFT_PR7_SHOTS'];

  /// A chat message sent by [senderId] 30 s ago, its window ending [left]
  /// from now (the server's 2 minutes).
  Map<String, dynamic> row(
    String id,
    int seq, {
    String senderId = 'alice',
    String senderName = 'Alice',
    Duration left = const Duration(seconds: 90),
    String? content,
    String channelId = 'c1',
  }) {
    final until = now.add(left);
    return {
      'id': id,
      'channelId': channelId,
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

  Map<String, dynamic> copy(String content, int revision) => {
    'content': content,
    'bodyRevision': '$revision',
    'mutableUntil': now
        .add(const Duration(seconds: 90))
        .toUtc()
        .toIso8601String(),
  };

  Map<String, dynamic> saved(String id, int revision) => {
    'messageId': id,
    'bodyRevision': '$revision',
    'editedAt': now.toUtc().toIso8601String(),
    'readBefore': {'agents': 0},
    'mutationWindowMs': 120000,
  };

  (int, Object?) refused(int status, String code) =>
      (status, {'code': code, 'error': code, 'mutationWindowMs': 120000});

  /// The messages `POST /v2/messages` was asked to send.
  final posted = <Map<String, dynamic>>[];

  void routes() {
    posted.clear();
    api.routes['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
      ],
    };
    api.routes['GET /messages/m1/edit'] = (_) => copy('Body m1', 1);
    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 2);
    api.routes['POST /v2/messages'] = (o) {
      final body = Map<String, dynamic>.from(o.data as Map);
      posted.add(body);
      return {
        'message': {
          ...row('sent${posted.length}', 10 + posted.length),
          'channelId': body['channelId'] ?? 'c1',
          'content': body['content'],
        },
      };
    };
  }

  /// Alice's own m1 and Carol's m2 in the presented channel at [size], with
  /// message_edit_delete_v0 on and a finger to drive it. [draft] is in the
  /// channel's composer and [file] is a file attached to it. [thread]: m1 is
  /// open as a thread, whose page is shown instead.
  Future<void> open(
    WidgetTester t, {
    Size size = phone,
    List<Map<String, dynamic>> Function()? extra,
    String? draft,
    String? file,
    bool thread = false,
    Locale? locale,
    bool dark = false,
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
    routes();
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
    final rows = [
      row('m1', 1),
      row('m2', 2, senderId: 'carol', senderName: 'Carol'),
      ...?extra?.call(),
    ];
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      ...rows,
      if (thread)
        row('r1', 1, senderId: 'carol', senderName: 'Carol', channelId: 't1')
          ..['threadId'] = 'm1',
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {for (final r in rows) r['id']};
    if (thread) {
      w.messageDomain.visibleIds['t1'] = {'r1'};
      w.messageDomain.state.threadParent = RaftMessage(rows.first);
      w.threadChannelId = 't1';
    }
    if (draft != null) w.composer.drafts['c1'] = draft;
    if (file != null) {
      w.composer.uploads.byScope['c1'] = [
        UploadDraft(file, Uint8List.fromList([1, 2, 3]), key: 1)
          ..id = 'att-1'
          ..progress = 1,
      ];
    }
    toasts = RaftToastController();
    addTearDown(toasts.dispose);
    if (shots != null) await t.runAsync(loadParityFonts);
    final wide = size.width >= 768;
    await t.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          theme: raftTheme(dark: dark).copyWith(
            platform: wide ? TargetPlatform.linux : TargetPlatform.android,
          ),
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: RaftToastHost(
            controller: toasts,
            child: Scaffold(
              // A phone shows a thread as its own page.
              body: RaftChatView(controller: w, thread: thread),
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

  /// A long press on [id]'s row beside its text, as a finger opens the menu.
  Future<void> menu(WidgetTester t, String id, {Finder? at}) async {
    final body = at ?? find.text('Body $id');
    final rect = t.getRect(
      find.ancestor(of: body, matching: find.byType(RaftMessageRow)).first,
    );
    await t.longPressAt(Offset(rect.right - 4, rect.center.dy));
    await t.pumpAndSettle();
  }

  Finder menuEdit() => find.byKey(const ValueKey('message-menu-edit'));
  Finder menuDelete() => find.byKey(const ValueKey('message-menu-delete'));
  Finder phoneBox(String id) =>
      find.byKey(ValueKey('message-edit-composer-$id'));
  Finder inlineBox(String id) =>
      find.byKey(ValueKey('message-edit-inline-$id'));
  Finder box(String id, {bool inline = false}) => find.descendant(
    of: inline ? inlineBox(id) : phoneBox(id),
    matching: find.byType(EditableText),
  );
  Finder bar() => find.byKey(const ValueKey('message-edit-bar'));
  Finder cancel() => find.byKey(const ValueKey('message-edit-cancel'));
  Finder tile(String id) => find.byKey(ValueKey('message-$id'));

  /// The conversation's own composer, hidden or not.
  Finder composer(String scope) =>
      find.byKey(ValueKey('compose-$scope'), skipOffstage: false);
  Finder composerField(String scope) => find.descendant(
    of: composer(scope),
    matching: find.byType(EditableText, skipOffstage: false),
    skipOffstage: false,
  );
  EditableTextState composerState(WidgetTester t, String scope) =>
      t.state<EditableTextState>(composerField(scope));

  /// Shown: found where a person can see it, not only mounted.
  bool shown(Finder f) {
    final all = f.evaluate().toSet();
    return find.byElementPredicate(all.contains).evaluate().isNotEmpty;
  }

  String boxText(WidgetTester t, String id, {bool inline = false}) =>
      t.widget<EditableText>(box(id, inline: inline)).controller.text;
  bool boxFocused(WidgetTester t, String id) =>
      t.widget<EditableText>(box(id)).focusNode.hasFocus;
  RaftComposerAction submit(WidgetTester t, Finder within) =>
      t.widget<RaftComposerAction>(
        find.descendant(
          of: within,
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );

  Future<void> pickEdit(WidgetTester t, String id, {Finder? at}) async {
    await menu(t, id, at: at);
    await t.tap(menuEdit());
    await t.pumpAndSettle();
    await answer(t);
  }

  List<String> sent() => [
    for (final call in api.calls)
      if (call.path.startsWith('/messages/')) '${call.method} ${call.path}',
  ];

  void editedElsewhere(String content, int revision) {
    client.live.add(
      RaftEvent('message:updated', {
        ...row('m1', 1),
        'content': content,
        'bodyRevision': '$revision',
        'editedAt': now.toUtc().toIso8601String(),
      }),
    );
  }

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

  const expired =
      "Sent more than 2 minutes ago, so it can't be edited. Your edited text "
      'is in the box, to send as a new message.';
  const limit =
      "This message has been edited 10 times and can't be edited again. "
      'Your edited text is in the box, to send as a new message.';

  group('the phone menu', () {
    testWidgets('Edit sits directly above Delete on your own message in its '
        'window, and nowhere else', (t) async {
      await open(
        t,
        extra: () => [row('m3', 3, left: const Duration(seconds: -1))],
      );
      await menu(t, 'm1');
      expect(menuEdit(), findsOne);
      expect(menuDelete(), findsOne);
      expect(
        t.getRect(menuEdit()).bottom,
        lessThanOrEqualTo(t.getRect(menuDelete()).top + 1),
      );
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      // Someone else's message: Delete for me only, so no Edit.
      await menu(t, 'm2');
      expect(menuDelete(), findsOne);
      expect(menuEdit(), findsNothing);
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      // Past its window: no Delete for everyone, so no Edit.
      await menu(t, 'm3');
      expect(menuEdit(), findsNothing);
    });
  });

  group('the box in place of the composer', () {
    testWidgets('Edit puts the box and its Editing bar in place of the '
        'composer, which stays mounted with its draft and file; the row is '
        'tinted', (t) async {
      await open(t, draft: 'Half-written reply', file: 'plan.txt');
      expect(shown(find.text('Half-written reply')), isTrue);
      expect(shown(find.text('plan.txt')), isTrue);
      final editor = composerState(t, 'c1');
      expect(t.widget<RaftMessageTile>(tile('m1')).highlighted, isFalse);

      await pickEdit(t, 'm1');
      expect(phoneBox('m1'), findsOne);
      expect(inlineBox('m1'), findsNothing);
      expect(boxText(t, 'm1'), 'Body m1');
      expect(boxFocused(t, 'm1'), isTrue);
      expect(t.testTextInput.isVisible, isTrue);
      expect(submit(t, phoneBox('m1')).tooltip, 'Save');
      // The bar: "Editing", the text as it was, and ×.
      expect(bar(), findsOne);
      expect(
        find.descendant(of: bar(), matching: find.text('Editing')),
        findsOne,
      );
      expect(
        find.descendant(of: bar(), matching: find.text('Body m1')),
        findsOne,
      );
      expect(t.widget<RaftComposerAction>(cancel()).tooltip, 'Cancel edit');
      expect(
        t.getRect(bar()).bottom,
        lessThanOrEqualTo(t.getRect(box('m1')).top),
      );
      // The desktop's line under the box is not here.
      expect(find.byKey(const ValueKey('message-edit-hint-m1')), findsNothing);
      // The composer is hidden, not gone: the same editor, its draft, its
      // file.
      expect(shown(find.text('Half-written reply')), isFalse);
      expect(shown(find.text('plan.txt')), isFalse);
      expect(identical(composerState(t, 'c1'), editor), isTrue);
      expect(editor.widget.controller.text, 'Half-written reply');
      // Only the edited row is tinted (Web: the info-soft row fill).
      expect(t.widget<RaftMessageTile>(tile('m1')).highlighted, isTrue);
      expect(t.widget<RaftMessageTile>(tile('m2')).highlighted, isFalse);
      // The row's own text stays as it was: the box is below.
      expect(
        find.descendant(of: tile('m1'), matching: find.text('Body m1')),
        findsOne,
      );
    });

    testWidgets('× drops the edit and brings the composer back as it was: '
        'the same editor, its draft and file; the keyboard goes', (t) async {
      await open(t, file: 'plan.txt');
      // Typed into the composer first, so it held the keyboard before.
      await t.enterText(composerField('c1'), 'Half-written reply');
      await t.pump();
      final editor = composerState(t, 'c1');
      expect(editor.widget.focusNode.hasFocus, isTrue);
      await pickEdit(t, 'm1');
      expect(editor.widget.focusNode.hasFocus, isFalse);
      await t.enterText(box('m1'), 'Body m1 half edited');
      await t.pump();
      await t.tap(cancel());
      await t.pumpAndSettle();
      expect(phoneBox('m1'), findsNothing);
      expect(bar(), findsNothing);
      expect(shown(find.text('Half-written reply')), isTrue);
      expect(shown(find.text('plan.txt')), isTrue);
      expect(identical(composerState(t, 'c1'), editor), isTrue);
      expect(w.drafts['c1'], 'Half-written reply');
      expect(w.uploads().single.filename, 'plan.txt');
      expect(sent(), ['GET /messages/m1/edit']);
      expect(find.text('Body m1 half edited'), findsNothing);
      expect(t.widget<RaftMessageTile>(tile('m1')).highlighted, isFalse);
      expect(t.testTextInput.isVisible, isFalse);
      expect(editor.widget.focusNode.hasFocus, isFalse);
    });

    testWidgets('Esc on a keyboard cancels too', (t) async {
      await open(t, draft: 'Half-written reply');
      await pickEdit(t, 'm1');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(phoneBox('m1'), findsNothing);
      expect(shown(find.text('Half-written reply')), isTrue);
      expect(sent(), ['GET /messages/m1/edit']);
    });

    testWidgets('Save saves and the composer comes back with its draft', (
      t,
    ) async {
      await open(t, draft: 'Half-written reply');
      await pickEdit(t, 'm1');
      await t.enterText(box('m1'), 'Body m1 fixed');
      await t.pump();
      await t.tap(
        find.descendant(
          of: phoneBox('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
      expect(sent(), ['GET /messages/m1/edit', 'PATCH /messages/m1']);
      expect(phoneBox('m1'), findsNothing);
      expect(
        find.descendant(of: tile('m1'), matching: find.text('Body m1 fixed')),
        findsOne,
      );
      expect(shown(find.text('Half-written reply')), isTrue);
      expect(t.widget<RaftMessageTile>(tile('m1')).highlighted, isFalse);
    });

    testWidgets('a conflict and a refused save show above the bar, as Web '
        "puts them above the phone's box", (t) async {
      await open(t);
      await pickEdit(t, 'm1');
      await t.enterText(box('m1'), 'Mine');
      await t.pump();
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      final conflict = find.byKey(const ValueKey('message-edit-conflict'));
      expect(conflict, findsOne);
      expect(
        t.getRect(conflict).bottom,
        lessThanOrEqualTo(t.getRect(bar()).top),
      );
      await t.tap(find.byKey(const ValueKey('message-edit-show-current')));
      await t.pumpAndSettle();
      expect(conflict, findsNothing);
      expect(boxText(t, 'm1'), 'Theirs');

      api.routes['PATCH /messages/m1'] = (_) => refused(500, 'internal');
      await t.enterText(box('m1'), 'Theirs, fixed');
      await t.pump();
      await t.tap(
        find.descendant(
          of: phoneBox('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
      const failed = "Couldn't save your edit. Try again.";
      expect(find.text(failed), findsOne);
      expect(
        t.getRect(find.text(failed)).bottom,
        lessThanOrEqualTo(t.getRect(bar()).top),
      );
      expect(boxText(t, 'm1'), 'Theirs, fixed');
    });

    testWidgets('rows already drawn keep their frames as the box opens; only '
        'the edited row changes', (t) async {
      await open(
        t,
        extra: () => [row('m3', 3, senderId: 'carol', senderName: 'Carol')],
      );
      final gate = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => gate.future;
      await menu(t, 'm1');
      await t.tap(menuEdit());
      await t.pumpAndSettle();
      expect(phoneBox('m1'), findsOne);
      final widgets = {
        for (final id in ['m2', 'm3']) id: t.widget(tile(id)),
      };
      final rects = {
        for (final id in ['m1', 'm2', 'm3']) id: t.getRect(tile(id)),
      };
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
      expect(submit(t, phoneBox('m1')).onPressed, isNotNull);
    });
  });

  group('text that cannot be saved', () {
    Future<void> refusedSave(WidgetTester t, String code) async {
      api.routes['PATCH /messages/m1'] = (_) => refused(409, code);
      await pickEdit(t, 'm1');
      await t.enterText(box('m1'), 'Body m1 fixed');
      await t.pump();
      await t.tap(
        find.descendant(
          of: phoneBox('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
    }

    testWidgets('goes before the draft with the notice above the composer, '
        'which takes the caret at its end; sending it ends the notice, also '
        'when the conversation is opened again', (t) async {
      await open(t, draft: 'Half-written reply');
      expect(find.text(expired), findsNothing);
      // The caret was left inside the draft.
      await t.tap(composerField('c1'));
      await t.pump();
      composerState(t, 'c1').widget.controller.selection =
          const TextSelection.collapsed(offset: 4);
      await t.pump();
      await refusedSave(t, 'message_mutation_window_expired');
      expect(phoneBox('m1'), findsNothing);
      const merged = 'Body m1 fixed\n\nHalf-written reply';
      expect(w.drafts['c1'], merged);
      final editor = composerState(t, 'c1');
      expect(editor.widget.controller.text, merged);
      expect(shown(find.text(expired)), isTrue);
      expect(
        t.getRect(find.text(expired)).bottom,
        lessThanOrEqualTo(t.getRect(composerField('c1')).top),
      );
      // Web MessageInput takeHandoff: focus, the caret after the text.
      expect(editor.widget.focusNode.hasFocus, isTrue);
      expect(
        editor.widget.controller.selection,
        const TextSelection.collapsed(offset: merged.length),
      );
      expect(t.testTextInput.isVisible, isTrue);
      expect(find.text('Body m1'), findsOne, reason: 'the row is unchanged');

      await t.tap(
        find.descendant(
          of: composer('c1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
      expect(posted.single['content'], merged);
      expect(find.text(expired), findsNothing);
      expect(w.drafts['c1'] ?? '', isEmpty);

      // Opened again: the notice stays gone.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          home: RaftToastHost(
            controller: toasts,
            child: Scaffold(body: RaftChatView(controller: w)),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(expired), findsNothing);
    });

    testWidgets('its notice goes once the draft is emptied, and stays gone '
        'when the conversation is opened again', (t) async {
      await open(t);
      await refusedSave(t, 'edit_limit_reached');
      expect(w.drafts['c1'], 'Body m1 fixed');
      expect(shown(find.text(limit)), isTrue);
      await t.enterText(composerField('c1'), '');
      await t.pumpAndSettle();
      expect(find.text(limit), findsNothing);
      await t.enterText(composerField('c1'), 'Something else');
      await t.pumpAndSettle();
      expect(find.text(limit), findsNothing);

      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          home: RaftToastHost(
            controller: toasts,
            child: Scaffold(body: RaftChatView(controller: w)),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(limit), findsNothing);
      expect(shown(find.text('Something else')), isTrue);
    });

    testWidgets("a thread's edit hands its text to the thread's composer, "
        "not the channel's", (t) async {
      await open(t, thread: true, draft: 'Channel draft');
      api.routes['PATCH /messages/m1'] = (_) =>
          refused(409, 'message_mutation_window_expired');
      await pickEdit(t, 'm1');
      // The thread's parent, edited from its page: the box takes the
      // thread's composer's place.
      expect(phoneBox('m1'), findsOne);
      expect(shown(composerField('m1')), isFalse);
      expect(t.widget<RaftMessageTile>(tile('m1')).highlighted, isTrue);

      await t.enterText(box('m1'), 'Body m1 fixed');
      await t.pump();
      await t.tap(
        find.descendant(
          of: phoneBox('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
      expect(phoneBox('m1'), findsNothing);
      expect(w.drafts['thread:m1'], 'Body m1 fixed');
      expect(w.drafts['c1'], 'Channel draft');
      expect(shown(composerField('m1')), isTrue);
      expect(composerState(t, 'm1').widget.controller.text, 'Body m1 fixed');
      expect(shown(find.text(expired)), isTrue);
    });
  });

  group('in the app shell', () {
    /// The whole workspace at [size], m1 (Alice's) in the open channel.
    Future<void> shell(WidgetTester t, Size size) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      now = t.binding.clock.now();
      final previousClock = sourceTimeNow;
      sourceTimeNow = t.binding.clock.now;
      addTearDown(() => sourceTimeNow = previousClock);
      final (workspace, adapter) = await pageFixture(t, section: 'chat');
      w = workspace;
      api = adapter;
      routes();
      final rows = [
        row('m1', 1),
        row('m2', 2, senderId: 'bob', senderName: 'Bob'),
      ];
      api.routes['GET /messages/channel/c1'] = (_) => {'messages': rows};
      api.routes['GET /channels/c1/available-mentions'] = (_) => {
        'humans': [],
        'agents': [],
      };
      api.routes['GET /agents'] = (_) => [];
      api.routes['GET /servers/s1/members'] = (_) => [];
      api.routes['GET /channels/threads/followers'] = (_) => {'threads': []};
      w.messageDomain.ledger.ingest(
        rows,
        expectedGeneration: w.messageDomain.ledger.generation,
      );
      w.messageDomain.visibleIds['c1'] = {for (final r in rows) r['id']};
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(
            platform: size.width >= 768
                ? TargetPlatform.linux
                : TargetPlatform.android,
          ),
          home: withAppServices(
            WorkspaceView(
              controller: w,
              appearance: RaftAppearance(),
              onAppearance: (_) async {},
              onLogout: () async {},
            ),
          ),
        ),
      );
      await frames(t, 30);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await frames(t, 10);
      addTearDown(() => t.pumpWidget(const SizedBox.shrink()));
    }

    Future<void> pickEditInShell(WidgetTester t, {bool mouse = false}) async {
      final body = find.text('Body m1');
      if (mouse) {
        await t.tapAt(
          t.getCenter(body),
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
      } else {
        final rect = t.getRect(
          find.ancestor(of: body, matching: find.byType(RaftMessageRow)).first,
        );
        await t.longPressAt(Offset(rect.right - 4, rect.center.dy));
      }
      await frames(t, 20);
      await t.tap(menuEdit());
      await frames(t, 20);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await frames(t, 10);
    }

    Future<void> resize(WidgetTester t, List<Size> steps) async {
      for (final s in steps) {
        t.view.physicalSize = s;
        await t.pump();
      }
      await frames(t, 20);
    }

    testWidgets('system back cancels the edit and keeps the conversation '
        'open; the next back leaves it', (t) async {
      await shell(t, phone);
      await pickEditInShell(t);
      expect(phoneBox('m1'), findsOne);
      await t.enterText(box('m1'), 'Body m1 half edited');
      await frames(t, 4);
      await systemBack(t);
      expect(phoneBox('m1'), findsNothing);
      expect(shown(composerField('c1')), isTrue);
      expect(find.text('Body m1'), findsOne);
      expect(sent().where((s) => s.startsWith('PATCH')), isEmpty);
      await systemBack(t);
      expect(shown(composerField('c1')), isFalse);
    });

    testWidgets('crossing 768 and back while editing on a phone keeps the '
        'text, in the box that took the composer\'s place', (t) async {
      await shell(t, phone);
      await pickEditInShell(t);
      await t.enterText(box('m1'), 'Body m1 changed');
      await frames(t, 4);
      await resize(t, const [Size(600, 844), Size(900, 844), desktop]);
      expect(phoneBox('m1'), findsOne);
      expect(boxText(t, 'm1'), 'Body m1 changed');
      await resize(t, const [Size(900, 844), Size(600, 844), phone]);
      expect(phoneBox('m1'), findsOne);
      expect(boxText(t, 'm1'), 'Body m1 changed');
      expect(shown(composerField('c1')), isFalse);
    });

    testWidgets('crossing 768 while editing in the row on a desktop keeps the '
        'text in the row', (t) async {
      await shell(t, desktop);
      await pickEditInShell(t, mouse: true);
      expect(inlineBox('m1'), findsOne);
      await t.enterText(box('m1', inline: true), 'Body m1 changed');
      await frames(t, 4);
      await resize(t, const [Size(900, 844), Size(600, 844), phone]);
      expect(inlineBox('m1'), findsOne);
      expect(boxText(t, 'm1', inline: true), 'Body m1 changed');
      expect(phoneBox('m1'), findsNothing);
    });
  });

  testWidgets('in Chinese the bar reads as Web zh-cn', (t) async {
    await open(t, locale: const Locale('zh', 'CN'));
    await menu(t, 'm1');
    expect(find.text('编辑'), findsOne);
    await t.tap(menuEdit());
    await t.pumpAndSettle();
    await answer(t);
    expect(find.descendant(of: bar(), matching: find.text('正在编辑')), findsOne);
    expect(
      t
          .widget<RaftControl>(
            find.descendant(of: cancel(), matching: find.byType(RaftControl)),
          )
          .semanticLabel,
      '取消编辑',
    );
  });

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('screens ($theme): the box and its bar, the conflict, the '
        'hand-off notice', (t) async {
      await open(
        t,
        dark: dark,
        draft: 'Half-written reply',
        extra: () => [
          row(
            'm3',
            3,
            content:
                'A longer message of mine, with a second line\nthat the bar '
                'cuts to one',
          ),
        ],
      );
      await shot(t, 'phone-before-$theme');
      api.routes['GET /messages/m3/edit'] = (_) => copy(
        'A longer message of mine, with a second line\nthat the bar cuts to '
        'one',
        1,
      );
      await pickEdit(
        t,
        'm3',
        at: find.textContaining('A longer message', findRichText: true).first,
      );
      expect(phoneBox('m3'), findsOne);
      await shot(t, 'phone-box-$theme');
      await t.tap(cancel());
      await t.pumpAndSettle();

      await pickEdit(t, 'm1');
      await t.enterText(box('m1'), 'Mine');
      await t.pump();
      editedElsewhere('Theirs', 2);
      await t.pumpAndSettle();
      await shot(t, 'phone-conflict-$theme');
      await t.tap(find.byKey(const ValueKey('message-edit-show-current')));
      await t.pumpAndSettle();

      api.routes['PATCH /messages/m1'] = (_) =>
          refused(409, 'message_mutation_window_expired');
      await t.enterText(box('m1'), 'Theirs, fixed');
      await t.pump();
      await t.tap(
        find.descendant(
          of: phoneBox('m1'),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await answer(t);
      expect(shown(find.text(expired)), isTrue);
      await shot(t, 'phone-handoff-$theme');
    });
  }
}
