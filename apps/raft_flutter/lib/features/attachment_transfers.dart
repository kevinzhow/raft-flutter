// Every BuildContext use after an await goes through `_live()` or the
// operation's `notices()`, which return only mounted contexts.
// ignore_for_file: use_build_context_synchronously
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_downloads.dart';
import '../data/attachment_image_repository.dart';
import '../data/attachment_media.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/attachment_files.dart';
import '../platform/native_sharing.dart';
import 'attachment_image_loader.dart';

/// The authority of one operation: [alive] while the owner still shows the
/// same attachment binding, [current] when it is also still authorized.
typedef AttachmentTransferScope = ({
  bool Function() alive,
  bool Function() current,
});

/// Save / share / save-to-gallery of one attachment, for the message tile,
/// every page of the image viewer and the files panel.
///
/// An attachment this device already holds (the persistent attachment cache)
/// is saved and shared from that copy without any request; a user's saved
/// file is always a separate copy. One that is not stored comes through the
/// workspace's [AttachmentDownloads]: the transfer belongs to the app, not to
/// the owner, so it continues (and resumes) after the owner is gone, and its
/// progress shows on the attachment's card and in a toast with Cancel. Nothing
/// covers the app while it runs.
class AttachmentTransfers {
  AttachmentTransfers({
    required this.controller,
    required this.files,
    required this.sharing,
    required this.metadata,
    required this.ownerChannel,
    required this.isImage,
    required this.context,
    required this.scope,
    this.onChanged,
    this.settleOriginal,
    this.reopen,
  });
  final WorkspaceController controller;
  final AttachmentFiles files;
  final NativeSharing sharing;
  final Map<String, dynamic> metadata;
  final String ownerChannel;
  final bool isImage;

  /// The owner's context for toasts; null once the owner is gone.
  final BuildContext? Function() context;

  /// Starts one operation's authority (the owner's binding revision).
  final AttachmentTransferScope Function() scope;
  final VoidCallback? onChanged;

  /// Completes when a load of the original that is already under way (the
  /// viewer page showing it) has finished, so it is not fetched twice.
  final Future<void> Function()? settleOriginal;

  /// Brings the user back to this attachment and opens it, from the notice of
  /// a download that finished after the owner was gone. Null: no way back.
  final VoidCallback? reopen;

  bool saving = false;

  /// The last explicit download failed; the file card offers a retry.
  bool downloadFailed = false;
  CancelToken cancel = CancelToken();
  SharedFileLease? sharedLease;

  /// The owner is gone; operations it started keep the workspace scope they
  /// started under.
  bool _detached = false;

  String get name => '${metadata['filename'] ?? 'Attachment'}';
  String get mime => '${metadata['mimeType'] ?? 'application/octet-stream'}';
  bool get isSvg => attachmentIsSvg(metadata);
  AttachmentImageKey get originalKey =>
      attachmentOriginalKey(controller, metadata, ownerChannel);

  /// The app-level download of this attachment while one runs.
  AttachmentDownload? get running {
    final id = metadata['id'];
    return id is String ? controller.attachmentMedia.runningDownload(id) : null;
  }

  void _changed() {
    if (!_detached) onChanged?.call();
  }

  /// The owner is gone (scrolled away, closed, another page): an operation
  /// the user asked for finishes and says so in a toast; nothing is
  /// cancelled. Private share copies are dropped.
  void detach() {
    _detached = true;
    final lease = sharedLease;
    sharedLease = null;
    if (lease != null) unawaited(lease.dispose());
  }

  /// The binding changed to other content: stop what is running here and
  /// drop private copies. An app-level download is not this binding's.
  void abort() {
    cancel.cancel();
    final lease = sharedLease;
    sharedLease = null;
    if (lease != null) unawaited(lease.dispose());
  }

  /// A new binding starts clean.
  void reset() {
    abort();
    cancel = CancelToken();
    saving = false;
    downloadFailed = false;
  }

  /// One operation's authority. While the owner is on screen it is the
  /// owner's; afterwards it is the account, server, session generation and
  /// channel the operation started under, so a change of any of them stops it.
  bool Function() _authority() {
    final owner = scope().current;
    final pinned = controller.attachmentImageScope;
    return () =>
        controller.attachmentImageScope == pinned &&
        !controller.sessionScope.revokedChannels.contains(ownerChannel) &&
        (_detached || owner());
  }

  /// Where an operation's notices go: the owner while it is on screen, then
  /// the app's root navigator (the toast host is above it).
  BuildContext? Function() _notices() {
    final owner = _live();
    final root = owner == null
        ? null
        : Navigator.maybeOf(owner, rootNavigator: true)?.context;
    return () => _live() ?? (root != null && root.mounted ? root : null);
  }

  Future<String> _resolve(String disposition) => controller.attachmentMedia.url(
    '${metadata['id']}',
    disposition: disposition,
    channelId: ownerChannel,
  );

  /// The original as the cache holds it (`file` entry), pinned: release it.
  Future<AttachmentCachedFile?> _storedFile() async {
    final disk = controller.attachmentMedia.diskCache;
    if (disk == null) return null;
    try {
      return await disk.openFile(
        controller.attachmentMedia.cacheKey(
          metadata,
          'file',
          channelId: ownerChannel,
        ),
        filename: AttachmentMedia.fileName(metadata),
        expectedBytes: (metadata['sizeBytes'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  /// The copy of this attachment the cache already holds: an image's original
  /// bytes, or the original file (pinned: release it). Null when there is none.
  Future<({Uint8List? bytes, AttachmentCachedFile? file})?> storedCopy() async {
    final disk = controller.attachmentMedia.diskCache;
    if (disk == null) return null;
    if (isImage && !isSvg) {
      try {
        final bytes = await disk.read(originalKey.source.storeKey);
        if (bytes != null) return (bytes: bytes, file: null);
      } catch (_) {
        // The file entry may still hold it.
      }
    }
    final file = await _storedFile();
    return file == null ? null : (bytes: null, file: file);
  }

  /// Brings the original into the cache through the app-level downloads (it
  /// outlives this owner and resumes from the last byte) with a progress
  /// toast that offers Cancel, and returns the stored file (pinned). Throws
  /// [AttachmentDownloadCancelled] when cancelled or when the scope ended.
  Future<AttachmentCachedFile> _download(
    bool Function() current,
    BuildContext? Function() notices,
  ) async {
    final job = controller.attachmentMedia.fetchFile(
      metadata,
      channelId: ownerChannel,
    );
    if (job == null) throw const AttachmentDownloadCancelled();
    final toast = _progressToast(job, notices);
    try {
      await job.done;
    } finally {
      toast?.dismiss();
    }
    if (!current()) throw const AttachmentDownloadCancelled();
    final file = await _storedFile();
    if (file == null) {
      throw const FileSystemException('The download was not kept.');
    }
    return file;
  }

  /// `Downloading {file}` with `1.2 / 3.4 MB · 35%` and Cancel; it stays while
  /// the transfer runs (Web DesktopDownloadToasts, `timeout: 0`).
  RaftToastHandle? _progressToast(
    AttachmentDownload job,
    BuildContext? Function() notices,
  ) {
    final c = notices();
    final host = c == null ? null : RaftToastHost.maybeOf(c);
    if (c == null || host == null) return null;
    final connecting = raftText(c, 'Connecting…');
    final size = (metadata['sizeBytes'] as num?)?.toInt();
    String detail() {
      final now = job.progress.value;
      final progress = RaftTransferProgress(
        received: now?.received ?? 0,
        total: now?.total,
      ).withFallbackTotal(size);
      final fraction = progress.fraction;
      if (progress.waiting) return connecting;
      return fraction == null
          ? progress.sizeLabel
          : '${progress.sizeLabel} · ${(fraction * 100).floor()}%';
    }

    final handle = host.show(
      raftFormat(c, 'Downloading {file}', {'file': name}),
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

  void _notify(
    BuildContext? Function() notices,
    String Function(BuildContext) title, {
    RaftToastRecipeTone tone = RaftToastRecipeTone.success,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final c = notices();
    if (c == null) return;
    showRaftToast(
      c,
      title(c),
      tone: tone,
      actionLabel: onAction == null ? null : actionLabel,
      onAction: onAction,
    );
  }

  void _failed(BuildContext? Function() notices, Object error, String fallback,
      String where) {
    final c = notices();
    if (c == null) return;
    showRaftToast(
      c,
      userErrorText(error, fallback: fallback, where: where),
    );
  }

  /// The original's bytes: the stored copy, else one on-demand fetch (the
  /// cached signed URL when one is still valid), kept in the cache.
  Future<Uint8List> originalBytes(CancelToken token) async {
    await _settle();
    final copy = await storedCopy();
    if (copy?.bytes != null) return copy!.bytes!;
    copy?.file?.release();
    final key = originalKey;
    final bytes = await attachmentImageLoader(
      controller: controller,
      files: files,
      metadata: metadata,
      key: key,
    )(token);
    final disk = controller.attachmentMedia.diskCache;
    if (disk != null) {
      try {
        await disk.write(key.source.storeKey, bytes);
      } catch (_) {
        // The copy for the user is complete; the cache just misses one entry.
      }
    }
    return bytes;
  }

  Future<void> _settle() async {
    final wait = settleOriginal;
    if (wait == null) return;
    try {
      await wait();
    } catch (_) {
      // A failed load is retried by the operation itself.
    }
  }

  /// Saves [copy] (released here) to a destination the picker asks for.
  Future<String?> _saveCopy(
    ({Uint8List? bytes, AttachmentCachedFile? file}) copy,
    bool Function() current,
  ) async {
    try {
      final bytes = copy.bytes;
      if (bytes != null) {
        return await files.saveBytes(
          bytes: bytes,
          filename: name,
          mimeType: mime,
          authorized: current,
        );
      }
      return await files.saveFile(
        source: copy.file!.file,
        filename: name,
        mimeType: mime,
        authorized: current,
      );
    } finally {
      copy.file?.release();
    }
  }

  /// The toast context while the owner is still on screen.
  BuildContext? _live() {
    final c = context();
    return c != null && c.mounted ? c : null;
  }

  /// Save through the platform picker (desktop header Download, file cards,
  /// the files panel). The picker comes first; a file not on this device then
  /// downloads in the background and is written there when complete.
  Future<void> download() async {
    final current = _authority();
    if (!current() || saving) return;
    final notices = _notices();
    saving = true;
    downloadFailed = false;
    _changed();
    final operationCancel = CancelToken();
    cancel = operationCancel;
    try {
      await _settle();
      final copy = await storedCopy();
      final String? saved;
      if (copy != null) {
        saved = await _saveCopy(copy, current);
      } else if (controller.attachmentMedia.diskCache == null) {
        // No persistent cache on this device: one direct transfer.
        final url = await _resolve('attachment');
        if (!current()) return;
        saved = await files.save(
          url: url,
          filename: name,
          mimeType: mime,
          cancel: operationCancel,
          authorized: current,
          onProgress: (_, _) {
            if (!current()) operationCancel.cancel();
          },
        );
      } else {
        final destination = await files.chooseDestination(name, mime);
        if (destination == null || !current()) return;
        final stored = await _download(current, notices);
        try {
          if (!current()) return;
          await files.writeChosen(stored.file, destination);
        } finally {
          stored.release();
        }
        saved = destination;
      }
      if (saved != null && current()) {
        final location = saved;
        _notify(
          notices,
          (c) => raftFormat(c, 'Saved {name}', {'name': name}),
          actionLabel: 'Open',
          onAction: () async {
            try {
              await files.open(location, mime);
            } catch (_) {
              final again = notices();
              if (again != null) {
                showRaftToast(again, 'No application can open this file.');
              }
            }
          },
        );
      }
    } on AttachmentDownloadCancelled {
      // Cancelled, or the account or server changed: nothing to say.
    } catch (error) {
      if (current() && !operationCancel.isCancelled) {
        downloadFailed = true;
        _changed();
        _failed(
          notices,
          error,
          'Download failed. Try again.',
          'attachment download',
        );
      }
    } finally {
      saving = false;
      _changed();
    }
  }

  /// Makes sure the original is on this device before a preview that needs
  /// the whole file (PDF, audio) opens, so no preview page waits over the app.
  /// True when it is stored and the owner still shows this attachment. When
  /// the download finished after the user moved on, a notice offers Open
  /// ([reopen]) instead. Without a persistent cache the preview fetches itself.
  Future<bool> prepareForPreview() async {
    final current = _authority();
    if (!current()) return false;
    if (controller.attachmentMedia.diskCache == null) return true;
    final held = await _storedFile();
    if (held != null) {
      held.release();
      return current();
    }
    final notices = _notices();
    _changed();
    try {
      (await _download(current, notices)).release();
    } on AttachmentDownloadCancelled {
      return false;
    } catch (error) {
      if (current()) {
        _failed(
          notices,
          error,
          'Download failed. Try again.',
          'attachment preview download',
        );
      }
      return false;
    } finally {
      _changed();
    }
    final c = _live();
    if (c != null && current() && (ModalRoute.of(c)?.isCurrent ?? true)) {
      return true;
    }
    if (current()) {
      _notify(
        notices,
        (c) => raftFormat(c, 'Downloaded {file}', {'file': name}),
        actionLabel: 'Open',
        onAction: reopen,
      );
    }
    return false;
  }

  /// The system share sheet with a private copy of the original. A file not
  /// on this device downloads first; if the user has left by then, a notice
  /// offers Share.
  Future<void> share() async {
    final current = _authority();
    if (!current() || saving || !sharing.supported) return;
    final notices = _notices();
    saving = true;
    _changed();
    final operationCancel = CancelToken();
    cancel = operationCancel;
    try {
      await _settle();
      final held = await storedCopy();
      held?.file?.release();
      if (held == null && controller.attachmentMedia.diskCache != null) {
        (await _download(current, notices)).release();
        if (_live() == null) {
          if (current()) {
            _notify(
              notices,
              (c) => raftFormat(c, 'Downloaded {file}', {'file': name}),
              actionLabel: 'Share',
              onAction: () => unawaited(_shareNow(current, notices)),
            );
          }
          return;
        }
      }
      await _shareNow(current, notices, operationCancel);
    } on AttachmentDownloadCancelled {
      // Cancelled, or the scope ended.
    } catch (error) {
      if (current() && !operationCancel.isCancelled) {
        _failed(
          notices,
          error,
          'The attachment could not be shared.',
          'attachment share',
        );
      }
    } finally {
      saving = false;
      _changed();
    }
  }

  Future<void> _shareNow(
    bool Function() current,
    BuildContext? Function() notices, [
    CancelToken? operation,
  ]) async {
    final operationCancel = operation ?? CancelToken();
    final copy = await storedCopy();
    final SharedFileLease? prepared;
    if (copy != null) {
      // This device already holds the file: share a private copy of it.
      if (sharedLease != null) await sharedLease!.dispose();
      try {
        prepared = copy.bytes != null
            ? await sharing.prepareBytes(
                copy.bytes!,
                filename: name,
                authorized: current,
              )
            : await sharing.prepareFile(
                copy.file!.file,
                filename: name,
                authorized: current,
              );
      } finally {
        copy.file?.release();
      }
    } else {
      final url = await _resolve('attachment');
      if (!current()) return;
      if (sharedLease != null) await sharedLease!.dispose();
      prepared = await sharing.prepareAttachment(
        url: url,
        filename: name,
        cancel: operationCancel,
        authorized: current,
        onProgress: (_, _) {
          if (!current()) operationCancel.cancel();
        },
      );
    }
    if (prepared == null) return;
    if (!current()) {
      await prepared.dispose();
      return;
    }
    if (_detached) {
      // Shared from a notice: the copy lives out its own lease.
      await sharing.shareFile(prepared, mime);
      return;
    }
    sharedLease = prepared;
    await sharing.shareFile(prepared, mime);
  }

  /// Saves the original image into the photo library (phone long-press).
  Future<void> saveToGallery() async {
    final current = _authority();
    if (!current() || saving || !isImage || isSvg || !files.gallerySupported) {
      return;
    }
    final notices = _notices();
    saving = true;
    _changed();
    final operationCancel = CancelToken();
    cancel = operationCancel;
    try {
      final bytes = await originalBytes(operationCancel);
      if (!current()) return;
      final saved = await files.saveToGallery(
        bytes: bytes,
        filename: name,
        mimeType: mime,
        authorized: current,
      );
      if (saved != null && current()) {
        _notify(
          notices,
          (_) => AttachmentFiles.galleryLabel == 'Save to Photos'
              ? 'Saved to Photos.'
              : 'Saved to Gallery.',
        );
      }
    } catch (error) {
      if (current() && !operationCancel.isCancelled) {
        _failed(
          notices,
          error,
          'The image could not be saved.',
          'attachment gallery save',
        );
      }
    } finally {
      saving = false;
      _changed();
    }
  }
}
