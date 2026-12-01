import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/attachment_image_repository.dart';
import '../data/workspace_controller.dart';
import '../platform/attachment_player_sessions.dart' show PlayerSessions;
import '../platform/attachment_stream.dart';
import '../platform/video_frame_probe.dart';

VideoShape? attachmentDeclaredShape(Map<String, dynamic> metadata) {
  final width = (metadata['width'] as num?)?.toDouble();
  final height = (metadata['height'] as num?)?.toDouble();
  if (width == null ||
      height == null ||
      !width.isFinite ||
      !height.isFinite ||
      width <= 0 ||
      height <= 0) {
    return null;
  }
  return VideoShape(width: width.round(), height: height.round());
}

VideoShape? attachmentShape(
  WorkspaceController w,
  Map<String, dynamic> metadata,
) =>
    attachmentDeclaredShape(metadata) ??
    w.attachmentMedia.playerSessions.shapes[attachmentMediaKey(metadata)];

AttachmentImageStoreKey _shapeKey(
  WorkspaceController w,
  Map<String, dynamic> metadata,
  String kind,
  String channelId,
) => w.attachmentMedia.cacheKey(metadata, kind, channelId: channelId);

Future<void> readStoredShape(
  WorkspaceController w,
  Map<String, dynamic> metadata, {
  required String kind,
  required String channelId,
  required bool Function() authorized,
}) async {
  final disk = w.attachmentMedia.diskCache;
  if (disk == null || attachmentShape(w, metadata) != null) return;
  try {
    final bytes = await disk.read(_shapeKey(w, metadata, kind, channelId));
    if (bytes == null || !authorized()) return;
    final stored = VideoShape.fromBytes(bytes);
    if (stored != null) {
      w.attachmentMedia.playerSessions.rememberShape(
        attachmentMediaKey(metadata),
        stored,
      );
    }
  } on Object {
    // Not stored: the shape comes with the first decode.
  }
}

void learnShape(
  WorkspaceController w,
  Map<String, dynamic> metadata,
  VideoShape shape, {
  required String kind,
  required String channelId,
  bool persist = true,
}) {
  w.attachmentMedia.playerSessions.rememberShape(
    attachmentMediaKey(metadata),
    shape,
  );
  final disk = w.attachmentMedia.diskCache;
  if (persist && disk != null) {
    unawaited(
      disk
          .write(_shapeKey(w, metadata, kind, channelId), shape.toBytes())
          .catchError((Object _) {}),
    );
  }
}

class ShapedImageGallery extends StatelessWidget {
  const ShapedImageGallery({
    super.key,
    required this.sessions,
    required this.images,
    required this.builder,
  });
  final PlayerSessions sessions;
  final List<Map<String, dynamic>> images;
  final Widget Function(List<({double? width, double? height})> dimensions)
  builder;

  List<({double? width, double? height})> get dimensions => [
    for (final a in images)
      () {
        final shape =
            attachmentDeclaredShape(a) ??
            sessions.shapes[attachmentMediaKey(a)];
        return (
          width: shape?.width.toDouble(),
          height: shape?.height.toDouble(),
        );
      }(),
  ];

  @override
  Widget build(BuildContext context) {
    if (images.every((a) => attachmentDeclaredShape(a) != null)) {
      return builder(dimensions);
    }
    return ListenableBuilder(
      listenable: sessions.shapeChanges,
      builder: (context, _) => builder(dimensions),
    );
  }
}
