// Source: botiverse/web packages/web/src/components/channel/ChannelConversionStrip.tsx
// at v1.33.1-source.1 (da842d091). The strip's pure reading of a conversion
// job lives here so it can be read and tested without a widget.
export 'package:raft_client/channel_conversion.dart';

/// One of Web's `CONVERSION_STAGES` (ChannelConversionStrip.tsx:262-268). Only
/// the step under way reads as happening ("Verifying history…"); the others
/// read as what the step is ("Verify history").
enum ConversionStage {
  prepare('Prepare the channel', 'Preparing the channel…'),
  preserve(
    'Preserve messages, files, threads, and tasks',
    'Preserving messages, files, threads, and tasks…',
  ),
  verify('Verify history', 'Verifying history…'),
  access('Update server access', 'Updating server access…'),
  done('Done', 'Finishing up…');

  const ConversionStage(this.name, this.current);

  /// Web's `entry.key`, and the strip's `data-stage` in tests.
  String get key => switch (this) {
    ConversionStage.prepare => 'prepare',
    ConversionStage.preserve => 'preserve',
    ConversionStage.verify => 'verify',
    ConversionStage.access => 'access',
    ConversionStage.done => 'done',
  };

  /// `entry.nameId`, as English source text for the catalogs.
  final String name;

  /// `entry.currentId`.
  final String current;
}

/// The five steps in the order the popover lists them.
const conversionStages = ConversionStage.values;

/// Web `conversionStageIndex` (ChannelConversionStrip.tsx:270-276): which step
/// a server phase belongs to. A phase Web's table does not name — v1.33's
/// `online_move` among them (server db/schema.ts:4217) — reads as the first
/// step, as it does on Web.
int conversionStageIndex([String phase = '']) => switch (phase) {
  'done' => conversionStages.length - 1,
  'verify' => 2,
  'audience_cutover' || 'residual_cleanup' || 'finalize' => 3,
  'prepare_tasks' ||
  'move_parent_messages' ||
  'prepare_threads' ||
  'move_thread_messages' => 1,
  _ => 0,
};

/// Web `conversionProgress` (ChannelConversionStrip.tsx:278-292): how far along
/// the bar reads, 0-100.
int conversionProgress(String phase) => switch (phase) {
  'prepare' => 15,
  'prepare_tasks' => 25,
  'move_parent_messages' => 45,
  'prepare_threads' => 60,
  'move_thread_messages' => 72,
  'verify' => 82,
  'audience_cutover' => 90,
  'residual_cleanup' => 95,
  'finalize' => 98,
  'done' => 100,
  _ => 10,
};

final _uploadsInFlightWordings = [
  RegExp(r'attachment upload(?: records)? .*in flight', caseSensitive: false),
  RegExp(r'attachment upload(?:s)? .*in progress', caseSensitive: false),
  RegExp(r'uploads? (?:are|is) still in flight', caseSensitive: false),
];
final _uploadCountInError = RegExp(
  r'because\s+(\d+)\s+attachment uploads?',
  caseSensitive: false,
);

/// Web `isUploadsInFlightError` + `uploadCountFromProgress` +
/// `uploadCountFromError` (ChannelConversionStrip.tsx:296-319) in one answer:
/// how many attachment uploads the conversion is waiting for, or null when
/// [error] is some other failure.
///
/// The count comes from the job when the server persisted one
/// (`progress.uploadCount`, server channelConversionService.ts:1603), and is
/// read out of the server's sentence for a job retained from before that.
/// Never inferred from anything else: one is the safe answer.
int? conversionUploadsInFlight(String? error, Map<String, dynamic> progress) {
  final text = error ?? '';
  final named =
      progress['errorCode'] == 'channel_conversion_uploads_in_flight' ||
      _uploadsInFlightWordings.any((it) => it.hasMatch(text));
  if (!named) return null;
  final persisted = progress['uploadCount'];
  // Web reads `progress?.uploadCount ?` as a truth test, so 0, "", false, null
  // and absent all fall through to the sentence.
  final truthy = switch (persisted) {
    null => false,
    final num it => it != 0,
    final String it => it.isNotEmpty,
    final bool it => it,
    _ => true,
  };
  if (!truthy) return _countFromError(text);
  // `typeof === "number" && Number.isInteger(n) && n > 0`: a 3.0 on the wire
  // is the integer 3 in JavaScript, and so is 1e1.
  if (persisted is num &&
      persisted > 0 &&
      persisted.toDouble() == persisted.roundToDouble()) {
    return persisted.toInt();
  }
  return 1;
}

/// The biggest integer JavaScript can tell apart from its neighbours, which is
/// what Web's `Number.isSafeInteger` bounds the counted sentence by.
const _safeInteger = 9007199254740991;

int _countFromError(String error) {
  final count = int.tryParse(_uploadCountInError.firstMatch(error)?[1] ?? '');
  return count != null && count > 0 && count <= _safeInteger ? count : 1;
}

String conversionPhaseLabel(String phase) => switch (phase) {
  'prepare' => 'Preparing conversion',
  'prepare_tasks' ||
  'move_parent_messages' ||
  'prepare_threads' ||
  'move_thread_messages' => 'Preserving messages, files, threads, and tasks',
  'verify' => 'Verifying history',
  'audience_cutover' ||
  'residual_cleanup' ||
  'finalize' => 'Updating server access',
  'done' => 'Conversion complete',
  _ => 'Converting channel',
};
