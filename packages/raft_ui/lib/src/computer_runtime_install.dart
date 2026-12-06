// Web v1.45 MachineRuntimeChips InstallCard, RuntimeInstallDialog
// RuntimeInstallSteps and RuntimeInstallOutcome: a runtime this Computer does
// not have and can install from here. The app owns the requests, the state
// and the copy (already translated); these draw it.
import 'package:flutter/material.dart';

import '../raft_ui.dart';
import 'message_content_family.dart' show RaftCodeBlockFrame;

/// A muted "(not installed)" chip that opens a card saying so, with Install
/// (an ink-border button, never pink: Raft DS Popover). A pointer hovers or
/// clicks it open; a finger has no hover card, so a tap is the Install press
/// (its plan and confirmation come next).
class RaftRuntimeInstallChip extends StatefulWidget {
  const RaftRuntimeInstallChip({
    super.key,
    required this.label,
    required this.runtimeName,
    required this.description,
    required this.installLabel,
    required this.onInstall,
    this.busy = false,
    this.disabled = false,
    this.installKey,
    this.cardKey,
  });

  /// The chip text: the runtime name and its " (not installed)" suffix.
  final String label;

  /// The card title.
  final String runtimeName;

  /// "{runtime} is not installed on this Computer."
  final String description;

  /// "Install", or "Installing…" while this runtime's installer runs.
  final String installLabel;
  final VoidCallback onInstall;

  /// This runtime's plan is read or its installer runs.
  final bool busy;

  /// Another runtime's install is under way on this Computer.
  final bool disabled;
  final Key? installKey, cardKey;

  @override
  State<RaftRuntimeInstallChip> createState() => _RaftRuntimeInstallChipState();
}

class _RaftRuntimeInstallChipState extends State<RaftRuntimeInstallChip> {
  final card = RaftHoverCardController();

  @override
  void dispose() {
    card.dispose();
    super.dispose();
  }

  bool get touch => RaftInteraction.of(context).touch;

  void install() {
    if (widget.busy || widget.disabled) return;
    // The dialog that follows takes over from the card.
    card.close();
    widget.onInstall();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftHoverCard(
      controller: card,
      enabled: !touch,
      width: 300,
      delay: const Duration(milliseconds: 200),
      align: RaftHoverCardAlign.center,
      closeOnTriggerPress: false,
      card: (context) => Padding(
        // `grid w-[300px] gap-2 p-4`.
        padding: const EdgeInsets.all(16),
        child: Column(
          key: widget.cardKey,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            RaftCssText(
              widget.runtimeName,
              style: t.scale(
                RaftTypeScale.callout,
                color: t.colors['foreground-strong'],
                weight: FontWeight.w600,
              ),
            ),
            RaftCssText(
              widget.description,
              style: t.scale(RaftTypeScale.callout, color: t.ui.foreground),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: RaftButton(
                key: widget.installKey,
                label: widget.installLabel,
                tone: RaftButtonRecipeVariant.outline,
                size: RaftButtonRecipeSize.md,
                loading: widget.busy,
                loadingLabel: widget.installLabel,
                disabled: widget.disabled,
                onPressed: widget.busy || widget.disabled ? null : install,
              ),
            ),
          ],
        ),
      ),
      child: RaftBadge(
        label: widget.label,
        appearance: RaftBadgeRecipeAppearance.soft,
        variant: RaftBadgeRecipeVariant.muted,
        onPressed: touch ? install : () => card.open(pinned: true),
      ),
    );
  }
}

/// The plan's steps in a code panel that wraps (`whitespace-pre-wrap
/// wrap-break-word`), and the vendor's page as an external link.
class RaftRuntimeInstallSteps extends StatelessWidget {
  const RaftRuntimeInstallSteps({
    super.key,
    required this.steps,
    this.stepsKey,
    this.source,
    this.sourceLabel,
    this.sourceKey,
    this.onOpenSource,
    this.externalLabel,
  });
  final List<String> steps;
  final Key? stepsKey, sourceKey;
  final String? source, sourceLabel, externalLabel;
  final VoidCallback? onOpenSource;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Container(
          key: stepsKey,
          decoration: RaftCodeBlockFrame.decoration(t),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SelectableText(
            steps.join('\n'),
            style: raftCodeSpanStyle(t, 13),
          ),
        ),
        if (source != null && sourceLabel != null)
          Align(
            alignment: Alignment.centerLeft,
            child: RaftTextLink(
              key: sourceKey,
              label: sourceLabel!,
              external: true,
              externalLabel: externalLabel,
              scale: RaftTypeScale.footnote,
              onPressed: onOpenSource,
            ),
          ),
      ],
    );
  }
}

/// What the last Install on this Computer is doing or learned: one sentence
/// under the chips (ink once it helped, orange-strong when the person has
/// something to do), then a failed install's last lines of output and the
/// steps to run on the Computer by hand.
class RaftRuntimeInstallOutcome extends StatelessWidget {
  const RaftRuntimeInstallOutcome({
    super.key,
    required this.text,
    this.success = false,
    this.muted = false,
    this.outputTailLabel,
    this.outputTail,
    this.manualLabel,
    this.manual,
  });

  final String text;

  /// It helped (ink), else orange-strong; [muted] while it runs.
  final bool success, muted;
  final String? outputTailLabel, outputTail, manualLabel;

  /// The plan's steps to run by hand, under a failed install.
  final RaftRuntimeInstallSteps? manual;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final caption = t.scale(RaftTypeScale.caption, color: t.ui.foreground);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        key: const ValueKey('runtime-install-outcome-block'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          RaftCssText(
            text,
            key: const ValueKey('runtime-install-outcome'),
            style: t.scale(
              RaftTypeScale.caption,
              color: muted
                  ? t.ui.foregroundMuted
                  : success
                  ? t.ui.foreground
                  : t.colors['warning-strong'],
            ),
          ),
          if (outputTail != null && outputTailLabel != null)
            Column(
              key: const ValueKey('runtime-install-failed-output'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                RaftCssText(outputTailLabel!, style: caption),
                Container(
                  key: const ValueKey('runtime-install-failed-output-tail'),
                  decoration: RaftCodeBlockFrame.decoration(t),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: SelectableText(
                    outputTail!,
                    style: raftCodeSpanStyle(t, 13),
                  ),
                ),
              ],
            ),
          if (manual != null && manualLabel != null)
            Column(
              key: const ValueKey('runtime-install-failed-manual'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                RaftCssText(manualLabel!, style: caption),
                manual!,
              ],
            ),
        ],
      ),
    );
  }
}
