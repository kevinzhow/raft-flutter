// What the strip does when a read or a command goes wrong, and what it does
// not do: the cases an adversarial review of W33-CONV found. Each one failed
// before its fix.
// Source: Web packages/web/src/components/channel/useChannelConversionController.ts
// and ChannelConversionStrip.tsx at v1.33.1-source.1 (da842d091).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_conversion_host.dart';
import 'package:raft_flutter/features/channel_conversion_strip.dart';

import 'support/joint_channel_fixture.dart' show fixture, host;

Map<String, dynamic> channel({
  Map<String, dynamic>? job,
  Map<String, dynamic>? command,
}) => {
  'id': 'c1',
  'name': 'work',
  'type': 'channel',
  'joined': true,
  'conversionJob': job,
  'conversionCommand': command,
};

Map<String, dynamic> job(String status, {String? error}) => {
  'id': 'j1',
  'status': status,
  'phase': 'verify',
  'canCancel': true,
  'error': ?error,
};

Future<void> flush(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 30));
  }
}

Finder k(String key) => find.byKey(ValueKey(key));

void flagOn(dynamic a) => a.routes['POST /feature-flags/evaluate'] = (_) => {
  'evaluations': [
    {'key': channelConversionFlag, 'enabled': true},
  ],
};

Widget strip(dynamic w, [Key? key]) => host(
  ChannelConversionHost(
    key: key,
    controller: w,
    channel: RaftChannel(channel()),
  ),
);

String notice(String key) => k(key).evaluate().isEmpty
    ? ''
    : find
          .descendant(of: k(key), matching: find.byType(Text))
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .join(' | ');

int channelReads(dynamic a) =>
    (a.calls as List).where((c) => c.path == '/channels/c1').length;

int jobReads(dynamic a) => (a.calls as List)
    .where((c) => c.path == '/channels/conversion-jobs/j1')
    .length;

void main() {
  testWidgets('a read that fails says so and keeps reading', (t) async {
    final (w, a) = (await t.runAsync(fixture))!;
    addTearDown(w.dispose);
    w.channels = [RaftChannel(channel())];
    flagOn(a);
    a.routes['GET /channels/c1'] = (_) => channel(job: job('running'));
    await t.pumpWidget(strip(w));
    await flush(t);
    expect(k('channel-conversion-strip'), findsOne);
    // The client wraps a dropped connection and a 5xx as RaftApiException
    // too, so the type cannot tell them apart from a refusal.
    a.statuses['GET /channels/conversion-jobs/j1'] = 500;
    a.routes['GET /channels/conversion-jobs/j1'] = (_) => {'error': 'boom'};
    await t.pump(conversionPollInterval);
    await flush(t);
    expect(k('channel-conversion-connection-warning'), findsOne);
    expect(find.text('View latest status'), findsOne);
    final before = jobReads(a);
    await t.pump(const Duration(seconds: 3));
    await flush(t);
    expect(
      jobReads(a),
      greaterThan(before),
      reason: 'an unconfirmed read is tried again, it does not give up',
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'an unconfirmed command reaches the unknown outcome and slows down',
    (t) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [RaftChannel(channel())];
      flagOn(a);
      a.routes['GET /channels/c1'] = (_) =>
          channel(job: job('failed', error: 'Verification needs attention.'));
      a.statuses['POST /channels/conversion-jobs/j1/retry'] = 502;
      a.routes['POST /channels/conversion-jobs/j1/retry'] = (_) => {
        'error': 'boom',
      };
      await t.pumpWidget(strip(w));
      await flush(t);
      await t.tap(k('channel-conversion-retry'));
      await flush(t);
      expect(
        notice('channel-conversion-connection-warning'),
        contains('Reconnecting'),
      );
      await t.pump(conversionConfirmWindow + const Duration(seconds: 1));
      await flush(t);
      expect(
        notice('channel-conversion-connection-warning'),
        contains("We haven't received confirmation yet"),
        reason: 'the window must finish, not restart on every read',
      );
      final before = channelReads(a);
      await t.pump(const Duration(seconds: 10));
      await flush(t);
      expect(
        channelReads(a) - before,
        lessThan(5),
        reason: 'an outcome already unknown is read at the slow cadence',
      );
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('two quick presses on Retry send one retry', (t) async {
    final (w, a) = (await t.runAsync(fixture))!;
    addTearDown(w.dispose);
    w.channels = [RaftChannel(channel())];
    flagOn(a);
    a.routes['GET /channels/c1'] = (_) =>
        channel(job: job('failed', error: 'Verification needs attention.'));
    final answer = Completer<dynamic>();
    a.routes['POST /channels/conversion-jobs/j1/retry'] = (_) => answer.future;
    await t.pumpWidget(strip(w));
    await flush(t);
    await t.tap(k('channel-conversion-retry'));
    await t.tap(k('channel-conversion-retry'), warnIfMissed: false);
    await flush(t);
    expect(
      (a.calls as List).where((c) => c.path.endsWith('/retry')),
      hasLength(1),
      reason: 'the observation record is taken before anything is awaited',
    );
    answer.complete({'conversionJob': job('running')});
    await flush(t);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a failure already on screen is not this retry\'s answer', (
    t,
  ) async {
    final (w, a) = (await t.runAsync(fixture))!;
    addTearDown(w.dispose);
    w.channels = [RaftChannel(channel())];
    flagOn(a);
    a.routes['GET /channels/c1'] = (_) =>
        channel(job: job('failed', error: 'Verification needs attention.'));
    final answer = Completer<dynamic>();
    a.routes['POST /channels/conversion-jobs/j1/retry'] = (_) => answer.future;
    await t.pumpWidget(strip(w));
    await flush(t);
    expect(k('channel-conversion-error'), findsOne);
    await t.tap(k('channel-conversion-retry'));
    await flush(t);
    expect(k('channel-conversion-error'), findsNothing);
    // Admitted on the server, still waiting for the source lock: the job is
    // the old failed one and it still is not the answer.
    answer.complete({
      'channel': channel(
        job: job('failed'),
        command: {'id': 'x', 'kind': 'retry', 'status': 'pending'},
      ),
      'conversionJob': job('failed'),
      'conversionCommand': {'id': 'x', 'kind': 'retry', 'status': 'pending'},
    });
    await flush(t);
    expect(k('channel-conversion-error'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a roster or authority event leaves a running strip in place', (
    t,
  ) async {
    for (final event in [
      'channel:authority-updated',
      'channel:members-updated',
    ]) {
      final (w, a) = (await t.runAsync(fixture))!;
      w.channels = [RaftChannel(channel())];
      flagOn(a);
      a.routes['GET /channels/c1'] = (_) => channel(job: job('running'));
      // Once a job is known the reload reads the job, not the channel, and
      // the flag is read once per server, so this is the only request the
      // event puts back on the wire. It answers at once until `slow` is
      // armed, and then hangs on it.
      Completer<void>? slow;
      a.routes['GET /channels/conversion-jobs/j1'] = (_) {
        final running = {
          'channel': channel(job: job('running')),
          'conversionJob': job('running'),
        };
        return slow == null ? running : slow.future.then((_) => running);
      };
      await t.pumpWidget(strip(w));
      await flush(t);
      expect(k('channel-conversion-strip'), findsOne, reason: event);
      slow = Completer<void>();
      (w.client as dynamic).emit(RaftEvent(event, {'channelId': 'c1'}));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(
        k('channel-conversion-strip'),
        findsOne,
        reason: '$event must not blank the conversion while it revalidates',
      );
      slow.complete();
      await flush(t);
      await t.pumpWidget(const SizedBox());
      w.dispose();
    }
  });

  group('the flag the strip is gated on', () {
    int flagReads(dynamic a) => (a.calls as List)
        .where((c) => c.path == '/feature-flags/evaluate')
        .length;

    testWidgets('is read once per server, not once per channel opened', (
      t,
    ) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [RaftChannel(channel())];
      flagOn(a);
      a.routes['GET /channels/c1'] = (_) => channel();
      for (var i = 0; i < 4; i++) {
        await t.pumpWidget(strip(w, ValueKey('open$i')));
        await flush(t);
      }
      expect(flagReads(a), 1, reason: 'four channels opened, one flag read');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a read that fails reads off and is not asked again at once', (
      t,
    ) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [RaftChannel(channel())];
      a.statuses['POST /feature-flags/evaluate'] = 503;
      a.routes['POST /feature-flags/evaluate'] = (_) => {'error': 'down'};
      a.routes['GET /channels/c1'] = (_) => channel(job: job('running'));
      await t.pumpWidget(strip(w, const ValueKey('one')));
      await flush(t);
      // Web's `undeterminedSnapshot`: unresolved reads off, so nothing shows,
      // and no error notice either — the flag is not the conversion's status.
      expect(k('channel-conversion-strip'), findsNothing);
      expect(k('channel-conversion-error'), findsNothing);
      expect(k('channel-conversion-connection-warning'), findsNothing);
      final after = flagReads(a);
      expect(after, 1);
      // Opening three more channels inside the stale window asks no more.
      for (var i = 0; i < 3; i++) {
        await t.pumpWidget(strip(w, ValueKey('again$i')));
        await flush(t);
      }
      expect(
        flagReads(a),
        after,
        reason: 'a failed read must not be retried per channel opened',
      );
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a read that failed is tried again once it is stale', (
      t,
    ) async {
      // Web re-reads on returning to the app once the last attempt is older
      // than SERVER_FEATURE_FLAG_STALE_MS, so the window is what the test has
      // to move, not the pump clock.
      var now = DateTime(2026, 11, 29, 12);
      conversionFlagClock = () => now;
      addTearDown(() => conversionFlagClock = DateTime.now);
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [RaftChannel(channel())];
      a.statuses['POST /feature-flags/evaluate'] = 503;
      a.routes['POST /feature-flags/evaluate'] = (_) => {'error': 'down'};
      a.routes['GET /channels/c1'] = (_) => channel(job: job('running'));
      a.routes['GET /channels/conversion-jobs/j1'] = (_) => {
        'channel': channel(job: job('running')),
        'conversionJob': job('running'),
      };
      await t.pumpWidget(strip(w, const ValueKey('one')));
      await flush(t);
      expect(k('channel-conversion-strip'), findsNothing);
      expect(flagReads(a), 1);
      // The server comes back, but inside the window nothing asks again.
      a.statuses.remove('POST /feature-flags/evaluate');
      flagOn(a);
      await t.pumpWidget(const SizedBox());
      await flush(t);
      await t.pumpWidget(strip(w, const ValueKey('two')));
      await flush(t);
      expect(flagReads(a), 1, reason: 'still inside the stale window');
      expect(k('channel-conversion-strip'), findsNothing);
      // Once the attempt is stale, the next load reads again and the strip
      // comes back without anyone having to find a hidden button.
      now = now.add(conversionFlagStaleAfter + const Duration(seconds: 1));
      await t.pumpWidget(const SizedBox());
      await flush(t);
      await t.pumpWidget(strip(w, const ValueKey('three')));
      await flush(t);
      expect(flagReads(a), 2, reason: 'the stale attempt is read again');
      expect(k('channel-conversion-strip'), findsOne);
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('a failure with no message to show draws nothing', (t) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job('failed', error: ''),
          error: '',
        ),
      ),
    );
    await t.pump();
    expect(k('channel-conversion-error'), findsNothing);
    expect(k('channel-conversion-strip'), findsNothing);
  });

  testWidgets(
    'the line grows with the system text size instead of cutting it',
    (t) async {
      Future<double> boxAt(double scale) async {
        // The scaler goes inside the app: a MaterialApp builds its own
        // MediaQuery from the view and would drop an outer one.
        await t.pumpWidget(
          host(
            MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(
                width: 390,
                child: ChannelConversionStrip(
                  channelName: 'launch-week',
                  job: job('running'),
                ),
              ),
            ),
          ),
        );
        await t.pump();
        expect(t.takeException(), isNull, reason: 'no overflow at ${scale}x');
        return t.getSize(k('channel-conversion-strip')).height;
      }

      // One 40px line plus its 1px seam while the text fits in it; 2.0x is the
      // size at which the title's line box exactly fills the 40.
      expect(await boxAt(1), 41);
      expect(await boxAt(1.3), 41);
      expect(await boxAt(2), 41);
      // Past that the box is a minimum, not a cage (AGENTS.md 文字缩放:
      // 布局重排而不是裁切), and the title is never cut.
      final huge = await boxAt(3.1);
      expect(huge, greaterThan(41));
      expect(
        t.getSize(k('channel-conversion-strip-title')).height,
        lessThanOrEqualTo(huge - 1),
        reason: 'the seam is the only pixel between the title and the edge',
      );
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('each of the five steps is its own thing to read', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job('running'),
          onCancel: () async {},
        ),
      ),
    );
    await t.pump();
    await t.tap(k('channel-conversion-strip-view'));
    await flush(t);
    // Web gives every <li> its own aria-label; ours must not merge them into
    // one utterance.
    // The job's phase is `verify`, so that step is the one under way and the
    // two before it are done.
    for (final label in [
      'Prepare the channel, Completed step',
      'Preserve messages, files, threads, and tasks, Completed step',
      'Verifying history…, Current step, in progress',
      'Update server access, Pending step',
      'Done, Pending step',
    ]) {
      expect(find.bySemanticsLabel(label), findsOne, reason: label);
    }
    await t.pumpWidget(const SizedBox());
    semantics.dispose();
  });
}
