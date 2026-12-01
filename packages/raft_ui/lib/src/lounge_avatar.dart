import 'package:flutter/widgets.dart';

import 'icons.dart';
import 'mounted_avatar_recipe.dart';
import 'raft/avatar.dart';
import 'raft/css_box.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';

const double _markStroke = 3;

({double box, double glyph, double offset}) raftLoungeBadgeSpec(
  RaftAvatarSize size,
) => switch (size) {
  RaftAvatarSize.xl => (box: 24, glyph: 16, offset: 6),
  RaftAvatarSize.lg => (box: 18, glyph: 12, offset: 4),
  RaftAvatarSize.md => (box: 14, glyph: 10, offset: 3),
  RaftAvatarSize.sm => (box: 12, glyph: 8, offset: 3),
  RaftAvatarSize.xs || RaftAvatarSize.xxs => (box: 11, glyph: 8, offset: 3),
  RaftAvatarSize.xxxs => (box: 9, glyph: 6, offset: 2),
};

class RaftLoungeAvatar extends StatelessWidget {
  const RaftLoungeAvatar({
    super.key,
    required this.name,
    this.content,
    this.avatarContext = RaftMountedAvatarContext.panelHeader,
  });

  final String name;
  final Widget? content;
  final RaftMountedAvatarContext avatarContext;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftMountedAvatarRecipe(
      t,
      avatarContext,
      RaftMountedAvatarIdentity.agent,
    );
    final size = recipe.avatarSize;
    final spec = raftLoungeBadgeSpec(size);
    final mark = Transform.translate(
      offset: Offset(
        spec.offset - size.badgeOffset,
        spec.offset - size.badgeOffset,
      ),
      child: RaftCssBox(
        key: const ValueKey('lounge-avatar-badge'),
        radius: 3,
        fill: Color.alphaBlend(t.colors['info-soft']!, t.panel),
        borderWidth: raftControlBorderPx(context, 1),
        borderColor: t.ui.stickerInk,
        rings: [RaftRing(2, t.panel)],
        width: spec.box,
        height: spec.box,
        alignment: Alignment.center,
        child: ExcludeSemantics(
          child: RaftIcon(
            RaftGlyph.users,
            size: spec.glyph,
            strokeWidth: _markStroke,
            color: t.colors['foreground'],
          ),
        ),
      ),
    );
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: RaftStickerAvatar(
        size: size,
        extent: recipe.extent,
        type: recipe.type,
        badgeOutlineColor: t.panel,
        frameKey: const ValueKey('lounge-avatar-frame'),
        badge: mark,
        child:
            content ??
            RaftMountedAvatarFallback(
              avatarContext: avatarContext,
              identity: RaftMountedAvatarIdentity.agent,
              initials: name,
            ),
      ),
    );
  }
}
