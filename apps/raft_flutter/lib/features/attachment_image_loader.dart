import 'package:dio/dio.dart';

import '../data/attachment_image_repository.dart';
import '../data/workspace_controller.dart';
import '../platform/attachment_files.dart';

bool attachmentIsSvg(Map<String, dynamic> metadata) =>
    '${metadata['mimeType'] ?? ''}'.toLowerCase().split(';').first.trim() ==
    'image/svg+xml';

String? attachmentThumbnailUrl(Map<String, dynamic> metadata) {
  final value = metadata['thumbnailUrl'];
  return value is String &&
          (value.startsWith('https://') || value.startsWith('http://'))
      ? value
      : null;
}

String attachmentOwnerChannel(
  WorkspaceController w,
  Map<String, dynamic> metadata,
  String? messageId,
) =>
    '${metadata['channelId'] ?? (w.messageDomain.presentsReply(messageId) ? w.threadChannelId : w.channel?.id) ?? ''}';

AttachmentImageKey attachmentOriginalKey(
  WorkspaceController w,
  Map<String, dynamic> metadata,
  String ownerChannel,
) => AttachmentImageKey.fromMetadata(
  scope: w.attachmentImageScope,
  channelId: ownerChannel,
  metadata: metadata,
  rendition:
      attachmentIsSvg(metadata) && attachmentThumbnailUrl(metadata) != null
      ? 'thumbnail'
      : 'original',
);

AttachmentImageLoader attachmentImageLoader({
  required WorkspaceController controller,
  required AttachmentFiles files,
  required Map<String, dynamic> metadata,
  required AttachmentImageKey key,
}) {
  final id = metadata['id'];
  final thumbnail = key.rendition == 'thumbnail'
      ? attachmentThumbnailUrl(metadata)
      : null;
  return (cancel) async {
    final channelId = key.channelId;
    if (thumbnail != null) {
      try {
        return await files.image(
          thumbnail,
          cancel: cancel,
          onProgress: cancel.progressSink,
        );
      } on DioException catch (error) {
        // ignore: raft_lints/avoid_caught_exception_text -- Reads the HTTP status to decide whether to re-sign a lapsed thumbnail or URL; no text reaches the UI.
        final status = error.response?.statusCode;
        if (cancel.isCancelled || (status != 401 && status != 403)) rethrow;
      }
    }
    cancel.reportAttachmentPhase(AttachmentFetchPhase.waitingForAddress);
    final url = await controller.attachmentMedia.url(
      '$id',
      channelId: channelId,
      coalesce: true,
    );
    if (cancel.isCancelled) throw const StaleAttachmentImage();
    cancel.reportAttachmentPhase(AttachmentFetchPhase.transfer);
    try {
      return await files.image(
        url,
        cancel: cancel,
        onProgress: cancel.progressSink,
      );
    } on DioException catch (error) {
      // ignore: raft_lints/avoid_caught_exception_text -- Reads the HTTP status to decide whether to re-sign a lapsed thumbnail or URL; no text reaches the UI.
      final status = error.response?.statusCode;
      if (cancel.isCancelled || (status != 401 && status != 403)) rethrow;
      controller.attachmentMedia.invalidateUrl('$id');
      cancel.reportAttachmentPhase(AttachmentFetchPhase.waitingForAddress);
      final fresh = await controller.attachmentMedia.url(
        '$id',
        channelId: channelId,
      );
      if (cancel.isCancelled) throw const StaleAttachmentImage();
      cancel.reportAttachmentPhase(AttachmentFetchPhase.transfer);
      return files.image(
        fresh,
        cancel: cancel,
        onProgress: cancel.progressSink,
      );
    }
  };
}
