// Data & privacy copy (Web v1.45.0 features/settings/dataExport/DataExportRow.tsx,
// DataExportRequestDialog.tsx, dataExportHooks.ts): what a row says about an
// export, when the wait ends, and what a refused request says.
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart';
import 'computer_detail_view.dart' show computerFileSize;
import 'icu_message.dart' show icuText;

/// When this person (or this server) may ask again; null when that is now.
/// The server counts the exports the list leaves out, so a deleted one still
/// counts (Web `cooldownUntil`).
DateTime? dataExportCooldownUntil(DateTime? nextAllowedAt, DateTime now) =>
    nextAllowedAt != null && nextAllowedAt.isAfter(now) ? nextAllowedAt : null;

/// A day as this section writes it: the month and the day, in the time zone
/// this person reads their times in (Web `useDay` over `useTimeFormatter`).
String dataExportDay(SourceTimeFormatter times, DateTime? when) => when == null
    ? ''
    : DateFormat.MMMMd(times.locale).format(times.wallTime(when));

/// The exports a list shows: a deleted one is gone, not listed (Web `shown`).
List<DataExportItem> dataExportRowsOf(DataExportList list) => [
  for (final item in list.exports)
    if (item.status != DataExportStatus.deleted) item,
];

/// What one export's row says about it.
String dataExportStatusLine(
  BuildContext context,
  SourceTimeFormatter times,
  DataExportMount mount,
  DataExportItem item,
) => switch (item.status) {
  DataExportStatus.queued || DataExportStatus.running => raftText(
    context,
    "Preparing. We'll email you when it's ready.",
  ),
  DataExportStatus.ready => raftFormat(
    context,
    'Ready · {size} · Deleted on {date}',
    {
      'size': computerFileSize(item.sizeBytes ?? 0),
      'date': dataExportDay(times, item.expiresAt),
    },
  ),
  DataExportStatus.failed =>
    mount.kind == DataExportKind.server
        ? raftText(
            context,
            "Couldn't be prepared. It doesn't count toward the 24 hours: you can ask again.",
          )
        : raftText(
            context,
            "Couldn't be prepared. It doesn't count toward the 7 days: you can ask again.",
          ),
  _ => raftText(context, 'Expired: the archive was deleted.'),
};

/// What a refused request says in the dialog's banner. The re-authentication
/// refusals are steps, not banners, so they never reach this.
String dataExportRefusalText(
  BuildContext context,
  SourceTimeFormatter times,
  DataExportMount mount,
  DataExportRefusal refusal,
) => switch (refusal.kind) {
  DataExportRefusalKind.serverNotFound => raftText(
    context,
    "You're no longer a member of one of the servers you chose. Choose your servers again.",
  ),
  DataExportRefusalKind.sessionTooNew => raftText(
    context,
    "You signed in on this device less than a day ago. To keep your data safe, export from a device you've been signed in on for at least a day, or try again tomorrow.",
  ),
  DataExportRefusalKind.signInAgain => raftText(
    context,
    'Sign in again on the web or in the Rafft app to export your data.',
  ),
  DataExportRefusalKind.inFlight => raftText(
    context,
    'An export is already being prepared. Wait for it to finish, or delete it.',
  ),
  DataExportRefusalKind.cooldown =>
    mount.kind == DataExportKind.server
        ? raftFormat(
            context,
            'This server was exported in the last 24 hours. You can ask again on {date}.',
            {'date': dataExportDay(times, refusal.retryAt)},
          )
        : raftFormat(
            context,
            'You exported your data in the last 7 days. You can ask again on {date}.',
            {'date': dataExportDay(times, refusal.retryAt)},
          ),
  DataExportRefusalKind.ownerOnly => raftText(
    context,
    "Only the server's owners can export its data.",
  ),
  DataExportRefusalKind.windowOver => raftText(
    context,
    "This server's data can no longer be exported.",
  ),
  _ => raftText(context, "Couldn't request the export. Try again."),
};

/// What a server export would hold now, a line for the count and a line for
/// the window (Web `summaryLines`).
List<String> dataExportSummaryLines(
  BuildContext context,
  SourceTimeFormatter times,
  ServerDataExportSummary summary,
) {
  final numbers = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  );
  String counted(int value, bool capped) =>
      '${numbers.format(value)}${capped ? '+' : ''}';
  return [
    // Web's own ICU message, so each language picks its plural arms (zh has
    // one arm, Russian four) instead of this choosing between two English
    // sentences (Web `serverDataExport.summary`).
    icuText(
      context,
      '{channels, plural, one {# public channel} other {# public channels}}, {messages} messages and {files} files ({size}).',
      {
        'channels': summary.publicChannels,
        'messages': counted(summary.messages, summary.messagesCapped),
        'files': counted(summary.files, summary.filesCapped),
        'size': computerFileSize(summary.fileBytes),
      },
    ),
    if (summary.historyFrom case final from?)
      raftFormat(
        context,
        'Messages from {date} on: the Free plan keeps the last 30 days.',
        {'date': dataExportDay(times, from)},
      )
    else
      raftText(context, 'All of its history.'),
  ];
}
