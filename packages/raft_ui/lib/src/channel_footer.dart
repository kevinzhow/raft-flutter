import 'package:flutter/material.dart';

import 'banner.dart';
import 'design_primitives.dart';
import 'dialog_card.dart' show RaftRecipeButton;
import 'icons.dart';
import 'localization.dart';
import 'recipes/button_variants.g.dart'
    show RaftButtonRecipeVariant, RaftButtonRecipeSize;
import 'theme.dart';
import 'system_inset.dart';
import 'raft/ui_tokens.dart' show RaftTokensUi;
import 'tokens/tokens.dart';

BoxDecoration _footerDecoration(RaftTokens t, {Color? color}) => BoxDecoration(
  color: color ?? t.panel,
  border: t.size('stroke.channelFooter', fallback: 1) > 0
      ? Border(
          top: BorderSide(
            color: t.colors['line-muted']!,
            width: t.size('stroke.channelFooter', fallback: 1),
          ),
        )
      : null,
);

EdgeInsets _footerPadding(BuildContext context, BoxDecoration decoration) =>
    const EdgeInsets.all(12)
        .add(decoration.padding)
        .resolve(Directionality.of(context));

class RaftChannelGraceBanner extends StatelessWidget {
  const RaftChannelGraceBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      key: const ValueKey('joint-over-limit-grace-banner'),
      decoration: _footerDecoration(t),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: RaftBanner(textAlign: TextAlign.center, description: message),
    );
  }
}

class RaftChannelBannerFooter extends StatelessWidget {
  const RaftChannelBannerFooter({
    super.key,
    required this.message,
    this.linkLabel,
    this.onLink,
  });
  final String message;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final decoration = _footerDecoration(t);
    return RaftBottomInsetSurface(
      decoration: decoration,
      padding: _footerPadding(context, decoration),
      child: RaftBanner(
        textAlign: TextAlign.center,
        description: message,
        descriptionTailWeight: FontWeight.w700,
        descriptionTail: linkLabel == null
            ? null
            : (label: linkLabel!, onPressed: onLink ?? () {}),
      ),
    );
  }
}

class RaftChannelArchivedFooter extends StatelessWidget {
  const RaftChannelArchivedFooter({
    super.key,
    required this.message,
    this.linkLabel,
    this.onLink,
  });
  final String message;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    return RaftChannelBannerFooter(
      key: const ValueKey('channel-archived-footer'),
      message: message,
      linkLabel: linkLabel,
      onLink: onLink,
    );
  }
}

class RaftChannelJoinFooter extends StatelessWidget {
  const RaftChannelJoinFooter({
    super.key,
    required this.channelName,
    required this.onJoin,
    this.explanation,
    this.label,
  });

  final String? label;
  final String channelName;
  final VoidCallback onJoin;
  final String? explanation;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final decoration = _footerDecoration(t);
    return RaftBottomInsetSurface(
      key: const ValueKey('channel-join-footer'),
      decoration: decoration,
      padding: _footerPadding(context, decoration),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          RaftRecipeButton(
            variant: RaftButtonRecipeVariant.accent,
            size: RaftButtonRecipeSize.md,
            metricsKey: 'channelJoin',
            glyph: RaftGlyph.logIn,
            expand: true,
            fontWeight: FontWeight.w700,
            label:
                label ??
                raftFormat(context, 'Join #{channel}', {
                  'channel': channelName,
                }),
            onPressed: onJoin,
          ),
          if (explanation != null)
            Text(
              raftText(context, explanation!),
              textAlign: TextAlign.center,
              style: RaftTypography.heading(
                t,
                size: 12,
                line: 16,
                weight: FontWeight.w500,
                color: t.colors['foreground-channel-footer-note'] ?? t.muted,
              ),
            ),
        ],
      ),
    );
  }
}

class RaftChannelReadOnlyComposer extends StatelessWidget {
  const RaftChannelReadOnlyComposer({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final decoration = BoxDecoration(
      color: t.colors['layer-canvas'] ?? t.panel,
    );
    final radius = t.size('radius.container', fallback: 10);
    return RaftBottomInsetSurface(
      key: const ValueKey('channel-read-only-composer'),
      decoration: decoration,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: MouseRegion(
        cursor: SystemMouseCursors.forbidden,
        child: Semantics(
          container: true,
          textField: true,
          enabled: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.colors['fill-muted'],
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: t.colors['line-hairline']!),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    raftText(context, 'Chat is unavailable'),
                    style: t.scale(
                      RaftTypeScale.body,
                      color: t.colors['foreground-disabled'],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
