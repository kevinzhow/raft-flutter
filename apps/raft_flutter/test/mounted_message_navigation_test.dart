import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'message_context_transition_test.dart' show row;
import 'message_presentation_test.dart' show fixture, MessageAdapter;
import 'workspace_activity_activation_test.dart' show channelRow;
import 'support/app_services_fixture.dart';

// The held transport returns a real HTTP 404 response. Completing an error
// future across WidgetTester's real/FakeAsync error zones is not an HTTP test.
class HeldMissingContext implements HttpClientAdapter {
  HeldMissingContext(this.delegate, this.release);
  final MessageAdapter delegate;
  final Future<void> release;
  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (request.path != '/messages/context/second') {
      return delegate.fetch(request, stream, cancel);
    }
    delegate.calls.add(request);
    await release;
    return ResponseBody.fromString(
      '{"error":"Missing context"}',
      404,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) => delegate.close(force: force);
}

Future<(WorkspaceController, MessageAdapter)> pageFixture(
  WidgetTester tester,
) async {
  SharedPreferences.setMockInitialValues({});
  final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
  w.loading = false;
  w.messageDomain.ledger.switchServer('s1');
  w.section = 'chat';
  api.routes['GET /servers/s1/setup-projection'] = (_) => {
    'phase': 'complete',
    'surface': 'complete',
    'blocksChat': false,
  };
  api.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
  api.routes['POST /feature-flags/evaluate'] = (_) => {'evaluations': []};
  api.routes['POST /channels/c1/read'] = (_) => {};
  api.routes['POST /channels/c2/read'] = (_) => {};
  api.routes['POST /channels/t1/read'] = (_) => {};
  api.routes['POST /channels/t2/read'] = (_) => {};
  addTearDown(w.dispose);
  return (w, api);
}

Future<void> mountPage(
  WidgetTester tester,
  WorkspaceController w,
  bool dark, {
  double width = 1440,
  double height = 900,
  bool browserHost = kIsWeb,
  TransitionBuilder? builder,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: dark),
      builder: builder,
      home: withAppServices(
        WorkspaceHostScope(
          browser: browserHost,
          child: WorkspaceView(
            controller: w,
            appearance: RaftAppearance(),
            onAppearance: (_) async {},
            onLogout: () async {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> pageFrames(
  WidgetTester tester,
  void Function() check, {
  int count = 6,
}) async {
  for (var frame = 0; frame < count; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    check();
  }
}

List<String> quotePassageMarks(WidgetTester tester, String messageId) {
  final marks = <String>[];
  final body = find.descendant(
    of: find.byKey(ValueKey('message-$messageId')),
    matching: find.byType(RichText),
  );
  for (final rich in tester.widgetList<RichText>(body)) {
    rich.text.visitChildren((span) {
      if (span is RaftBackgroundSpan) marks.add(span.toPlainText());
      return true;
    });
  }
  return marks;
}

void main() {
  for (final showThread in [false, true]) {
    testWidgets(
      showThread
          ? 'reusing the timeline as a thread drops the parent passage flash'
          : 'jumping to a whole quote clears the previous passage flash',
      (tester) async {
        final (w, api) = await pageFixture(tester);
        const target = '0b0b0b0b-0000-4000-8000-000000000002';
        const next = '0c0c0c0c-0000-4000-8000-000000000004';
        const excerpt = 'Release gates are green';
        const whole = 'Second whole message';
        final thread = ValueNotifier(false);
        addTearDown(thread.dispose);
        api.routes['GET /announcements/active'] = (_) => {'announcements': []};
        api.routes['GET /messages/channel/c1'] = (_) => {
          'messages': [
            {...row(target, 'c1', 2), 'content': 'QA. $excerpt. Ship today.'},
            {...row(next, 'c1', 3), 'content': whole},
            for (final (id, seq, short, messageId, text, partial) in [
              ('partial-carrier', 4, '0b0b0b0b', target, excerpt, true),
              ('whole-carrier', 5, '0c0c0c0c', next, whole, false),
            ])
              {
                ...row(id, 'c1', seq),
                'content': '> $text\n> msg=$short\n\nQuote.',
                'resolvedQuotes': {
                  '0': {
                    'messageId': messageId,
                    'shortId': short,
                    'author': {'name': 'Bob', 'type': 'user'},
                    'createdAt': '2026-11-20T10:42:00.000Z',
                    'isPartial': partial,
                  },
                },
              },
          ],
        };
        api.routes['GET /channels/c1/threads/$target'] = (_) => {
          'threadChannelId': 't1',
        };
        api.routes['GET /messages/channel/t1'] = (_) => {
          'messages': [row('reply', 't1', 1)],
        };
        final semantics = tester.ensureSemantics();
        await tester.runAsync(() => w.selectChannel(w.channels.first));
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: withAppServices(
                RaftToastHost(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: thread,
                    builder: (context, value, _) =>
                        RaftChatView(controller: w, thread: value),
                  ),
                ),
              ),
            ),
          ),
        );
        try {
          await tester.pumpAndSettle();
          await tester.tap(
            find
                .bySemanticsLabel(
                  'Quote from Bob: …$excerpt. Go to the quoted message',
                )
                .hitTestable(),
          );
          await tester.pumpAndSettle();
          expect(quotePassageMarks(tester, target), [excerpt]);
          if (showThread) {
            final state = tester.state(find.byType(RaftChatView));
            final parent = w.messageDomain.messages.firstWhere(
              (message) => message.id == target,
            );
            await tester.runAsync(
              () => w.messageDomain.threads.openThread(parent, navigate: false),
            );
            expect(w.threadIdentity?.parentMessageId, target);
            thread.value = true;
            await tester.pumpAndSettle();
            expect(tester.state(find.byType(RaftChatView)), same(state));
          } else {
            await tester.tap(
              find
                  .bySemanticsLabel(
                    'Quote from Bob: $whole. Go to the quoted message',
                  )
                  .hitTestable(),
            );
            await tester.pumpAndSettle();
            expect(w.messageDomain.state.highlightedMessageId, next);
          }
          expect(find.byKey(const ValueKey('message-$target')), findsWidgets);
          expect(quotePassageMarks(tester, target), isEmpty);
        } finally {
          semantics.dispose();
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 3));
        }
      },
    );
  }

  for (final initialStatus in [
    'open',
    'partial',
    'private passage',
    'joint passage',
    'dm passage',
    'joint revoked',
    'loaded',
    'loaded passage',
    'ambiguous passage',
    'edited passage',
    'missing',
    'denied',
    'failed',
    'foreign',
    'thread',
    'stale',
    'stale server',
    'wide thread',
  ]) {
    final type = switch (initialStatus) {
      'private passage' => 'private',
      'joint passage' || 'joint revoked' => 'joint',
      'dm passage' => 'dm',
      _ => 'channel',
    };
    final loaded = initialStatus.startsWith('loaded');
    final partial = !const {
      'open',
      'wide thread',
      'loaded',
      'missing',
    }.contains(initialStatus);
    final available = const {
      'open',
      'partial',
      'private passage',
      'joint passage',
      'dm passage',
      'ambiguous passage',
      'edited passage',
      'wide thread',
    }.contains(initialStatus);

    testWidgets(
      switch (initialStatus) {
        'open' => 'verified channel quote opens its original message',
        'partial' => 'verified channel excerpt opens its original message',
        'private passage' =>
          'verified private channel passage opens its original',
        'joint passage' =>
          'verified joint channel passage opens its local original',
        'dm passage' => 'verified DM passage opens its original message',
        'joint revoked' =>
          'revoking the joint channel drops the current quote proof',
        'wide thread' => 'channel quote preserves the mounted wide thread',
        _ => 'mounted quote handles $initialStatus source',
      },
      (t) async {
        final (w, api) = await pageFixture(t);
        var conversation = w.channels.first;
        if (type != 'channel') {
          final fields = {...conversation.json, 'type': type};
          if (type == 'dm') fields.remove('joined');
          conversation = RaftChannel(fields);
          if (type == 'dm') {
            w.channels = [];
            w.dms = [conversation];
          } else {
            w.channels = [conversation];
            w.channel = conversation;
          }
        }
        const quoted = '0b0b0b0b-0000-4000-8000-000000000002';
        const carrier = 'aaaaaaaa-0000-4000-8000-000000000003';
        const excerpt = 'Release gates are green';
        final originalBody = switch (initialStatus) {
          'ambiguous passage' => '$excerpt. QA report. $excerpt. Ship today.',
          'edited passage' => 'QA report is being updated.',
          _ => partial ? 'QA report. $excerpt. Ship today.' : excerpt,
        };
        var includeQuote = true;
        var status = initialStatus;
        final delayed = Completer<Map<String, dynamic>>();
        final held = status.startsWith('stale');
        final next = RaftChannel({'id': 'c2', 'name': 'two', 'joined': true});
        w.channels = [...w.channels, next];
        api.routes['GET /messages/channel/c2'] = (_) => {
          'messages': [row('second', 'c2', 1)],
        };
        api.routes['GET /announcements/active'] = (_) => {'announcements': []};
        api.routes['GET /messages/channel/c1'] = (_) => {
          if (status == 'wide thread')
            'threadSummariesByParentMessageId': {
              carrier: {'replyCount': 1},
            },
          'messages': [
            if (loaded) {...row(quoted, 'c1', 2), 'content': originalBody},
            if (loaded)
              for (var seq = 3; seq < 32; seq++) row('between-$seq', 'c1', seq),
            {
              ...row(carrier, 'c1', loaded ? 32 : 3),
              'content': '> $excerpt\n> msg=0b0b0b0b\n\nShip today.',
              if (includeQuote)
                'resolvedQuotes': {
                  '0': {
                    'messageId': quoted,
                    'shortId': '0b0b0b0b',
                    'author': {'name': 'Bob', 'type': 'user'},
                    'createdAt': '2026-11-20T10:42:00.000Z',
                    'isPartial': partial,
                  },
                },
            },
          ],
        };
        api.routes['GET /channels/c1/threads/$carrier'] = (_) => {
          'threadChannelId': 't1',
        };
        api.routes['GET /messages/channel/t1'] = (_) => {
          'messages': [row('reply', 't1', 1)],
        };
        api.routes['GET /messages/context/$quoted'] = (request) {
          expect(request.queryParameters['channelId'], 'c1');
          if (status == 'missing') return (404, {'error': 'Missing context'});
          if (status == 'denied') return (403, {'error': 'Denied'});
          if (status == 'failed') return (500, {'error': 'Context failed'});
          if (held) return delayed.future;
          return {
            'channelId': 'c1',
            'targetMessageId': quoted,
            'hasNewer': true,
            'messages': [
              {...row(quoted, 'c1', 2), 'content': originalBody},
            ],
            if (type != 'joint' && type != 'dm')
              'canonicalTarget': {
                'kind': status == 'thread' ? 'thread' : 'channel',
                'channelId': status == 'foreign' ? 'c2' : 'c1',
                'messageId': quoted,
              },
          };
        };

        final semantics = t.ensureSemantics();
        try {
          await t.runAsync(() => w.selectChannel(conversation));
          await mountPage(
            t,
            w,
            false,
            builder: (_, child) => RaftToastHost(child: child!),
          );
          if (status == 'wide thread') {
            await t.tap(
              find.byKey(const ValueKey('thread-replies-badge-$carrier')),
            );
            await t.runAsync(() async {
              for (var attempt = 0; attempt < 100; attempt++) {
                if (!w.messageDomain.state.threadLoading) return;
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
            });
            await t.pumpAndSettle();
            expect(paintedMessage(t, 'reply'), isNotNull);
          }
          expect(paintedMessage(t, carrier), isNotNull);
          if (type == 'dm') expect(w.location.uri.path, endsWith('/dm/c1'));
          expect(
            find.text('Ship today.', findRichText: true),
            findsNWidgets(status == 'wide thread' ? 2 : 1),
          );
          if (!loaded) expect(paintedMessage(t, quoted), isNull);
          expect(quotePassageMarks(t, quoted), isEmpty);

          final chipExcerpt = partial ? '…$excerpt' : excerpt;
          final action = find.bySemanticsLabel(
            'Quote from Bob: $chipExcerpt. Go to the quoted message',
          );
          expect(action.hitTestable(), findsOneWidget);
          if (status == 'joint revoked') {
            api.routes['GET /channels/c1'] = (_) => (403, {'error': 'Denied'});
            await t.runAsync(() => w.refreshChannel('c1'));
            await t.pumpAndSettle();
            expect(action, findsNothing);
            expect(
              api.calls.where((r) => r.path == '/messages/context/$quoted'),
              isEmpty,
            );
            return;
          }
          final before = w.location;
          Future<void> jump(int count) async {
            await t.tap(action.hitTestable());
            await t.runAsync(() async {
              for (var attempt = 0; attempt < 100; attempt++) {
                final sent = api.calls
                    .where(
                      (request) => request.path == '/messages/context/$quoted',
                    )
                    .length;
                if (sent == count &&
                    (held ||
                        w.messageDomain.pendingMessageContextChannelId ==
                            null)) {
                  return;
                }
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
            });
            await t.pumpAndSettle();
          }

          if (loaded) {
            Future<Rect> tapQuote() async {
              expect(action.hitTestable(), findsOneWidget);
              await t.tap(action.hitTestable());
              await t.pumpAndSettle();
              expect(w.messageDomain.state.highlightedMessageId, quoted);
              final target = paintedMessage(t, quoted);
              expect(target, isNotNull);
              expect(quotePassageMarks(t, quoted), [if (partial) excerpt]);
              return target!;
            }

            Future<void> scrollBack(Rect target) async {
              await t.sendEventToBinding(
                PointerScrollEvent(
                  position: target.center,
                  scrollDelta: const Offset(0, 4000),
                ),
              );
              await t.pumpAndSettle();
              expect(paintedMessage(t, carrier), isNotNull);
              expect(paintedMessage(t, quoted), isNull);
            }

            expect(paintedMessage(t, quoted), isNull);
            final first = await tapQuote();
            await t.pump(const Duration(seconds: 2));
            expect(w.messageDomain.state.highlightedMessageId, isNull);
            await t.pump(const Duration(milliseconds: 250));
            expect(quotePassageMarks(t, quoted), isEmpty);
            await scrollBack(first);
            final second = await tapQuote();
            await t.pump(const Duration(milliseconds: 1200));
            await scrollBack(second);
            await tapQuote();
            await t.pump(const Duration(seconds: 1));
            expect(w.messageDomain.state.highlightedMessageId, quoted);
            await t.pump(const Duration(seconds: 1));
            expect(w.messageDomain.state.highlightedMessageId, isNull);
            expect(w.location, before);
            expect(
              api.calls.where((r) => r.path.startsWith('/messages/context/')),
              isEmpty,
            );
            return;
          }
          await jump(1);
          expect(
            api.calls.where(
              (request) => request.path == '/messages/context/$quoted',
            ),
            hasLength(1),
          );
          expect(
            api.calls.where((r) => r.path.endsWith('/resolved-quotes')),
            isEmpty,
          );
          if (held) {
            await t.runAsync(() async {
              if (status == 'stale server') {
                w.client.selectServer('s2');
              } else {
                await w.selectChannel(next);
              }
              delayed.complete({
                'channelId': 'c1',
                'targetMessageId': quoted,
                'messages': [
                  {...row(quoted, 'c1', 2), 'content': excerpt},
                ],
              });
              await Future<void>.delayed(const Duration(milliseconds: 20));
            });
            await t.pumpAndSettle();
            if (status == 'stale server') {
              expect(w.client.serverId, 's2');
              expect(w.messageDomain.ledger.message('c1', quoted), isNull);
            } else {
              expect(w.channel?.id, 'c2');
              expect(paintedMessage(t, 'second'), isNotNull);
            }
            expect(paintedMessage(t, quoted), isNull);
            expect(quotePassageMarks(t, quoted), isEmpty);
            expect(w.messageDomain.state.highlightedMessageId, isNull);
            expect(find.text("Original message isn't available"), findsNothing);
            return;
          }
          expect(w.channel?.id, 'c1');
          expect(w.location, before);
          if (!available) {
            expect(
              find.text(
                status == 'failed'
                    ? 'Could not open the quoted message'
                    : "Original message isn't available",
              ),
              findsOneWidget,
            );
            expect(paintedMessage(t, carrier), isNotNull);
            expect(paintedMessage(t, quoted), isNull);
            expect(quotePassageMarks(t, quoted), isEmpty);
            if (status != 'missing') return;
            expect(action, findsOneWidget);
            await t.pump(const Duration(seconds: 6));
            await t.pumpAndSettle();
            expect(find.text("Original message isn't available"), findsNothing);
            expect(action.hitTestable(), findsOneWidget);
            expect(
              api.calls.where((r) => r.path == '/messages/channel/c1'),
              hasLength(1),
            );
            status = 'open';
            await jump(2);
            expect(find.text("Original message isn't available"), findsNothing);
          }
          expect(w.messageDomain.state.highlightedMessageId, quoted);
          expect(paintedMessage(t, quoted), isNotNull);
          final marks = const {
            'partial',
            'private passage',
            'joint passage',
            'dm passage',
          }.contains(initialStatus);
          expect(quotePassageMarks(t, quoted), [if (marks) excerpt]);
          if (marks) {
            await t.pump(const Duration(milliseconds: 1600));
            expect(quotePassageMarks(t, quoted), [excerpt]);
            await t.pump(const Duration(milliseconds: 700));
            expect(quotePassageMarks(t, quoted), isEmpty);
          }
          if (status == 'wide thread') {
            expect(w.threadIdentity?.parentMessageId, carrier);
            expect(paintedMessage(t, 'reply'), isNotNull);
          }
          includeQuote = false;
          await t.tap(find.text('Back to Bottom').hitTestable());
          await t.runAsync(() async {
            for (var attempt = 0; attempt < 100; attempt++) {
              if (!w.messageDomain.state.hasNewer) return;
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
          });
          await t.pumpAndSettle();
          expect(paintedMessage(t, carrier), isNotNull);
          expect(action, findsNothing);
          if (status == 'wide thread') {
            expect(w.location.uri.path, before.uri.path);
            expect(w.location.uri.queryParameters, isEmpty);
            expect(paintedMessage(t, 'reply'), isNull);
          } else {
            expect(w.location, before);
          }
        } finally {
          semantics.dispose();
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 5));
        }
      },
    );
  }

  for (final dark in raftThemeMatrix([false, true])) {
    for (final switchThread in [false, true]) {
      testWidgets(
        '${switchThread ? '[N07b]' : '[N07a]'} ${dark ? 'dark' : 'light'} actual side-thread ${switchThread ? 'retarget' : 'close'} replaces only its slot',
        (tester) async {
          final (w, api) = await pageFixture(tester);
          final p1 = row('p1', 'c1', 1), p2 = row('p2', 'c1', 2);
          w.messageDomain.ledger.ingest([
            p1,
            p2,
          ], expectedGeneration: w.messageDomain.ledger.generation);
          w.messageDomain.visibleIds['c1'] = {'p1', 'p2'};
          w.messageDomain.threadSummaries = {
            'p1': {'replyCount': 1},
            'p2': {'replyCount': 1},
          };
          w.navigation.navigate(
            w.location.withQuery({
              'msg': 'unrelated-focus',
              'profile': 'human:alice',
              'task': 'c2:independent-task',
              'keep': 'encoded value:1',
            }),
          );
          final pending = Completer<Map<String, dynamic>>.sync();
          api.routes['GET /channels/c1/threads/p1'] = (_) => {
            'threadChannelId': 't1',
          };
          api.routes['GET /channels/c1/threads/p2'] = (_) => {
            'threadChannelId': 't2',
          };
          api.routes['GET /messages/channel/t1'] = (_) => {
            'messages': [row('r1', 't1', 1)],
          };
          api.routes['GET /messages/channel/t2'] = (_) => pending.future;
          await mountPage(tester, w, dark);
          // Source MainLayout1330–1420 puts the independent task modal above
          // the channel. Its backdrop covers the replies badge. Close that
          // actual overlay before using the exposed channel controls; closing
          // it must preserve every other slot and must not open a side thread.
          final beforeTaskClose = Map<String, String>.from(
            w.location.uri.queryParameters,
          );
          await tester.tap(find.byTooltip('Close task'));
          await tester.pump();
          expect(
            w.location.uri.queryParameters,
            {...beforeTaskClose}..remove('task'),
          );
          expect(w.threadIdentity, isNull);
          final independent = Map<String, String>.from(
            w.location.uri.queryParameters,
          );
          await tester.tap(
            find.byKey(const ValueKey('thread-replies-badge-p1')),
          );
          await tester.runAsync(() async {
            for (
              var i = 0;
              i < 40 && w.messageDomain.state.threadLoading;
              i++
            ) {
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
          });
          await pageFrames(tester, () {});
          expect(paintedMessage(tester, 'r1'), isNotNull);
          final entries = w.navigation.entries.length,
              index = w.navigation.index;
          if (switchThread) {
            await tester.tap(
              find.byKey(const ValueKey('thread-replies-badge-p2')),
            );
            await tester.runAsync(() async {
              for (
                var i = 0;
                i < 40 &&
                    !api.calls.any((c) => c.path == '/messages/channel/t2');
                i++
              ) {
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
            });
            await pageFrames(tester, () {
              expect(w.location.thread?.itemId, 'p2');
              expect(w.navigation.entries.length, entries);
              expect(w.navigation.index, index);
              expect(paintedMessage(tester, 'r1'), isNull);
              expect(paintedMessage(tester, 'r2'), isNull);
            });
            await tester.runAsync(() async {
              pending.complete({
                'messages': [row('r2', 't2', 1)],
              });
              for (
                var i = 0;
                i < 40 && w.messageDomain.state.threadLoading;
                i++
              ) {
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
            });
            await pageFrames(tester, () {});
            expect(paintedMessage(tester, 'r2'), isNotNull);
            expect(paintedMessage(tester, 'r1'), isNull);
          } else {
            await tester.tap(find.byKey(const Key('thread-close')));
            await pageFrames(tester, () {
              expect(w.location.thread, isNull);
              expect(w.navigation.entries.length, entries);
              expect(w.navigation.index, index);
              expect(find.byType(RaftThreadHeader), findsNothing);
              expect(paintedMessage(tester, 'r1'), isNull);
              expect(paintedMessage(tester, 'p1'), isNotNull);
            });
          }
          for (final key in ['profile', 'task', 'keep']) {
            expect(w.location.query(key), independent[key]);
          }
          // rightPanelUrlSync preserves the independent existing msg slot.
          expect(w.location.messageId, independent['msg']);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }

    for (final back in [true, false]) {
      testWidgets(
        '[N09] ${dark ? 'dark' : 'light'} mounted ${back ? 'Back' : 'new route'} rejects held old parent and replies',
        (tester) async {
          final (w, api) = await pageFixture(tester);
          w.messageDomain.ledger.ingest([
            row('main', 'c1', 1),
          ], expectedGeneration: w.messageDomain.ledger.generation);
          w.messageDomain.visibleIds['c1'] = {'main'};
          final parent = Completer<Map<String, dynamic>>.sync(),
              replies = Completer<Map<String, dynamic>>.sync();
          api.routes['GET /messages/context/parent'] = (_) => parent.future;
          api.routes['GET /messages/context/reply'] = (_) => replies.future;
          api.routes['GET /channels/inbox'] = (_) => {'items': []};
          await mountPage(tester, w, dark, width: back ? 390 : 1440);
          late Future<void> opening;
          await tester.runAsync(() async {
            opening = w.openThreadIdentity(
              parentChannelId: 'c1',
              parentMessageId: 'parent',
              initialThreadChannelId: 't1',
              focusedMessageId: 'reply',
            );
            for (
              var i = 0;
              i < 40 &&
                  !api.calls.any((c) => c.path == '/messages/context/reply');
              i++
            ) {
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
          });
          await pageFrames(tester, () {
            expect(find.byType(RaftThreadHeader), findsOneWidget);
            expect(paintedMessage(tester, 'reply'), isNull);
            expect(find.text('Message parent'), findsNothing);
          });
          await tester.runAsync(() async {
            replies.complete({
              'messages': [row('reply', 't1', 1)],
            });
            await opening;
          });
          await pageFrames(tester, () {
            expect(w.presentedThreadParent, isNull);
            expect(find.text('Message parent'), findsNothing);
          });
          expect(paintedMessage(tester, 'reply'), isNotNull);
          // Phone pushes/pops keep the other page live for the platform
          // transition: settle the push before Back, and the pop before
          // asserting what the destination shows.
          await tester.pump(const Duration(milliseconds: 500));
          if (back) {
            await tester.tap(find.byKey(const Key('mobile-detail-back')));
          } else {
            await tester.tap(find.byTooltip('Activity').first);
          }
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await pageFrames(tester, () {
            expect(find.byType(RaftThreadHeader), findsNothing);
            expect(paintedMessage(tester, 'reply'), isNull);
            expect(find.text('Message parent'), findsNothing);
          });
          final accepted = w.location.toString(),
              acceptedIndex = w.navigation.index;
          await tester.runAsync(() async {
            parent.complete({
              'messages': [row('parent', 'c1', 2)],
            });
            await Future<void>.delayed(const Duration(milliseconds: 20));
          });
          await pageFrames(tester, () {
            expect(w.location.toString(), accepted);
            expect(w.navigation.index, acceptedIndex);
            expect(find.byType(RaftThreadHeader), findsNothing);
            expect(find.text('Message parent'), findsNothing);
            expect(paintedMessage(tester, 'reply'), isNull);
            expect(w.presentedThreadParent, isNull);
            expect(
              w.messageDomain.ledger
                  .messages('c1')
                  .any((m) => m['id'] == 'parent'),
              false,
            );
            if (back) expect(paintedMessage(tester, 'main'), isNotNull);
          });
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }

    for (final failLast in [false, true]) {
      testWidgets(
        '[L04] ${dark ? 'dark' : 'light'} actual Activity last click ${failLast ? 'fails without reviving old context' : 'wins over late old context'}',
        (tester) async {
          final (w, api) = await pageFixture(tester);
          w.channels.add(
            RaftChannel({'id': 'c2', 'name': 'second', 'joined': true}),
          );
          w.messageDomain.ledger.ingest([
            row('old', 'c1', 1),
          ], expectedGeneration: w.messageDomain.ledger.generation);
          w.messageDomain.visibleIds['c1'] = {'old'};
          w.section = 'activity';
          final (first, second, latest) = (await tester.runAsync(
            () async => (
              Completer<Map<String, dynamic>>.sync(),
              Completer<Map<String, dynamic>>.sync(),
              Completer<Map<String, dynamic>>.sync(),
            ),
          ))!;
          api.routes['GET /channels/inbox'] = (_) => {
            'items': [
              {...channelRow, 'firstUnreadMessageId': 'first'},
              {
                ...channelRow,
                'channelId': 'c2',
                'channelName': 'second',
                'firstUnreadMessageId': 'second',
              },
            ],
          };
          final missing = Completer<void>.sync();
          if (failLast) {
            w.client.http.httpClientAdapter = HeldMissingContext(
              api,
              missing.future,
            );
          }
          api.routes['GET /messages/context/first'] = (_) => first.future;
          api.routes['GET /messages/context/second'] = (_) => second.future;
          api.routes['GET /messages/channel/c2'] = (_) => latest.future;
          await mountPage(tester, w, dark);
          await tester.tap(find.byKey(const ValueKey('activity-channel-c1')));
          // Different item identities switch previews even inside the time window.
          await tester.pump(const Duration(milliseconds: 220));
          await tester.runAsync(() async {
            for (
              var i = 0;
              i < 40 &&
                  !api.calls.any((c) => c.path == '/messages/context/first');
              i++
            ) {
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
          });
          expect(
            api.calls.any((c) => c.path == '/messages/context/first'),
            true,
          );
          await tester.tap(find.byKey(const ValueKey('activity-channel-c2')));
          await tester.pump(const Duration(milliseconds: 220));
          await tester.runAsync(() async {
            for (
              var i = 0;
              i < 40 &&
                  !api.calls.any((c) => c.path == '/messages/context/second');
              i++
            ) {
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
          });
          expect(
            api.calls.any((c) => c.path == '/messages/context/second'),
            true,
          );
          await pageFrames(tester, () {
            expect(w.location.route, RaftRoute.activity);
            expect(w.location.content?.id, 'c2');
            expect(paintedMessage(tester, 'old'), isNull);
            expect(paintedMessage(tester, 'first'), isNull);
          });
          if (failLast) {
            await tester.runAsync(() async {
              missing.complete();
            });
            // HTTP status validation completes in the actual tap's FakeAsync
            // zone; observe these frames instead of awaiting that zone inside
            // runAsync, which cannot advance its queued error continuation.
            await pageFrames(tester, () {
              expect(paintedMessage(tester, 'first'), isNull);
              expect(paintedMessage(tester, 'old'), isNull);
              expect(w.location.content?.id, 'c2');
            });
            expect(
              api.calls.any((c) => c.path == '/messages/channel/c2'),
              true,
            );
          } else {
            await tester.runAsync(() async {
              second.complete({
                'messages': [row('second', 'c2', 20)],
              });
              for (
                var i = 0;
                i < 40 && w.messageDomain.state.channelLoading;
                i++
              ) {
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
            });
          }
          await tester.runAsync(() async {
            first.complete({
              'messages': [row('first', 'c1', 10)],
            });
            await Future<void>.delayed(const Duration(milliseconds: 20));
          });
          await pageFrames(tester, () {
            expect(w.location.route, RaftRoute.activity);
            expect(w.location.content?.id, 'c2');
            expect(paintedMessage(tester, 'first'), isNull);
            expect(paintedMessage(tester, 'old'), isNull);
          });
          if (failLast) {
            await tester.runAsync(() async {
              latest.complete({
                'messages': [row('latest', 'c2', 30)],
              });
              for (
                var i = 0;
                i < 40 && w.messageDomain.state.channelLoading;
                i++
              ) {
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
            });
            await pageFrames(tester, () {});
            expect(paintedMessage(tester, 'latest'), isNotNull);
            expect(w.messageDomain.state.highlightedMessageId, isNull);
            // The failed context load leaves the latest window with the
            // "Message not found" state (no workspace banner).
            expect(
              w.messageDomain.contextLoadError,
              MessageContextLoadError.notFound,
            );
          } else {
            expect(paintedMessage(tester, 'second'), isNotNull);
          }
          expect(w.location.content?.id, 'c2');
          expect(paintedMessage(tester, 'first'), isNull);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
