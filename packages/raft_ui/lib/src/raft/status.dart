import 'package:flutter/material.dart';

import '../theme.dart';
import 'blink_snap.dart';
import 'css_box.dart';
import 'ui_tokens.dart';

enum RaftPresence {
  online,
  busy,
  error,
  offline,
  external;

  String get token => 'presence-$name';
}

enum RaftStatusVariant {
  default_,
  primary,
  information,
  muted,
  accent,
  success,
  warning,
  danger;

  String get token => switch (this) {
    default_ => 'presence-offline',
    primary => 'presence-busy',
    information => 'info',
    muted => 'palette-stone-400',
    accent => 'attention-400',
    success => 'success',
    warning => 'warning',
    danger => 'danger',
  };
}

enum RaftStatusSize {
  xs(6, 1, 1),
  sm(8, 2, 1.5),
  md(10, 2, 1.5),
  lg(11, 2, 1.5);

  const RaftStatusSize(this.px, this.radius, this.border);

  final double px;

  final double radius;

  final double border;
}

class RaftStatus extends StatelessWidget {
  const RaftStatus({
    super.key,
    this.size = RaftStatusSize.md,
    this.variant = RaftStatusVariant.default_,
    this.presence,
    this.color,
    this.semanticLabel,
  });

  final RaftStatusSize size;
  final RaftStatusVariant variant;
  final RaftPresence? presence;
  final Color? color;

  final String? semanticLabel;

  static Color fillOf(
    RaftUiColors ui, {
    RaftPresence? presence,
    RaftStatusVariant variant = RaftStatusVariant.default_,
  }) => ui[presence?.token ?? variant.token];

  @override
  Widget build(BuildContext context) {
    final ui = RaftTokens.of(context).ui;
    final box = RaftCssBox(
      radius: size.radius,
      fill: color ?? fillOf(ui, presence: presence, variant: variant),
      borderWidth: raftControlBorderPx(context, size.border),
      borderColor: ui.stickerInk,
      width: size.px,
      height: size.px,
    );
    final snapped = RaftBlinkSnap(child: box);
    return semanticLabel == null
        ? ExcludeSemantics(child: snapped)
        : Semantics(label: semanticLabel, image: true, child: snapped);
  }
}

enum RaftStatusDotSize {
  sm(RaftStatusSize.sm),

  md(RaftStatusSize.md),

  lg(RaftStatusSize.lg);

  const RaftStatusDotSize(this.status);
  final RaftStatusSize status;
  double get px => status.px;
}

enum RaftActivityTone { online, thinking, working, error, offline }

class RaftStatusDot extends StatelessWidget {
  const RaftStatusDot({
    super.key,
    this.color,
    this.activity,
    this.external = false,
    this.size = RaftStatusDotSize.md,
  });

  final Color? color;
  final RaftActivityTone? activity;

  final bool external;
  final RaftStatusDotSize size;

  static RaftPresence presenceOf(RaftActivityTone a) => switch (a) {
    RaftActivityTone.online => RaftPresence.online,
    RaftActivityTone.thinking || RaftActivityTone.working => RaftPresence.busy,
    RaftActivityTone.error => RaftPresence.error,
    RaftActivityTone.offline => RaftPresence.offline,
  };

  static Color activityColor(RaftTokens t, RaftActivityTone a) =>
      t.ui.presence(presenceOf(a).name);

  @override
  Widget build(BuildContext context) => RaftStatus(
    size: size.status,
    color: color,
    presence: external
        ? RaftPresence.external
        : activity != null
        ? presenceOf(activity!)
        : RaftPresence.offline,
  );
}

class RaftAttentionDot extends StatelessWidget {
  const RaftAttentionDot({
    super.key,
    this.compact = false,
    this.warning = false,
    this.danger = false,
  });

  final bool compact;
  final bool warning;

  final bool danger;

  @override
  Widget build(BuildContext context) => RaftStatus(
    size: compact ? RaftStatusSize.xs : RaftStatusSize.md,
    variant: danger
        ? RaftStatusVariant.danger
        : warning
        ? RaftStatusVariant.warning
        : RaftStatusVariant.accent,
  );
}
