import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'banner.dart';
import 'icons.dart';
import 'localization.dart';
import 'overlays/dialog.dart' show RaftDialog;
import 'raft/button.dart';

class RaftTaskDeleteConfirmDialog extends StatefulWidget {
  const RaftTaskDeleteConfirmDialog({
    super.key,
    required this.taskNumber,
    required this.onConfirm,
    required this.onCancel,
    this.count = 1,
    this.title,
    this.confirmLabel,
  });
  final int taskNumber;

  final int count;

  final String? title, confirmLabel;
  final Future<String?> Function() onConfirm;
  final VoidCallback onCancel;

  @override
  State<RaftTaskDeleteConfirmDialog> createState() =>
      _RaftTaskDeleteConfirmDialogState();
}

class _RaftTaskDeleteConfirmDialogState
    extends State<RaftTaskDeleteConfirmDialog> {
  bool busy = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next Delete starts; the state is dropped when the dialog closes.
  String? error;

  Future<void> confirm() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final failure = await widget.onConfirm();
    if (!mounted) return;
    setState(() {
      busy = false;
      error = failure;
    });
  }

  void cancel() {
    if (!busy) widget.onCancel();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): cancel},
    child: RaftDialog.shell(
      key: const ValueKey('task-delete-confirm'),
      title:
          widget.title ??
          raftFormat(context, 'Delete task #{taskNumber}?', {
            'taskNumber': widget.taskNumber,
          }),
      onClose: cancel,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          RaftBanner(
            status: RaftBannerRecipeStatus.destructive,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.octagonAlert,
            live: false,
            description: raftText(
              context,
              widget.count == 1
                  ? "This cannot be undone. The task's discussion is deleted with it."
                  : "This cannot be undone. Each task's discussion is deleted with it.",
            ),
          ),
          if (error != null)
            RaftBanner(
              key: const ValueKey('task-delete-confirm-error'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.triangleAlert,
              description: error!,
            ),
        ],
      ),
      footer: [
        RaftButton(
          label: 'Cancel',
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.lg,
          disabled: busy,
          onPressed: cancel,
        ),
        RaftButton(
          key: const ValueKey('task-delete-confirm-action'),
          label: widget.confirmLabel ?? 'Delete task',
          uiVariant: RaftButtonVariant.danger,
          uiSize: RaftButtonSize.lg,
          busy: busy,
          loadingLabel: 'Processing',
          onPressed: confirm,
        ),
      ],
    ),
  );
}
