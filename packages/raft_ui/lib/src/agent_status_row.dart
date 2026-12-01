import 'package:flutter/material.dart';

import 'design_primitives.dart'
    show RaftTextLink, RaftTextLinkVariant, RaftTouchTarget;
import 'interaction.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/badge.dart';
import 'raft/status.dart';
import 'raft/ui_tokens.dart';
import 'recipes/badge.g.dart'
    show RaftBadgeRecipeAppearance, RaftBadgeRecipeVariant;
import 'theme.dart';
import 'tokens/tokens.dart';
import 'tooltip.dart';

enum RaftAgentStatusTone { success, busy, warning, muted, information }

enum RaftAgentStatusLight { online, busy, error, offline, external }

class RaftAgentStatusRow extends StatelessWidget {
  const RaftAgentStatusRow({
    super.key,
    required this.text,
    required this.tone,
    required this.light,
    this.tooltip,
    this.wrap = false,
    this.onOpenChip,
    this.onRetry,
    this.retrying = false,
    this.onChangeModel,
    this.detail,
    this.linkLabel,
    this.onLink,
    this.body,
  });

  final String? linkLabel;
  final VoidCallback? onLink;

  final String? body;

  final String text;
  final String? tooltip;
  final RaftAgentStatusTone tone;
  final RaftAgentStatusLight light;

  final bool wrap;

  final VoidCallback? onOpenChip;

  final VoidCallback? onRetry;
  final bool retrying;

  final VoidCallback? onChangeModel;

  final String? detail;

  static RaftBadgeRecipeVariant _variant(RaftAgentStatusTone tone) =>
      switch (tone) {
        RaftAgentStatusTone.success => RaftBadgeRecipeVariant.success,
        RaftAgentStatusTone.busy => RaftBadgeRecipeVariant.accent,
        RaftAgentStatusTone.warning => RaftBadgeRecipeVariant.warning,
        RaftAgentStatusTone.muted => RaftBadgeRecipeVariant.muted,
        RaftAgentStatusTone.information => RaftBadgeRecipeVariant.information,
      };

  Widget _dot() => switch (light) {
    RaftAgentStatusLight.online => const RaftStatusDot(
      activity: RaftActivityTone.online,
    ),
    RaftAgentStatusLight.busy => const RaftStatusDot(
      activity: RaftActivityTone.working,
    ),
    RaftAgentStatusLight.error => const RaftStatusDot(
      activity: RaftActivityTone.error,
    ),
    RaftAgentStatusLight.offline => const RaftStatusDot(
      activity: RaftActivityTone.offline,
    ),
    RaftAgentStatusLight.external => const RaftStatusDot(external: true),
  };

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final touch = RaftInteraction.of(context).touch;
    Widget chip = RaftBadge(
      key: const ValueKey('agent-status-chip'),
      label: text,
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: _variant(tone),
      fill: tone == RaftAgentStatusTone.busy
          ? t.ui['presence-busy-soft']
          : null,
      leading: _dot(),
      wrap: wrap,
      onPressed: onOpenChip,
      semanticLabel: null,
    );
    chip = RaftTooltip(message: tooltip ?? text, child: chip);
    if (onOpenChip != null && touch) chip = RaftTouchTarget(child: chip);

    Widget link(Key key, String label, VoidCallback? onPressed) {
      final button = RaftTextLink(
        key: key,
        label: raftText(context, label),
        onPressed: onPressed,
        variant: RaftTextLinkVariant.muted,
      );
      return touch ? RaftTouchTarget(child: button) : button;
    }

    final links = <Widget>[
      if (linkLabel != null && onLink != null)
        LayoutBuilder(
          builder: (context, box) => ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: link(
                const ValueKey('agent-readiness-link'),
                linkLabel!,
                onLink,
              ),
            ),
          ),
        ),
      if (onChangeModel != null)
        link(
          const ValueKey('agent-status-change-model'),
          'Change model',
          onChangeModel,
        ),
      if (onRetry != null)
        link(
          const ValueKey('agent-status-retry'),
          retrying ? 'Restarting…' : 'Retry',
          retrying ? null : onRetry,
        ),
    ];
    final hint = detail == null
        ? null
        : RaftTooltip(
            message: detail!,
            child: RaftCssText(
              detail!,
              key: const ValueKey('agent-status-detail'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .scale(
                    RaftTypeScale.monoMeta,
                    mono: true,
                    color: t.ui.foregroundHint,
                  )
                  .copyWith(fontWeight: FontWeight.w400),
            ),
          );
    final sentence = body;
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 24) return const SizedBox.shrink();
        final row = _layout(chip, links, hint);
        if (sentence == null) return row;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            row,
            RaftCssText(
              sentence,
              key: const ValueKey('agent-readiness-detail'),
              style: t.scale(
                RaftTypeScale.callout,
                color: t.ui.foregroundMuted,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _layout(Widget chip, List<Widget> links, Widget? hint) {
    if (wrap) {
      return Wrap(
        key: const ValueKey('agent-status-row'),
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: double.maxFinite),
            child: chip,
          ),
          ...links,
          ?hint,
        ],
      );
    }
    return Row(
      key: const ValueKey('agent-status-row'),
      children: [
        Flexible(child: chip),
        for (final l in links) ...[const SizedBox(width: 6), l],
        if (hint != null) ...[const SizedBox(width: 6), Flexible(child: hint)],
      ],
    );
  }
}
