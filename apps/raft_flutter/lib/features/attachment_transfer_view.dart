import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_transfer.dart';

/// Presents a data-layer [AttachmentTransferProgress] feed as the raft_ui
/// draw model. A thin view: no copy, no extra notifications; listeners attach
/// straight to the (already throttled) source.
class AttachmentTransferView
    implements ValueListenable<RaftTransferProgress?> {
  const AttachmentTransferView(this.source);
  final ValueListenable<AttachmentTransferProgress?> source;

  @override
  RaftTransferProgress? get value {
    final progress = source.value;
    return progress == null
        ? null
        : RaftTransferProgress(
            received: progress.received,
            total: progress.total,
          );
  }

  @override
  void addListener(VoidCallback listener) => source.addListener(listener);
  @override
  void removeListener(VoidCallback listener) =>
      source.removeListener(listener);
}

/// How far a transfer is, 0..1, for a bar; null while its length is unknown.
/// [fallbackTotal] (the attachment's size) stands in for a missing length.
class AttachmentTransferFraction implements ValueListenable<double?> {
  const AttachmentTransferFraction(this.source, {this.fallbackTotal});
  final ValueListenable<AttachmentTransferProgress?> source;
  final int? fallbackTotal;

  @override
  double? get value {
    final progress = source.value;
    return RaftTransferProgress(
      received: progress?.received ?? 0,
      total: progress?.total,
    ).withFallbackTotal(fallbackTotal).fraction;
  }

  @override
  void addListener(VoidCallback listener) => source.addListener(listener);
  @override
  void removeListener(VoidCallback listener) =>
      source.removeListener(listener);
}
