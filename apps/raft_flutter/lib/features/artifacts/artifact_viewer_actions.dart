// What the viewer's menu does: download a file or all of them, copy the
// link, follow, open in the browser.
//
// Source: packages/web/src/apps/artifacts/{artifactDownloads.ts,
// ArtifactViewerMenu.tsx} at v1.24.0-source.1.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show UploadCancellation;
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/attachment_image_repository.dart';
import '../../data/workspace_controller.dart';
import '../../platform/attachment_files.dart';
import '../download_notices.dart';
import 'artifact_api.dart';
import 'artifact_models.dart';
import 'artifact_settled.dart';

/// `Title v3.zip`, safe for any file system (Web `artifactZipName`).
String artifactZipName(String title, int version) {
  final safe = title
      .replaceAll(RegExp(r'[^A-Za-z0-9 ._-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceFirst(RegExp(r'^\.+'), '');
  final cut = (safe.length > 80 ? safe.substring(0, 80) : safe).trim();
  return '${cut.isEmpty ? 'artifact' : cut} v$version.zip';
}

/// Why a zip wasn't made, in Web's words (`zipRefusal`).
String artifactZipRefusal(String? code) => switch (code) {
  'DOWNLOAD_TOO_LARGE' => 'These files are too large to download as one zip. Download them one by one from Files.',
  'BUSY' || 'RATE_LIMITED' => 'Too many downloads are being prepared right now. Wait a few seconds, then try again.',
  _ => 'Couldn\'t download the files. Try again.',
};

/// A content type for a saved file, from its name.
String artifactMimeType(String name) {
  final dot = name.lastIndexOf('.');
  final extension = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  return switch (extension) {
    'html' || 'htm' => 'text/html',
    'md' || 'markdown' => 'text/markdown',
    'txt' => 'text/plain',
    'csv' => 'text/csv',
    'json' => 'application/json',
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    'svg' => 'image/svg+xml',
    'mp4' => 'video/mp4',
    'zip' => 'application/zip',
    _ => 'application/octet-stream',
  };
}

class ArtifactViewerActions {
  ArtifactViewerActions({
    required this.api,
    required this.w,
    required this.webOrigin,
    required this.current,
    AttachmentFiles? files,
    Future<bool> Function(Uri)? openExternal,
  }) : files = files ?? AttachmentFiles(discardIncompleteDestination: true),
       openExternal =
           openExternal ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));

  final ArtifactApi api;
  final WorkspaceController w;
  final Uri webOrigin;

  /// False once the viewer closed or the account / server changed: nothing
  /// is shown for a request started before. A download is not the viewer's:
  /// it answers to the account and server it started under (#398).
  final bool Function() current;

  /// The save picker and private staging. Tests replace it.
  final AttachmentFiles files;
  final Future<bool> Function(Uri) openExternal;

  /// Saves [path] (an Artifact file or zip) where the person picks, through
  /// the workspace's downloads: it goes on when the viewer closes, shows its
  /// progress in a toast, resumes with Range, and stops with nothing written
  /// when the account, server or session generation changes.
  Future<void> _save(
    BuildContext context, {
    required String path,
    required String filename,
    required String mimeType,
    int? sizeBytes,
    required String failure,
    String Function(Object error)? describe,
  }) async {
    final scope = w.attachmentImageScope;
    bool authorized() => w.attachmentImageScope == scope;
    final id = 'artifact:$path';
    await saveThroughDownloads(
      downloadNotices(context),
      files: files,
      downloads: w.attachmentMedia.downloads,
      url: path,
      scope: scope,
      id: id,
      filename: filename,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      authorized: authorized,
      failure: failure,
      describe: describe,
      where: 'artifact download',
      // The account's own cache folder when there is one (a sign-out purge
      // takes the bytes so far with it), else private staging.
      partial: () async =>
          await w.attachmentMedia.diskCache?.partialFile(
            AttachmentImageStoreKey(
              identity: AttachmentImageKey.identityOf(
                scope.origin,
                scope.principal,
                scope.server,
              ),
              channelId: 'artifacts',
              entry: jsonEncode([path, 'file']),
            ),
            filename: filename,
          ) ??
          await files.resumableStaging('$scope|$id'),
      open: (headers, cancel, {required refresh}) {
        final cancellation = UploadCancellation();
        unawaited(cancel.whenCancel.then((_) => cancellation.cancel()));
        return api.client.getStream(
          path,
          headers: headers,
          cancellation: cancellation,
        );
      },
    );
  }

  /// The bytes of [file] of the version [card] shows, for Send as file. Null
  /// once [alive] says the read is no longer wanted (the read stops there);
  /// a file over [limit] bytes is an error.
  Future<Uint8List?> readFile(
    ArtifactCard card,
    ArtifactFile file, {
    required UploadCancellation cancellation,
    required bool Function() alive,
    required int limit,
  }) async {
    final body = await api.client.getStream(
      ArtifactPaths.file(card.id, file.path, card.version),
      cancellation: cancellation,
    );
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in body.stream) {
      if (!alive()) return null;
      if (bytes.length + chunk.length > limit) {
        throw const FormatException('The file is too large to share.');
      }
      bytes.add(chunk);
    }
    return alive() ? bytes.takeBytes() : null;
  }

  /// The Artifact's address: pinned when the card is (Web `artifactUrl`).
  Uri addressOf(ArtifactCard card) =>
      artifactUrl(webOrigin, card.id, card.pinned ? card.version : null);

  /// Downloads one file of the shown version.
  Future<void> downloadFile(
    BuildContext context,
    ArtifactCard card,
    ArtifactFile file,
  ) async {
    await _save(
      context,
      path: ArtifactPaths.file(card.id, file.path, card.version),
      filename: file.name,
      mimeType: artifactMimeType(file.name),
      sizeBytes: file.sizeBytes > 0 ? file.sizeBytes : null,
      failure: 'Couldn\'t download the file. Try again.',
    );
  }

  /// Download (one file) or Download all (a zip of every file).
  Future<void> download(BuildContext context, ArtifactViewerData data) async {
    final card = data.card;
    if (data.files.length > 1) {
      await _save(
        context,
        path: ArtifactPaths.downloadZip(card.id, card.version),
        filename: artifactZipName(card.title, card.version),
        mimeType: 'application/zip',
        failure: artifactZipRefusal(null),
        describe: (error) => artifactZipRefusal(artifactErrorCode(error)),
      );
      return;
    }
    final entry = data.entry;
    if (entry != null) await downloadFile(context, card, entry);
  }

  Future<void> copyLink(BuildContext context, ArtifactCard card) async {
    await Clipboard.setData(ClipboardData(text: addressOf(card).toString()));
    if (context.mounted) {
      showRaftToast(
        context,
        raftText(context, 'Link copied.'),
        tone: RaftToastRecipeTone.success,
      );
    }
  }

  Future<void> openInBrowser(ArtifactCard card) =>
      openExternal(addressOf(card));

  /// Settle / Unsettle; the server's answer wins. A refusal changes nothing
  /// and says why in a toast (Web `useArtifactSettle`).
  Future<({ArtifactSettled? settled, bool changed})?> setSettled(
    BuildContext context,
    ArtifactCard card, {
    required bool settled,
  }) async {
    try {
      return await api.setSettled(card.id, settled);
    } catch (error) {
      if (current() && context.mounted) {
        showRaftToast(
          context,
          raftText(context, artifactSettleRefusal(artifactErrorCode(error))),
        );
      }
      return null;
    }
  }

  /// Follow / Unfollow; the server's answer wins. A failure changes
  /// nothing and says nothing (Web drops it).
  Future<bool?> setFollowing(ArtifactCard card, bool following) async {
    try {
      return await api.setFollowing(card.id, following);
    } catch (_) {
      return null;
    }
  }
}
