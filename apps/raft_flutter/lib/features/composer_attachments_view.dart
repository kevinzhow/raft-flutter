import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_limit_decision.dart';
import '../data/attachment_selection.dart' show notAttachedOf;
import '../data/upload_mime.dart';
import '../data/upload_failure.dart';
import '../data/upload_reorder.dart';
import '../data/workspace_controller.dart';
import 'limit_notice.dart' show formatUploadSize;

bool isBillingUploadQuotaError(String? error) =>
    error != null && error.contains('Monthly file upload quota exceeded');

RaftComposerAttachment composerAttachmentFor(
  BuildContext context,
  UploadDraft draft, {
  bool freePlan = true,
}) {
  final status = draft.checking
      ? RaftComposerAttachmentStatus.checking
      : draft.error != null
      ? RaftComposerAttachmentStatus.failed
      : draft.id != null || draft.queued
      ? RaftComposerAttachmentStatus.ready
      : RaftComposerAttachmentStatus.uploading;
  final mime = draft.mimeType;
  final notAttached = notAttachedOf[draft] == null
      ? null
      : notAttachedCopy(
          context,
          reason: notAttachedOf[draft]!.reason,
          size: draft.sizeBytes,
          maxBytes: notAttachedOf[draft]!.maxBytes,
          freePlan: freePlan,
        );
  return RaftComposerAttachment(
    id: '${draft.key}',
    name: draft.filename,
    mimeType: mime,
    preview: isPreviewableImageMime(mime) && draft.bytes.isNotEmpty
        ? draft.bytes
        : null,
    status: status,
    progress: draft.progress > 0
        ? (draft.progress * 100).round().clamp(1, 99)
        : 0,
    error: draft.error == null || notAttached != null
        ? null
        : raftFormat(context, draft.error!, directUploadOf(draft).errorValues),
    failedLabel: notAttached?.label,
    failedDetail: notAttached?.detail,
    canRetry: draft.canRetry,
    quotaBlocked: isBillingUploadQuotaError(draft.error),
  );
}

Widget? composerAttachmentsFor(
  BuildContext context,
  WorkspaceController w, {
  required bool thread,
  required ValueChanged<UploadDraft> onPreview,
}) {
  final drafts = w.uploads(thread: thread);
  if (drafts.isEmpty) return null;
  final freePlan = (w.server?.string('plan') ?? 'free') == 'free';
  final byId = {
    for (final draft in drafts)
      composerAttachmentFor(context, draft, freePlan: freePlan).id: draft,
  };
  return RaftComposerAttachments(
    items: [
      for (final draft in drafts)
        composerAttachmentFor(context, draft, freePlan: freePlan),
    ],
    onRemove: (item) {
      final draft = byId[item.id];
      if (draft != null) w.removeUpload(draft, thread: thread);
    },
    onRetry: (item) {
      final draft = byId[item.id];
      if (draft != null) w.retryUpload(draft, thread: thread);
    },
    onPreview: (item) {
      final draft = byId[item.id];
      if (draft != null) onPreview(draft);
    },
    onReorder: (ids) {
      final scope = w.draftScope(thread: thread);
      final keys = [for (final id in ids) ?int.tryParse(id)];
      if (scope == null || !reorderUploadDrafts(drafts, keys)) return;
      if (drafts.any((d) => d.local != null)) {
        unawaited(w.composer.saveScope(scope));
      }
      w.composer.uploads.changed(scope);
    },
  );
}

enum ComposerSendBlock { checking, uploading, notAttached, failed }

ComposerSendBlock? composerSendBlockOf(List<UploadDraft> drafts) {
  if (drafts.any((d) => d.checking)) return ComposerSendBlock.checking;
  if (drafts.any((d) => d.error == null && d.id == null && !d.queued)) {
    return ComposerSendBlock.uploading;
  }
  if (drafts.any((d) => notAttachedOf[d] != null)) {
    return ComposerSendBlock.notAttached;
  }
  if (drafts.any((d) => d.error != null)) return ComposerSendBlock.failed;
  return null;
}

String? composerSendBlockTitle(
  BuildContext context,
  List<UploadDraft> drafts,
) => switch (composerSendBlockOf(drafts)) {
  ComposerSendBlock.checking => raftText(context, 'Checking attachments…'),
  ComposerSendBlock.uploading => raftText(context, 'Uploading attachments…'),
  ComposerSendBlock.failed || ComposerSendBlock.notAttached => raftText(
    context,
    'Retry or remove failed attachments',
  ),
  null => null,
};

String? composerSendBlockNotice(
  BuildContext context,
  List<UploadDraft> drafts,
) => switch (composerSendBlockOf(drafts)) {
  ComposerSendBlock.checking => raftText(
    context,
    'Wait for attachment checks to finish before sending.',
  ),
  ComposerSendBlock.uploading => raftText(
    context,
    'Wait for attachments to finish uploading before sending.',
  ),
  ComposerSendBlock.notAttached => raftText(
    context,
    "Remove files that can't be attached",
  ),
  ComposerSendBlock.failed => raftText(
    context,
    'Remove or retry failed attachments before sending.',
  ),
  null => null,
};

void raiseComposerSendBlockNotice(
  BuildContext context,
  WorkspaceController w, {
  required bool thread,
}) {
  final block = composerSendBlockOf(w.uploads(thread: thread));
  // ignore: raft_lints/avoid_imperative_notice_state -- Blocked-send notice raised with a whileTrue predicate over the live uploads: gone when they finish, are removed or change state; also ends on send and channel change.
  w.setComposerError(
    composerSendBlockNotice(context, w.uploads(thread: thread)),
    thread: thread,
    whileTrue: () => composerSendBlockOf(w.uploads(thread: thread)) == block,
  );
}

({String label, String detail}) notAttachedCopy(
  BuildContext context, {
  required NotAttachedReason reason,
  required int size,
  required int? maxBytes,
  required bool freePlan,
}) {
  final label = switch (reason) {
    NotAttachedReason.size => raftText(context, 'Too large'),
    NotAttachedReason.count => raftText(context, 'Too many'),
    NotAttachedReason.empty => raftText(context, 'Empty'),
    NotAttachedReason.unchecked => raftTextZh(context, 'Not checked', '无法检查'),
  };
  if (reason == NotAttachedReason.count) {
    return (
      label: label,
      detail: raftFormat(
        context,
        'A message can have up to {max} attachments.',
        {'max': maxMessageAttachments},
      ),
    );
  }
  if (reason == NotAttachedReason.empty) {
    return (
      label: label,
      detail: raftText(context, "Empty files can't be attached."),
    );
  }
  if (reason == NotAttachedReason.unchecked || maxBytes == null) {
    return (
      label: label,
      detail: raftText(
        context,
        'The upload size limit could not be checked. Try again in a moment.',
      ),
    );
  }
  final values = {
    'size': formatUploadSize(context, size),
    'limit': formatUploadSize(context, maxBytes),
  };
  return (
    label: label,
    detail: freePlan
        ? raftFormat(
            context,
            "It's {size}. Free uploads files up to {limit} each, and Pro up to {proLimit}. Share a link instead.",
            {
              ...values,
              'proLimit': formatUploadSize(
                context,
                proSingleFileUploadLimitBytes,
              ),
            },
          )
        : raftFormat(
            context,
            "It's {size}. Files can be up to {limit} each. Share a link instead.",
            values,
          ),
  );
}
