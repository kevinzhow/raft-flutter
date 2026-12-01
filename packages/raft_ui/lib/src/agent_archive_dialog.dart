import 'package:flutter/material.dart';

import 'radio_group.dart';
import 'banner.dart';
import 'design_primitives.dart' show RaftTypography;
import 'icons.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'recipes/button_variants.g.dart';
import 'settings_controls.dart' show RaftConfirmDialog;
import 'theme.dart';

class RaftAgentArchiveDialog extends StatefulWidget {
  const RaftAgentArchiveDialog({
    super.key,
    required this.agentName,
    required this.computer,
    required this.hasComputerWorkspace,
    required this.onConfirm,
  });
  final String agentName;

  final String computer;

  final bool hasComputerWorkspace;

  final Future<void> Function(bool deleteWorkspace) onConfirm;

  @override
  State<RaftAgentArchiveDialog> createState() => _RaftAgentArchiveDialogState();
}

class _RaftAgentArchiveDialogState extends State<RaftAgentArchiveDialog> {
  bool deleteWorkspace = false;

  @override
  void didUpdateWidget(RaftAgentArchiveDialog old) {
    super.didUpdateWidget(old);
    if (!widget.hasComputerWorkspace) deleteWorkspace = false;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final options = [
      (
        false,
        'keep',
        raftText(context, 'Keep it on the computer'),
        raftFormat(
          context,
          'Nothing is deleted. You can browse it read-only while {computer} is online, and delete it later.',
          {'computer': widget.computer},
        ),
      ),
      (
        true,
        'delete',
        raftText(context, 'Delete the workspace'),
        raftFormat(
          context,
          'The workspace is removed from {computer}. The profile and messages stay.',
          {'computer': widget.computer},
        ),
      ),
    ];
    return RaftConfirmDialog(
      surfaceKey: const ValueKey('agent-dialog'),
      title: raftFormat(context, 'Archive {name}?', {'name': widget.agentName}),
      maxWidth: 448,
      confirmLabel: raftText(context, 'Archive'),
      loadingLabel: raftText(context, 'Archiving…'),
      confirmGlyph: RaftGlyph.archive,
      confirmKey: const ValueKey('agent-archive-confirm'),
      confirmVariant: deleteWorkspace
          ? RaftButtonRecipeVariant.danger
          : RaftButtonRecipeVariant.warning,
      onConfirm: () =>
          widget.onConfirm(widget.hasComputerWorkspace && deleteWorkspace),
      content: Column(
        key: const ValueKey('agent-archive-dialog'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftCssText(
            raftText(
              context,
              "The agent stops and no longer counts toward your plan's agent limit. Its profile and message history stay visible, read-only.",
            ),
          ),
          if (widget.hasComputerWorkspace) ...[
            const SizedBox(height: 12),
            Semantics(
              container: true,
              label: raftText(context, 'What should happen to its workspace?'),
              child: RaftRadioGroup<bool>(
                value: deleteWorkspace,
                onChanged: (next) => setState(() => deleteWorkspace = next),
                spacing: 0,
                children: [
                  for (final (remove, id, label, description) in options)
                    RaftRadioGroupItem<bool>(
                      key: ValueKey('agent-archive-option-$id'),
                      value: remove,
                      minHeight: 44,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      markInset: const EdgeInsets.only(top: 2),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RaftCssText(
                            label,
                            style: RaftTypography.body(
                              t,
                              size: 15,
                              line: 20,
                              weight: FontWeight.w600,
                              color: t.strong,
                            ),
                          ),
                          const SizedBox(height: 2),
                          RaftCssText(
                            description,
                            style: RaftTypography.body(
                              t,
                              size: 13,
                              line: 18,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (deleteWorkspace) ...[
            const SizedBox(height: 12),
            RaftBanner(
              status: RaftBannerRecipeStatus.destructive,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.triangleAlert,
              description: raftText(
                context,
                'Deleting the workspace cannot be undone.',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
