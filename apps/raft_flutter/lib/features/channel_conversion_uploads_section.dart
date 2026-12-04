// Source: botiverse/web packages/web/src/components/channel/JointAttachmentUploadSection.tsx
// and ActiveUploadRow.tsx at v1.33.1-source.1 (da842d091), mounted in
// features/channel/EditChannelDialog.tsx:755.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_direct_upload.dart';
import '../data/workspace_controller.dart';
import 'channel_conversion_host.dart' show channelConversionInProgress;
import 'management_support.dart';

/// Uploads that outlive the composer which started them, in the channel
/// settings.
///
/// A direct upload cannot be resumed from the settings, because the original
/// file is deliberately not kept: opening the channel hands control back to
/// the composer that may still have it. Cancelling is always available here
/// and is a real delete on the server, not only a row hidden.
///
/// The conversion's own progress is no longer here; it is the strip above the
/// timeline ([ChannelConversionHost]).
class ChannelConversionUploadsSection extends StatefulWidget {
  const ChannelConversionUploadsSection({
    super.key,
    required this.controller,
    required this.channelId,
    this.onOpenChannel,
  });

  final WorkspaceController controller;
  final String channelId;

  /// Web `onOpenChannel`: the dialog closes, so the composer is reachable.
  final VoidCallback? onOpenChannel;

  @override
  State<ChannelConversionUploadsSection> createState() =>
      _ChannelConversionUploadsSectionState();
}

class _ChannelConversionUploadsSectionState
    extends ManagementState<ChannelConversionUploadsSection> {
  @override
  WorkspaceController get w => widget.controller;
  RaftChannel? get currentChannel =>
      w.channels.where((c) => c.id == widget.channelId).firstOrNull;

  /// Web `showCompletedJointSettings || conversionInProgress`
  /// (EditChannelDialog.tsx:754): a finished external channel, or one still
  /// being connected. No capability term: the person whose own upload is
  /// holding the conversion up is often an ordinary member, and they are the
  /// only one who can cancel it.
  bool get applies {
    final channel = currentChannel;
    if (channel == null) return false;
    return channel.type == 'joint' || channelConversionInProgress(w, channel);
  }

  @override
  String get authority => '${super.authority}|${widget.channelId}|$applies';
  @override
  String get snapshotKey => 'channel-conversion-uploads:${widget.channelId}';
  @override
  Map<String, Object?> captureSnapshot() => {'uploads': uploads};
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    uploads = fields['uploads'] as List<Map<String, dynamic>>;
    return true;
  }

  List<Map<String, dynamic>> uploads = [];
  final canceled = <String>{};
  String? cancelBusyId;
  StreamSubscription<UploadSessionChange>? sessions;

  @override
  void initState() {
    super.initState();
    startManagement();
    // Web `subscribeAttachmentUploadChanged`: the composer finishing or
    // cancelling an upload is what takes its row away. Without this the
    // settings keep offering Cancel upload for a session the server has
    // already closed.
    sessions = UploadSessionEvents.changes.listen((change) {
      if (!mounted || !applies) return;
      if (change.canceled) canceled.add(change.uploadId);
      unawaited(reload());
    });
  }

  @override
  void dispose() {
    sessions?.cancel();
    super.dispose();
  }

  @override
  void clearData() {
    uploads = [];
    canceled.clear();
    cancelBusyId = null;
  }

  @override
  Future<void> loadData(int request, int generation) async {
    if (!applies) {
      clearData();
      return;
    }
    final source = authority;
    final active = managementRows(
      managementMap(
        await w.client.get(
          '/attachments/upload-sessions/${widget.channelId}/active',
        ),
      )['uploads'],
    );
    if (!accepts(generation, request) || source != authority) return;
    if (active.length > 100 ||
        active.any(
          (u) =>
              u['uploadId'] is! String ||
              u['filename'] is! String ||
              !{'pending', 'verifying'}.contains(u['state']),
        )) {
      throw const FormatException('Unsupported active upload receipt.');
    }
    final ids = active.map((u) => u['uploadId']).toSet();
    canceled.removeWhere((id) => !ids.contains(id));
    uploads = active.where((u) => !canceled.contains(u['uploadId'])).toList();
  }

  /// Web `cancelUpload`: the row goes before the follow-up read, because the
  /// server's cleanup can be observed a few milliseconds later and the
  /// settings must not keep showing a file someone just cancelled.
  Future<void> cancelUpload(Map<String, dynamic> upload) async {
    final source = authority, id = '${upload['uploadId']}';
    if (cancelBusyId != null) return;
    setState(() => cancelBusyId = id);
    try {
      await w.client.delete('/attachments/upload-sessions/$id');
      if (source != authority) return;
      canceled.add(id);
      uploads = uploads.where((u) => u['uploadId'] != id).toList();
    } finally {
      if (mounted) setState(() => cancelBusyId = null);
    }
    if (source == authority) await reload();
  }

  @override
  Widget build(BuildContext context) {
    if (!applies || uploads.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('channel-settings-joint-uploads-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftOverflowGroupHeading(
          title: 'Uploads still in progress',
          description:
              'This Joint Channel has unfinished uploads. Open the channel to '
              'let the original composer continue, or cancel an upload here.',
        ),
        for (final upload in uploads)
          RaftListRow(
            key: ValueKey(
              'channel-settings-joint-upload-${upload['uploadId']}',
            ),
            interactive: false,
            children: [
              const RaftIcon(RaftGlyph.fileUp, size: 16),
              Expanded(
                child: RaftTooltip(
                  message: '${upload['filename']}',
                  child: RaftListRowTitle('${upload['filename']}'),
                ),
              ),
              if (widget.onOpenChannel != null)
                RaftButton(
                  label: raftText(context, 'Continue upload'),
                  uiVariant: RaftButtonVariant.outline,
                  uiSize: RaftButtonSize.md,
                  onPressed: widget.onOpenChannel,
                ),
              RaftButton(
                label: raftText(
                  context,
                  cancelBusyId == upload['uploadId']
                      ? 'Canceling…'
                      : 'Cancel upload',
                ),
                glyph: RaftGlyph.x,
                uiVariant: RaftButtonVariant.outline,
                uiSize: RaftButtonSize.md,
                disabled: cancelBusyId == upload['uploadId'],
                onPressed: () =>
                    run(() => cancelUpload(upload), refresh: false),
              ),
            ],
          ),
      ],
    );
  }
}
