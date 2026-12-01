import 'package:flutter/material.dart';

import 'theme.dart';
import 'status_bar.dart';

enum RaftConversationSurfaceRole {
  channelTimeline,
  threadTimeline,
  threadParent,
}

@immutable
class RaftConversationSurfaceRecipe {
  const RaftConversationSurfaceRecipe(this.tokens);
  final RaftTokens tokens;

  Color background(RaftConversationSurfaceRole role) => switch (role) {
    RaftConversationSurfaceRole.threadTimeline =>
      tokens.colors['layer-conversation-content']!,
    _ => tokens.panel,
  };
}

class RaftConversationSurface extends StatelessWidget {
  const RaftConversationSurface({
    super.key,
    required this.role,
    required this.child,
  });
  final RaftConversationSurfaceRole role;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = RaftConversationSurfaceRecipe(RaftTokens.of(context))
        .background(role);
    return RaftStatusBarSource(
      color: color,
      child: ColoredBox(color: color, child: child),
    );
  }
}
