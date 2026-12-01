import 'package:flutter/material.dart';

import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'working_agents.dart';

const raftAgentTypingLineHeight = 24.0;

const raftAgentTypingListEnd = 30.0;

class RaftAgentTypingLine extends StatelessWidget {
  const RaftAgentTypingLine({
    super.key,
    required this.agents,
    required this.sentence,
  });

  final List<RaftWorkingAgent> agents;

  final String sentence;

  @override
  Widget build(BuildContext context) {
    if (agents.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    return Semantics(
      key: const Key('agent-typing-line'),
      liveRegion: true,
      label: sentence,
      excludeSemantics: true,
      child: Container(
        height: raftAgentTypingLineHeight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        child: _FacesAndSentence(
          agents: agents,
          sentence: sentence,
          style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
        ),
      ),
    );
  }
}

class _FacesAndSentence extends StatelessWidget {
  const _FacesAndSentence({
    required this.agents,
    required this.sentence,
    required this.style,
  });
  final List<RaftWorkingAgent> agents;
  final String sentence;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RaftWorkingFaces(
        agents: agents.take(raftWorkingFaceLimit).toList(),
        still: true,
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          sentence,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    ],
  );
}
