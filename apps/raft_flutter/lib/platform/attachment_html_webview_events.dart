import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show RaftHtmlRegionController;

class AttachmentHtmlWebViewEvents {
  const AttachmentHtmlWebViewEvents({
    required this.onNavigation,
    required this.onLoaded,
    required this.onFailed,
    this.onProgress,
    this.onGeometryReady,
  });

  final bool Function(String url) onNavigation;
  final VoidCallback onLoaded;
  final ValueChanged<RaftHtmlRegionController>? onGeometryReady;
  final void Function(String reason) onFailed;
  final void Function(int percent)? onProgress;
}

typedef AttachmentHtmlWebViewBuilder = Widget Function(
  BuildContext context,
  Uri uri,
  AttachmentHtmlWebViewEvents events,
);
