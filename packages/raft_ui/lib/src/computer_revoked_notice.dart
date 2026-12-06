// Web v1.45 features/computer/ComputerRevokedNotice.tsx: the Computer page of
// a machine whose Computers were all revoked, in place of "Migrate to
// Computer": when and why (a warning Banner: a problem someone can fix, not
// an offline machine), how many agents went offline, and the two ways back
// (reattach with the setup command, or move each agent from its own page).
// The app writes the copy (translated); this draws it.
import 'package:flutter/material.dart';

import '../raft_ui.dart';

@immutable
class RaftComputerRevokedData {
  const RaftComputerRevokedData({
    required this.title,
    required this.cause,
    required this.recoverTitle,
    required this.reattach,
    required this.moveAgents,
    this.setupLabel,
    this.setupCommand,
    this.copyLabel,
  });

  /// "Disconnected on {date}".
  final String title;

  /// Why its key was revoked, then how many agents on it are offline.
  final String cause;

  /// "Bring it back", the reattach sentence and the move-agents sentence.
  final String recoverTitle, reattach, moveAgents;

  /// "2. Setup" and `raft-computer setup <server> --machine <id>`; null when
  /// there is no command for this server.
  final String? setupLabel, setupCommand, copyLabel;
}

class RaftComputerRevokedNotice extends StatelessWidget {
  const RaftComputerRevokedNotice({super.key, required this.data});
  final RaftComputerRevokedData data;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    // DETAIL_HELP_CLASS_NAME / DETAIL_STEP_LABEL_CLASS_NAME.
    final help = t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted);
    final stepLabel = t.scale(
      RaftTypeScale.caption,
      color: t.ui.foregroundMuted,
      weight: FontWeight.w700,
    );
    final command = data.setupCommand;
    return Column(
      key: const ValueKey('computer-revoked'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        RaftBanner(
          key: const ValueKey('computer-revoked-banner'),
          live: false,
          title: data.title,
          description: data.cause,
          size: RaftBannerRecipeSize.sm,
          titleGap: 4,
          // `withIcon` + `<TriangleAlert />`.
          glyph: RaftGlyph.triangleAlert,
        ),
        Column(
          key: const ValueKey('computer-revoked-recovery'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            RaftSectionEyebrow(data.recoverTitle),
            const SizedBox(height: 8),
            RaftCssText(data.reattach, style: help),
            const SizedBox(height: 8),
            if (command != null) ...[
              RaftCssText(data.setupLabel ?? '', style: stepLabel),
              const SizedBox(height: 4),
              RaftCopyableCode(
                command,
                key: const ValueKey('computer-revoked-setup-command'),
                copyLabel: data.copyLabel ?? '',
              ),
              const SizedBox(height: 12),
            ],
            RaftCssText(data.moveAgents, style: help),
          ],
        ),
      ],
    );
  }
}
