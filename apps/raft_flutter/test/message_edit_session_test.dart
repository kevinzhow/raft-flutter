import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/message_edit_session.dart';

import 'message_presentation_test.dart' show MessageAdapter;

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

  void emit(String name, Object? payload) => live.add(RaftEvent(name, payload));
}

/// Editing your own message (#proj-chat:#55, design 2b), the session without
/// its UI. Web: components/message/useMessageEditor.tsx and
/// store/messageEditStore.ts, which have no tests of their own; the cases
/// follow their code.
void main() {
  late DateTime now;
  late _Client client;
  late MessageAdapter api;
  late WorkspaceController w;
  late BuildContext page;
  late MessageEditSession session;
  late List<MessageEditEnded> toasts;

  const expiredNotice =
      "Sent more than 2 minutes ago, so it can't be edited. Your edited text "
      'is in the box, to send as a new message.';
  const limitNotice =
      "This message has been edited 10 times and can't be edited again. Your "
      'edited text is in the box, to send as a new message.';
  const deletedNotice =
      'This message was deleted on another device. Your edited text is in '
      'the box.';

  /// Alice's own message, in c1 unless named, sent 30 s ago (the server's
  /// 2-minute window).
  Map<String, dynamic> own(
    String id,
    String content, {
    String channel = 'c1',
  }) => {
    'id': id,
    'channelId': channel,
    'seq': id.hashCode & 0xffff,
    'senderId': 'alice',
    'senderType': 'user',
    'senderName': 'alice',
    'messageType': 'chat',
    'createdAt': now
        .subtract(const Duration(seconds: 30))
        .toUtc()
        .toIso8601String(),
    'mutableUntil': now
        .add(const Duration(seconds: 90))
        .toUtc()
        .toIso8601String(),
    'content': content,
  };

  Future<void> mount(WidgetTester t, {Locale? locale}) async {
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    api = MessageAdapter();
    api.routes['POST /auth/login'] = (_) => {
      'accessToken': 'fixture-only',
      'refreshToken': 'fixture-only',
      'user': {'id': 'alice'},
    };
    // Made outside the test's fake clock, as fixture() in
    // message_presentation_test.dart is.
    await t.runAsync(() async {
      client = _Client(api);
      await client.login('fixture', 'fixture');
      client.selectServer('s1');
      w = WorkspaceController(client);
    });
    addTearDown(client.live.close);
    addTearDown(w.dispose);
    w.server = RaftRecord({'id': 's1', 'role': 'member'});
    w.channel = RaftChannel({'id': 'c1', 'name': 'one', 'joined': true});
    w.channels = [
      w.channel!,
      RaftChannel({'id': 'c2', 'name': 'two', 'joined': true}),
    ];
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      own('m1', 'Hello'),
      own('m2', 'Second'),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
    session = MessageEditSession.of(w);
    toasts = [];
    final listening = session.toasts.listen(toasts.add);
    addTearDown(listening.cancel);
    await t.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (context) {
            page = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
  }

  RaftMessage stored(String id) =>
      RaftMessage(w.messageDomain.ledger.message('c1', id)!);

  MessageEdit begin(
    String id, {
    String scope = 'c1',
    MessageEditSurface surface = MessageEditSurface.inline,
  }) =>
      session.start(page, stored(id), composerScope: scope, surface: surface)!;

  /// The server's copy at the start of an edit.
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

  (int, Object?) refused(
    int status,
    String code, [
    Map<String, Object?> extra = const {},
  ]) => (status, {'code': code, 'error': code, ...extra});

  void answerOpen(String id, String content, int revision) =>
      api.routes['GET /messages/$id/edit'] = (_) => copy(content, revision);

  /// The mutation requests, in order.
  List<String> sent() => [
    for (final call in api.calls)
      if (call.path.startsWith('/messages/')) '${call.method} ${call.path}',
  ];

  List<Map> patches() => [
    for (final call in api.calls)
      if (call.method == 'PATCH') call.data as Map,
  ];

  /// "At once": the request's own turn through the client, no more.
  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
  }

  /// Saves and waits for the answer.
  Future<MessageEditKept?> save(
    WidgetTester t,
    MessageEdit edit,
    String content,
  ) async {
    final saving = edit.save(content);
    await settle(t);
    return saving;
  }

  /// What the conversation shows for [id].
  String shown(String id) {
    w.notifyListeners();
    return w.messageDomain.timeline().firstWhere((m) => m.id == id).content;
  }

  /// A task's panel: its own workspace on the session's client
  /// (task_surface_controller.dart), holding the same rows.
  WorkspaceController panel() {
    final surface = WorkspaceController(client, ownsClient: false)
      ..server = w.server
      ..channel = w.channels[0]
      ..channels = [...w.channels];
    addTearDown(surface.dispose);
    final ledger = surface.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      own('m1', 'Hello'),
      own('m2', 'Second'),
    ], expectedGeneration: ledger.generation);
    return surface;
  }

  MessageEdit beginIn(WorkspaceController surface, String id) =>
      MessageEditSession.of(surface).start(
        page,
        RaftMessage(surface.messageDomain.ledger.message('c1', id)!),
        composerScope: 'c1',
        surface: MessageEditSurface.inline,
      )!;

  /// A change the workspace learns without a live event (the sync log after
  /// being away: workspace_live_sync.dart `applyMessage`, `hideMessage`).
  void learn(String name, Map<String, Object?> payload) {
    if (w.messageDomain.session.messages.consumeMessageEvent(
      RaftEvent(name, payload),
    )) {
      w.notifyListeners();
    }
  }

  /// Another device changed or deleted the message (server `message:updated`).
  void updatedElsewhere(String id, Map<String, Object?> change) =>
      client.emit('message:updated', {...own(id, 'unused'), ...change});

  testWidgets('opening shows the visible text at once and Save waits for the '
      "server's copy (useMessageEditor.tsx:166-180, :304-305)", (t) async {
    await mount(t);
    final answer = Completer<Object?>();
    api.routes['GET /messages/m1/edit'] = (_) => answer.future;

    final edit = begin('m1');
    expect(session.open, same(edit));
    expect(edit.text, 'Hello');
    expect(edit.openedText, 'Hello');
    expect(edit.base, isNull);
    expect(edit.canSave, isFalse);
    await settle(t);
    final early = await save(t, edit, 'Hello there');
    expect(early?.refusal, MessageEditRefusal.notReady);
    expect(sent(), ['GET /messages/m1/edit'], reason: 'nothing to save from');

    answer.complete(copy('Hello', 3));
    await settle(t);
    expect(edit.base, (content: 'Hello', bodyRevision: BigInt.from(3)));
    expect(edit.conflict, isNull);
    expect(edit.canSave, isTrue);
    expect(edit.text, 'Hello');
  });

  testWidgets("an untouched box takes the server's text silently; a changed "
      'one shows the conflict (useMessageEditor.tsx:173-180)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello, as the server has it', 3);
    final untouched = begin('m1');
    await settle(t);
    expect(untouched.text, 'Hello, as the server has it');
    expect(untouched.openedText, 'Hello, as the server has it');
    expect(untouched.seed, 1, reason: 'the box re-reads its text');
    expect(untouched.conflict, isNull);
    expect(untouched.canSave, isTrue);

    final answer = Completer<Object?>();
    api.routes['GET /messages/m2/edit'] = (_) => answer.future;
    final touched = begin('m2');
    touched.updateText('Mine');
    answer.complete(copy('Theirs', 5));
    await settle(t);
    final theirs = (content: 'Theirs', bodyRevision: BigInt.from(5));
    expect(touched.text, 'Mine', reason: 'what was typed stays');
    expect(touched.seed, 0);
    expect(touched.conflict, theirs);
    expect(touched.base, theirs);
    expect(touched.canSave, isFalse, reason: 'the conflict is settled first');
    expect(
      (await save(t, touched, 'Mine'))?.refusal,
      MessageEditRefusal.notReady,
    );
    expect(patches(), isEmpty);
  });

  testWidgets("the server's copy leaves a quote's words out of every "
      'same-conversation quote (shared/quoteReply.ts '
      'projectInlineQuoteContent): the visible words stay, untouched or '
      'not, and a real difference is still one', (t) async {
    await mount(t);
    const shown = '> Hello there\n> msg=abcdef12\n\nMy reply';
    const placeholder =
        '> (quoted message unavailable)\n> msg=abcdef12\n\nMy reply';
    w.messageDomain.ledger.ingest([
      own('q1', shown),
      own('q2', shown),
      own('q3', shown),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2', 'q1', 'q2', 'q3'};
    final base = (content: shown, bodyRevision: BigInt.from(4));

    answerOpen('q1', placeholder, 4);
    final untouched = begin('q1');
    await settle(t);
    expect(untouched.text, shown);
    expect(untouched.seed, 0, reason: 'nothing to re-read');
    expect(untouched.conflict, isNull);
    expect(untouched.base, base);
    expect(await save(t, untouched, shown), isNull);
    expect(patches(), isEmpty, reason: 'unchanged: no edit');

    api.routes['GET /messages/q2/edit'] = (_) =>
        Future.value(copy(placeholder, 4));
    final touched = begin('q2');
    touched.updateText('$shown!');
    await settle(t);
    expect(touched.text, '$shown!');
    expect(touched.conflict, isNull);
    expect(touched.base, base);

    // Another device changed the reply itself: that is the conflict.
    answerOpen(
      'q3',
      '> (quoted message unavailable)\n> msg=abcdef12\n\nTheir reply',
      5,
    );
    final changed = begin('q3');
    changed.updateText('$shown!');
    await settle(t);
    expect(changed.conflict?.bodyRevision, BigInt.from(5));
  });

  testWidgets('saving the text it was made from sends nothing and closes '
      '(useMessageEditor.tsx:220-223)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final edit = begin('m1');
    await settle(t);
    expect(await save(t, edit, 'Hello'), isNull);
    expect(session.open, isNull);
    expect(sent(), ['GET /messages/m1/edit']);
    expect(toasts, isEmpty);
    expect(stored('m1').editedAt, isNull, reason: 'no "(edited)"');
  });

  testWidgets('a save sends the revision it was made from and a request id, '
      'closes, and the row shows the new text (useMessageEditor.tsx:217-244)', (
    t,
  ) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 4);
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Hello, edited');
    expect(await save(t, edit, 'Hello, edited'), isNull);

    expect(patches().single['content'], 'Hello, edited');
    expect(patches().single['expectedRevision'], '3');
    expect(
      patches().single['requestId'],
      isA<String>().having((s) => s.isEmpty, 'empty', isFalse),
    );
    expect(session.open, isNull, reason: 'saved: the box closes');
    expect(stored('m1').bodyRevision, BigInt.from(4));
    expect(stored('m1').editedAt, isNotNull);
    expect(shown('m1'), 'Hello, edited');
    expect(toasts, isEmpty);
  });

  testWidgets(
    'its own echo while saving is not another device; an echo of a '
    'save whose answer was lost counts as saved (useMessageEditor.tsx:200-210)',
    (t) async {
      await mount(t);
      answerOpen('m1', 'Hello', 3);
      final answer = Completer<Object?>();
      api.routes['PATCH /messages/m1'] = (_) => answer.future;
      final edit = begin('m1');
      await settle(t);
      edit.updateText('v2');
      final saving = edit.save('v2');
      await settle(t);
      expect(edit.saving, isTrue);
      updatedElsewhere('m1', {'content': 'v2', 'bodyRevision': '4'});
      expect(edit.conflict, isNull, reason: 'our own echo');
      answer.complete(saved('m1', 4));
      await settle(t);
      expect(await saving, isNull);
      expect(session.open, isNull);

      // The answer is lost (no connection); the message says what was tried.
      answerOpen('m2', 'Second', 1);
      api.routes['PATCH /messages/m2'] = (_) =>
          throw DioException.connectionError(
            requestOptions: RequestOptions(path: '/messages/m2'),
            reason: 'offline',
          );
      final again = begin('m2');
      await settle(t);
      again.updateText('Second, edited');
      expect(
        (await save(t, again, 'Second, edited'))?.refusal,
        MessageEditRefusal.failed,
      );
      expect(session.open, same(again));
      updatedElsewhere('m2', {
        'content': 'Second, edited',
        'bodyRevision': '2',
      });
      expect(session.open, isNull, reason: 'landed after all: no conflict');
      expect(toasts, isEmpty);
    },
  );

  testWidgets('text typed while a save is on its way stays, made from the '
      'saved revision (useMessageEditor.tsx:106-120)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final answer = Completer<Object?>();
    api.routes['PATCH /messages/m1'] = (_) => answer.future;
    final edit = begin('m1');
    await settle(t);
    edit.updateText('v2');
    final saving = edit.save('v2');
    await settle(t);
    edit.updateText('v3, typed while saving');
    answer.complete(saved('m1', 4));
    await settle(t);
    expect(await saving, isNull);
    expect(session.open, same(edit), reason: 'the new text stays open');
    expect(edit.text, 'v3, typed while saving');
    expect(edit.base, (content: 'v2', bodyRevision: BigInt.from(4)));
    expect(edit.conflict, isNull, reason: 'the change was ours');
    expect(edit.saving, isFalse);

    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 5);
    expect(await save(t, edit, 'v3, typed while saving'), isNull);
    expect(patches().last['expectedRevision'], '4');
    expect(session.open, isNull);
  });

  testWidgets('a retry of the same text from the same revision keeps its '
      'request id; other text gets a new one (useMessageEditor.tsx:224-229)', (
    t,
  ) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    api.routes['PATCH /messages/m1'] = (_) => refused(500, 'internal');
    final edit = begin('m1');
    await settle(t);
    for (final text in ['v2', 'v2', 'v3']) {
      expect((await save(t, edit, text))?.refusal, MessageEditRefusal.failed);
    }
    final ids = [for (final body in patches()) body['requestId']];
    expect(ids[1], ids[0]);
    expect(ids[2], isNot(ids[0]));
    expect(session.open, same(edit), reason: 'a failure keeps the box');
  });

  testWidgets("another device's edit shows the conflict; See current version "
      'takes it; Overwrite with mine saves from its revision '
      '(useMessageEditor.tsx:211-213, :266-280)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Mine');
    updatedElsewhere('m1', {'content': 'Theirs', 'bodyRevision': '5'});
    expect(edit.conflict, (content: 'Theirs', bodyRevision: BigInt.from(5)));
    expect(edit.canSave, isFalse);
    updatedElsewhere('m1', {'content': 'Older', 'bodyRevision': '4'});
    expect(edit.conflict?.content, 'Theirs', reason: 'an older copy loses');
    updatedElsewhere('m2', {'content': 'Other', 'bodyRevision': '9'});
    expect(edit.conflict?.content, 'Theirs', reason: 'another message');

    edit.showCurrent();
    expect(edit.text, 'Theirs');
    expect(edit.openedText, 'Theirs');
    expect(edit.base, (content: 'Theirs', bodyRevision: BigInt.from(5)));
    expect(edit.conflict, isNull);
    expect(edit.seed, 1);

    edit.updateText('Mine again');
    updatedElsewhere('m1', {'content': 'Theirs again', 'bodyRevision': '6'});
    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 7);
    final overwriting = edit.overwrite();
    await settle(t);
    expect(await overwriting, isNull);
    expect(patches().single['content'], 'Mine again');
    expect(patches().single['expectedRevision'], '6');
    expect(session.open, isNull);
    expect(shown('m1'), 'Mine again');
  });

  testWidgets('Save takes the text it is given, typed into the box or not '
      '(Martin P2-3 on #969)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 4);
    final edit = begin('m1');
    await settle(t);
    expect(await save(t, edit, 'Hello, edited'), isNull);
    expect(session.open, isNull, reason: 'saved: the box closes');

    answerOpen('m1', 'Hello, edited', 4);
    api.routes['PATCH /messages/m1'] = (_) =>
        refused(409, 'message_mutation_window_expired');
    final again = begin('m1');
    await settle(t);
    expect(await save(t, again, 'Edited again'), isNull);
    expect(w.drafts['c1'], 'Edited again', reason: 'the text is kept');
  });

  testWidgets("a save the server refused, or one left for another device's "
      'version, is not ours when a later edit says the same (Martin P2-4 on '
      '#969)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    api.routes['PATCH /messages/m1'] = (_) => refused(
      409,
      'message_revision_conflict',
      {'bodyRevision': '4', 'content': 'Theirs'},
    );
    final edit = begin('m1');
    await settle(t);
    edit.updateText('v2');
    expect((await save(t, edit, 'v2'))?.refusal, MessageEditRefusal.conflict);
    updatedElsewhere('m1', {'content': 'v2', 'bodyRevision': '5'});
    expect(session.open, same(edit));
    expect(edit.conflict, (content: 'v2', bodyRevision: BigInt.from(5)));

    // The answer was lost, then See current version: what was tried is over.
    answerOpen('m2', 'Second', 1);
    api.routes['PATCH /messages/m2'] = (_) =>
        throw DioException.connectionError(
          requestOptions: RequestOptions(path: '/messages/m2'),
          reason: 'offline',
        );
    final again = begin('m2');
    await settle(t);
    again.updateText('v2');
    expect((await save(t, again, 'v2'))?.refusal, MessageEditRefusal.failed);
    updatedElsewhere('m2', {'content': 'Theirs', 'bodyRevision': '2'});
    again.showCurrent();
    again.updateText('Brand new');
    updatedElsewhere('m2', {'content': 'v2', 'bodyRevision': '3'});
    expect(again.conflict, (content: 'v2', bodyRevision: BigInt.from(3)));
    expect(again.text, 'Brand new');
  });

  testWidgets('what the workspace heard while opening or saving is read as '
      'it settles (Martin P2-5 on #969)', (t) async {
    await mount(t);
    final opening = Completer<Object?>();
    api.routes['GET /messages/m1/edit'] = (_) => opening.future;
    final edit = begin('m1')..updateText('Mine');
    learn('message:updated', {...own('m1', 'Theirs'), 'bodyRevision': '4'});
    opening.complete(copy('Hello', 3));
    await settle(t);
    expect(edit.conflict, (content: 'Theirs', bodyRevision: BigInt.from(4)));
    expect(edit.canSave, isFalse);
    edit.cancel();

    // Our own save's echo, heard before its answer was lost.
    answerOpen('m2', 'Second', 1);
    final reply = Completer<Object?>();
    api.routes['PATCH /messages/m2'] = (_) => reply.future;
    final again = begin('m2');
    await settle(t);
    again.updateText('v2');
    final saving = again.save('v2');
    await settle(t);
    learn('message:updated', {...own('m2', 'v2'), 'bodyRevision': '2'});
    reply.completeError(
      DioException.connectionError(
        requestOptions: RequestOptions(path: '/messages/m2'),
        reason: 'dropped after it was saved',
      ),
    );
    await settle(t);
    expect(await saving, isNull, reason: 'it landed: nothing to say');
    expect(session.open, isNull);
    expect(toasts, isEmpty);
  });

  testWidgets('a save whose echo came while it was on its way and whose '
      'answer was then lost landed: with newer text typed meanwhile, the box '
      'stays on its revision and no failure is said (Martin P3 on #969)', (
    t,
  ) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final reply = Completer<Object?>();
    api.routes['PATCH /messages/m1'] = (_) => reply.future;
    final edit = begin('m1');
    await settle(t);
    edit.updateText('v2');
    final saving = edit.save('v2');
    await settle(t);
    updatedElsewhere('m1', {'content': 'v2', 'bodyRevision': '4'});
    edit.updateText('v3, typed while saving');
    reply.completeError(
      DioException.connectionError(
        requestOptions: RequestOptions(path: '/messages/m1'),
        reason: 'dropped after it was saved',
      ),
    );
    await settle(t);
    expect(await saving, isNull, reason: 'it landed: nothing to say');
    expect(session.open, same(edit), reason: 'the newer text stays open');
    expect(edit.text, 'v3, typed while saving');
    expect(edit.base, (content: 'v2', bodyRevision: BigInt.from(4)));
    expect(edit.conflict, isNull, reason: 'the change was ours');
    expect(toasts, isEmpty);

    api.routes['PATCH /messages/m1'] = (_) => saved('m1', 5);
    expect(await save(t, edit, 'v3, typed while saving'), isNull);
    expect(patches().last['expectedRevision'], '4');
    expect(session.open, isNull);
  });

  testWidgets('past the window, at the edit limit or deleted elsewhere, '
      'changed text goes to the composer before the draft, once, with its '
      'notice until the draft is sent or emptied '
      '(messageEditStore.ts:116-124, :150-153; useMessageEditor.tsx:126-140)', (
    t,
  ) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    for (final (code, notice, draft, merged) in [
      (
        'message_mutation_window_expired',
        expiredNotice,
        'My draft',
        'Edited\n\nMy draft',
      ),
      ('edit_limit_reached', limitNotice, '  ', 'Edited'),
      ('message_deleted', deletedNotice, '', 'Edited'),
    ]) {
      w.saveDraft(draft);
      expect(w.composerErrorFor(), isNull, reason: 'nothing handed yet');
      api.routes['PATCH /messages/m1'] = (_) =>
          refused(409, code, {'mutationWindowMs': 120000});
      final edit = begin('m1');
      await settle(t);
      edit.updateText('Edited');
      expect(await save(t, edit, 'Edited'), isNull, reason: code);
      expect(session.open, isNull, reason: code);
      expect(w.drafts['c1'], merged, reason: code);
      expect(w.composerErrorFor(), notice, reason: code);
      expect(toasts, isEmpty, reason: code);
      w.saveDraft('');
      expect(w.composerErrorFor(), isNull, reason: 'emptied: $code');
    }

    // Leaving the conversation ends the notice; coming back does not bring it
    // back while the text stays in the draft.
    w.saveDraft('Kept');
    api.routes['PATCH /messages/m1'] = (_) =>
        refused(409, 'message_mutation_window_expired');
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Edited');
    await save(t, edit, 'Edited');
    expect(w.composerErrorFor(), expiredNotice);
    w.channel = w.channels[1];
    w.notifyListeners();
    expect(w.composerErrorFor(), isNull);
    w.channel = w.channels[0];
    w.notifyListeners();
    expect(w.drafts['c1'], 'Edited\n\nKept');
    expect(w.composerErrorFor(), isNull, reason: 'reopened: gone');
  });

  testWidgets("the text goes to the edit's own composer even while another "
      'conversation or a thread shows', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    api.routes['PATCH /messages/m1'] = (_) =>
        refused(409, 'message_mutation_window_expired');
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Edited');
    w.channel = w.channels[1];
    w.notifyListeners();
    await save(t, edit, 'Edited');
    expect(w.drafts['c2'], isNull);
    expect(w.composerErrorFor(), isNull, reason: 'not here');
    expect(w.drafts['c1'], 'Edited');
    w.channel = w.channels[0];
    w.notifyListeners();
    expect(w.composerErrorFor(), expiredNotice, reason: 'shown on arrival');

    answerOpen('m2', 'Second', 1);
    final reply = begin('m2', scope: 'thread:root1');
    await settle(t);
    reply.updateText('Reply, edited');
    updatedElsewhere('m2', {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    });
    expect(w.drafts['thread:root1'], 'Reply, edited');
  });

  testWidgets('an edit whose conversation is revoked ends without a word: '
      "a thread reply's text goes to no composer, and a save that lands "
      'shows nowhere (Martin P2-2 on #969)', (t) async {
    await mount(t);
    final ledger = w.messageDomain.ledger;
    for (final (id, channel, answer) in [
      ('m3', 't1', refused(409, 'message_mutation_window_expired')),
      ('m4', 't2', saved('m4', 2)),
    ]) {
      ledger.ingest([
        own(id, 'Reply', channel: channel),
      ], expectedGeneration: ledger.generation);
      answerOpen(id, 'Reply', 1);
      final reply = Completer<Object?>();
      api.routes['PATCH /messages/$id'] = (_) => reply.future;
      final edit = session.start(
        page,
        RaftMessage(ledger.message(channel, id)!),
        composerScope: 'thread:root-$id',
        surface: MessageEditSurface.inline,
      )!;
      await settle(t);
      edit.updateText('Edited reply');
      final saving = edit.save('Edited reply');
      await settle(t);
      w.sessionScope.revokeChannel(channel);
      reply.complete(answer);
      await settle(t);
      expect(await saving, isNull, reason: id);
      expect(session.open, isNull, reason: id);
      expect(w.drafts['thread:root-$id'], isNull, reason: id);
      expect(ledger.message(channel, id), isNull, reason: id);
    }
    expect(toasts, isEmpty);
  });

  testWidgets('the notice speaks the reader language', (t) async {
    await mount(t, locale: const Locale('zh', 'CN'));
    answerOpen('m1', 'Hello', 3);
    api.routes['PATCH /messages/m1'] = (_) =>
        refused(409, 'message_mutation_window_expired');
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Edited');
    await save(t, edit, 'Edited');
    expect(w.composerErrorFor(), '发出已超过 2 分钟，不能再编辑。改好的文字放进了输入框，可以作为新消息发出。');
  });

  testWidgets('save refusals that keep the box: the conflict, too fast at '
      "once with the server's wait, any other failure "
      '(useMessageEditor.tsx:245-256)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Mine');

    api.routes['PATCH /messages/m1'] = (_) => refused(
      409,
      'message_revision_conflict',
      {'bodyRevision': '6', 'content': 'Theirs'},
    );
    expect((await save(t, edit, 'Mine'))?.refusal, MessageEditRefusal.conflict);
    expect(edit.conflict, (content: 'Theirs', bodyRevision: BigInt.from(6)));

    // Overwrite with mine, refused as too fast: the line comes at once, not
    // after waiting the 7 s out, and the request went once.
    api.routes['PATCH /messages/m1'] = (_) => (
      429,
      {'code': 'rate_limited', 'error': 'Too many edits.'},
      {'retry-after': '7'},
    );
    MessageEditKept? kept;
    unawaited(edit.overwrite().then((value) => kept = value));
    expect(edit.conflict, isNull);
    await settle(t);
    expect(kept, (refusal: MessageEditRefusal.rateLimited, retrySeconds: 7));
    expect(patches(), hasLength(2));
    expect(patches().last['expectedRevision'], '6', reason: 'made on theirs');

    // No wait named: the line says a minute, as Web's does (Martin P3-1 on
    // #969).
    api.routes['PATCH /messages/m1'] = (_) => (
      429,
      {'code': 'rate_limited', 'error': 'Too many edits.'},
      const <String, String>{},
    );
    expect(await save(t, edit, 'Mine'), (
      refusal: MessageEditRefusal.rateLimited,
      retrySeconds: 60,
    ));

    for (final answer in [
      refused(400, 'invalid_request'),
      refused(409, 'idempotency_conflict'),
      refused(500, 'internal'),
    ]) {
      api.routes['PATCH /messages/m1'] = (_) => answer;
      expect((await save(t, edit, 'Mine'))?.refusal, MessageEditRefusal.failed);
    }
    expect(session.open, same(edit));
    expect(edit.text, 'Mine');
    expect(toasts, isEmpty);
    expect(w.drafts['c1'], isNull);
  });

  testWidgets('a save refused for posting or for the message itself ends the '
      'edit with its toast (useMessageEditor.tsx:141-160)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    for (final (code, status, toast) in [
      ('channel_read_only', 403, MessageEditToast.readOnly),
      ('message_not_found', 404, MessageEditToast.unavailable),
      ('edit_unavailable', 409, MessageEditToast.unavailable),
    ]) {
      toasts.clear();
      api.routes['PATCH /messages/m1'] = (_) => refused(status, code);
      final edit = begin('m1');
      await settle(t);
      edit.updateText('Edited');
      expect(await save(t, edit, 'Edited'), isNull, reason: code);
      expect(session.open, isNull, reason: code);
      expect(toasts, [
        (
          toast: toast,
          copyText: toast == MessageEditToast.readOnly ? 'Edited' : null,
        ),
      ], reason: code);
      expect(w.drafts['c1'], isNull, reason: code);
    }
  });

  testWidgets('refusals while opening: an untouched box ends with a toast, a '
      'changed one keeps its text (useMessageEditor.tsx:126-164, :181-186)', (
    t,
  ) async {
    await mount(t);
    for (final (code, status, typed, toast, draft) in [
      (
        'message_mutation_window_expired',
        409,
        false,
        MessageEditToast.unavailable,
        null,
      ),
      ('edit_limit_reached', 409, false, MessageEditToast.unavailable, null),
      ('message_deleted', 409, false, MessageEditToast.unavailable, null),
      ('message_not_found', 404, false, MessageEditToast.unavailable, null),
      ('channel_read_only', 403, false, MessageEditToast.readOnly, null),
      ('internal', 500, false, MessageEditToast.openFailed, null),
      ('channel_read_only', 403, true, MessageEditToast.readOnly, null),
      ('message_mutation_window_expired', 409, true, null, 'Edited'),
      ('message_deleted', 409, true, null, 'Edited'),
    ]) {
      toasts.clear();
      w.saveDraft('');
      final answer = Completer<Object?>();
      api.routes['GET /messages/m1/edit'] = (_) => answer.future;
      begin('m1').updateText(typed ? 'Edited' : 'Hello');
      answer.complete(refused(status, code));
      await settle(t);
      final why = '$code${typed ? ', typed' : ''}';
      expect(session.open, isNull, reason: why);
      expect(toasts, [
        if (toast != null)
          (
            toast: toast,
            copyText: toast == MessageEditToast.readOnly && typed
                ? 'Edited'
                : null,
          ),
      ], reason: why);
      expect(w.drafts['c1'] ?? '', draft ?? '', reason: why);
    }
  });

  testWidgets('another device deleting it ends the edit: changed text goes '
      'to the composer, unchanged text just closes '
      '(useMessageEditor.tsx:192-199)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final deleted = {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
      'content': 'This message was deleted by its author.',
    };

    begin('m1');
    await settle(t);
    updatedElsewhere('m1', deleted);
    expect(session.open, isNull);
    expect(w.drafts['c1'], isNull, reason: 'nothing changed: nothing kept');
    expect(w.composerErrorFor(), isNull);

    begin('m1').updateText('Edited');
    updatedElsewhere('m1', deleted);
    expect(session.open, isNull);
    expect(w.drafts['c1'], 'Edited');
    expect(w.composerErrorFor(), deletedNotice);
    await settle(t);
    expect(toasts, isEmpty, reason: 'the late copies change nothing');
  });

  testWidgets('hiding it on another device leaves the edit open, as on Web '
      '(messageHiddenForMe.ts:47-54 reaches no edit)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    answerOpen('m2', 'Second', 1);
    for (final (id, keepsReplies) in [('m1', false), ('m2', true)]) {
      final edit = begin(id)..updateText('Edited');
      await settle(t);
      final hidden = {
        'messageId': id,
        'channelId': 'c1',
        'hidden': true,
        if (keepsReplies) 'hiddenForMe': true,
      };
      client.emit('message:hidden', hidden);
      learn('message:hidden', hidden);
      expect(session.open, same(edit), reason: id);
      expect(edit.text, 'Edited', reason: id);
      expect(w.drafts['c1'], isNull, reason: id);
      expect(w.composerErrorFor(), isNull, reason: id);
    }
    expect(toasts, isEmpty);
  });

  testWidgets('an edit or a delete learned from the sync log after being '
      'away, not a live event, reaches the open edit (Web '
      'messageUpdatedApply.ts: one path for both)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Mine');
    learn('message:updated', {
      ...own('m1', 'Theirs'),
      'bodyRevision': '5',
      'editedAt': now.toUtc().toIso8601String(),
    });
    expect(edit.conflict, (content: 'Theirs', bodyRevision: BigInt.from(5)));
    expect(edit.text, 'Mine');

    edit.cancel();
    w.saveDraft('Draft');
    final again = begin('m1');
    await settle(t);
    again.updateText('Edited');
    learn('message:updated', {
      ...own('m1', 'This message was deleted by its author.'),
      'bodyRevision': '6',
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    });
    expect(session.open, isNull);
    expect(w.drafts['c1'], 'Edited\n\nDraft');
    expect(w.composerErrorFor(), deletedNotice);
    expect(toasts, isEmpty);
  });

  testWidgets('the text goes to the composer once when the refusal and the '
      'delete echo both arrive', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    answerOpen('m2', 'Second', 1);
    final deleted = {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    };
    for (final (id, echoFirst) in [('m1', true), ('m2', false)]) {
      w.saveDraft('Draft');
      final answer = Completer<Object?>();
      api.routes['PATCH /messages/$id'] = (_) => answer.future;
      final edit = begin(id);
      await settle(t);
      edit.updateText('Edited');
      final saving = edit.save('Edited');
      await settle(t);
      if (echoFirst) updatedElsewhere(id, deleted);
      answer.complete(refused(409, 'message_deleted'));
      await settle(t);
      if (!echoFirst) updatedElsewhere(id, deleted);
      expect(await saving, isNull);
      expect(
        w.drafts['c1'],
        'Edited\n\nDraft',
        reason: 'echo first: $echoFirst',
      );
      expect(toasts, isEmpty);
    }
  });

  testWidgets('opening another edit ends the first; a late answer for the '
      'first changes nothing (messageEditStore.ts:62-80)', (t) async {
    await mount(t);
    final first = Completer<Object?>();
    api.routes['GET /messages/m1/edit'] = (_) => first.future;
    answerOpen('m2', 'Second', 1);
    final one = begin('m1');
    one.updateText('Typed in the first');
    final two = begin('m2', surface: MessageEditSurface.composer);
    expect(session.open, same(two));
    expect(two.surface, MessageEditSurface.composer);
    first.complete(refused(409, 'message_deleted'));
    await settle(t);
    expect(session.open, same(two));
    expect(one.base, isNull);
    expect(toasts, isEmpty);
    expect(w.drafts['c1'], isNull, reason: 'the first edit is over');
    expect(two.base, (content: 'Second', bodyRevision: BigInt.one));
  });

  testWidgets('a server switch ends the edit and drops what its answers would '
      'show (messageEditStore.ts:155-158)', (t) async {
    await mount(t);
    void switchServer() {
      w.beginServerSelectionProjection(RaftRecord({'id': 's2'}));
      w.notifyListeners();
    }

    // Still opening.
    final opening = Completer<Object?>();
    api.routes['GET /messages/m1/edit'] = (_) => opening.future;
    final early = begin('m1');
    switchServer();
    expect(session.open, isNull);
    opening.complete(refused(409, 'message_deleted'));
    await settle(t);
    expect(early.base, isNull);
    expect(toasts, isEmpty);

    // Saving: neither a refusal's hand-off nor a saved row shows.
    w.beginServerSelectionProjection(RaftRecord({'id': 's1'}));
    w.notifyListeners();
    for (final answer in [
      refused(409, 'message_mutation_window_expired'),
      saved('m1', 4),
    ]) {
      answerOpen('m1', 'Hello', 3);
      final reply = Completer<Object?>();
      api.routes['PATCH /messages/m1'] = (_) => reply.future;
      final edit = begin('m1');
      await settle(t);
      edit.updateText('Edited');
      final saving = edit.save('Edited');
      await settle(t);
      switchServer();
      expect(session.open, isNull);
      reply.complete(answer);
      await settle(t);
      expect(await saving, isNull);
      expect(w.drafts['c1'], isNull);
      expect(w.composerErrorFor(), isNull);
      expect(toasts, isEmpty);
      expect(stored('m1').content, 'Hello');
      w.beginServerSelectionProjection(RaftRecord({'id': 's1'}));
      w.notifyListeners();
    }
  });

  testWidgets('signing out drops the answers; the workspace going ends the '
      'edit and leaves nothing listening', (t) async {
    await mount(t);
    final opening = Completer<Object?>();
    api.routes['GET /messages/m1/edit'] = (_) => opening.future;
    final edit = begin('m1')..updateText('Edited');
    unawaited(client.logout());
    expect(session.open, isNull, reason: 'the sign-out ends it at once');
    opening.complete(refused(409, 'message_mutation_window_expired'));
    await settle(t);
    expect(edit.base, isNull);
    expect(w.drafts['c1'], isNull);
    expect(toasts, isEmpty);

    final message = stored('m1');
    w.dispose();
    expect(session.open, isNull);
    expect(client.live.hasListener, isFalse);
    expect(
      MessageEditSession.of(w).start(
        page,
        message,
        composerScope: 'c1',
        surface: MessageEditSurface.inline,
      ),
      isNull,
      reason: 'a workspace that is gone opens no edit',
    );
  });

  testWidgets("a borrowed view edits through its source workspace's session", (
    t,
  ) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final borrowed = WorkspaceController(
      client,
      presentationSource: w,
      ownsClient: false,
    );
    addTearDown(borrowed.dispose);
    expect(MessageEditSession.of(borrowed), same(session));
    final edit = MessageEditSession.of(borrowed).start(
      page,
      stored('m1'),
      composerScope: 'c1',
      surface: MessageEditSurface.inline,
    );
    expect(edit, isNotNull);
    expect(session.open, same(edit));
    borrowed.dispose();
    expect(session.open, same(edit), reason: 'a panel closing ends nothing');
    await settle(t);
    expect(edit!.base, isNotNull);
  });

  testWidgets('one edit per client: opening one in a task panel ends the one '
      'open in the workspace and the other way round; its text goes to the '
      "panel's composer (Web: one edit per tab)", (t) async {
    await mount(t);
    final answer = Completer<Object?>();
    api.routes['GET /messages/m1/edit'] = (_) => answer.future;
    answerOpen('m2', 'Second', 1);
    final surface = panel();
    final there = MessageEditSession.of(surface);
    expect(there, isNot(same(session)));

    final first = begin('m1')..updateText('Typed here');
    final second = beginIn(surface, 'm2');
    expect(session.open, isNull);
    expect(there.open, same(second));
    answer.complete(copy('Hello', 3));
    await settle(t);
    expect(first.base, isNull, reason: 'its late answer changes nothing');
    expect(second.base, (content: 'Second', bodyRevision: BigInt.one));

    second.updateText('Edited there');
    updatedElsewhere('m2', {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    });
    expect(surface.drafts['c1'], 'Edited there');
    expect(w.drafts['c1'], isNull);

    final third = beginIn(surface, 'm2');
    expect(there.open, same(third));
    final fourth = begin('m1');
    expect(there.open, isNull);
    expect(session.open, same(fourth));
    await settle(t);
  });

  testWidgets('closing a task panel ends only the edit opened there', (
    t,
  ) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    answerOpen('m2', 'Second', 1);
    final here = begin('m1');
    await settle(t);
    panel().dispose();
    expect(session.open, same(here), reason: 'not opened there');

    final surface = panel();
    final there = MessageEditSession.of(surface);
    beginIn(surface, 'm2').updateText('Edited');
    await settle(t);
    expect(session.open, isNull);
    surface.dispose();
    expect(there.open, isNull);
    updatedElsewhere('m2', {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    });
    expect(w.drafts['c1'], isNull, reason: 'it ended with its panel');
    expect(session.open, isNull);
  });

  testWidgets('a server switch ends an edit open in a task panel at once, '
      'and it hears nothing after (messageEditStore.ts:155-158; Martin P2-1 '
      'on #969)', (t) async {
    await mount(t);
    answerOpen('m2', 'Second', 1);
    final surface = panel();
    final there = MessageEditSession.of(surface);
    var told = 0;
    there.addListener(() => told++);
    beginIn(surface, 'm2').updateText('Edited');
    await settle(t);
    told = 0;
    w.beginServerSelectionProjection(RaftRecord({'id': 's2'}));
    expect(there.open, isNull, reason: 'before any workspace is told');
    expect(told, 1);
    w.notifyListeners();
    surface.notifyListeners();
    updatedElsewhere('m2', {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    });
    expect(told, 1, reason: 'it hears nothing after');
    expect(surface.drafts['c1'], isNull);
    expect(toasts, isEmpty);
  });

  testWidgets('opening an edit whose closing of the open one ends this '
      'workspace opens nothing (Martin P3-3 on #969)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    final surface = panel();
    final there = MessageEditSession.of(surface);
    final message = RaftMessage(
      surface.messageDomain.ledger.message('c1', 'm2')!,
    );
    begin('m1');
    await settle(t);
    session.addListener(() {
      if (session.open == null) surface.dispose();
    });
    expect(
      there.start(
        page,
        message,
        composerScope: 'c1',
        surface: MessageEditSurface.inline,
      ),
      isNull,
    );
    expect(session.open, isNull);
    expect(there.open, isNull);
  });

  testWidgets('the workspace that owns the client going without a sign-out '
      'ends an edit open in a task panel, and nothing listens after (the '
      'shape of PR3 review R2 P1)', (t) async {
    await mount(t);
    answerOpen('m2', 'Second', 1);
    final surface = panel();
    final there = MessageEditSession.of(surface);
    beginIn(surface, 'm2').updateText('Edited');
    await settle(t);
    w.dispose();
    expect(there.open, isNull);
    updatedElsewhere('m2', {
      'deletedAt': now.toUtc().toIso8601String(),
      'deletedBy': 'author',
    });
    expect(surface.drafts['c1'], isNull, reason: 'it ended: it hears nothing');
    surface.dispose();
    expect(client.live.hasListener, isFalse);
  });

  testWidgets('the box text is never a draft: not stored, not on the Drafts '
      'page, and dropped on cancel (draftStorage.ts:17-18; '
      'messageEditStore.ts:82-88)', (t) async {
    await mount(t);
    answerOpen('m1', 'Hello', 3);
    w.saveDraft('My draft');
    final edit = begin('m1');
    await settle(t);
    edit.updateText('Secret edit');
    expect(w.drafts.values, isNot(contains('Secret edit')));
    edit.cancel();
    expect(session.open, isNull);
    expect(w.drafts, {'c1': 'My draft'});
    expect(w.composerErrorFor(), isNull);
    expect(toasts, isEmpty);
    expect(sent(), ['GET /messages/m1/edit']);
  });
}
