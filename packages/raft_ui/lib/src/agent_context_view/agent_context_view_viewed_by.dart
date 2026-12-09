import 'package:flutter/widgets.dart';

import '../localization.dart';
import '../raft/avatar.dart';
import '../raft/ui_tokens.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'agent_context_view_model.dart';
import 'agent_context_view_text.dart';

String? _outcomeLabel(BuildContext context, AgentContextViewOutcome outcome) =>
    switch (outcome) {
      // `ok` says nothing more; an outcome from a newer Server shows the row
      // without an outcome line (`AgentContextViewViewedBy.tsx:65-66`).
      AgentContextViewOutcome.ok || AgentContextViewOutcome.unknown => null,
      AgentContextViewOutcome.cancelled => raftText(context, 'Cancelled'),
      AgentContextViewOutcome.refused => raftText(context, 'Refused'),
      AgentContextViewOutcome.noComputer => raftTextKeyed(
        context,
        'Not on a computer',
        'agentContextView.outcome.noComputer',
      ),
      AgentContextViewOutcome.offline => raftText(context, 'Offline'),
      AgentContextViewOutcome.oldDaemon => raftTextKeyed(
        context,
        'Computer too old',
        'agentContextView.outcome.oldDaemon',
      ),
      AgentContextViewOutcome.agentMoved => raftText(context, 'Agent moved'),
      AgentContextViewOutcome.notFound => raftText(context, 'Not found'),
      AgentContextViewOutcome.expired => raftText(context, 'Timed out'),
      AgentContextViewOutcome.unsupportedRuntime => raftText(
        context,
        'Runtime not supported',
      ),
      AgentContextViewOutcome.tooLarge => raftText(
        context,
        'Too large to show',
      ),
      AgentContextViewOutcome.readFailed ||
      AgentContextViewOutcome.contextMismatch ||
      AgentContextViewOutcome.mediaRemoved ||
      AgentContextViewOutcome.newerSessionFormat ||
      AgentContextViewOutcome.notRecorded => raftTextKeyed(
        context,
        "Couldn't read",
        'agentContextView.outcome.readFailed',
      ),
    };

/// Audited view list under every Agent Context View state
/// (`AgentContextViewViewedBy.tsx`).
class RaftAgentContextViewViewedBy extends StatelessWidget {
  const RaftAgentContextViewViewedBy({
    super.key,
    required this.views,
    this.currentUserId,
    this.buildAvatar,
    this.formatShortDateTime,
  });

  final List<AgentContextViewRecord> views;
  final String? currentUserId;
  final AgentContextViewAvatarBuilder? buildAvatar;
  final AgentContextViewTimeFormatter? formatShortDateTime;

  @override
  Widget build(BuildContext context) {
    if (views.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final inset = agentContextViewSurfaceInset(context);
    final renderAvatar = buildAvatar ?? agentContextViewDefaultAvatar;
    final fmtTime =
        formatShortDateTime ?? agentContextViewDefaultFormatShortDateTime;

    return Container(
      key: const ValueKey('agent-context-view-viewed-by'),
      padding: EdgeInsets.symmetric(horizontal: inset, vertical: RaftSpace.x4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: t.ui.lineHairline, width: RaftSpace.hairline),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: RaftSpace.x2),
              child: Text(
                raftText(context, 'Viewed by'),
                style: t.scale(
                  RaftTypeScale.callout,
                  weight: FontWeight.w600,
                  color: t.ui.foregroundMuted,
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x2,
            children: [
              for (var i = 0; i < views.length; i++)
                _ViewedByRow(
                  key: ValueKey('${views[i].at}:$i'),
                  row: views[i],
                  isYou:
                      !views[i].isAgentViewer &&
                      views[i].viewer != null &&
                      currentUserId != null &&
                      views[i].viewer!.id == currentUserId,
                  buildAvatar: renderAvatar,
                  formatTime: fmtTime,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x3),
            child: Text(
              raftText(
                context,
                'Each view is recorded. Everyone who can open this context can see this list.',
              ),
              style: t.scale(
                RaftTypeScale.callout,
                color: t.ui.foregroundMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewedByRow extends StatelessWidget {
  const _ViewedByRow({
    super.key,
    required this.row,
    required this.isYou,
    required this.buildAvatar,
    required this.formatTime,
  });

  final AgentContextViewRecord row;
  final bool isYou;
  final AgentContextViewAvatarBuilder buildAvatar;
  final AgentContextViewTimeFormatter formatTime;

  List<InlineSpan> _buildNameSpans(
    BuildContext context,
    RaftTokens t,
    String displayName,
  ) {
    final mutedStyle = t.scale(
      RaftTypeScale.callout,
      color: t.ui.foregroundMuted,
    );
    final nameStyle = row.viewer != null
        ? mutedStyle.copyWith(color: t.ui.foreground)
        : mutedStyle;
    final template = isYou
        ? raftText(context, '{name} · you')
        : raftText(context, '{name}');
    const placeholder = '{name}';
    final idx = template.indexOf(placeholder);
    if (idx == -1) {
      return [TextSpan(text: displayName, style: nameStyle)];
    }
    return [
      if (idx > 0)
        TextSpan(text: template.substring(0, idx), style: mutedStyle),
      TextSpan(text: displayName, style: nameStyle),
      if (idx + placeholder.length < template.length)
        TextSpan(
          text: template.substring(idx + placeholder.length),
          style: mutedStyle,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final viewer = row.viewer;
    final displayName =
        viewer?.name ??
        raftTextKeyed(
          context,
          'Former member',
          'agentContextView.formerMember',
        );
    final outcome = _outcomeLabel(context, row.outcome);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildAvatar(
          context,
          isAgent: row.isAgentViewer,
          name: displayName,
          id: viewer?.id,
          avatarUrl: null,
          size: RaftAvatarSize.sm,
          humanPlaceholder: !row.isAgentViewer && viewer == null,
        ),
        const SizedBox(width: RaftSpace.x3),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: _buildNameSpans(context, t, displayName),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: RaftSpace.x3),
                  Text(
                    formatTime(row.at),
                    style: t.scale(
                      RaftTypeScale.monoMeta,
                      mono: true,
                      color: t.ui.foregroundMuted,
                    ),
                  ),
                ],
              ),
              if (outcome != null)
                Text(
                  outcome,
                  style: t.scale(
                    RaftTypeScale.callout,
                    color: t.ui.foregroundMuted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
