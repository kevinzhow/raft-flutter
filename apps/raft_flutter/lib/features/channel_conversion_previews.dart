import 'package:flutter/material.dart';
import 'package:raft_ui/previews.dart';
import 'package:raft_ui/raft_ui.dart';

import 'channel_conversion_strip.dart';

@RaftPreviews('Channel conversion strip', size: Size(800, 260))
@RaftPreviews('Channel conversion strip phone', size: Size(390, 320))
Widget channelConversionPreview() => const _ConversionPreview();

/// The strip above the timeline in each of the states a conversion reaches.
class _ConversionPreview extends StatefulWidget {
  const _ConversionPreview();
  @override
  State<_ConversionPreview> createState() => _ConversionPreviewState();
}

class _ConversionPreviewState extends State<_ConversionPreview> {
  String state = 'running';

  Map<String, dynamic> get job => {
    'id': 'preview',
    'status': state == 'failed' ? 'failed' : 'running',
    'phase': state == 'complete' ? 'done' : 'move_parent_messages',
    'canCancel': true,
    'progress': const <String, dynamic>{},
  };

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (state == 'canceled')
        Padding(
          padding: const EdgeInsets.all(RaftSpace.x4),
          child: Text(
            raftText(
              context,
              'Conversion canceled. The original channel was restored.',
            ),
          ),
        )
      else
        ChannelConversionStrip(
          channelName: 'launch-week',
          job: state == 'admitted' ? const {} : job,
          admissionPending: state == 'admitted',
          // An unknown outcome is a warning that has lasted, so both are on.
          connectionWarning: state == 'unconfirmed' || state == 'unknown',
          observationSettled: state == 'unknown',
          error: state == 'failed'
              ? "Verifying history found 3 messages that didn't copy."
              : null,
          onRetry: () => setState(() => state = 'running'),
          onCancel: () async => setState(() => state = 'canceled'),
          onCheckStatus: () => setState(() => state = 'running'),
        ),
      Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftToggleGroup<String>(
          value: {state},
          onChanged: (next) {
            if (next.isNotEmpty) setState(() => state = next.first);
          },
          items: [
            for (final choice in [
              'running',
              'complete',
              'failed',
              'admitted',
              'unconfirmed',
              'unknown',
            ])
              RaftToggleGroupItem(value: choice, label: choice),
          ],
        ),
      ),
      ],
    ),
  );
}
