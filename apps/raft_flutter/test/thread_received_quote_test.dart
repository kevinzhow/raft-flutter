import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/received_message_quote.dart';
import 'package:raft_ui/raft_ui.dart';

import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'message_context_transition_test.dart' show row;
import 'mounted_message_navigation_test.dart'
    show mountPage, pageFixture, quotePassageMarks;

const _parent = 'a0a0a0a0-0000-4000-8000-000000000001';
const _target = '0b0b0b0b-0000-4000-8000-000000000002';
const _carrier = 'aaaaaaaa-0000-4000-8000-000000000003';
const _excerpt = 'Original passage';

Map<String, dynamic> _resolved(String id, {required bool partial}) => {
  '0': {
    'messageId': id,
    'shortId': id.substring(0, 8),
    'author': {'name': 'Bob', 'type': 'user'},
    'createdAt': '2026-11-20T10:42:00.000Z',
    'isPartial': partial,
  },
};

void main() {
  for (final (type, target, width, height, platform, held, wrongThread) in [
    ('channel', _parent, 390.0, 844.0, TargetPlatform.android, true, false),
    ('channel', _parent, 390.0, 844.0, TargetPlatform.linux, true, false),
    ('channel', _target, 856.0, 944.0, TargetPlatform.android, true, false),
    ('channel', _target, 944.0, 856.0, TargetPlatform.android, true, false),
    ('channel', _target, 1440.0, 900.0, TargetPlatform.linux, true, false),
    ('channel', _target, 1440.0, 900.0, TargetPlatform.linux, false, false),
    ('channel', _target, 1440.0, 900.0, TargetPlatform.linux, false, true),
    ('private', _parent, 390.0, 844.0, TargetPlatform.android, true, false),
    ('private', _target, 1440.0, 900.0, TargetPlatform.linux, false, false),
  ]) {
    testWidgets(
      'joined $type thread quote ${target == _parent
          ? 'opens its root'
          : held
          ? 'opens a held reply'
          : wrongThread
          ? 'refuses a mismatched context thread'
          : 'opens a reply outside the tail'} at ${width.toInt()}×${height.toInt()}',
      (tester) async {
        final (w, api) = await pageFixture(tester);
        if (type == 'private') {
          w.server = RaftRecord({...w.server!.json, 'role': 'member'});
          w.channel = RaftChannel({...w.channel!.json, 'type': type});
          w.channels = [w.channel!];
        }
        final partial = target != _parent || platform != TargetPlatform.linux;
        final parent = {
          ...row(_parent, 'c1', 1),
          'content': partial ? 'Root before. $_excerpt. Root after.' : _excerpt,
        };
        final original = {
          ...row(_target, 't1', 2),
          'content': 'Before. $_excerpt. After.',
        };
        final candidate = {
          ...row(_carrier, 't1', target == _parent ? 24 : 3),
          'content':
              '> $_excerpt\n> msg=${target.substring(0, 8)}\n\nQuoted reply.',
          'resolvedQuotes': _resolved(target, partial: partial),
        };
        api.routes['GET /announcements/active'] = (_) => {'announcements': []};
        api.routes['GET /messages/context/$_parent'] = (_) => {
          'messages': [parent],
        };
        api.routes['GET /messages/channel/t1'] = (_) => {
          'messages': [
            if (target == _parent)
              for (var i = 2; i < 24; i++) row('reply-$i', 't1', i),
            if (held && target != _parent) original,
            candidate,
          ],
        };
        api.routes['GET /messages/context/$_target'] = (request) {
          expect(request.queryParameters['channelId'], 't1');
          return {
            'channelId': 't1',
            'targetMessageId': _target,
            if (wrongThread)
              'canonicalTarget': {
                'kind': 'thread',
                'channelId': 'c1',
                'threadChannelId': 'another-thread',
                'threadParentMessageId': _parent,
                'messageId': _target,
              },
            'messages': [original, candidate],
          };
        };
        await tester.runAsync(() async {
          await w.openThreadIdentity(
            parentChannelId: 'c1',
            parentMessageId: _parent,
            initialThreadChannelId: 't1',
          );
          for (
            var attempt = 0;
            attempt < 40 && w.messageDomain.threadParentLoading;
            attempt++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }
        });
        final semantics = tester.ensureSemantics();
        try {
          await mountPage(
            tester,
            w,
            false,
            width: width,
            height: height,
            builder: (_, child) => RaftToastHost(child: child!),
          );
          expect(paintedMessage(tester, _carrier), isNotNull);
          expect(
            find.text('Quoted reply.', findRichText: true),
            findsOneWidget,
          );
          if (target == _parent) {
            expect(
              find.byKey(const ValueKey('message-$_parent')).hitTestable(),
              findsNothing,
            );
          }
          expect(quotePassageMarks(tester, target), isEmpty);
          final chip = find.bySemanticsLabel(
            'Quote from Bob: ${partial ? '…' : ''}$_excerpt. Go to the quoted message',
          );
          expect(chip.hitTestable(), findsOneWidget);
          final location = w.location;
          final revision = w.navigationRevision;
          await tester.runAsync(() async {
            await tester.tap(chip.hitTestable());
            if (held) return;
            for (var attempt = 0; attempt < 100; attempt++) {
              if (api.calls.any(
                    (call) => call.path == '/messages/context/$_target',
                  ) &&
                  w.messageDomain.pendingMessageContextChannelId == null) {
                return;
              }
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
            fail('The scoped quote context did not settle');
          });
          await tester.pumpAndSettle();
          expect(w.location, location);
          expect(w.navigationRevision, revision);
          expect(w.threadIdentity?.parentMessageId, _parent);
          expect(
            w.messageDomain.state.highlightedMessageId,
            wrongThread ? null : target,
          );
          expect(
            quotePassageMarks(tester, target),
            wrongThread || !partial ? isEmpty : [_excerpt],
          );
          if (wrongThread) {
            expect(w.replies.map((row) => row.id), [_carrier]);
            expect(
              find.text("Original message isn't available"),
              findsOneWidget,
            );
          }
          expect(
            api.calls.where(
              (call) => call.path == '/messages/context/$_target',
            ),
            hasLength(held ? 0 : 1),
          );
          expect(
            w.messageDomain.ledger.message('t1', _carrier),
            isNot(contains('resolvedQuotes')),
          );
          final retained = w.replies.singleWhere((row) => row.id == _carrier);
          if (type == 'private') {
            api.routes['GET /channels/c1'] = (_) => (403, {'error': 'Denied'});
            await tester.runAsync(() => w.refreshChannel('c1'));
          } else {
            w.closeThread();
          }
          await tester.pumpAndSettle();
          expect(receivedQuotes(w.messageDomain, retained), isEmpty);
          expect(chip, findsNothing);
        } finally {
          semantics.dispose();
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 3));
        }
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }
}
