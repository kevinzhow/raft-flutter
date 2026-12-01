import 'package:flutter/material.dart';

import 'card.dart';
import 'external_agent_parts.dart';
import 'list_items.dart' show RaftSectionEyebrow;
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/badge.dart';
import 'raft/button.dart';
import 'raft/status.dart';
import 'raft/ui_tokens.dart';
import 'recipes/badge.g.dart'
    show RaftBadgeRecipeAppearance, RaftBadgeRecipeVariant;
import 'icons.dart';
import 'theme.dart';
import 'tokens/tokens.dart';

class RaftExternalEyebrow extends StatelessWidget {
  const RaftExternalEyebrow({super.key});
  @override
  Widget build(BuildContext context) => RaftCssText(
    raftText(context, 'External setup'),
    style: RaftSectionEyebrow.style(RaftTokens.of(context)),
  );
}

class RaftExternalConnectionSection extends StatelessWidget {
  const RaftExternalConnectionSection({
    super.key,
    required this.status,
    this.steps,
    this.switchLabel,
    this.onSwitch,
    this.below = const [],
    this.method = RaftExternalMethod.existingAgent,
  });
  final Widget status;
  final Widget? steps;
  final RaftExternalMethod method;

  final String? switchLabel;
  final VoidCallback? onSwitch;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('external-agent-connection'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const RaftExternalEyebrow(),
            status,
            if (steps != null)
              Column(
                key: ValueKey('external-agent-method-${method.name}'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  if (switchLabel != null)
                    RaftExternalSwitchLink(
                      key: const ValueKey('external-agent-switch'),
                      label: switchLabel!,
                      onPressed: onSwitch,
                    ),
                  steps!,
                ],
              ),
          ],
        ),
        ...below,
      ],
    );
  }
}

class RaftExternalCredentialStep extends StatelessWidget {
  const RaftExternalCredentialStep({
    super.key,
    required this.name,
    this.secret,
    this.secretKey,
    this.sdk = false,
    this.createLabel = 'Create credential',
    this.showShownBefore = false,
    this.busy = false,
    this.loading = false,
    this.createError = false,
    this.showHint = true,
    this.onCreate,
  });

  final bool showHint;

  final String name;

  final String? secret;
  final Key? secretKey;

  final bool sdk;

  final String createLabel;
  final bool showShownBefore, busy, loading, createError;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final warning = t.scale(
      RaftTypeScale.footnote,
      weight: FontWeight.w600,
      color: t.colors['warning-strong'],
    );
    return Column(
      key: const ValueKey('external-agent-credential-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (secret != null) ...[
          RaftExternalNote(
            raftFormat(
              context,
              "Shown once. Anyone with it can act as {name}; revoke it on {name}'s page.",
              {'name': name},
            ),
          ),
          RaftExternalCopyField(
            key: secretKey ?? const ValueKey('external-agent-new-credential'),
            text: secret!,
            copyKey: const ValueKey('external-agent-new-credential-copy'),
          ),
          if (showHint)
            RaftExternalNote(
              raftText(
                context,
                sdk
                    ? 'Your program reads it from RAFT_AGENT_CREDENTIAL.'
                    : 'Never put it in a command or a file.',
              ),
              small: true,
            ),
        ] else ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: RaftButton(
              key: const ValueKey('external-agent-create-credential'),
              label: raftText(context, createLabel),
              glyph: RaftGlyph.plus,
              uiVariant: RaftButtonVariant.outline,
              uiSize: RaftButtonSize.md,
              busy: busy,
              onPressed: loading || busy ? null : onCreate,
            ),
          ),
          if (showShownBefore)
            RaftExternalNote(
              raftFormat(
                context,
                "The one shown when {name} was created can't be shown again.",
                {'name': name},
              ),
              small: true,
            ),
        ],
        if (createError)
          Semantics(
            liveRegion: true,
            child: RaftCssText(
              raftText(
                context,
                "Raft couldn't create a credential. Try again.",
              ),
              key: const ValueKey('external-agent-create-error'),
              style: warning,
            ),
          ),
      ],
    );
  }
}

class RaftExternalHostedSection extends StatelessWidget {
  const RaftExternalHostedSection({
    super.key,
    required this.connected,
    required this.child,
  });
  final bool connected;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('external-setup'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      const RaftExternalEyebrow(),
      RaftCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RaftBadge(
                key: const ValueKey('external-setup-state'),
                label: raftText(
                  context,
                  connected ? 'Connected' : 'Waiting for sign-in',
                ),
                appearance: RaftBadgeRecipeAppearance.soft,
                variant: connected
                    ? RaftBadgeRecipeVariant.success
                    : RaftBadgeRecipeVariant.muted,
                leading: RaftStatusDot(
                  activity: connected
                      ? RaftActivityTone.online
                      : RaftActivityTone.offline,
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    ],
  );
}
