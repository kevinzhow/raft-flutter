// The strip above the timeline while a channel is being connected with people
// outside: running, paused, failed, and what View's popover says.
// Source: Web packages/web/src/components/channel/ChannelConversionStrip.tsx
// at v1.33.1-source.1 (da842d091), and its own behaviour test
// packages/web/src/features/channel/tests/channelConversionStrip.behavior.test.tsx.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/channel_conversion_strip.dart';
import 'package:raft_ui/raft_ui.dart';

Map<String, dynamic> job({
  String status = 'running',
  String phase = 'move_parent_messages',
  bool canCancel = true,
  String? error,
  Map<String, dynamic> progress = const {},
}) => {
  'id': 'j1',
  'status': status,
  'phase': phase,
  'canCancel': canCancel,
  'error': error,
  'progress': progress,
};

Widget host(Widget child, {double width = 800, Locale? locale}) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        // The Raft catalogs read the locale, and the Material delegates do not
        // ship zh_CN here, so the locale is overridden around the child rather
        // than declared on the app.
        child: locale == null
            ? child
            : Builder(
                builder: (context) => Localizations.override(
                  context: context,
                  locale: locale,
                  child: child,
                ),
              ),
      ),
    ),
  ),
);

Finder byKey(String key) => find.byKey(ValueKey(key));

/// The strip's spinner never stops, so `pumpAndSettle` cannot be used: pump a
/// bounded number of frames instead.
Future<void> flush(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  testWidgets('a running conversion is one line with the bar and the percent', (
    t,
  ) async {
    await t.pumpWidget(
      host(ChannelConversionStrip(channelName: 'launch-week', job: job())),
    );
    await t.pump();
    expect(byKey('channel-conversion-strip'), findsOne);
    expect(
      find.text('Connecting with people outside…'),
      findsOne,
      reason: 'channel.conversionStrip.title',
    );
    // move_parent_messages is 45% (ChannelConversionStrip.tsx:282).
    expect(find.text('45%'), findsOne);
    expect(byKey('channel-conversion-strip-progress'), findsOne);
    expect(find.text('View'), findsOne);
    // One 40px line plus the 1px seam under it, whatever the width.
    expect(t.getSize(byKey('channel-conversion-strip')).height, 41);
    expect(byKey('channel-conversion-error'), findsNothing);
  });

  testWidgets('a conversation under 560px wide gives the bar up', (t) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(channelName: 'launch-week', job: job()),
        width: 390,
      ),
    );
    await t.pump();
    expect(byKey('channel-conversion-strip-progress'), findsNothing);
    expect(find.text('45%'), findsOne);
    expect(find.text('View'), findsOne);
    expect(t.getSize(byKey('channel-conversion-strip')).height, 41);
  });

  testWidgets('100% reads as three digits and done is the last step', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(phase: 'done'),
        ),
      ),
    );
    await t.pump();
    expect(find.text('100%'), findsOne);
  });

  testWidgets('admitted with no job yet reads as 0%', (t) async {
    await t.pumpWidget(
      host(
        const ChannelConversionStrip(
          channelName: 'launch-week',
          admissionPending: true,
        ),
      ),
    );
    await t.pump();
    expect(find.text('0%'), findsOne);
    expect(byKey('channel-conversion-strip'), findsOne);
  });

  testWidgets('View opens the five steps, the current one under way', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(),
          onCancel: () async {},
        ),
      ),
    );
    await t.pump();
    await t.tap(byKey('channel-conversion-strip-view'));
    await flush(t);
    expect(byKey('channel-conversion-popover'), findsOne);
    expect(
      find.text(
        'Existing messages, files, and members stay. A channel with a long '
        'history can take a few minutes.',
      ),
      findsOne,
    );
    // move_parent_messages is step 1 of 5 (ChannelConversionStrip.tsx:274).
    expect(find.text('Prepare the channel'), findsOne);
    expect(
      find.text('Preserving messages, files, threads, and tasks…'),
      findsOne,
      reason: 'the step under way reads as happening',
    );
    expect(find.text('Verify history'), findsOne);
    expect(find.text('Update server access'), findsOne);
    expect(find.text('Done'), findsOne);
    expect(find.text('Cancel connecting'), findsOne);
  });

  testWidgets('a conversion whose status cannot be read pauses the steps', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(),
          connectionWarning: true,
          onCancel: () async {},
          onCheckStatus: () {},
        ),
      ),
    );
    await t.pump();
    expect(byKey('channel-conversion-connection-warning'), findsOne);
    expect(
      find.text(
        'Conversion status could not be confirmed. Reconnecting; the last '
        'known progress is preserved.',
      ),
      findsOne,
    );
    expect(find.text('View latest status'), findsOne);
    await t.tap(byKey('channel-conversion-strip-view'));
    await flush(t);
    // Paused: no step reads as under way, so the second step is named, not -ing.
    expect(find.text('Preserve messages, files, threads, and tasks'), findsOne);
    expect(
      find.text('Preserving messages, files, threads, and tasks…'),
      findsNothing,
    );
  });

  testWidgets('a warning that has lasted says the outcome is unknown', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(),
          connectionWarning: true,
          observationSettled: true,
          onCheckStatus: () {},
        ),
      ),
    );
    await t.pump();
    expect(
      find.text(
        "We haven't received confirmation yet. View the latest status; "
        'background checks will continue.',
      ),
      findsOne,
    );
  });

  testWidgets('a failed conversion replaces the strip with a notice', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(
            status: 'failed',
            error: "Verifying history found 3 messages that didn't copy.",
          ),
          error: "Verifying history found 3 messages that didn't copy.",
          onRetry: () {},
          onCancel: () async {},
        ),
      ),
    );
    await t.pump();
    expect(byKey('channel-conversion-strip'), findsNothing);
    expect(byKey('channel-conversion-error'), findsOne);
    expect(
      find.text(
        "Couldn't finish connecting outside. Verifying history found 3 "
        "messages that didn't copy.",
      ),
      findsOne,
    );
    expect(find.text('Retry'), findsOne);
    expect(find.text('Cancel connecting'), findsOne);
  });

  testWidgets('a conversion waiting on uploads counts them', (t) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(
            status: 'failed',
            error: 'Channel conversion is paused because 2 attachment '
                'uploads are still in progress.',
            progress: const {
              'errorCode': 'channel_conversion_uploads_in_flight',
              'uploadCount': 2,
            },
          ),
          error: 'Channel conversion is paused because 2 attachment uploads '
              'are still in progress.',
          onRetry: () {},
        ),
      ),
    );
    await t.pump();
    expect(
      find.textContaining('2 attachments are still uploading.'),
      findsOne,
      reason: 'channel.edit.convertUploadsInFlight, plural other',
    );
    expect(
      find.textContaining(
        'Wait for the upload to finish or cancel it in the channel, then retry.',
      ),
      findsOne,
    );
    expect(find.textContaining('still in progress'), findsNothing);
  });

  testWidgets('one upload reads in the singular', (t) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(
            status: 'failed',
            progress: const {
              'errorCode': 'channel_conversion_uploads_in_flight',
              'uploadCount': 1,
            },
          ),
          error: 'uploads are still in flight',
          onRetry: () {},
        ),
      ),
    );
    await t.pump();
    expect(
      find.textContaining('One attachment is still uploading.'),
      findsOne,
    );
  });

  testWidgets('Cancel asks before it cancels, and Keep connecting backs out', (
    t,
  ) async {
    var cancelled = 0;
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(),
          onCancel: () async => cancelled++,
        ),
      ),
    );
    await t.pump();
    await t.tap(byKey('channel-conversion-strip-view'));
    await flush(t);
    await t.tap(find.text('Cancel connecting'));
    await flush(t);
    expect(find.text('Cancel connecting?'), findsOne);
    expect(
      find.text('#launch-week goes back to how it was before.'),
      findsOne,
    );
    expect(byKey('channel-conversion-popover'), findsNothing);
    await t.tap(find.text('Keep connecting'));
    await flush(t);
    expect(cancelled, 0);
    expect(find.text('Cancel connecting?'), findsNothing);
  });

  testWidgets('confirming the cancel calls it once', (t) async {
    var cancelled = 0;
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: job(),
          onCancel: () async => cancelled++,
        ),
      ),
    );
    await t.pump();
    await t.tap(byKey('channel-conversion-strip-view'));
    await flush(t);
    await t.tap(find.text('Cancel connecting'));
    await flush(t);
    await t.tap(byKey('channel-conversion-cancel-confirm'));
    await flush(t);
    expect(cancelled, 1);
  });

  testWidgets('no cancel offered means the popover has no action', (t) async {
    await t.pumpWidget(
      host(ChannelConversionStrip(channelName: 'launch-week', job: job())),
    );
    await t.pump();
    await t.tap(byKey('channel-conversion-strip-view'));
    await flush(t);
    expect(byKey('channel-conversion-popover'), findsOne);
    expect(find.text('Cancel connecting'), findsNothing);
  });

  testWidgets('the Chinese catalog carries the strip', (t) async {
    await t.pumpWidget(
      host(
        ChannelConversionStrip(
          channelName: '发布周',
          job: job(),
          onCancel: () async {},
        ),
        locale: const Locale('zh', 'CN'),
      ),
    );
    await t.pump();
    expect(find.text('正在连接外部…'), findsOne);
    await t.tap(byKey('channel-conversion-strip-view'));
    await flush(t);
    expect(find.text('正在保留消息、文件、消息列和任务'), findsOne);
    expect(find.text('取消连接'), findsOne);
  });
}
