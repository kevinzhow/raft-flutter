import 'package:flutter/material.dart';

import 'computer_surfaces.dart' show RaftPanelHeaderIconTile;
import 'icons.dart';
import 'localization.dart';
import 'agent_profile.dart' show RaftPanelTextScope;
import 'panel_layout.dart';
import 'product_empty_state.dart';
import 'theme.dart';

class RaftAgentUnavailablePanel extends StatelessWidget {
  const RaftAgentUnavailablePanel({super.key, this.onBack, this.onClose});

  final VoidCallback? onBack;

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 768;
    return RaftPanelTextScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftPanelHeaderBar(
            key: const ValueKey('agent-unavailable-header'),
            title: raftText(context, 'Agent unavailable'),
            onBack: wide ? null : onBack,
            backKey: const ValueKey('agent-mobile-back'),
            backTooltip: raftText(context, 'Back'),
            iconSlot: RaftPanelHeaderIconTile(
              glyph: RaftGlyph.bot,
              background: t.colors['fill-muted']!,
            ),
            actions: [
              if (onClose != null && wide)
                RaftPanelIconButton(
                  glyph: RaftGlyph.x,
                  tooltip: raftText(context, 'Close'),
                  onPressed: onClose,
                ),
            ],
          ),
          Expanded(
            child: RaftProductEmptyState(
              key: const ValueKey('agent-unavailable-panel'),
              title: raftText(context, 'Agent unavailable'),
              description: raftText(
                context,
                'This agent has been terminated or is no longer available in this server.',
              ),
              icon: (context, size, color) =>
                  RaftIcon(RaftGlyph.triangleAlert, size: 36, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
