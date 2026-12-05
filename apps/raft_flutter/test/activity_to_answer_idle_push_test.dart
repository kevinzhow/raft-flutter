// The idle-push rule for the To answer list (#396): the reader has scrolled
// down the cards waiting on them and touches nothing. A new card opens for
// them, the list rereads it after its 500ms debounce, and the server lists the
// new card first, above everything the reader can see. That is allowed; the
// cards under the reader's eyes moving is not. A card that ended above them
// leaves the list once its label has lingered, which must not move them
// either. A reader at the top is watching the newest end, so a new card shows
// there as usual.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/source_time_formatter.dart'
    show sourceTimeNow;

import 'app_global_server_selector_test.dart' show RootFixture;
import 'support/live_frame_stability.dart';

const _cards = 30;
final _today = DateTime.utc(2026, 6, 19, 12);

/// Card [n], newer as [n] grows, so the server lists the highest first.
Map<String, Object?> _card(int n) => {
  'messageId': 'card-$n',
  'kind': 'question',
  'addressee': 'you',
  'conversation': {'id': 'c1', 'type': 'channel', 'name': 'test'},
  'requester': {'type': 'user', 'id': 'bob', 'name': 'Bob'},
  'text': 'Question $n?',
  'moreQuestions': 0,
  'createdAt': _today.subtract(Duration(minutes: 100 - n)).toIso8601String(),
  'expiresAt': null,
};

bool _isCard(String key) => key.startsWith('card-');

/// The row of card [id]; the list keys rows by the JSON field, untyped.
Finder _row(String id) => find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey(:final value) => value == id,
    _ => false,
  },
);

/// The To answer list of [cards] (newest first), open in Activity, with the
/// server's answer re-read from [cards] on every read.
Future<RootFixture> _open(WidgetTester t, List<int> Function() cards) async {
  final previousClock = sourceTimeNow;
  sourceTimeNow = () => _today;
  addTearDown(() => sourceTimeNow = previousClock);
  final f = RootFixture();
  f.overrides['POST /feature-flags/evaluate'] = (request) => {
    'evaluations': [
      for (final key in request.data['keys'] as List)
        {'key': key, 'enabled': key == 'to_answer_list'},
    ],
  };
  f.overrides['GET /actions/to-answer'] = (_) {
    final shown = cards()..sort((a, b) => b.compareTo(a));
    return {
      'count': shown.length,
      'items': [for (final n in shown) _card(n)],
    };
  };
  await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha'));
  f.client.event('rooms:joined', null);
  await f.flush(t);
  await t.tap(find.byKey(const ValueKey('rail-activity')));
  await f.flush(t);
  await t.tap(find.byKey(const ValueKey('inbox-filter-button')));
  await f.flush(t);
  await t.tap(find.textContaining('To answer', findRichText: true));
  await f.flush(t);
  return f;
}

Finder get _list => find.byKey(const PageStorageKey('activity-to-answer'));

ScrollPosition _position(WidgetTester t) => t
    .state<ScrollableState>(
      find.descendant(of: _list, matching: find.byType(Scrollable)).first,
    )
    .position;

ListSurface _surface(WidgetTester t) => ListSurface(
  position: () => _position(t),
  rows: () => paintedRows(t, of: _list, where: _isCard),
);

/// A new card for the reader: the event, the list's 500ms debounce, then the
/// read it starts and the frames that paint its answer.
Future<void> _newCard(WidgetTester t, RootFixture f, String id) async {
  f.client.event('to-answer:changed', {
    'serverId': 'a',
    'messageId': id,
    'change': 'opened',
  });
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  await f.flush(t);
}

/// Scrolls the list down to [offset] and checks the reader rests on cards
/// below the top one.
Future<Map<String, PaintedRow>> _rest(WidgetTester t, double offset) async {
  _position(t).jumpTo(offset);
  await t.pumpAndSettle();
  final resting = _surface(t).rows();
  expect(
    resting.length,
    greaterThan(2),
    reason: 'the reader must be resting on a list of cards',
  );
  expect(
    resting.keys.contains('card-${_cards - 1}'),
    false,
    reason: 'the reader must have scrolled past the top card',
  );
  return resting;
}

void main() {
  testWidgets('a new card above a resting reader keeps their cards in place', (
    t,
  ) async {
    final cards = [for (var n = 0; n < _cards; n++) n];
    final f = await _open(t, () => [...cards]);
    try {
      expect(find.text('Question ${_cards - 1}?'), findsOneWidget);
      final resting = await _rest(t, 600);
      final position = _position(t);
      final held = resting.keys.last;
      final element = t.element(_row(held));

      final watch = LiveFrameWatch(t, _surface(t));
      await watch.land(
        'a new card opens for the reader and is listed first',
        Pinning.rows,
        () {
          cards.add(_cards);
          return _newCard(t, f, 'card-$_cards');
        },
      );
      watch.expectSteady();

      expect(
        identical(_position(t), position),
        true,
        reason: 'the list keeps its scroll position, not a new one',
      );
      expect(
        identical(t.element(_row(held)), element),
        true,
        reason: 'a card that did not change keeps its element',
      );
      await t.drag(_list, const Offset(0, 2000));
      await t.pumpAndSettle();
      expect(
        find.text('Question $_cards?'),
        findsOneWidget,
        reason: 'the new card is listed first, above the reader',
      );
    } finally {
      await f.close(t);
    }
  });

  testWidgets('a card that ended above a resting reader leaves without moving '
      'their cards', (t) async {
    final cards = [for (var n = 0; n < _cards; n++) n];
    final f = await _open(t, () => [...cards]);
    try {
      await _rest(t, 600);
      final watch = LiveFrameWatch(t, _surface(t));
      await watch.land(
        'the top card is answered and leaves after its label lingers',
        Pinning.rows,
        () async {
          cards.remove(_cards - 1);
          f.client.event('to-answer:changed', {
            'serverId': 'a',
            'messageId': 'card-${_cards - 1}',
            'change': 'ended',
            'state': 'executed',
          });
          await t.pump();
          // The ended label lingers for 2s before the card leaves the list.
          await t.pump(const Duration(milliseconds: 2001));
        },
      );
      watch.expectSteady();
      expect(find.text('Question ${_cards - 1}?'), findsNothing);
    } finally {
      await f.close(t);
    }
  });

  // The other side of the rule: a reader at the top is watching the newest
  // end, so the new card is theirs to see.
  testWidgets('a new card while the reader is at the top is shown to them', (
    t,
  ) async {
    final cards = [for (var n = 0; n < _cards; n++) n];
    final f = await _open(t, () => [...cards]);
    try {
      final position = _position(t);
      expect(position.pixels, position.minScrollExtent);
      cards.add(_cards);
      await _newCard(t, f, 'card-$_cards');
      await t.pumpAndSettle();
      expect(
        _position(t).pixels,
        _position(t).minScrollExtent,
        reason: 'a reader at the top is left at the top',
      );
      final rows = _surface(t).rows();
      final top = rows['card-$_cards'];
      expect(top, isNotNull, reason: 'the new card is in view');
      expect(
        rows.values.every((row) => row.top >= top!.top),
        true,
        reason: 'the new card is the first one the reader sees',
      );
    } finally {
      await f.close(t);
    }
  });
}
