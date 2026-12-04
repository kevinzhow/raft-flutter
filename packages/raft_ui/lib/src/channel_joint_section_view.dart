import 'package:flutter/material.dart';

import 'dialog_card.dart' show RaftTextSteps, raftCssTextStyle;
import 'icons.dart';
import 'indicators.dart';
import 'localization.dart';
import 'separator.dart';
import 'theme.dart';
import 'tooltip.dart';

/// One connected (or pending) server of a joint channel.
@immutable
class RaftJointServerRow {
  const RaftJointServerRow({
    required this.name,
    required this.slug,
    required this.active,
    this.isCurrent = false,
    this.role,
    this.action,
  });
  final String name, slug;

  /// `status == active` (else pending).
  final bool active, isCurrent;

  final String? role;
  final Widget? action;
}

class RaftChannelJointSectionView extends StatelessWidget {
  const RaftChannelJointSectionView({
    super.key,
    required this.servers,
    required this.maxServers,
    this.headerAction,
  });

  final List<RaftJointServerRow> servers;
  final int maxServers;
  final Widget? headerAction;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hairline = t.colors['line-muted']!;
    // v1.21.23 `SectionEyebrow tone="muted"`: a small muted sentence-case
    // heading (the uppercase eyebrow went with the old themes).
    final eyebrow = raftCssTextStyle(
      family: t.bodyFont,
      step: RaftTextSteps.sm,
      weight: FontWeight.w500,
      color: t.colors['foreground-muted'],
    );
    final hint = t.colors['foreground-hint'];
    final rule = raftFormat(
      context,
      'An external channel holds up to {max} servers and guests together, including the server that hosts it.',
      {'max': maxServers},
    );
    Widget rowFor(RaftJointServerRow server) => Padding(
      key: ValueKey('channel-settings-joint-server-row:${server.slug}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  server.name.isEmpty ? server.slug : server.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: raftCssTextStyle(
                    family: t.bodyFont,
                    step: RaftTextSteps.sm,
                    weight: FontWeight.w600,
                    color: t.strong,
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: server.slug,
                        style: TextStyle(fontFamily: t.monoFont),
                      ),
                      if (server.isCurrent)
                        TextSpan(
                          text: ' · ${raftText(context, 'This server')}',
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: raftCssTextStyle(
                    family: t.bodyFont,
                    step: RaftTextSteps.xs,
                    color: hint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (server.role == 'host')
            RaftBadge(
              label: raftText(context, 'Host'),
              appearance: RaftBadgeRecipeAppearance.outline,
            ),
          if (!server.active)
            RaftBadge(
              key: const ValueKey('channel-settings-joint-server-status'),
              label: raftText(context, 'pending'),
              appearance: RaftBadgeRecipeAppearance.soft,
              variant: RaftBadgeRecipeVariant.warning,
            ),
          ?server.action,
        ],
      ),
    );
    return Container(
      key: const ValueKey('channel-settings-joint-section'),
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  raftText(context, 'Connected servers'),
                  style: eyebrow,
                ),
              ),
              const SizedBox(width: 6),
              RaftTooltip(
                message: rule,
                child: Semantics(
                  label: rule,
                  child: SizedBox(
                    key: const ValueKey('channel-settings-joint-servers-rule'),
                    width: 24,
                    height: 24,
                    child: Center(
                      child: RaftIcon(RaftGlyph.info, size: 16, color: hint),
                    ),
                  ),
                ),
              ),
              if (headerAction case final action?) ...[const Spacer(), action],
            ],
          ),
          if (servers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                key: const ValueKey('channel-settings-joint-servers'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < servers.length; i++) ...[
                    if (i > 0) RaftSeparator(thickness: 1, color: hairline),
                    rowFor(servers[i]),
                  ],
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                raftText(
                  context,
                  "Server details aren't available yet. Try again in a moment.",
                ),
                style: raftCssTextStyle(
                  family: t.bodyFont,
                  step: RaftTextSteps.sm,
                  color: hint,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
