// Web v1.45 components/machine/RuntimeVersionLine.tsx: the runtime card's
// version line for a runtime the Computer can upgrade. The Computer's update
// check (or the bare version), or the last Upgrade's outcome, then Upgrade as
// a text link in the same sentence. The app decides the text and whether the
// link shows; this draws it.
import 'package:flutter/material.dart';

import '../raft_ui.dart';

/// One run of the line's text; [mono] for a version, as the bare version
/// line draws it.
typedef RaftRuntimeVersionSpan = ({String text, bool mono});

enum RaftRuntimeVersionTone { hint, success, warning }

@immutable
class RaftRuntimeVersionLineData {
  const RaftRuntimeVersionLineData({
    this.spans = const [],
    this.textKey,
    this.tone = RaftRuntimeVersionTone.hint,
    this.upgradeLabel,
    this.upgradeBusy = false,
    this.onUpgrade,
  });

  /// The text before the link; empty for none.
  final List<RaftRuntimeVersionSpan> spans;
  final Key? textKey;

  /// [RaftRuntimeVersionTone.hint] for the check or the version; an outcome
  /// is ink once it helped, orange-strong when the person has something to do.
  final RaftRuntimeVersionTone tone;

  /// "Upgrade", or "Upgrading…" while it runs; null hides the link.
  final String? upgradeLabel;

  /// Busy, not unavailable: the link stays the same element, ink, with a
  /// spinner.
  final bool upgradeBusy;
  final VoidCallback? onUpgrade;
}

class RaftRuntimeVersionLine extends StatelessWidget {
  const RaftRuntimeVersionLine({super.key, required this.data});
  final RaftRuntimeVersionLineData data;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final color = switch (data.tone) {
      RaftRuntimeVersionTone.hint => t.ui.foregroundHint,
      RaftRuntimeVersionTone.success => t.ui.foreground,
      RaftRuntimeVersionTone.warning => t.colors['warning-strong']!,
    };
    final caption = t.scale(RaftTypeScale.caption, color: color);
    final mono = t.scale(RaftTypeScale.monoMeta, color: color, mono: true);
    final label = data.upgradeLabel;
    return Padding(
      // `mt-0.5`.
      padding: const EdgeInsets.only(top: 2),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Wrap(
          // `flex flex-wrap items-baseline gap-x-2`.
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (data.spans.isNotEmpty)
              Text.rich(
                TextSpan(
                  children: [
                    for (final span in data.spans)
                      TextSpan(
                        text: span.text,
                        style: span.mono ? mono : caption,
                      ),
                  ],
                ),
                key: data.textKey,
                style: caption,
              ),
            if (label != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  if (data.upgradeBusy) const RaftSpinner(size: 12),
                  // Wraps rather than overflows a narrow card at large text.
                  Flexible(
                    child: RaftTextLink(
                      key: const ValueKey('runtime-upgrade-action'),
                      label: label,
                      variant: RaftTextLinkVariant.strong,
                      scale: RaftTypeScale.caption,
                      // Busy, not unavailable: ink, and a press does nothing.
                      onPressed: data.upgradeBusy ? () {} : data.onUpgrade,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
