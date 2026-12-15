import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/message_delete_undo.dart';
import 'package:raft_flutter/features/message_mutation.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'message_presentation_test.dart' show MessageAdapter, fixture;

/// Delete with Undo (#proj-chat:#65): a confirmed delete changes this device
/// at once and waits for its Undo toast before it is sent. Web:
/// components/message/messageDeleteUndo.ts and its cases in
/// tests/messageMutation.test.ts:337-620.
void main() {
  const undoWait = Duration(seconds: 5);
  late DateTime now;
  late RaftToastController toasts;
  late BuildContext page;
  late WorkspaceController w;
  late MessageAdapter api;

  /// Alice's own message, its window ending [left] from
  /// now (the server's 2 minutes).
  Map<String, dynamic> own(
    String id, {
    Duration left = const Duration(seconds: 90),
    String senderId = 'alice',
  }) {
    final until = now.add(left);
    return {
      'id': id,
      'channelId': 'c1',
      'seq': id.hashCode & 0xffff,
      'senderId': senderId,
      'senderType': 'user',
      'senderName': senderId,
      'messageType': 'chat',
      'createdAt': until
          .subtract(const Duration(minutes: 2))
          .toUtc()
          .toIso8601String(),
      'mutableUntil': until.toUtc().toIso8601String(),
      'content': 'Body $id',
    };
  }

  Future<void> open(
    WidgetTester t,
    List<Map<String, dynamic>> rows, {
    Locale? locale,
  }) async {
    final (workspace, adapter) = (await t.runAsync(() => fixture('member')))!;
    w = workspace;
    api = adapter;
    addTearDown(w.dispose);
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest(rows, expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {for (final row in rows) row['id']};
    toasts = RaftToastController();
    addTearDown(toasts.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: RaftToastHost(
          controller: toasts,
          child: Scaffold(
            body: Builder(
              builder: (context) {
                page = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Answers a delete for everyone and a hide for me as the server does.
  void answerDeletes() {
    api.routes['DELETE /messages/m1'] = api.routes['DELETE /messages/e40'] =
        api.routes['DELETE /messages/e60'] = (o) => {
          'messageId': o.path.split('/').last,
          'deletedAt': now.toUtc().toIso8601String(),
          'deletedBy': 'author',
        };
    api.routes['PUT /messages/m2/hidden'] = (_) => {
      'messageId': 'm2',
      'channelId': 'c1',
      'hidden': true,
    };
  }

  void refuse(String route, int status, String code) =>
      api.routes[route] = (_) => (status, {'code': code, 'error': code});

  RaftMessage stored(String id) =>
      RaftMessage(w.messageDomain.ledger.message('c1', id)!);

  void delete(String id, MessageDeleteScope scope) =>
      MessageDeleteUndo.of(w).start(page, stored(id), scope);

  /// The requests the mutation routes received, in order.
  List<String> sent() => [
    for (final call in api.calls)
      if (call.path.startsWith('/messages/')) '${call.method} ${call.path}',
  ];

  /// The conversation as this device shows it: id, and whether it reads as
  /// deleted.
  Map<String, bool> shown() {
    w.notifyListeners();
    return {
      for (final row in w.messageDomain.timeline()) row.id: row.retracted,
    };
  }

  Future<void> wait(WidgetTester t, Duration duration) async {
    await t.pump(duration);
    await t.pump();
  }

  /// "At once": the request's own turn through the client, no more.
  const atOnce = Duration(milliseconds: 50);

  testWidgets('a confirmed delete changes this device at once and is sent '
      'only once its Undo toast is gone', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1'), own('m2', senderId: 'carol')]);
    answerDeletes();

    delete('m1', MessageDeleteScope.everyone);
    expect(shown()['m1'], isTrue, reason: 'it reads as deleted at once');
    await t.pump();
    expect(toasts.title, 'Deleted');
    expect(toasts.actionLabel, 'Undo');
    expect(toasts.hasIcon, isFalse);
    await wait(t, undoWait - const Duration(milliseconds: 1));
    expect(sent(), isEmpty, reason: 'nothing goes while Undo is open');
    await wait(t, const Duration(milliseconds: 1));
    expect(sent(), ['DELETE /messages/m1']);
    expect(api.calls.last.headers['X-Server-Id'], 's1');
    expect(toasts.title, isNull, reason: 'its time is up: the toast is gone');
    expect(
      stored('m1').deletedAt,
      isNotNull,
      reason: "the server's deletedAt took over",
    );
    expect(shown()['m1'], isTrue);

    delete('m2', MessageDeleteScope.me);
    expect(shown().containsKey('m2'), isFalse, reason: 'it leaves the list');
    await t.pump();
    expect(toasts.title, 'Deleted for you');
    await t.tap(find.text('Undo'));
    await t.pump();
    expect(shown()['m2'], isFalse, reason: 'Undo brings it back');
    expect(toasts.title, isNull, reason: 'Undo closes its toast');
    await wait(t, undoWait * 2);
    expect(sent(), ['DELETE /messages/m1'], reason: 'nothing went for it');
    expect(toasts.title, isNull);
  });

  testWidgets('consecutive deletes share one Undo toast: it counts them, its '
      'time starts again with each, and its Undo brings them all back', (
    t,
  ) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1'), own('m2', senderId: 'carol')]);
    answerDeletes();

    delete('m1', MessageDeleteScope.everyone);
    await wait(t, const Duration(seconds: 4));
    delete('m2', MessageDeleteScope.me);
    await t.pump();
    expect(toasts.title, 'Deleted 2 messages');
    expect(toasts.actionLabel, 'Undo');
    await wait(t, undoWait - const Duration(milliseconds: 1));
    expect(sent(), isEmpty, reason: 'its time started again');
    await t.tap(find.text('Undo'));
    await t.pump();
    expect(toasts.title, isNull);
    expect(shown(), {'m1': false, 'm2': false}, reason: 'both back');
    await wait(t, undoWait * 2);
    expect(sent(), isEmpty, reason: 'nothing went for either');

    delete('m1', MessageDeleteScope.everyone);
    delete('m2', MessageDeleteScope.me);
    await wait(t, undoWait);
    expect(sent(), ['DELETE /messages/m1', 'PUT /messages/m2/hidden']);
    expect(shown(), {'m1': true}, reason: 'the hide is for good');
    expect(
      w.messageDomain.ledger.message('c1', 'm2'),
      isNull,
      reason: 'the store has the answer, as a reload would',
    );
    expect(toasts.title, isNull);
  });

  testWidgets('a paused Undo toast keeps its deletes past its time; each '
      'delete for everyone still goes on its own before its window ends', (
    t,
  ) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [
      own('e60', left: const Duration(seconds: 60)),
      own('e40', left: const Duration(seconds: 40)),
      own('m2', senderId: 'carol'),
    ]);
    answerDeletes();

    delete('e60', MessageDeleteScope.everyone);
    delete('e40', MessageDeleteScope.everyone);
    delete('m2', MessageDeleteScope.me);
    // The pointer, or a keyboard user's focus, is on the toast.
    toasts.pause(true);
    await wait(t, const Duration(seconds: 30));
    expect(sent(), isEmpty, reason: 'nothing goes while it is paused');
    expect(toasts.title, 'Deleted 3 messages');

    await wait(t, const Duration(seconds: 7));
    expect(sent(), [
      'DELETE /messages/e40',
    ], reason: 'the one whose window ends first goes 3 s before it does');
    expect(toasts.title, 'Deleted 2 messages', reason: 'and leaves the count');

    await wait(t, const Duration(seconds: 20));
    expect(sent(), ['DELETE /messages/e40', 'DELETE /messages/e60']);
    expect(toasts.title, 'Deleted for you', reason: 'one left: its own words');
    expect(toasts.actionLabel, 'Undo');

    toasts.pause(false);
    await wait(t, undoWait);
    expect(sent().last, 'PUT /messages/m2/hidden');
    expect(toasts.title, isNull);
  });

  testWidgets('near its window end a delete goes at once without Undo; a '
      'refusal puts the row back and says why', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1', left: const Duration(seconds: 2))]);
    refuse('DELETE /messages/m1', 409, 'message_mutation_window_expired');

    delete('m1', MessageDeleteScope.everyone);
    expect(toasts.title, 'Deleted');
    expect(toasts.actionLabel, isNull, reason: 'no Undo');
    await wait(t, atOnce);
    expect(sent(), ['DELETE /messages/m1']);
    expect(shown()['m1'], isFalse, reason: 'the row is back');
    expect(toasts.tone, RaftToastRecipeTone.warning);
    expect(
      toasts.title,
      "Sent more than 2 minutes ago, so it can't be deleted",
    );
    await wait(t, const Duration(seconds: 8));
    expect(toasts.title, isNull, reason: 'it goes away on its own');
  });

  testWidgets("the toasts speak the reader's language", (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [
      own('m1', left: const Duration(seconds: 2)),
      own('e40', left: const Duration(seconds: 40)),
      own('m2', senderId: 'carol'),
    ], locale: const Locale('zh', 'CN'));
    answerDeletes();
    refuse('DELETE /messages/m1', 409, 'message_mutation_window_expired');

    delete('e40', MessageDeleteScope.everyone);
    expect(toasts.title, '已删除');
    expect(toasts.actionLabel, '撤销');
    delete('m2', MessageDeleteScope.me);
    expect(toasts.title, '已删除 2 条');
    await t.pump();
    await t.tap(find.text('撤销'));
    await t.pump();
    delete('m2', MessageDeleteScope.me);
    expect(toasts.title, '已从你这边删除');
    await wait(t, undoWait);
    delete('m1', MessageDeleteScope.everyone);
    await wait(t, atOnce);
    expect(toasts.title, '发出已超过 2 分钟，不能删除');
    await wait(t, const Duration(seconds: 8));
  });

  testWidgets('a failure puts the row back and says the delete did not go', (
    t,
  ) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1'), own('m2', senderId: 'carol')]);
    refuse('DELETE /messages/m1', 500, 'internal');
    refuse('PUT /messages/m2/hidden', 404, 'message_not_found');

    delete('m1', MessageDeleteScope.everyone);
    await wait(t, undoWait);
    expect(shown()['m1'], isFalse);
    expect(toasts.tone, RaftToastRecipeTone.error);
    expect(toasts.title, "Couldn't delete the message. Try again.");

    delete('m2', MessageDeleteScope.me);
    await wait(t, undoWait);
    expect(shown()['m2'], isFalse);
    expect(toasts.title, "Couldn't delete the message for you. Try again.");
    await wait(t, const Duration(seconds: 8));
    expect(toasts.title, isNull);
  });

  testWidgets('a refusal for one row waits for the Undo toast rather than '
      'pushing out the deletes still waiting in it', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [
      own('m1', left: const Duration(seconds: 20)),
      own('m2', senderId: 'carol'),
    ]);
    answerDeletes();
    refuse('DELETE /messages/m1', 409, 'message_mutation_window_expired');

    delete('m1', MessageDeleteScope.everyone);
    delete('m2', MessageDeleteScope.me);
    toasts.pause(true);
    await wait(t, const Duration(seconds: 17));
    expect(sent(), ['DELETE /messages/m1']);
    expect(shown()['m1'], isFalse, reason: 'the refused row is back');
    expect(toasts.title, 'Deleted for you', reason: 'the Undo toast stays');
    // Closed (swiped, or its close button): the wait is over.
    toasts.clear();
    await wait(t, atOnce);
    expect(sent().last, 'PUT /messages/m2/hidden');
    expect(toasts.tone, RaftToastRecipeTone.warning);
    expect(
      toasts.title,
      "Sent more than 2 minutes ago, so it can't be deleted",
    );
    await wait(t, const Duration(seconds: 8));
    expect(toasts.title, isNull, reason: 'it goes away on its own');
  });

  testWidgets('a refusal that waited for the Undo toast is dropped if another '
      'server shows once it is gone', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [
      own('m1', left: const Duration(seconds: 20)),
      own('m2', senderId: 'carol'),
    ]);
    answerDeletes();
    refuse('DELETE /messages/m1', 409, 'message_mutation_window_expired');

    delete('m1', MessageDeleteScope.everyone);
    delete('m2', MessageDeleteScope.me);
    toasts.pause(true);
    await wait(t, const Duration(seconds: 17));
    expect(shown()['m1'], isFalse);
    w.client.selectServer('s2');
    w.server = RaftRecord({'id': 's2', 'role': 'member'});
    toasts.clear();
    await wait(t, atOnce);
    expect(sent().last, 'PUT /messages/m2/hidden');
    expect(toasts.title, isNull, reason: 'nothing shows on server s2');
  });

  testWidgets('a delete goes to the server it was made on after a switch, and '
      'its refusal shows nothing on the other server', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1')]);
    refuse('DELETE /messages/m1', 404, 'message_not_found');

    delete('m1', MessageDeleteScope.everyone);
    w.client.selectServer('s2');
    w.server = RaftRecord({'id': 's2', 'role': 'member'});
    await wait(t, undoWait);
    expect(sent(), ['DELETE /messages/m1']);
    expect(api.calls.last.headers['X-Server-Id'], 's1');
    expect(toasts.title, isNull, reason: 'no failure toast on s2');
    expect(shown()['m1'], isFalse, reason: 'its own delete ended');
  });

  testWidgets('signing out sends the waiting deletes at once, with the '
      "session's token and the server each was made on, then shows nothing", (
    t,
  ) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1'), own('m2', senderId: 'carol')]);
    refuse('DELETE /messages/m1', 409, 'message_mutation_window_expired');
    refuse('PUT /messages/m2/hidden', 500, 'internal');

    delete('m1', MessageDeleteScope.everyone);
    delete('m2', MessageDeleteScope.me);
    unawaited(w.client.logout());
    await wait(t, atOnce);
    expect(sent(), ['DELETE /messages/m1', 'PUT /messages/m2/hidden']);
    for (final call in api.calls.where((c) => c.path.startsWith('/messages'))) {
      expect(call.headers['Authorization'], 'Bearer fixture-only');
      expect(call.headers['X-Server-Id'], 's1');
    }
    // Both were refused: the next account sees none of it.
    await wait(t, atOnce);
    expect(toasts.title, isNull);
    await wait(t, const Duration(seconds: 10));
    expect(toasts.title, isNull);
  });

  testWidgets('the app going to the background sends what waits', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m2', senderId: 'carol')]);
    answerDeletes();
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );

    delete('m2', MessageDeleteScope.me);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await wait(t, atOnce);
    expect(sent(), isEmpty);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await wait(t, atOnce);
    expect(sent(), ['PUT /messages/m2/hidden']);
    expect(toasts.title, isNull);
  });

  testWidgets('the workspace that owns the client sends what waits when it '
      'goes', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m2', senderId: 'carol')]);
    answerDeletes();

    delete('m2', MessageDeleteScope.me);
    w.dispose();
    await wait(t, atOnce);
    expect(sent(), ['PUT /messages/m2/hidden']);
  });

  testWidgets("a task surface's deletes share the workspace's Undo toast, and "
      'closing the surface ends none of them', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [own('m1')]);
    answerDeletes();
    refuse('PUT /messages/m2/hidden', 500, 'internal');
    // A task's thread surface: its own workspace on the session's client.
    final surface = WorkspaceController(w.client, ownsClient: false)
      ..server = w.server;
    addTearDown(surface.dispose);
    final ledger = surface.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      own('m2', senderId: 'carol'),
    ], expectedGeneration: ledger.generation);

    delete('m1', MessageDeleteScope.everyone);
    MessageDeleteUndo.of(surface).start(
      page,
      RaftMessage(ledger.message('c1', 'm2')!),
      MessageDeleteScope.me,
    );
    expect(toasts.title, 'Deleted 2 messages');
    surface.dispose();
    await wait(t, atOnce);
    expect(sent(), isEmpty, reason: 'the session goes on: they wait');
    expect(toasts.title, 'Deleted 2 messages');
    await wait(t, undoWait);
    expect(sent(), ['DELETE /messages/m1', 'PUT /messages/m2/hidden']);
    expect(shown()['m1'], isTrue);
    expect(
      toasts.title,
      "Couldn't delete the message for you. Try again.",
      reason: 'the refusal still shows on this server',
    );
    await wait(t, const Duration(seconds: 8));
  });

  testWidgets('deletes made only in a task surface go when the workspace '
      'that owns the session goes, and show nothing after', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, []);
    answerDeletes();
    final surface = WorkspaceController(w.client, ownsClient: false)
      ..server = w.server;
    addTearDown(surface.dispose);
    final ledger = surface.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      own('m2', senderId: 'carol'),
    ], expectedGeneration: ledger.generation);

    MessageDeleteUndo.of(surface).start(
      page,
      RaftMessage(ledger.message('c1', 'm2')!),
      MessageDeleteScope.me,
    );
    expect(toasts.title, 'Deleted for you');
    w.dispose();
    await wait(t, atOnce);
    expect(sent(), ['PUT /messages/m2/hidden']);
    await wait(t, const Duration(seconds: 8));
    expect(toasts.title, isNull, reason: 'no failure once the session went');
  });

  testWidgets('a borrowed presentation shares the Undo toast, and a refusal '
      'after it closes still brings the row back', (t) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    await open(t, [
      own('m1', left: const Duration(seconds: 20)),
      own('m2', senderId: 'carol'),
    ]);
    answerDeletes();
    refuse('DELETE /messages/m1', 409, 'message_mutation_window_expired');
    // A route-local presentation borrowing this workspace's rows.
    final mirror = WorkspaceController(
      w.client,
      presentationSource: w,
      ownsClient: false,
    );
    addTearDown(mirror.dispose);

    delete('m2', MessageDeleteScope.me);
    MessageDeleteUndo.of(mirror)
        .start(page, stored('m1'), MessageDeleteScope.everyone);
    expect(toasts.title, 'Deleted 2 messages');
    expect(shown()['m1'], isTrue);
    mirror.dispose();
    toasts.pause(true);
    await wait(t, const Duration(seconds: 17));
    expect(sent(), ['DELETE /messages/m1']);
    expect(shown()['m1'], isFalse, reason: 'the refused row is back');
    toasts.clear();
    await wait(t, atOnce);
    expect(
      toasts.title,
      "Sent more than 2 minutes ago, so it can't be deleted",
    );
    await wait(t, const Duration(seconds: 8));
  });

  testWidgets('Sign out in the app sends a waiting delete before the session '
      'is cleared', (t) async {
    final f = RootFixture();
    f.overrides['PUT /messages/ma/hidden'] = (_) => {
      'messageId': 'ma',
      'channelId': 'ca',
      'hidden': true,
    };
    await f.mount(t, 'light', 1280);
    addTearDown(() => f.close(t));
    await t.tap(find.byKey(const ValueKey('global-server-a')));
    await f.flush(t);
    final workspace = f.workspace(t);
    final row = workspace.messageDomain.ledger.message('ca', 'ma')!;
    MessageDeleteUndo.of(workspace).start(
      t.element(find.byType(WorkspaceView)),
      RaftMessage(row),
      MessageDeleteScope.me,
    );
    expect(
      f.adapter.calls.where((c) => c.path.startsWith('/messages/ma/')),
      isEmpty,
    );

    final signingOut = t
        .widget<WorkspaceView>(find.byType(WorkspaceView))
        .onLogout();
    var signedOut = false;
    final done = signingOut.whenComplete(() => signedOut = true);
    for (var i = 0; i < 20 && !signedOut; i++) {
      await f.flush(t);
    }
    await done;
    final sent = f.adapter.calls
        .where((c) => c.path == '/messages/ma/hidden')
        .toList();
    expect([for (final c in sent) c.method], ['PUT']);
    expect(sent.single.headers['Authorization'], 'Bearer fixture-only');
    expect(sent.single.headers['X-Server-Id'], 'a');
  });
}
