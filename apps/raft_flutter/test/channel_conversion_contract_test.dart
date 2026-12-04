// The conversion strip's pure reading of a job: which of the five steps is
// under way, how far along the bar is, and whether the failure is the
// "uploads still going" one that gets its own counted sentence.
// Source: Web packages/web/src/components/channel/ChannelConversionStrip.tsx
// at v1.33.1-source.1 (da842d091), lines 262-331.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/channel_conversion_contract.dart';

void main() {
  test('the five steps are the ones Web lists, in order', () {
    expect(conversionStages.map((s) => s.key), [
      'prepare',
      'preserve',
      'verify',
      'access',
      'done',
    ]);
    expect(conversionStages.length, 5);
    // Only the step under way reads as happening; the rest read as what they are.
    expect(conversionStages.first.name, 'Prepare the channel');
    expect(conversionStages.first.current, 'Preparing the channel…');
    expect(conversionStages.last.name, 'Done');
    expect(conversionStages.last.current, 'Finishing up…');
  });

  test('every server phase lands on a step', () {
    // ChannelConversionStrip.tsx:270-276.
    expect(conversionStageIndex('done'), 4);
    expect(conversionStageIndex('verify'), 2);
    for (final phase in ['audience_cutover', 'residual_cleanup', 'finalize']) {
      expect(conversionStageIndex(phase), 3, reason: phase);
    }
    for (final phase in [
      'prepare_tasks',
      'move_parent_messages',
      'prepare_threads',
      'move_thread_messages',
    ]) {
      expect(conversionStageIndex(phase), 1, reason: phase);
    }
    expect(conversionStageIndex('prepare'), 0);
    expect(conversionStageIndex(''), 0);
    // v1.33 added the phase `online_move` on the server
    // (packages/server/src/db/schema.ts:4217) and Web's table does not name
    // it, so Web shows the first step for it. We show the same.
    expect(conversionStageIndex('online_move'), 0);
  });

  test('the bar reads the phase, and an unknown phase is 10%', () {
    // ChannelConversionStrip.tsx:278-292.
    expect(conversionProgress('prepare'), 15);
    expect(conversionProgress('prepare_tasks'), 25);
    expect(conversionProgress('move_parent_messages'), 45);
    expect(conversionProgress('prepare_threads'), 60);
    expect(conversionProgress('move_thread_messages'), 72);
    expect(conversionProgress('verify'), 82);
    expect(conversionProgress('audience_cutover'), 90);
    expect(conversionProgress('residual_cleanup'), 95);
    expect(conversionProgress('finalize'), 98);
    expect(conversionProgress('done'), 100);
    expect(conversionProgress(''), 10);
    expect(conversionProgress('online_move'), 10);
  });

  group('uploads still going', () {
    test('the server error code names it, whatever the text says', () {
      expect(
        conversionUploadsInFlight('Something went wrong', const {
          'errorCode': 'channel_conversion_uploads_in_flight',
          'uploadCount': 3,
        }),
        3,
      );
    });

    test('an older job without the count reads it out of the message', () {
      // The server's own sentence, services/channelConversionPreparation.ts.
      expect(
        conversionUploadsInFlight(
          'Channel conversion is paused because 4 attachment uploads are '
          'still in progress. Return to the original channel and wait for '
          'the uploads to finish, or cancel them; then return to Settings '
          'and retry conversion.',
          const {},
        ),
        4,
      );
      expect(
        conversionUploadsInFlight(
          'Channel conversion is paused because 1 attachment upload is '
          'still in progress.',
          const {},
        ),
        1,
      );
    });

    test('the other two wordings Web accepts are recognised', () {
      expect(
        conversionUploadsInFlight(
          'Blocked: attachment upload records are in flight.',
          const {},
        ),
        1,
      );
      expect(
        conversionUploadsInFlight('3 uploads are still in flight.', const {}),
        1,
      );
    });

    test('a count that is not a whole number above zero counts as one', () {
      expect(
        conversionUploadsInFlight('uploads are still in flight', const {
          'uploadCount': 'many',
        }),
        1,
      );
      expect(
        conversionUploadsInFlight('uploads are still in flight', const {
          'uploadCount': -2,
        }),
        1,
      );
      // Zero is no count at all: fall back to the message, which has none.
      expect(
        conversionUploadsInFlight('uploads are still in flight', const {
          'uploadCount': 0,
        }),
        1,
      );
    });

    test('any other failure is not this one', () {
      expect(
        conversionUploadsInFlight(
          'Verifying history found 3 messages that did not copy.',
          const {},
        ),
        null,
      );
      expect(conversionUploadsInFlight(null, const {}), null);
      expect(conversionUploadsInFlight('', const {}), null);
    });
  });
}
