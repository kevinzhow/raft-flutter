import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_conversion_section.dart';
import 'package:raft_flutter/features/conversation_panel.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture, host;

Map<String, dynamic> channel({
  String type = 'channel',
  Map<String, dynamic>? job,
  Map<String, dynamic>? command,
}) => {
  'id': 'c1',
  'name': 'work',
  'type': type,
  'joined': true,
  'conversionJob': job,
  'conversionCommand': command,
};
Map<String, dynamic> job(String status, {bool canCancel = true}) => {
  'id': 'j1',
  'status': status,
  'phase': status == 'done' ? 'done' : 'prepare',
  'canCancel': canCancel,
};
Future<void> flush(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  testWidgets('conversation follows online conversion without a feature flag', (
    t,
  ) async {
    final (w, a) = (await t.runAsync(fixture))!;
    addTearDown(w.dispose);
    Map<String, dynamic> receipt = {
      ...job('running', canCancel: false),
      'phase': 'online_moved',
      'blocksSending': false,
    };
    w.channel = RaftChannel(channel());
    w.channels = [w.channel!];
    a.routes['POST /feature-flags/evaluate'] = (_) => {'evaluations': []};
    a.routes['GET /channels/c1'] = (_) => channel(job: receipt);
    a.routes['GET /channels/conversion-jobs/j1'] = (_) => {
      'conversionJob': receipt,
    };

    await t.pumpWidget(host(ConversationPanel(controller: w)));
    await flush(t);
    expect(find.text('Connecting with people outside…'), findsNothing);
    w.emit(const RaftEvent('channel:updated', {'channelId': 'c1'}));
    await flush(t);
    expect(find.text('Connecting with people outside…'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
    expect(find.text('Verifying history…'), findsNothing);

    await t.tap(find.text('View'));
    await flush(t);
    expect(find.text('Verifying history…'), findsOneWidget);
    expect(find.text('Cancel connecting'), findsNothing);

    receipt = job('done', canCancel: false);
    await t.pump(const Duration(seconds: 10));
    await flush(t);
    expect(find.text('Connecting with people outside…'), findsNothing);
    expect(find.text('Verifying history…'), findsNothing);
    expect(
      a.calls.where((c) => c.path == '/channels/conversion-jobs/j1'),
      hasLength(1),
    );
    expect(
      a.calls.where(
        (c) =>
            c.path == '/feature-flags/evaluate' &&
            (c.data as Map)['keys'].contains('external_channels_v1'),
      ),
      isEmpty,
    );
    await t.pumpWidget(const SizedBox());
  });

  test('canonical projection is authoritative and inconsistent snapshots fail closed', () {
    final value = ChannelConversionSnapshot.from({
      'conversionState': {
        'status': 'pending',
        'command': {'id': 'new', 'kind': 'retry', 'status': 'pending'},
        'job': job('failed'),
      },
      'conversionJob': job('done'),
    });
    expect(value.status, 'pending');
    expect(value.job['status'], 'failed');
    expect(
      () => ChannelConversionSnapshot.from({
        'conversionState': {
          'status': 'done',
          'command': null,
          'job': job('running'),
        },
      }),
      throwsFormatException,
    );
    expect(
      ChannelConversionSnapshot.from(
        channel(job: job('running', canCancel: false)),
      ).canCancel,
      false,
    );
  });
  test('old terminal jobs and completed commands without a job cannot settle new start', () {
    final old = ChannelConversionSnapshot.from(
      channel(
        job: job('done'),
        command: {
          'id': 'previous',
          'kind': 'start',
          'status': 'completed',
          'jobId': 'j1',
        },
      ),
    );
    final pending = ConversionObservation(
      token: 'next',
      kind: 'start',
      baseline: old,
      previousCommandId: 'previous',
    );
    expect(pending.settles(old), false);
    expect(
      pending.settles(
        ChannelConversionSnapshot.from(
          channel(
            command: {'id': 'next', 'kind': 'start', 'status': 'completed'},
          ),
        ),
      ),
      false,
    );
    expect(
      pending.settles(
        ChannelConversionSnapshot.from(
          channel(
            job: job('running'),
            command: {
              'id': 'next',
              'kind': 'start',
              'status': 'completed',
              'jobId': 'j1',
            },
          ),
        ),
      ),
      true,
    );
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(conversionCommandIdentity()),
      true,
    );
  });
  testWidgets('idle and unauthorized channels do not request conversion', (
    t,
  ) async {
    for (final role in ['owner', 'member']) {
      final (w, a) = (await t.runAsync(() => fixture(role)))!;
      addTearDown(w.dispose);
      w.channels = [
        RaftChannel(channel(job: role == 'owner' ? null : job('running'))),
      ];
      await t.pumpWidget(
        host(
          ChannelConversionSection(
            key: ValueKey(role),
            controller: w,
            channelId: 'c1',
          ),
        ),
      );
      await flush(t);
      expect(find.text('Connecting with people outside…'), findsNothing);
      expect(a.calls.where((c) => c.path.startsWith('/channels')), isEmpty);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Settings keeps active upload recovery without polling conversion',
    (t) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [RaftChannel(channel(type: 'joint', job: job('failed')))];
      var canceled = false;
      a.routes['GET /attachments/upload-sessions/c1/active'] = (_) => {
        'uploads': [
          if (!canceled)
            {
              'uploadId': 'upload1',
              'filename': 'report.pdf',
              'state': 'verifying',
              'sizeBytes': 80,
            },
        ],
      };
      a.routes['DELETE /attachments/upload-sessions/upload1'] = (_) {
        canceled = true;
        return {};
      };
      await t.pumpWidget(
        host(
          ChannelConversionSection(
            controller: w,
            channelId: 'c1',
            uploadsOnly: true,
          ),
        ),
      );
      await flush(t);
      expect(find.text('report.pdf'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      await t.tap(find.text('Cancel Upload'));
      await flush(t);
      await t.tap(find.text('Cancel Upload').last);
      await flush(t);
      expect(canceled, isTrue);
      expect(find.text('report.pdf'), findsNothing);
      expect(a.calls.where((c) => c.path.startsWith('/channels')), isEmpty);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'failed conversion receipt can retry despite an early joint projection; cutover cannot cancel',
    (t) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [
        RaftChannel(
          channel(type: 'joint', job: job('failed', canCancel: false)),
        ),
      ];
      a.routes['GET /channels/c1'] = (_) =>
          channel(type: 'joint', job: job('failed', canCancel: false));
      a.routes['GET /attachments/upload-sessions/c1/active'] = (_) => {
        'uploads': [],
      };
      a.routes['POST /channels/conversion-jobs/j1/retry'] = (_) => {
        'conversionJob': job('running', canCancel: false),
      };
      a.routes['GET /channels/conversion-jobs/j1'] = (_) => {
        'channel': channel(
          type: 'joint',
          job: job('running', canCancel: false),
        ),
        'conversionJob': job('running', canCancel: false),
      };
      await t.pumpWidget(
        host(ChannelConversionSection(controller: w, channelId: 'c1')),
      );
      await flush(t);
      expect(find.text('Cancel connecting'), findsNothing);
      await t.tap(find.text('Retry'));
      await flush(t);
      expect(a.calls.singleWhere((c) => c.path.endsWith('/retry')).data.keys, [
        'commandId',
      ]);
      expect(find.text('Convert to joint channel'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
  for (final retry in [true, false]) {
    final action = retry ? 'retry' : 'refresh';
    testWidgets('failed job shows one recovery warning after a $action 500', (
      t,
    ) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      final failed = channel(
        job: {...job('failed'), 'error': 'Original verification failed.'},
      );
      w.channel = RaftChannel(failed);
      w.channels = [w.channel!];
      const channelRead = 'GET /channels/c1';
      const jobRead = 'GET /channels/conversion-jobs/j1';
      const retryWrite = 'POST /channels/conversion-jobs/j1/retry';
      a.routes[channelRead] = (_) => failed;
      a.routes[jobRead] = (_) => failed;
      a.routes[retryWrite] = (_) => {'error': 'Temporary server error'};

      await t.pumpWidget(host(ConversationPanel(controller: w)));
      await flush(t);
      final priorFailure = find.textContaining('Original verification failed.');
      final warning = find.textContaining(
        'Conversion status could not be confirmed.',
      );
      final progress = find.text('Connecting with people outside…');
      final check = find.text('View latest status');
      expect(priorFailure, findsOneWidget);
      expect(warning, findsNothing);

      if (retry) {
        a.statuses[retryWrite] = 500;
        await t.tap(find.text('Retry'));
      } else {
        a.statuses[channelRead] = 500;
        w.emit(const RaftEvent('channel:updated', {'channelId': 'c1'}));
      }
      await flush(t);
      expect(warning, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ChannelConversionSection),
          matching: find.byType(RaftPanelNotice),
        ),
        findsOneWidget,
      );
      expect(priorFailure, findsNothing);
      expect(progress, findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Cancel connecting'), findsNothing);

      final running = channel(job: job('running'));
      a.statuses.remove(channelRead);
      a.routes[channelRead] = (_) => running;
      a.routes[jobRead] = (_) => running;
      await t.tap(check);
      await flush(t);
      expect(warning, findsNothing);
      expect(priorFailure, findsNothing);
      expect(progress, findsOneWidget);
      expect(
        a.calls.where((c) => c.path.endsWith('/retry')),
        hasLength(retry ? 1 : 0),
      );
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'failed admission without a job shows an error without progress',
    (t) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      final failed = channel(
        command: {
          'id': 'start-1',
          'kind': 'start',
          'status': 'failed',
          'error': 'Could not reserve the source channel.',
        },
      );
      w.channel = RaftChannel(failed);
      w.channels = [w.channel!];
      a.routes['GET /channels/c1'] = (_) => failed;

      await t.pumpWidget(host(ConversationPanel(controller: w)));
      await flush(t);
      expect(
        find.text('Could not reserve the source channel.'),
        findsOneWidget,
      );
      expect(find.text('Connecting with people outside…'), findsNothing);
      expect(find.text('View'), findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(
        a.calls.where((c) => c.path.contains('/conversion-jobs/')),
        isEmpty,
      );
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'cancel acknowledgement cannot be overwritten by an older running poll',
    (t) async {
      final (w, a) = (await t.runAsync(fixture))!;
      addTearDown(w.dispose);
      w.channels = [RaftChannel(channel(job: job('running')))];
      a.routes['GET /channels/c1'] = (_) => channel(job: job('running'));
      a.routes['GET /attachments/upload-sessions/c1/active'] = (_) => {
        'uploads': [],
      };
      final oldPoll = Completer<dynamic>();
      a.routes['GET /channels/conversion-jobs/j1'] = (_) => oldPoll.future;
      await t.pumpWidget(
        host(ChannelConversionSection(controller: w, channelId: 'c1')),
      );
      await flush(t);
      await t.pump(const Duration(seconds: 10));
      await flush(t);
      expect(
        a.calls.where((c) => c.path == '/channels/conversion-jobs/j1'),
        isNotEmpty,
      );
      final canceled = {
        'channel': channel(job: job('canceled')),
        'conversionJob': job('canceled'),
      };
      a.routes['POST /channels/conversion-jobs/j1/cancel'] = (_) => canceled;
      a.routes['GET /channels/conversion-jobs/j1'] = (_) => canceled;
      await t.tap(find.text('View'));
      await flush(t);
      await t.tap(find.text('Cancel connecting'));
      await flush(t);
      expect(a.calls.where((c) => c.path.endsWith('/cancel')), isEmpty);
      await t.tap(
        find.byKey(const ValueKey('channel-conversion-cancel-confirm')),
      );
      await flush(t);
      expect(a.calls.singleWhere((c) => c.path.endsWith('/cancel')).data.keys, [
        'commandId',
      ]);
      expect(find.text('Connecting with people outside…'), findsNothing);
      oldPoll.complete({
        'channel': channel(job: job('running')),
        'conversionJob': job('running'),
      });
      await flush(t);
      expect(find.text('Connecting with people outside…'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
}
