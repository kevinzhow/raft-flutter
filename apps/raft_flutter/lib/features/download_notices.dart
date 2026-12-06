// Downloads that outlive the page that asked for them (#398): the progress
// toast every download shows, and a save to a place the person picked whose
// bytes come through the app-level [AttachmentDownloads].
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_downloads.dart';
import '../data/user_error.dart';
import '../platform/attachment_files.dart';

/// Owns the app's downloads that belong to no workspace (a public server
/// page, an artifact link's own download) above every page, so leaving a page
/// does not stop them, and provides them as [AttachmentDownloadsScope].
class AttachmentDownloadsHost extends StatefulWidget {
  const AttachmentDownloadsHost({super.key, required this.child});
  final Widget child;

  @override
  State<AttachmentDownloadsHost> createState() =>
      _AttachmentDownloadsHostState();
}

class _AttachmentDownloadsHostState extends State<AttachmentDownloadsHost> {
  final downloads = AttachmentDownloads();

  @override
  void dispose() {
    downloads.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AttachmentDownloadsScope(downloads: downloads, child: widget.child);
}

/// The app's downloads that belong to no workspace ([AttachmentDownloadsHost]).
class AttachmentDownloadsScope extends InheritedWidget {
  const AttachmentDownloadsScope({
    super.key,
    required this.downloads,
    required super.child,
  });

  final AttachmentDownloads downloads;

  /// The app's downloads, or null outside the app (a bare widget test).
  static AttachmentDownloads? maybeOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<AttachmentDownloadsScope>()
      ?.downloads;

  @override
  bool updateShouldNotify(AttachmentDownloadsScope oldWidget) =>
      downloads != oldWidget.downloads;
}

/// Where a download's notices go: [context] while it is mounted, then the
/// app's root navigator (the toast host is above it), so a download that
/// ends after the person left still says so.
BuildContext? Function() downloadNotices(BuildContext context) {
  final root = Navigator.maybeOf(context, rootNavigator: true)?.context;
  return () =>
      context.mounted ? context : (root != null && root.mounted ? root : null);
}

/// `Downloading {file}` with `1.2 / 3.4 MB · 35%` and Cancel; it stays while
/// [job] runs (Web DesktopDownloadToasts, `timeout: 0`). [sizeBytes] stands
/// in for a total the server does not send.
RaftToastHandle? showDownloadProgress(
  BuildContext? Function() notices,
  AttachmentDownload job, {
  required String filename,
  int? sizeBytes,
}) {
  final c = notices();
  final host = c == null ? null : RaftToastHost.maybeOf(c);
  if (c == null || host == null) return null;
  final connecting = raftText(c, 'Connecting…');
  String detail() {
    final now = job.progress.value;
    final progress = RaftTransferProgress(
      received: now?.received ?? 0,
      total: now?.total,
    ).withFallbackTotal(sizeBytes);
    final fraction = progress.fraction;
    if (progress.waiting) return connecting;
    return fraction == null
        ? progress.sizeLabel
        : '${progress.sizeLabel} · ${(fraction * 100).floor()}%';
  }

  final handle = host.show(
    raftFormat(c, 'Downloading {file}', {'file': filename}),
    description: detail(),
    tone: RaftToastRecipeTone.info,
    actionLabel: raftText(c, 'Cancel'),
    onAction: job.cancel,
    duration: RaftToastController.untilClosed,
  );
  void update() => handle.updateDescription(detail());
  job.progress.addListener(update);
  unawaited(
    job.done
        .then<void>((_) {}, onError: (Object _) {})
        .whenComplete(() => job.progress.removeListener(update)),
  );
  return handle;
}

/// Saves a file where the person picks, its bytes coming through
/// [downloads]: the picker first (a declined picker transfers nothing), then
/// a resumable download that does not stop when the page that asked goes,
/// with [showDownloadProgress]; the file is written to the picked place only
/// once it is whole and [authorized] (the account and server it started
/// under) still holds. Ends with `Saved {name}` or the reason it failed.
///
/// [url] names what is saved; [partial] is where the bytes so far stay
/// between attempts; [open] makes one request (with Range when bytes are
/// held). [describe] words a failure ([failure] when it does not). Notices
/// go where [notices] says ([downloadNotices]). [cancel] stops it from
/// outside; [onStarted] receives the running download. A save of the same [id]
/// that is being picked or is running is not started twice
/// ([AttachmentDownloads.reserve]). Returns the destination, or null when
/// declined, cancelled, already saving or no longer authorized.
Future<String?> saveThroughDownloads(
  BuildContext? Function() notices, {
  required AttachmentFiles files,
  required AttachmentDownloads downloads,
  required String url,
  required Object scope,
  required String id,
  required String filename,
  required String mimeType,
  required Future<File> Function() partial,
  required AttachmentDownloadOpen open,
  required bool Function() authorized,
  int? sizeBytes,
  String failure = 'Download failed. Try again.',
  String Function(Object error)? describe,
  String where = 'download',
  CancelToken? cancel,
  void Function(AttachmentDownload job)? onStarted,
}) async {
  final release = downloads.reserve(scope, id);
  if (release == null) return null;
  final token = cancel ?? CancelToken();
  try {
    final saved = await files.save(
      url: url,
      filename: filename,
      mimeType: mimeType,
      cancel: token,
      authorized: authorized,
      onProgress: (_, _) {},
      transfer: (temporary) async {
        final held = await partial();
        if (token.isCancelled || !authorized()) {
          throw const AttachmentDownloadCancelled();
        }
        final job = downloads.stage(
          scope: scope,
          id: id,
          partial: held,
          open: open,
        );
        // The running download guards it from here on.
        release();
        unawaited(token.whenCancel.then((_) => job.cancel()));
        onStarted?.call(job);
        final toast = showDownloadProgress(
          notices,
          job,
          filename: filename,
          sizeBytes: sizeBytes,
        );
        try {
          await job.done;
        } finally {
          toast?.dismiss();
        }
        try {
          await held.rename(temporary.path);
        } on FileSystemException {
          await held.copy(temporary.path);
          await held.delete();
        }
      },
    );
    final c = notices();
    if (saved != null && c != null && c.mounted) {
      showRaftToast(
        c,
        raftFormat(c, 'Saved {name}', {'name': filename}),
        tone: RaftToastRecipeTone.success,
      );
    }
    return saved;
  } on AttachmentDownloadCancelled {
    return null;
  } catch (error) {
    final c = notices();
    if (c != null && c.mounted && authorized()) {
      showRaftToast(
        c,
        raftText(
          c,
          describe?.call(error) ??
              userErrorText(error, fallback: failure, where: where),
        ),
      );
    }
    return null;
  } finally {
    release();
  }
}
