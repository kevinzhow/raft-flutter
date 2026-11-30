import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'attachment_player.dart';
import 'video_player_attachment_player.dart';

enum AttachmentBackend { system, mediaKit }

AttachmentBackend attachmentBackendFor(TargetPlatform platform) =>
    switch (platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => AttachmentBackend.system,
      TargetPlatform.windows ||
      TargetPlatform.linux ||
      TargetPlatform.fuchsia => AttachmentBackend.mediaKit,
    };

AttachmentPlayer createAttachmentPlayer({
  bool video = true,
  Size maxVideoSize = const Size(1920, 1080),
  bool transparentVideo = false,
  bool hdr = false,
  TargetPlatform? platform,
  @visibleForTesting AttachmentPlayer Function()? debugMediaKit,
}) => switch (attachmentBackendFor(platform ?? defaultTargetPlatform)) {
  AttachmentBackend.system => VideoPlayerAttachmentPlayer(
    transparentVideo: transparentVideo,
    platformView: hdr,
    hasPicture: video,
  ),
  AttachmentBackend.mediaKit =>
    debugMediaKit?.call() ??
        NativeAttachmentPlayer(
          video: video,
          maxVideoSize: maxVideoSize,
          transparentVideo: transparentVideo,
        ),
};
