import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/forward_composer_page.dart';
import 'package:raft_flutter/features/forward_messages_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

ForwardAttempt _attempt() => ForwardAttempt(
  requestId: 'stable',
  sources: ['m1'],
  destinations: ['c1', 'c2'],
  note: '  中文 日本語  ',
);
Map<String, dynamic> _success(String id) => {
  'destinationChannelId': id,
  'status': 'success',
  'message': {'id': 'forward-$id'},
};

class _Transport implements HttpClientAdapter {
  final writes = <Map<String, dynamic>>[];

  /// Held search answers by query; absent queries answer at once.
  final heldSearch = <String, Completer<List<String>>>{};
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    dynamic value;
    if (o.path == '/auth/login') {
      value = {
        'accessToken': 'fixture',
        'refreshToken': 'fixture',
        'user': {'id': 'alice'},
      };
    } else if (o.path == '/messages/forward/targets/search') {
      final held = heldSearch['${o.queryParameters['q']}'];
      final ids = held == null ? ['c1', 'c2'] : await held.future;
      value = {
        'targets': [
          for (final id in ids)
            {
              'id': id,
              'channelId': id,
              'type': 'channel',
              'title': '#$id',
              'canForwardNow': true,
            },
        ],
      };
    } else if (o.path == '/messages/forward') {
      writes.add(Map<String, dynamic>.from(jsonDecode(jsonEncode(o.data))));
      value = {
        'results': [
          _success('c1'),
          if (writes.length > 1)
            _success('c2')
          else
            {
              'destinationChannelId': 'c2',
              'status': 'failed',
              'error': 'Unavailable',
            },
        ],
      };
    } else if (o.path == '/messages/context/forward-c1') {
      value = {
        'targetMessageId': 'forward-c1',
        'messages': [
          {'id': 'forward-c1', 'channelId': 'c1', 'messageType': 'chat'},
        ],
      };
    } else {
      value = {'channels': []};
    }
    return ResponseBody.fromString(
      jsonEncode(value),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The tone glyph the shown toast leads with, or null without one.
RaftGlyph? _toastGlyph(WidgetTester tester) => tester
    .widgetList<RaftIcon>(
      find.descendant(
        of: find.byType(RaftToast),
        matching: find.byType(RaftIcon),
      ),
    )
    .map((icon) => icon.glyph)
    .where(
      (glyph) => const {
        RaftGlyph.checkCircle2,
        RaftGlyph.info,
        RaftGlyph.alertTriangle,
      }.contains(glyph),
    )
    .firstOrNull;

void main() {
  test('partial receipts keep successes and immutable exact retry payload', () {
    final sources = ['m1'], destinations = ['c1', 'c2'];
    final a = ForwardAttempt(
      requestId: 'stable',
      sources: sources,
      destinations: destinations,
      note: '  中文 日本語  ',
    );
    sources.add('changed');
    destinations.clear();
    expect(a.payload['sourceMessageIds'], ['m1']);
    expect(a.destinations, ['c1', 'c2']);
    expect(a.payload['note'], '中文 日本語');
    a.apply({
      'results': [
        _success('c1'),
        {
          'destinationChannelId': 'c2',
          'status': 'failed',
          'error': 'Unavailable',
        },
      ],
    });
    expect(a.completed, false);
    expect(a.outcomes, {'c1': 'success', 'c2': 'failed'});
    a.apply({
      'results': [_success('c1'), _success('c2')],
    });
    expect(a.completed, true);
    expect(() => a.payload['requestId'] = 'changed', throwsUnsupportedError);
  });
  test('missing duplicate and uncorrelated receipts never become success', () {
    final a = _attempt();
    a.apply({
      'results': [_success('c1'), _success('c1'), _success('other')],
    });
    expect(a.completed, false);
    expect(a.outcomes.values, everyElement('unknown'));
    a.apply({
      'results': [
        {'destinationChannelId': 'c1', 'status': 'success'},
        _success('c2'),
      ],
    });
    expect(a.outcomes['c1'], 'unknown');
    expect(a.outcomes['c2'], 'success');
  });
  test('a later incomplete response cannot erase an accepted success', () {
    final a = _attempt();
    a.apply({
      'results': [_success('c1'), _success('c2')],
    });
    a.apply({'results': []});
    expect(a.completed, true);
    expect(() => a.apply({}), throwsA(isA<RaftApiException>()));
  });
  testWidgets(
    'the partial batch notice replaces the last toast in the app toast viewport',
    (tester) async {
      final t = _Transport();
      final client = (await tester.runAsync(() async {
        final c = RaftClient(
          origin: 'https://example.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()..httpClientAdapter = t,
        );
        await c.login('fixture', 'fixture');
        return c;
      }))!;
      client.selectServer('s1');
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 's1', 'slug': 'demo', 'role': 'owner'});
      addTearDown(w.dispose);
      late BuildContext workspaceContext;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => RaftToastHost(child: child!),
          theme: raftTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                workspaceContext = context;
                return TextButton(
                  onPressed: () => forwardMessages(context, w, [
                    RaftMessage({
                      'id': 'm1',
                      'messageType': 'chat',
                      'channelId': 'source',
                    }),
                  ]),
                  child: const Text('Open'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      RaftComposerAction send() => tester.widget<RaftComposerAction>(
        find.byKey(const Key('composer-submit')),
      );
      // The note editor is Web's compact MessageInput: Send stays off until a
      // destination is chosen, and the search field has the focus.
      expect(send().onPressed, isNull);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Search targets'))
            .focusNode!
            .hasFocus,
        isTrue,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Search targets'),
        'c',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('#c1'));
      await tester.pump();
      await tester.tap(find.text('#c2'));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);
      expect(send().onPressed, isNotNull);
      showRaftToast(workspaceContext, 'Bottom notice');
      await tester.tap(find.byKey(const Key('composer-submit')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      // One destination failed: the dialog stays and reports the unconfirmed forward.
      expect(find.byType(ForwardComposerPage), findsOneWidget);
      expect(
        find.text(
          'Some destinations failed. Retry the remaining destinations.',
        ),
        findsWidgets,
      );
      // Web 1.45 forwardToast is the app's toast (toastBridge): one viewport,
      // so the forward notice replaces the earlier one, at the bottom centre.
      expect(find.byType(RaftToast), findsOneWidget);
      expect(find.text('Bottom notice'), findsNothing);
      final forwardNotice = find.ancestor(
        of: find.textContaining('1 still needs attention'),
        matching: find.byType(RaftToast),
      );
      expect(tester.getCenter(forwardNotice).dy, greaterThan(300));
      expect(_toastGlyph(tester), RaftGlyph.alertTriangle);
      expect(find.byKey(const Key('toast-close')), findsNothing);
      await tester.tap(find.byKey(const Key('composer-submit')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(t.writes.length, 2);
      expect(t.writes[1], t.writes[0]);
      expect(find.byType(ForwardComposerPage), findsNothing);
      expect(find.text('Forwarded to 2 destinations'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);

      w.channels = [
        RaftChannel({'id': 'c1', 'name': 'c1', 'joined': true}),
      ];
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('c1'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('composer-submit')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Forwarded to #c1.'), findsOneWidget);
      final action = find.text('View in chat');
      final toast = find.byKey(const ValueKey('raft-toast'));
      expect(tester.getCenter(toast).dy, greaterThan(300));
      expect(_toastGlyph(tester), RaftGlyph.checkCircle2);
      expect(
        tester.getTopRight(toast).dx - tester.getTopRight(action).dx,
        closeTo(16, 1),
      );
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(w.channel?.id, 'c1');
      expect(w.location.messageId, 'forward-c1');
      expect(w.messageDomain.state.highlightedMessageId, 'forward-c1');
    },
  );
  testWidgets('a newer search replaces the results of the previous one', (
    tester,
  ) async {
    final t = _Transport()..heldSearch['ch'] = Completer<List<String>>();
    final client = (await tester.runAsync(() async {
      final c = RaftClient(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = t,
      );
      await c.login('fixture', 'fixture');
      return c;
    }))!;
    client.selectServer('s1');
    final w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner'});
    addTearDown(w.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => forwardMessages(context, w, [
                RaftMessage({'id': 'm1', 'messageType': 'chat'}),
              ]),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Search targets');
    await tester.enterText(field, 'c');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('#c1'), findsOneWidget);
    expect(find.text('#c2'), findsOneWidget);
    // Keystroke two: the held request has not answered yet.
    await tester.enterText(field, 'ch');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    t.heldSearch['ch']!.complete(['c2', 'c3']);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('#c1'), findsNothing);
    expect(find.text('#c3'), findsOneWidget);
    // An emptied query returns to the recent destinations.
    await tester.enterText(field, '');
    await tester.pump();
    expect(find.text('#c3'), findsNothing);
  });
  testWidgets(
    'same-generation role loss closes retained forward callback before mutation',
    (tester) async {
      final t = _Transport();
      final client = (await tester.runAsync(() async {
        final c = RaftClient(
          origin: 'https://example.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()..httpClientAdapter = t,
        );
        await c.login('fixture', 'fixture');
        return c;
      }))!;
      client.selectServer('s1');
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'});
      addTearDown(w.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => forwardMessages(context, w, [
                  RaftMessage({'id': 'm1', 'messageType': 'chat'}),
                ]),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search targets'),
        'c',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('#c1'));
      await tester.pump();
      final submit = tester
          .widget<RaftComposerAction>(find.byKey(const Key('composer-submit')))
          .onPressed!;
      w.server = RaftRecord({'id': 's1', 'role': 'guest'});
      w.notifyListeners();
      submit();
      await tester.pumpAndSettle();
      expect(t.writes, isEmpty);
      expect(find.byType(ForwardComposerPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    },
  );
  // A layout error at any step (an overflow) fails the test with its report.
  for (final width in [360.0, 320.0, 280.0]) {
    for (final scale in [1.0, 1.3, 2.0, 3.1]) {
      testWidgets(
        'a ${width.toInt()}x800 phone forwards at ${scale}x and shows the toast',
        (tester) async {
          tester.view
            ..physicalSize = Size(width, 800)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          // A second write: every destination takes the forward.
          final t = _Transport()..writes.add({});
          final client = (await tester.runAsync(() async {
            final c = RaftClient(
              origin: 'https://example.invalid',
              sessionStore: MemorySessionStore(),
              transport: Dio()..httpClientAdapter = t,
            );
            await c.login('fixture', 'fixture');
            return c;
          }))!;
          client.selectServer('s1');
          final w = WorkspaceController(
            client,
          )..server = RaftRecord({'id': 's1', 'slug': 'demo', 'role': 'owner'});
          addTearDown(w.dispose);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: RaftToastHost(child: child!),
              ),
              theme: raftTheme(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => forwardMessages(context, w, [
                      RaftMessage({
                        'id': 'm1',
                        'messageType': 'chat',
                        'channelId': 'source',
                      }),
                    ]),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(find.byType(ForwardComposerPage), findsOneWidget);
          await tester.enterText(
            find.widgetWithText(TextField, 'Search targets'),
            'c',
          );
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.ensureVisible(find.text('#c1'));
          await tester.tap(find.text('#c1'));
          await tester.pump();
          final submit = find.byKey(const Key('composer-submit'));
          await tester.ensureVisible(submit);
          await tester.pump();
          await tester.tap(submit);
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(ForwardComposerPage), findsNothing);
          final toast = find.byKey(const ValueKey('raft-toast'));
          expect(toast, findsOneWidget);
          expect(tester.getCenter(toast).dy, greaterThan(400));
          expect(tester.getRect(toast).left, greaterThanOrEqualTo(16));
          expect(tester.getRect(toast).right, lessThanOrEqualTo(width - 16));
          expect(tester.getRect(toast).top, greaterThanOrEqualTo(0));
          expect(tester.getRect(toast).bottom, lessThanOrEqualTo(800 - 16));
          expect(_toastGlyph(tester), RaftGlyph.checkCircle2);
        },
      );
    }
  }
}
