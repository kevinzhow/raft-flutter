import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_messages.dart';
import 'attachment_preview_dialog.dart' show attachmentPreviewKind;
import 'attachment_shape.dart';
import 'attachment_view.dart';
import 'media_items.dart';

/// Web AttachmentChip `isOptimistic`: dimmed and inert until the message
/// exists. One wrapper shape for every row keeps the attachment state when
/// the server copy replaces the optimistic row.
Widget sendStateAttachment(bool pending, Widget child) => IgnorePointer(
  ignoring: pending,
  child: Opacity(opacity: pending ? .7 : 1, child: child),
);

/// The media browser's context of [message]: sender, send time and text,
/// read when the browser opens.
MediaMessageInfo Function() messageMediaInfo(
  RaftMessage message,
  SourceTimeFormatter Function() times,
) =>
    () => MediaMessageInfo(
      sender: message.author,
      time: message.createdAt == null
          ? null
          : times().mediumDateTime(message.createdAt),
      text: message.content,
    );

/// The attachments a timeline row lists one by one: none for a forwarded
/// bundle, whose card shows its own.
List<Map<String, dynamic>> messageTileAttachments(RaftMessage m) =>
    m.json['actionMetadata'] is Map &&
        m.json['actionMetadata']['kind'] == 'forwarded-bundle'
    ? []
    : m.attachments;

/// One attachment of a timeline row.
Widget messageTileAttachment(
  WorkspaceController w,
  RaftMessage m,
  Map<String, dynamic> metadata,
  SourceTimeFormatter Function() times, {
  required bool pending,
}) => sendStateAttachment(
  pending,
  AttachmentView(
    key: ValueKey('attachment-${metadata['id']}'),
    controller: w,
    metadata: metadata,
    messageId: pending ? null : m.id,
    pending: pending,
    mediaMessage: messageMediaInfo(m, times),
  ),
);

/// A timeline row's images, videos and audio (Web MessageItem: images, then
/// videos, then audio, each `space-y-2`, then every other attachment as a
/// card); null when it has none of those.
Widget? messageAttachmentGallery(
  WorkspaceController w,
  RaftMessage message,
  SourceTimeFormatter Function() times,
) {
  final all = message.attachments;
  bool raster(Map<String, dynamic> metadata) =>
      attachmentIsInlineImage(metadata);

  final images = all.where(raster).toList();
  // The media browser's pages in message order: the images, and the videos
  // when the browser pages through those too.
  final media = [
    for (final a in all)
      if (raster(a) || attachmentPreviewKind(a) == 'video') a,
  ];
  final videos = [
    for (final a in all)
      if (!raster(a) && attachmentPreviewKind(a) == 'video') a,
  ];
  final audios = [
    for (final a in all)
      if (!raster(a) && attachmentPreviewKind(a) == 'audio') a,
  ];
  final others = [
    for (final a in all)
      if (!raster(a) && !videos.contains(a) && !audios.contains(a)) a,
  ];
  if (images.isEmpty && videos.isEmpty && audios.isEmpty) return null;
  final pending = WorkspaceMessages.isPendingSend(message);
  final messageId = pending ? null : message.id;
  Widget view(Map<String, dynamic> a) => sendStateAttachment(
    pending,
    AttachmentView(
      key: ValueKey('attachment-${a['id']}'),
      controller: w,
      metadata: a,
      messageId: messageId,
      pending: pending,
      mediaMessage: messageMediaInfo(message, times),
      galleryItems: pending ? null : media,
    ),
  );
  return RaftAttachmentStack(
    gallery: images.isEmpty
        ? null
        : ShapedImageGallery(
            sessions: w.attachmentMedia.playerSessions,
            images: images,
            builder: (dimensions) => RaftAttachmentGallery(
              dimensions: dimensions,
              itemBuilder: (index, extent, fit) => sendStateAttachment(
                pending,
                AttachmentView(
                  key: ValueKey('attachment-${images[index]['id']}'),
                  controller: w,
                  metadata: images[index],
                  messageId: messageId,
                  pending: pending,
                  mediaMessage: messageMediaInfo(message, times),
                  imageExtent: extent,
                  imageFit: fit,
                  // Web lightboxImages: the message's images, no optimistic.
                  galleryItems: pending ? null : media,
                ),
              ),
            ),
          ),
    videos: [for (final a in videos) view(a)],
    audios: [for (final a in audios) view(a)],
    others: [for (final a in others) view(a)],
  );
}
