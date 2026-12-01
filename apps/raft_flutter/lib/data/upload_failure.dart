import 'dart:async';

import 'package:raft_client/raft_client.dart';

import 'attachment_direct_upload.dart';
import 'user_error.dart';
import 'workspace_uploads.dart';

class DirectUploadState {
  String? clientRequestId;

  String? uploadId;

  Future<void> Function()? discard;

  Map<String, Object> errorValues = const {};
}

final _states = Expando<DirectUploadState>('direct upload state');

DirectUploadState directUploadOf(UploadDraft draft) =>
    _states[draft] ??= DirectUploadState();

void discardDirectUpload(UploadDraft draft) {
  final state = _states[draft];
  if (state?.uploadId == null) return;
  final discard = state!.discard;
  if (discard != null) unawaited(discard().catchError((Object _) {}));
}

void recordUploadFailure(UploadDraft draft, Object failure) {
  draft.error = uploadFailureText(failure);
  directUploadOf(draft).errorValues =
      failure is AttachmentUploadClientError && failure.status != null
      ? {'status': '${failure.status}'}
      : const {};
  draft.canRetry = failure is! AttachmentUploadClientError || failure.retryable;
}

String uploadFailureText(Object failure) {
  if (failure is AttachmentUploadClientError) {
    return failure.code == 'UPLOAD_OBJECT_PUT_FAILED'
        ? 'Direct object upload failed with HTTP {status}.'
        : _uploadCodeText[failure.code] ?? failure.message;
  }
  if (failure is RaftApiException &&
      failure.message == 'Attachment storage timed out') {
    return 'The file reached Raft, but saving it timed out.';
  }
  return userErrorText(
    failure,
    fallback: 'File no longer available or upload failed. Tap to retry.',
    codeText: _uploadCodeText,
    where: 'upload attachment',
  );
}

const _uploadCodeText = {
  'UPLOAD_COMPLETE_FAILED': 'The upload could not be completed.',
  'UPLOAD_SESSION_EXPIRED': 'Upload session expired.',
  'UPLOAD_SESSION_CANCELED': 'Upload session was canceled.',
  'UPLOAD_OBJECT_MISMATCH': 'Uploaded object failed verification.',
  'UPLOAD_SESSION_STATUS_FAILED': 'The upload session could not be checked.',
  'UPLOAD_SESSION_CREATE_FAILED': 'The upload session could not be created.',
  'UPLOAD_CAPABILITY_FAILED': 'Upload capability could not be checked.',
  'UPLOAD_INVALID_REQUEST': 'The attachment is empty.',
  'UPLOAD_TOO_LARGE': 'The attachment exceeds the plan limit.',
  'UPLOAD_OBJECT_PUT_UNCERTAIN':
      'The upload response was lost. Retry to safely resume this upload.',
  'UPLOAD_STALLED': 'The upload stopped making progress. Check your connection and try again.',
};
