import 'package:raft_client/raft_client.dart';

import 'workspace_uploads.dart';

// Web `features/composer/discardDraftAttachment.ts`: an attachment whose
// upload finished holds a server-side reservation, and that reservation counts
// against the uploader's quota until the server is told the draft gave it up.
// Kept beside [WorkspaceUploads] rather than in it: the composer module is a
// structure-audit hotspot.

/// Web `api.delete(..., { timeout: 15_000 })`: how long the row waits for the
/// server before the removal counts as failed.
const draftAttachmentDiscardTimeout = Duration(seconds: 15);

/// Web `message.composer.removingDraftAttachment`.
const removingDraftAttachment = 'Removing attachment…';

/// Web `message.composer.discardAttachmentFailed`.
const draftAttachmentRemovalFailed =
    'Removal failed. Choose Remove to try again.';

/// Gives up the reservation [attachmentId] holds and reports whether it is
/// settled, so the draft may leave the row. Already gone (404
/// `attachment_not_found`) and already sent (409
/// `attachment_already_consumed`) are settled too; every other failure keeps
/// the reservation, and the next Remove retries this same one - including when
/// the first answer was lost after the server had committed it.
Future<bool> discardDraftAttachment(
  RaftClient client,
  String attachmentId,
) async {
  try {
    await client.request(
      'DELETE',
      '/attachments/$attachmentId/draft',
      receiveTimeout: draftAttachmentDiscardTimeout,
    );
  } on RaftApiException catch (failure) {
    return (failure.status == 404 && failure.code == 'attachment_not_found') ||
        (failure.status == 409 &&
            failure.code == 'attachment_already_consumed');
  } catch (_) {
    return false;
  }
  return true;
}

final _inFlight = Expando<bool>('draft attachment removal');

/// Whether [draft] is waiting for the server to free its reservation, so a
/// second Remove starts nothing (Web `discardsInFlight`).
bool draftRemovalInFlight(UploadDraft draft) => _inFlight[draft] ?? false;

/// The server half of removing [draft]: it stays in its row, failed and not
/// retryable, which keeps Send blocked until [discard] answers. Returns
/// whether the draft may now leave the row. A row the user can no longer reach
/// (its conversation or session was revoked) is not written back.
Future<bool> freeDraftAttachment(
  WorkspaceUploads uploads,
  UploadDraft draft,
  String attachmentId,
  Future<bool> Function(String attachmentId) discard,
) async {
  final scope = _scopeOf(uploads, draft);
  if (scope == null) return false;
  final current = uploads.captureScope(scope);
  _inFlight[draft] = true;
  draft.error = removingDraftAttachment;
  draft.canRetry = false;
  draft.progress = 0;
  uploads.changed(scope);
  bool settled;
  try {
    settled = await discard(attachmentId);
  } finally {
    _inFlight[draft] = false;
  }
  if (!current() || !(uploads.byScope[scope]?.contains(draft) ?? false)) {
    return false;
  }
  if (settled) return true;
  draft.error = draftAttachmentRemovalFailed;
  draft.canRetry = false;
  uploads.changed(scope);
  return false;
}

String? _scopeOf(WorkspaceUploads uploads, UploadDraft draft) {
  for (final entry in uploads.byScope.entries) {
    if (entry.value.contains(draft)) return entry.key;
  }
  return null;
}
