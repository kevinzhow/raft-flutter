export 'package:raft_client/channel_conversion.dart';

enum ConversionStage {
  prepare('Prepare the channel', 'Preparing the channel…'),
  preserve(
    'Preserve messages, files, threads, and tasks',
    'Preserving messages, files, threads, and tasks…',
  ),
  verify('Verify history', 'Verifying history…'),
  access('Update server access', 'Updating server access…'),
  done('Done', 'Finishing up…');

  const ConversionStage(this.label, this.current);
  final String label, current;
}

// Web ChannelConversionStrip.tsx groups online migration into the same
// visible stages kept for older conversion jobs.
({ConversionStage stage, int percent}) conversionPhase(String phase) =>
    switch (phase) {
      'prepare' => (stage: ConversionStage.prepare, percent: 15),
      'prepare_tasks' => (stage: ConversionStage.preserve, percent: 25),
      'move_parent_messages' ||
      'online_prepare_threads' ||
      'online_move' ||
      'online_cancel' => (stage: ConversionStage.preserve, percent: 45),
      'prepare_threads' => (stage: ConversionStage.preserve, percent: 60),
      'move_thread_messages' => (stage: ConversionStage.preserve, percent: 72),
      'verify' ||
      'online_moved' => (stage: ConversionStage.verify, percent: 82),
      'audience_cutover' => (stage: ConversionStage.access, percent: 90),
      'residual_cleanup' ||
      'online_switched' => (stage: ConversionStage.access, percent: 95),
      'finalize' => (stage: ConversionStage.access, percent: 98),
      'done' => (stage: ConversionStage.done, percent: 100),
      _ => (stage: ConversionStage.prepare, percent: 10),
    };
