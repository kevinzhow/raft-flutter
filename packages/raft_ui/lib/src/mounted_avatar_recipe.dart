import 'package:flutter/material.dart';

import 'css_pixel_snap.dart';
import 'icons.dart';

import 'raft/avatar.dart';
import 'raft/status.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';

enum RaftMountedAvatarContext {
  panelHeader,
  messageRow,
  compactList,
  compactRow,
  membersRow,
  sidebarList,
  previewMini,
}

enum RaftMountedAvatarIdentity { human, agent, server, app }

enum RaftAvatarActivity { online, thinking, working, error, offline }

class RaftAvatarSpace extends StatelessWidget {
  const RaftAvatarSpace({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 20);
}

@immutable
class RaftAvatarPresence {
  const RaftAvatarPresence({
    required this.activity,
    this.external = false,
    this.online = false,
    this.label,
  });
  final RaftAvatarActivity activity;
  final bool external, online;
  final String? label;

  RaftPresence get light => external && !online
      ? RaftPresence.external
      : switch (activity) {
          RaftAvatarActivity.online => RaftPresence.online,
          RaftAvatarActivity.thinking ||
          RaftAvatarActivity.working => RaftPresence.busy,
          RaftAvatarActivity.error => RaftPresence.error,
          RaftAvatarActivity.offline => RaftPresence.offline,
        };
}

@immutable
class RaftMountedAvatarRecipe {
  const RaftMountedAvatarRecipe(this.tokens, this.avatarContext, this.identity);
  final RaftTokens tokens;
  final RaftMountedAvatarContext avatarContext;
  final RaftMountedAvatarIdentity identity;
  bool get panelHeader => avatarContext == RaftMountedAvatarContext.panelHeader;
  bool get messageRow => avatarContext == RaftMountedAvatarContext.messageRow;
  bool get sidebarList => avatarContext == RaftMountedAvatarContext.sidebarList;
  bool get previewMini => avatarContext == RaftMountedAvatarContext.previewMini;
  bool get membersRow => avatarContext == RaftMountedAvatarContext.membersRow;
  bool get compactRow => avatarContext == RaftMountedAvatarContext.compactRow;
  double get extent => switch (avatarContext) {
    RaftMountedAvatarContext.panelHeader => 36,
    RaftMountedAvatarContext.messageRow => 32,
    RaftMountedAvatarContext.membersRow => 28,
    RaftMountedAvatarContext.compactRow => RaftAvatarSize.sm.extent,
    RaftMountedAvatarContext.sidebarList => tokens.size(
      'size.avatar.sidebarList',
      fallback: 18,
    ),
    RaftMountedAvatarContext.previewMini => 14,
    RaftMountedAvatarContext.compactList => 20,
  };
  RaftAvatarSize get avatarSize => RaftAvatarSize.nearest(extent);

  double get borderWidth => 1.5;
  double get contentExtent => extent - borderWidth * 2;
  double get placeholderExtent => sidebarList
      ? tokens.size('size.avatar.sidebarGlyph', fallback: 12)
      : avatarSize.icon;
  double get gravatarFallbackExtent => placeholderExtent;
  double get badgeExtent => avatarSize.badge;

  double get radius => 4;
  Color get border => tokens.ui.stickerInk;
  RaftAvatarType get type => identity == RaftMountedAvatarIdentity.human
      ? RaftAvatarType.human
      : RaftAvatarType.agent;
  Color get fallbackFill => type == RaftAvatarType.human
      ? tokens.ui['palette-lavender-400']
      : tokens.ui.inactive;
  Color get placeholderForeground => tokens.ui.stickerInk;

  Color activityFill(RaftAvatarPresence presence) =>
      tokens.ui.presence(presence.light.name);
}

class RaftMountedAvatarFallback extends StatelessWidget {
  const RaftMountedAvatarFallback({
    super.key,
    this.avatarContext = RaftMountedAvatarContext.panelHeader,
    this.identity = RaftMountedAvatarIdentity.human,
    this.gravatar = false,
    this.initials = '',
  });
  final RaftMountedAvatarContext avatarContext;
  final RaftMountedAvatarIdentity identity;
  final bool gravatar;
  final String initials;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final r = RaftMountedAvatarRecipe(t, avatarContext, identity);
    if (identity == RaftMountedAvatarIdentity.human &&
        (r.messageRow || r.sidebarList)) {
      return Center(
        child: RaftIcon(
          RaftGlyph.user,
          size: r.placeholderExtent,
          color: t.ui.stickerInk,
        ),
      );
    }
    final size = r.avatarSize;
    final trimmed = initials.trim();
    final text = switch (identity) {
      RaftMountedAvatarIdentity.human => '',
      RaftMountedAvatarIdentity.agent => raftAvatarInitials(initials, max: 1),
      RaftMountedAvatarIdentity.server =>
        trimmed.isEmpty ? 'S' : raftAvatarInitials(initials, max: 1),
      RaftMountedAvatarIdentity.app =>
        trimmed.isEmpty
            ? 'A'
            : trimmed.characters.take(2).toString().toUpperCase(),
    };
    return text.isEmpty
        ? RaftAvatarPlaceholder(size: size)
        : RaftAvatarInitials(text, size: size);
  }
}

class RaftMountedAvatarFrame extends StatelessWidget {
  const RaftMountedAvatarFrame({
    super.key,
    required this.name,
    this.avatarContext = RaftMountedAvatarContext.panelHeader,
    this.identity = RaftMountedAvatarIdentity.human,
    this.child,
    this.presence,
    this.deactivated = false,
    this.muted = false,
    this.extent,
  });
  final String name;
  final RaftMountedAvatarContext avatarContext;
  final RaftMountedAvatarIdentity identity;
  final Widget? child;
  final RaftAvatarPresence? presence;
  final bool deactivated;

  final bool muted;

  final double? extent;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final r = RaftMountedAvatarRecipe(t, avatarContext, identity);
    final admitted =
        identity == RaftMountedAvatarIdentity.agent && !deactivated && !muted
        ? presence
        : null;
    final dimension = extent ?? r.extent;
    final size = RaftAvatarSize.nearest(dimension);
    Widget badge() {
      final dot = RaftAvatarBadge(
        key: const ValueKey('mounted-avatar-presence'),
        size: size,
        presence: admitted!.light,
        outlineColor: t.panel,
        label: admitted.label,
      );
      return avatarContext == RaftMountedAvatarContext.sidebarList
          ? RaftCssPixelSnap(child: dot)
          : dot;
    }

    Widget frame = RaftStickerAvatar(
      size: size,
      extent: dimension,
      type: r.type,
      badgeOutlineColor: t.panel,
      frameKey: const ValueKey('mounted-avatar-frame'),
      contentKey: const ValueKey('mounted-avatar-image-clip'),
      badge: admitted == null ? null : badge(),
      child:
          child ??
          RaftMountedAvatarFallback(
            avatarContext: avatarContext,
            identity: identity,
            initials: name,
          ),
    );
    if (muted) frame = Opacity(opacity: .6, child: frame);
    if (deactivated && identity == RaftMountedAvatarIdentity.agent) {
      frame = Opacity(
        opacity: .6,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: frame,
        ),
      );
    }
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: frame,
    );
  }
}
