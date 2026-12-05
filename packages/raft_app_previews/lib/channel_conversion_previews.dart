import 'package:flutter/material.dart';
import 'package:raft_previews/previews.dart';
import 'package:raft_ui/raft_ui.dart';

import 'package:raft_flutter/features/channel_conversion_strip.dart';

@RaftPreviews('Channel conversion', size: Size(760, 440))
@RaftPreviews('Channel conversion phone', size: Size(320, 600))
Widget channelConversionPreview() => const _ConversionPreview();

class _ConversionPreview extends StatefulWidget {
  const _ConversionPreview();
  @override
  State<_ConversionPreview> createState() => _ConversionPreviewState();
}

class _ConversionPreviewState extends State<_ConversionPreview> {
  String status = 'running';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (status == 'running' || status == 'failed')
        ChannelConversionStrip(
          job: {'status': status, 'phase': 'online_move'},
          status: status,
          connectionWarning: false,
          busy: false,
          error: status == 'failed' ? 'Verification failed.' : null,
          onRetry: status == 'failed'
              ? () => setState(() => status = 'running')
              : null,
          onCancel: () => setState(() => status = 'canceled'),
        ),
      RaftToggleGroup<String>(
        value: {status},
        onChanged: (next) {
          if (next.isNotEmpty) setState(() => status = next.first);
        },
        items: [
          for (final choice in ['running', 'failed', 'done', 'canceled'])
            RaftToggleGroupItem(value: choice, label: choice),
        ],
      ),
    ],
  );
}
