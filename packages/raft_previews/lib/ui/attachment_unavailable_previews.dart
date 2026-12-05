import 'package:flutter/widgets.dart';
import 'package:flutter/widget_previews.dart';
import 'package:raft_ui/raft_ui.dart';

@Preview(name: 'Attachment thumbnail unavailable')
Widget previewAttachmentUnavailableThumbnail() => const SizedBox(
  width: 200,
  height: 120,
  child: RaftAttachmentUnavailableThumbnail(),
);
