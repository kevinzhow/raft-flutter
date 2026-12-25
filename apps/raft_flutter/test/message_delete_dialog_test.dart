import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/message_mutation.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter, fixture;
import 'parity/parity_harness.dart' show loadParityFonts;

/// The Delete entry point (#proj-chat:#55, #65): the message menu's last
/// section offers Delete, judged when the menu opens, and its confirm is
/// Web's DeleteMessageDialog.tsx (both shapes, the live window, focus on
/// Cancel). What follows a confirm is MessageDeleteUndo (PR3).
void main() {
  const desktop = Size(1200, 900), phone = Size(390, 844);
  late DateTime now;
  late WorkspaceController w;
  late MessageAdapter api;
  late RaftToastController toasts;
  final capture = GlobalKey();
  final shots = Platform.environment['RAFT_PR4_SHOTS'];

  /// A chat message sent by [senderId], its window ending [left] from now
  /// (the server's 2 minutes).
  Map<String, dynamic> row(
    String id,
    int seq, {
    String senderId = 'alice',
    String senderName = 'Alice',
    Duration left = const Duration(seconds: 90),
    String messageType = 'chat',
  }) {
    final until = now.add(left);
    return {
      'id': id,
      'channelId': 'c1',
      'seq': seq,
      'senderId': senderId,
      'senderType': 'user',
      'senderName': senderName,
      'messageType': messageType,
      'createdAt': until
          .subtract(const Duration(minutes: 2))
          .toUtc()
          .toIso8601String(),
      'mutableUntil': until.toUtc().toIso8601String(),
      'content': 'Body $id',
    };
  }

  /// Alice's own m1 and Carol's m2 in the presented channel, with
  /// message_edit_delete_v0 answering [flag].
  Future<void> open(
    WidgetTester t, {
    bool flag = true,
    Size size = desktop,
    Duration ownLeft = const Duration(seconds: 90),
    List<Map<String, dynamic>> extra = const [],
    Locale? locale,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    final (workspace, adapter) = (await t.runAsync(() => fixture('member')))!;
    w = workspace;
    api = adapter;
    addTearDown(w.dispose);
    api.routes['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': flag},
      ],
    };
    api.routes['GET /agents'] = (_) => [];
    api.routes['GET /servers/s1/members'] = (_) => [];
    api.routes['GET /tasks'] = (_) => [];
    api.routes['DELETE /messages/m1'] = (_) => {
      'messageId': 'm1',
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    };
    api.routes['PUT /messages/m1/hidden'] =
        api.routes['PUT /messages/m2/hidden'] = (o) => {
          'messageId': o.path.split('/')[2],
          'channelId': 'c1',
          'hidden': true,
        };
    final rows = [
      row('m1', 1, left: ownLeft),
      row('m2', 2, senderId: 'carol', senderName: 'Carol'),
      ...extra,
    ];
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest(rows, expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {for (final r in rows) r['id']};
    toasts = RaftToastController();
    addTearDown(toasts.dispose);
    if (shots != null) await t.runAsync(loadParityFonts);
    await t.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          // A desktop-wide window is a mouse on Linux; a phone is touch.
          theme: size.width < 768
              ? raftTheme()
              : raftTheme().copyWith(platform: TargetPlatform.linux),
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: RaftToastHost(
            controller: toasts,
            child: Scaffold(body: RaftChatView(controller: w)),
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

  /// Opens the message menu as the width does it: right-click on a desktop
  /// window, a long press on a phone (on the row beside its text, which
  /// the selection area answers).
  Future<void> menu(WidgetTester t, String id) async {
    final body = find.text('Body $id');
    if (t.view.physicalSize.width < 768) {
      final rect = t.getRect(
        find.ancestor(of: body, matching: find.byType(RaftMessageRow)),
      );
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

  Finder menuDelete() => find.byKey(const ValueKey('message-menu-delete'));

  Future<void> pickDelete(WidgetTester t, String id) async {
    await menu(t, id);
    await t.tap(menuDelete());
    await t.pumpAndSettle();
  }

  Finder dialog(String id) => find.byKey(ValueKey('message-delete-dialog-$id'));

  Finder scope(MessageDeleteScope s) =>
      find.byKey(ValueKey('message-delete-scope-${s.name}'));

  bool chosen(WidgetTester t, MessageDeleteScope s) =>
      t
          .widget<RaftRadioGroup<MessageDeleteScope>>(
            find.byType(RaftRadioGroup<MessageDeleteScope>),
          )
          .value ==
      s;

  bool enabled(WidgetTester t, MessageDeleteScope s) =>
      t.widget<RaftRadioGroupItem<MessageDeleteScope>>(scope(s)).enabled;

  String helper(WidgetTester t) => t
      .widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('message-delete-scope-body')),
          matching: find.byType(Text),
        ),
      )
      .data!;

  /// The mutation requests sent so far, in order.
  List<String> sent() => [
    for (final call in api.calls)
      if (call.path.startsWith('/messages/')) '${call.method} ${call.path}',
  ];

  Future<void> wait(WidgetTester t, Duration d) async {
    await t.pump(d);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump();
  }

  /// Writes the current frame to [shots] when RAFT_PR4_SHOTS names a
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

  for (final (label, size) in [('desktop', desktop), ('phone', phone)]) {
    testWidgets('$label: with the flag off the menu has no Delete and '
        'nothing is sent', (t) async {
      await open(t, flag: false, size: size);
      await menu(t, 'm1');
      expect(find.byKey(const ValueKey('message-menu-copy-link')), findsOne);
      expect(menuDelete(), findsNothing);
      await menu(t, 'm2');
      expect(menuDelete(), findsNothing);
      expect(sent(), isEmpty);
    });

    testWidgets('$label: Delete on your own message in its window asks for '
        'everyone or me; confirming changes the row at once, Undo brings it '
        'back, and the DELETE goes once the toast is gone', (t) async {
      await open(t, size: size);
      await menu(t, 'm1');
      // Its own last section: below Save and the other "just for me" items.
      expect(menuDelete(), findsOne);
      expect(
        t.getTopLeft(menuDelete()).dy,
        greaterThan(
          t.getTopLeft(find.byKey(const ValueKey('message-menu-save'))).dy,
        ),
      );
      await t.tap(menuDelete());
      await t.pumpAndSettle();

      expect(dialog('m1'), findsOne);
      expect(find.text('Delete this message?'), findsOne);
      expect(chosen(t, MessageDeleteScope.everyone), isTrue);
      expect(
        helper(t),
        'Everyone will see “Alice deleted a message” in its place. Copies '
        "already forwarded, notifications already sent, and what agents that "
        "read it remember can't be deleted.",
      );
      // Focus starts on Cancel, so Enter right after it opens doesn't delete.
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(
        find.ancestor(
          of: find.text('Cancel'),
          matching: find.byElementPredicate((e) => e == focused),
        ),
        findsOne,
      );
      await shot(t, '$label-dialog-everyone');

      await t.tap(scope(MessageDeleteScope.me));
      await t.pump();
      expect(chosen(t, MessageDeleteScope.me), isTrue);
      expect(
        helper(t),
        "It's removed only on your side. Others still see it, and agents "
        "aren't affected.",
      );
      await t.tap(scope(MessageDeleteScope.everyone));
      await t.pump();

      await t.tap(find.byKey(const ValueKey('message-delete-confirm-m1')));
      await t.pump();
      expect(dialog('m1'), findsNothing, reason: 'the confirm closes at once');
      await t.pumpAndSettle();
      expect(find.text('You deleted this message'), findsOne);
      expect(find.text('Body m1'), findsNothing);
      expect(toasts.title, 'Deleted');
      expect(toasts.actionLabel, 'Undo');
      expect(sent(), isEmpty, reason: 'nothing goes while Undo shows');

      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(find.text('Body m1'), findsOne, reason: 'Undo brings it back');
      expect(toasts.title, isNull, reason: 'Undo closes its toast');
      await wait(t, const Duration(seconds: 10));
      expect(sent(), isEmpty);

      await pickDelete(t, 'm1');
      await t.tap(find.byKey(const ValueKey('message-delete-confirm-m1')));
      await t.pumpAndSettle();
      await wait(t, const Duration(seconds: 5));
      expect(sent(), ['DELETE /messages/m1']);
      expect(toasts.title, isNull, reason: 'its time is up: the toast is gone');
      await t.pumpAndSettle();
      expect(find.text('You deleted this message'), findsOne);
    });

    testWidgets("$label: Delete on someone else's message is for you only, "
        'and the row leaves the list', (t) async {
      await open(t, size: size);
      await pickDelete(t, 'm2');
      expect(find.text('Delete this message for you only?'), findsOne);
      expect(
        find.text("Others still see it, and agents aren't affected."),
        findsOne,
      );
      expect(scope(MessageDeleteScope.everyone), findsNothing);
      if (label == 'phone') await shot(t, 'phone-dialog-for-me');
      await t.tap(find.byKey(const ValueKey('message-delete-confirm-m2')));
      await t.pumpAndSettle();
      expect(find.text('Body m2'), findsNothing);
      expect(toasts.title, 'Deleted for you');
      await wait(t, const Duration(seconds: 5));
      expect(sent(), ['PUT /messages/m2/hidden']);
      expect(toasts.title, isNull);
      await t.pumpAndSettle();
      expect(find.text('Body m2'), findsNothing);
    });
  }

  testWidgets('phone: a long press opens the menu with Delete in it', (
    t,
  ) async {
    await open(t, size: phone);
    await menu(t, 'm1');
    expect(menuDelete(), findsOne);
    await shot(t, 'phone-menu-delete');
  });

  testWidgets('near the end of its window the delete goes at once with a '
      'plain "Deleted" that then goes away', (t) async {
    await open(t, ownLeft: const Duration(seconds: 6));
    await pickDelete(t, 'm1');
    await t.tap(find.byKey(const ValueKey('message-delete-confirm-m1')));
    await wait(t, const Duration(milliseconds: 50));
    expect(sent(), ['DELETE /messages/m1']);
    expect(toasts.title, 'Deleted');
    expect(toasts.actionLabel, isNull, reason: 'no Undo this close to the end');
    await wait(t, const Duration(seconds: 10));
    expect(toasts.title, isNull);
    await t.pumpAndSettle();
    expect(find.text('You deleted this message'), findsOne);
  });

  testWidgets('a refusal brings the row back with a toast that then goes '
      'away', (t) async {
    await open(t);
    api.routes['DELETE /messages/m1'] = (_) => (
      409,
      {
        'code': 'message_mutation_window_expired',
        'error': 'message_mutation_window_expired',
        'mutationWindowMs': 120000,
      },
    );
    await pickDelete(t, 'm1');
    await t.tap(find.byKey(const ValueKey('message-delete-confirm-m1')));
    await t.pumpAndSettle();
    expect(find.text('Body m1'), findsNothing);
    await wait(t, const Duration(seconds: 5));
    expect(sent(), ['DELETE /messages/m1']);
    await t.pump();
    expect(
      toasts.title,
      "Sent more than 2 minutes ago, so it can't be deleted",
    );
    await t.pumpAndSettle();
    expect(find.text('Body m1'), findsOne, reason: 'the row is back');
    await wait(t, const Duration(seconds: 10));
    expect(toasts.title, isNull);
  });

  for (final (change, apply) in <(String, void Function(WorkspaceController))>[
    (
      'the conversation',
      (w) => w.channel = RaftChannel({'id': 'c2', 'name': 'b', 'joined': true}),
    ),
    (
      'the server',
      (w) => w.server = RaftRecord({'id': 's2', 'role': 'member'}),
    ),
  ]) {
    testWidgets('a confirm after $change changed under the open dialog '
        'deletes nothing', (t) async {
      await open(t);
      final channel = w.channel, server = w.server;
      await pickDelete(t, 'm1');
      apply(w);
      await t.tap(find.byKey(const ValueKey('message-delete-confirm-m1')));
      await t.pumpAndSettle();
      expect(dialog('m1'), findsNothing);
      expect(toasts.title, isNull, reason: 'no Undo toast');
      await wait(t, const Duration(seconds: 10));
      expect(sent(), isEmpty);
      w
        ..channel = channel
        ..server = server;
      w.notifyListeners();
      await t.pumpAndSettle();
      expect(find.text('Body m1'), findsOne, reason: 'the row is untouched');
      expect(find.text('You deleted this message'), findsNothing);
    });
  }

  testWidgets('Cancel closes the dialog and changes nothing', (t) async {
    await open(t);
    await pickDelete(t, 'm1');
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(dialog('m1'), findsNothing);
    expect(find.text('Body m1'), findsOne);
    expect(toasts.title, isNull);
    await wait(t, const Duration(seconds: 10));
    expect(sent(), isEmpty);
  });

  testWidgets('the window closing while the dialog is open turns "everyone" '
      'off, says how long the window was, and chooses "me"', (t) async {
    await open(t, ownLeft: const Duration(seconds: 30));
    await pickDelete(t, 'm1');
    expect(chosen(t, MessageDeleteScope.everyone), isTrue);
    expect(
      find.byKey(const ValueKey('message-delete-scope-everyone-closed')),
      findsNothing,
    );

    await wait(t, const Duration(seconds: 30));
    await shot(t, 'desktop-dialog-window-closed');
    expect(enabled(t, MessageDeleteScope.everyone), isFalse);
    expect(chosen(t, MessageDeleteScope.me), isTrue);
    expect(find.text('Past 2 minutes'), findsOne);
    expect(
      helper(t),
      "It's removed only on your side. Others still see it, and agents "
      "aren't affected.",
    );
    await t.tap(scope(MessageDeleteScope.everyone));
    await t.pump();
    expect(chosen(t, MessageDeleteScope.me), isTrue, reason: 'it is off');

    await t.tap(find.byKey(const ValueKey('message-delete-confirm-m1')));
    await t.pumpAndSettle();
    expect(toasts.title, 'Deleted for you');
    await wait(t, const Duration(seconds: 5));
    expect(sent(), ['PUT /messages/m1/hidden']);
    expect(toasts.title, isNull);
  });

  testWidgets('in Chinese the dialog reads as Web zh-cn', (t) async {
    await open(
      t,
      ownLeft: const Duration(seconds: 30),
      locale: const Locale('zh', 'CN'),
    );
    await pickDelete(t, 'm1');
    expect(find.text('删除这条消息？'), findsOne);
    expect(find.text('对所有人删除'), findsOne);
    expect(find.text('只对我删除'), findsOne);
    expect(helper(t), startsWith('删除后，大家在原来的位置看到「Alice 删除了一条消息」'));
    await wait(t, const Duration(seconds: 30));
    expect(find.text('已超过 2 分钟'), findsOne);
    expect(helper(t), '只从你这边拿掉，别人照常看得到，Agent 不受影响。');
  });

  testWidgets('the offer is judged when the menu opens: a window that closes '
      'while the menu shows still opens the choice, with "everyone" off', (
    t,
  ) async {
    await open(t, ownLeft: const Duration(seconds: 1));
    await menu(t, 'm1');
    await wait(t, const Duration(seconds: 2));
    await t.tap(menuDelete());
    await t.pumpAndSettle();
    expect(find.text('Delete this message?'), findsOne);
    expect(enabled(t, MessageDeleteScope.everyone), isFalse);
    expect(chosen(t, MessageDeleteScope.me), isTrue);
  });

  testWidgets('your own message past its window offers Delete for you only', (
    t,
  ) async {
    await open(t, ownLeft: const Duration(seconds: -1));
    await pickDelete(t, 'm1');
    expect(find.text('Delete this message for you only?'), findsOne);
  });

  testWidgets('offline, the menu has no Delete', (t) async {
    await open(t);
    w.client.restoredOffline = true;
    await menu(t, 'm1');
    expect(find.byKey(const ValueKey('message-menu-copy-link')), findsOne);
    expect(menuDelete(), findsNothing);
  });

  testWidgets('what the menu offers, by row and by state', (t) async {
    await open(t);
    RaftMessage of(Map<String, dynamic> json) => RaftMessage(json);
    MessageDeleteScope? offer(
      Map<String, dynamic> json, {
      bool active = true,
    }) => messageDeleteOffer(w, of(json), active: active, now: now);
    expect(offer(row('o', 1)), MessageDeleteScope.everyone);
    expect(offer(row('o', 1, senderId: 'carol')), MessageDeleteScope.me);
    expect(
      offer(row('o', 1, left: const Duration(seconds: -1))),
      MessageDeleteScope.me,
    );
    expect(offer(row('s', 1, messageType: 'system')), isNull);
    expect(
      offer({
        ...row('d', 1),
        'deletedAt': now.toUtc().toIso8601String(),
        'deletedBy': 'author',
      }),
      isNull,
    );
    expect(offer(row('o', 1), active: false), isNull);
    w.client.restoredOffline = true;
    expect(offer(row('o', 1)), isNull);
  });
}
