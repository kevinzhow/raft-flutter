import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'hover_region.dart';
import 'icons.dart';
import 'indicators.dart';
import 'interaction.dart';
import 'list_items.dart' show RaftSectionHeader;
import 'localization.dart';
import 'raft/button.dart';
import 'raft/list_row.dart';
import 'raft/ui_tokens.dart';
import 'space.dart';
import 'theme.dart';
import 'tokens/tokens.dart';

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
    final rule = raftFormat(
      context,
      'An external channel holds up to {max} servers and guests together, including the server that hosts it.',
      {'max': maxServers},
    );
    return Padding(
      key: const ValueKey('channel-settings-joint-section'),
      padding: const EdgeInsets.only(top: RaftSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x3,
        children: [
          RaftSectionHeader(
            icon: RaftIcon(
              RaftGlyph.server,
              size: 16,
              color: t.ui.foregroundHint,
            ),
            label: raftText(context, 'Connected servers'),
            action: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: RaftSpace.x1,
              children: [
                SizedBox(
                  width: 32,
                  height: 26,
                  child: OverflowBox(
                    maxHeight: 32,
                    child: RaftButton(
                      key: const ValueKey(
                        'channel-settings-joint-servers-rule',
                      ),
                      glyph: RaftGlyph.info,
                      glyphSize: 18,
                      uiVariant: RaftButtonVariant.ghost,
                      uiSize: RaftButtonSize.iconMd,
                      foreground: t.ui.foregroundHint,
                      tooltip: rule,
                      semanticLabel: rule,
                      onPressed: () {},
                    ),
                  ),
                ),
                ?headerAction,
              ],
            ),
          ),
          if (servers.isNotEmpty)
            RaftListRowGroup(
              key: const ValueKey('channel-settings-joint-servers'),
              children: [
                for (var i = 0; i < servers.length; i++)
                  _JointServerRow(server: servers[i], topRule: i > 0),
              ],
            )
          else
            Text(
              raftText(
                context,
                "Server details aren't available yet. Try again in a moment.",
              ),
              style: t.scale(RaftTypeScale.callout, color: t.ui.foregroundHint),
            ),
        ],
      ),
    );
  }
}

class _JointServerRow extends StatefulWidget {
  const _JointServerRow({required this.server, required this.topRule});

  final RaftJointServerRow server;
  final bool topRule;

  @override
  State<_JointServerRow> createState() => _JointServerRowState();
}

class _JointServerRowState extends State<_JointServerRow> {
  bool hovered = false;
  bool focused = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final server = widget.server;
    final alwaysReveal =
        RaftInteraction.of(context).touch ||
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint;
    final revealAction = alwaysReveal || hovered || focused;
    final title = server.name.isEmpty ? server.slug : server.name;
    return RaftHoverRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: Focus(
        skipTraversal: true,
        onFocusChange: (value) {
          if (focused != value) setState(() => focused = value);
        },
        child: RaftListRow(
          key: ValueKey('channel-settings-joint-server-row:${server.slug}'),
          variant: RaftListRowVariant.plain,
          interactive: false,
          topRule: widget.topRule,
          children: [
            RaftListRowBody(
              children: [
                RaftListRowTop(
                  children: [
                    RaftListRowTitle(title, localize: false),
                    if (server.role == 'host')
                      RaftBadge(
                        key: const ValueKey(
                          'channel-settings-joint-server-host',
                        ),
                        label: raftText(context, 'Host'),
                        appearance: RaftBadgeRecipeAppearance.outline,
                      ),
                  ],
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: server.slug,
                        style: t.scale(
                          RaftTypeScale.monoMeta,
                          mono: true,
                          color: t.ui.foregroundMuted,
                        ),
                      ),
                      if (server.isCurrent)
                        TextSpan(
                          text: ' · ${raftText(context, 'This server')}',
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.scale(
                    RaftTypeScale.callout,
                    color: t.ui.foregroundMuted,
                  ),
                  strutStyle: StrutStyle.fromTextStyle(
                    t.scale(RaftTypeScale.callout, color: t.ui.foregroundMuted),
                    forceStrutHeight: true,
                  ),
                ),
              ],
            ),
            if (!server.active || server.action != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: RaftSpace.x2,
                children: [
                  if (!server.active)
                    RaftBadge(
                      key: const ValueKey(
                        'channel-settings-joint-server-status',
                      ),
                      label: raftText(context, 'pending'),
                      appearance: RaftBadgeRecipeAppearance.soft,
                      variant: RaftBadgeRecipeVariant.warning,
                    ),
                  if (server.action case final action?)
                    Visibility(
                      visible: revealAction,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      maintainSemantics: true,
                      maintainFocusability: true,
                      child: action,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
