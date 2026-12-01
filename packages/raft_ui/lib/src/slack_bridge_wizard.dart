import 'steps.dart';

import 'package:flutter/material.dart';

import 'banner.dart';
import 'card.dart';
import 'design_primitives.dart';
import 'icons.dart';
import 'list_items.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText, RaftSnappedDecoratedBox;
import 'raft/badge.dart';
import 'raft/ui_tokens.dart';
import 'recipes/badge.g.dart';
import 'recipes/button_variants.g.dart';
import 'select_field.dart';
import 'separator.dart';
import 'settings_controls.dart';
import 'settings_layout.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'viewport_breakpoints.dart' show raftBreakpointWidth;

typedef RaftSlackOption = ({String value, String label, bool enabled});

typedef RaftSlackCheck = ({String label, String state});

enum RaftSlackStage { connect, oauth, channels, preflight, enable, health }

class RaftSlackWizardView extends StatelessWidget {
  const RaftSlackWizardView({
    super.key,
    required this.stage,
    required this.canManage,
    required this.busy,
    this.workspaceName,
    this.errorMessage,
    this.onConnect,
    this.onAuthorize,
    this.availableCount = 0,
    this.inviteRequiredCount = 0,
    this.raftOptions = const [],
    this.raftValue = '',
    this.onRaft,
    this.slackOptions = const [],
    this.slackValue = '',
    this.onSlack,
    this.canAddPair = false,
    this.onAddPair,
    this.onRefresh,
    this.pairLabels = const [],
    this.onRemovePair,
    this.pairInvalid = false,
    this.finishLabel = 'Save mappings and enable',
    this.finishEnabled = false,
    this.onFinish,
    this.checks = const [],
    this.preflightPassed = false,
    this.onVerify,
    this.onEnable,
    this.healthState = 'unverified',
    this.healthReason = '',
    this.healthAction = '',
    this.lastVerified,
    this.failingSurface,
    this.recoveryTitle,
    this.recoveryDescription,
    this.mentionSyncTitle,
    this.mentionSyncDescription,
    this.inviteStepsOpen = false,
    this.onToggleInviteSteps,
    this.onManage,
    this.deliveryRecovery,
    this.canDisconnect = false,
    this.disconnectConfirming = false,
    this.onDisconnect,
    this.onDisconnectCancel,
    this.onDisconnectConfirm,
    this.onReauthorize,
  });

  final RaftSlackStage stage;
  final bool canManage, busy;
  final String? workspaceName, errorMessage;
  final VoidCallback? onConnect, onAuthorize;

  final int availableCount, inviteRequiredCount;
  final List<RaftSlackOption> raftOptions, slackOptions;
  final String raftValue, slackValue;
  final ValueChanged<String>? onRaft, onSlack;
  final bool canAddPair, pairInvalid, finishEnabled;
  final VoidCallback? onAddPair, onRefresh, onFinish;
  final List<String> pairLabels;
  final ValueChanged<int>? onRemovePair;
  final String finishLabel;

  final List<RaftSlackCheck> checks;
  final bool preflightPassed;
  final VoidCallback? onVerify, onEnable;

  final String healthState, healthReason, healthAction;
  final String? lastVerified, failingSurface;
  final String? recoveryTitle, recoveryDescription;
  final Widget? deliveryRecovery;

  final String? mentionSyncTitle, mentionSyncDescription;
  final bool inviteStepsOpen;
  final VoidCallback? onToggleInviteSteps, onManage;

  final bool canDisconnect, disconnectConfirming;
  final VoidCallback? onDisconnect, onDisconnectCancel, onDisconnectConfirm;

  final VoidCallback? onReauthorize;

  static const _preflightFailedBanner = RaftBanner(
    description: 'Preflight has not passed. The bridge cannot be enabled.',
    status: RaftBannerRecipeStatus.warning,
    size: RaftBannerRecipeSize.sm,
    glyph: RaftGlyph.triangleAlert,
  );

  static TextStyle _text(
    RaftTokens t, {
    double size = 12,
    double line = 16,
    FontWeight weight = FontWeight.w400,
    Color? color,
  }) => RaftTypography.heading(
    t,
    size: size,
    line: line,
    weight: weight,
  ).copyWith(color: color ?? t.strong);

  static BoxDecoration _surfaceDecoration(RaftTokens t, Color? color) =>
      BoxDecoration(
        color: color,
        border: Border.all(color: t.colors['line-muted']!, width: 1),
        borderRadius: BorderRadius.circular(6),
      );

  static Widget _stageBox(
    RaftTokens t, {
    double spacing = 0,
    required List<Widget> children,
  }) => RaftSnappedDecoratedBox(
    padding: const EdgeInsets.all(16),
    decoration: _surfaceDecoration(t, t.panel),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: children,
    ),
  );

  static Widget _insetBox(RaftTokens t, {required Widget child}) =>
      RaftSnappedDecoratedBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: _surfaceDecoration(t, t.colors['layer-inset']),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftCard(
      key: const ValueKey('slack-bridge-wizard'),
      padding: const EdgeInsets.all(RaftSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x4,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_header(context, t), _stepRail()],
          ),
          if (errorMessage case final error?)
            RaftBanner(
              description: error,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.circleAlert,
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _stageCard(context, t),
              if (stage != RaftSlackStage.health) ?deliveryRecovery,
            ],
          ),
          if (onReauthorize != null && workspaceName != null)
            RaftCssText(
              raftFormat(
                context,
                'This server is connected to {workspace}. Select the same workspace when updating Slack authorization.',
                {'workspace': workspaceName!},
              ),
              style: t.scale(
                RaftTypeScale.caption,
                color: t.ui.foregroundMuted,
              ),
            ),
          if (canDisconnect && !disconnectConfirming)
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onReauthorize != null)
                  RaftSettingsRecipeButton(
                    key: const ValueKey('slack-bridge-reauthorize'),
                    label: 'Update Slack authorization',
                    variant: RaftButtonRecipeVariant.outline,
                    onPressed: busy ? null : onReauthorize,
                  ),
                RaftSettingsRecipeButton(
                  key: const ValueKey('slack-bridge-disconnect'),
                  label: 'Disconnect Slack workspace',
                  variant: RaftButtonRecipeVariant.warning,
                  onPressed: busy ? null : onDisconnect,
                ),
              ],
            ),
          if (canDisconnect && disconnectConfirming)
            _disconnectConfirmation(context, t),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, RaftTokens t) {
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        RaftSectionEyebrow(raftText(context, 'Hosted bridge')),
        Semantics(
          header: true,
          child: RaftCssText(
            raftText(context, 'Raft for Slack'),
            style: t.scale(RaftTypeScale.headline, color: t.ink),
          ),
        ),
      ],
    );
    if (canManage) {
      return Align(alignment: Alignment.centerLeft, child: copy);
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 12,
      children: [
        copy,
        RaftBadge(
          label: raftText(context, 'View only'),
          appearance: RaftBadgeRecipeAppearance.soft,
          variant: RaftBadgeRecipeVariant.muted,
        ),
      ],
    );
  }

  Widget _stepRail() => RaftSteps(
    semanticLabel: 'Slack bridge setup progress',
    current: switch (stage) {
      RaftSlackStage.connect || RaftSlackStage.oauth => 0,
      RaftSlackStage.health => 2,
      _ => 1,
    },
    steps: const [
      RaftStep(title: 'Connect'),
      RaftStep(title: 'Channels'),
      RaftStep(title: 'Health'),
    ],
  );

  Widget _titleDesc(
    BuildContext context,
    RaftTokens t,
    String title,
    String description,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      RaftCssText(
        raftText(context, title),
        style: _text(t, size: 14, line: 20, weight: FontWeight.w700),
      ),
      RaftCssText(
        raftText(context, description),
        style: _text(t, color: t.muted),
      ),
    ],
  );

  Widget _stageCard(BuildContext context, RaftTokens t) => switch (stage) {
    RaftSlackStage.connect => _simpleCard(
      context,
      t,
      title: 'Connect a Slack workspace',
      description: 'Continue to Slack once; Raft creates the connection and starts authorization automatically.',
      action: canManage
          ? _accent(
              'Connect with Slack',
              onConnect,
              key: 'slack-bridge-connect',
            )
          : null,
    ),
    RaftSlackStage.oauth => _simpleCard(
      context,
      t,
      title: 'Authorize with Slack',
      description:
          'Slack will show the requested scopes before you approve access.',
      action: canManage
          ? _accent(
              'Authorize in Slack',
              onAuthorize,
              key: 'slack-bridge-authorize',
            )
          : null,
    ),
    RaftSlackStage.channels => _channelsCard(context, t),
    RaftSlackStage.preflight => _stageBox(
      t,
      children: [
        _titleDesc(
          context,
          t,
          'Verify the bridge before enabling it',
          'Check OAuth, the hosted endpoint, granted scopes, and channel audience.',
        ),
        if (checks.isNotEmpty) _preflightResults(context, t),
        if (canManage) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: _accent(
              'Verify and finish setup',
              busy ? null : onVerify,
              key: 'slack-bridge-verify',
            ),
          ),
        ],
      ],
    ),
    RaftSlackStage.enable => _stageBox(
      t,
      spacing: 12,
      children: [
        if (checks.isNotEmpty)
          _preflightResults(context, t)
        else
          _preflightFailedBanner,
        if (canManage)
          Align(
            alignment: Alignment.centerRight,
            child: _accent(
              'Verify and finish setup',
              busy ? null : onEnable,
              key: 'slack-bridge-enable',
            ),
          ),
      ],
    ),
    RaftSlackStage.health => _health(context, t),
  };

  Widget _accent(String label, VoidCallback? onPressed, {String? key}) =>
      RaftSettingsRecipeButton(
        key: key == null ? null : ValueKey(key),
        label: label,
        variant: RaftButtonRecipeVariant.accent,
        onPressed: onPressed,
      );

  Widget _simpleCard(
    BuildContext context,
    RaftTokens t, {
    required String title,
    required String description,
    Widget? action,
  }) => _stageBox(
    t,
    spacing: 12,
    children: [
      _titleDesc(context, t, title, description),
      if (action != null) Align(alignment: Alignment.centerLeft, child: action),
    ],
  );

  String _summary(BuildContext context) {
    if (Localizations.maybeLocaleOf(context)?.languageCode == 'zh') {
      return '$availableCount 个频道可映射 · $inviteRequiredCount 个频道需要先邀请 Raft 应用';
    }
    final ready =
        '$availableCount channel${availableCount == 1 ? '' : 's'} ready to pair';
    final invite =
        '$inviteRequiredCount need${inviteRequiredCount == 1 ? 's' : ''} the Raft app invited';
    return '$ready · $invite';
  }

  Widget _channelsCard(BuildContext context, RaftTokens t) {
    Widget select(
      String label,
      List<RaftSlackOption> options,
      String value,
      ValueChanged<String>? onChanged,
      String key,
    ) => RaftSettingsField(
      label: label,
      child: RaftSelectField<String>(
        key: ValueKey(key),
        label: label,
        value: options.any((o) => o.value == value) ? value : null,
        items: [
          for (final o in options)
            RaftSelectItem(
              value: o.value,
              enabled: o.enabled,
              label: raftText(context, o.label),
              cssText: true,
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (v) {
                if (v != null) onChanged(v);
              },
      ),
    );
    final hint = RaftCssText(
      raftText(
        context,
        "Can't find a Slack channel? In Slack, open the channel, click its name, and add the Raft app under Agents & apps or Integrations. Then return here and click Refresh. Private channels appear only if both the Raft app and the Slack account that connected Raft have joined.",
      ),
      style: _text(t, color: t.colors['foreground-hint']),
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        RaftSettingsRecipeButton(
          key: const ValueKey('slack-bridge-add-pair'),
          label: 'Add',
          variant: RaftButtonRecipeVariant.default_,
          glyph: RaftGlyph.plus,
          glyphSize: 14,
          onPressed: canAddPair ? onAddPair : null,
        ),
        RaftSettingsRecipeButton(
          key: const ValueKey('slack-bridge-refresh'),
          label: 'Refresh',
          variant: RaftButtonRecipeVariant.default_,
          glyph: RaftGlyph.refreshCw,
          glyphSize: 14,
          onPressed: busy ? null : onRefresh,
        ),
      ],
    );
    final raftSelect = select(
      'Raft channel',
      raftOptions,
      raftValue,
      onRaft,
      'slack-bridge-raft-channel',
    );
    final slackSelect = select(
      'Slack channel',
      slackOptions,
      slackValue,
      onSlack,
      'slack-bridge-slack-channel',
    );
    return _stageBox(
      t,
      spacing: 12,
      children: [
        _titleDesc(
          context,
          t,
          'Choose channel pairs',
          'Each Raft channel and Slack channel can appear in exactly one pair. The Raft app must already be a member of the Slack channel.',
        ),
        RaftCssText(
          _summary(context),
          style: _text(t, weight: FontWeight.w700, color: t.muted),
        ),
        if (canManage)
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth >= 600) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Expanded(child: raftSelect),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 4,
                        children: [slackSelect, hint],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 26),
                      child: actions,
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  raftSelect,
                  slackSelect,
                  hint,
                  Align(alignment: Alignment.centerLeft, child: actions),
                ],
              );
            },
          ),
        if (pairLabels.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (final (i, label) in pairLabels.indexed)
                _pairRow(
                  t,
                  label,
                  index: i,
                  removable: canManage ? () => onRemovePair?.call(i) : null,
                ),
            ],
          ),
        if (pairInvalid && pairLabels.isNotEmpty)
          const RaftBanner(
            description: 'Channel pairs must be complete and one-to-one.',
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
          ),
        if (canManage)
          Align(
            alignment: Alignment.centerRight,
            child: _accent(
              finishLabel,
              finishEnabled && !busy ? onFinish : null,
              key: 'slack-bridge-finish',
            ),
          ),
      ],
    );
  }

  Widget _pairRow(
    RaftTokens t,
    String label, {
    VoidCallback? removable,
    int index = 0,
  }) => _insetBox(
    t,
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: RaftCssText(
            label,
            strutStyle: const StrutStyle(
              fontSize: 12,
              height: 16 / 12,
              forceStrutHeight: true,
              leadingDistribution: TextLeadingDistribution.even,
            ),
            style: _text(t, weight: FontWeight.w700),
          ),
        ),
        if (removable != null)
          RaftSettingsRecipeButton(
            key: ValueKey('slack-bridge-remove-pair-$index'),
            label: '',
            glyph: RaftGlyph.trash2,
            glyphSize: 12,
            variant: RaftButtonRecipeVariant.danger,
            size: RaftButtonRecipeSize.iconXs,
            onPressed: removable,
          ),
      ],
    ),
  );

  Widget _preflightResults(BuildContext context, RaftTokens t) {
    final items = [
      for (final c in checks)
        _insetBox(
          t,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              RaftCssText(
                raftText(context, c.label),
                style: _text(t, weight: FontWeight.w700),
              ),
              RaftCssText(
                raftText(context, switch (c.state) {
                  'passed' => 'Passed',
                  'failed' => 'Failed',
                  _ => 'Unverified',
                }),
                style: _text(t),
              ),
            ],
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          preflightPassed
              ? const RaftBanner(
                  description: 'All preflight checks passed.',
                  status: RaftBannerRecipeStatus.success,
                  size: RaftBannerRecipeSize.sm,
                  glyph: RaftGlyph.check,
                )
              : _preflightFailedBanner,
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: items,
                );
              }
              return Column(
                spacing: 8,
                children: [
                  for (var i = 0; i < items.length; i += 2)
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(child: items[i]),
                        Expanded(
                          child: i + 1 < items.length
                              ? items[i + 1]
                              : const SizedBox(),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _health(BuildContext context, RaftTokens t) {
    final (healthLabel, healthVariant) = switch (healthState) {
      'connected' => ('Connected', RaftBadgeRecipeVariant.success),
      'degraded' => ('Degraded', RaftBadgeRecipeVariant.warning),
      'unverified' => ('Unverified', RaftBadgeRecipeVariant.muted),
      _ => ('Disconnected', RaftBadgeRecipeVariant.danger),
    };
    Widget cell(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        RaftCssText(
          raftText(context, label),
          style: t.scale(
            RaftTypeScale.footnote,
            weight: FontWeight.w500,
            color: t.ui.foregroundHint,
          ),
        ),
        RaftCssText(value, style: t.scale(RaftTypeScale.callout, color: t.ink)),
      ],
    );
    final cells = [
      cell(
        'Verification',
        lastVerified == null
            ? raftText(context, 'Not verified yet')
            : raftFormat(context, 'Last verified {when}', {
                'when': lastVerified,
              }),
      ),
      cell('Failing surface', raftText(context, failingSurface ?? 'None')),
      cell('Next action', raftText(context, healthAction)),
    ];
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RaftSectionEyebrow(raftText(context, 'Bridge health')),
        const SizedBox(height: RaftSpace.x2),
        RaftBadge(
          label: raftText(context, healthLabel),
          appearance: RaftBadgeRecipeAppearance.soft,
          variant: healthVariant,
        ),
        const SizedBox(height: 4),
        RaftCssText(
          raftText(context, healthReason),
          style: t.scale(RaftTypeScale.footnote, color: t.muted),
        ),
      ],
    );
    final wide = raftBreakpointWidth(context) >= 640;
    return Column(
      key: const ValueKey('slack-bridge-health'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RaftSeparator(),
        const SizedBox(height: RaftSpace.x4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.start,
          spacing: 12,
          runSpacing: 12,
          children: [
            heading,
            if (workspaceName case final workspace?)
              RaftBadge(
                label: workspace,
                appearance: RaftBadgeRecipeAppearance.soft,
              ),
          ],
        ),
        if (mentionSyncTitle case final title?) ...[
          const SizedBox(height: 16),
          RaftBanner(
            key: const ValueKey('slack-mention-sync-hint'),
            title: title,
            titleGap: 4,
            description: mentionSyncDescription ?? '',
            status: RaftBannerRecipeStatus.info,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.info,
          ),
        ],
        if (recoveryTitle case final title?) ...[
          const SizedBox(height: 16),
          RaftBanner(
            title: title,
            titleGap: 4,
            description: recoveryDescription ?? '',
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.circleAlert,
            footer: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      RaftSettingsRecipeButton(
                        key: const ValueKey('slack-bridge-invite-steps'),
                        label: 'How to invite the app',
                        variant: RaftButtonRecipeVariant.default_,
                        size: RaftButtonRecipeSize.sm,
                        restColor: t.colors['warning-strong'],
                        onPressed: onToggleInviteSteps,
                      ),
                      RaftSettingsRecipeButton(
                        label: 'Refresh and recheck',
                        glyph: RaftGlyph.refreshCw,
                        glyphSize: 13,
                        variant: RaftButtonRecipeVariant.accent,
                        size: RaftButtonRecipeSize.sm,
                        onPressed: busy ? null : onRefresh,
                      ),
                    ],
                  ),
                  if (inviteStepsOpen)
                    Padding(
                      padding: const EdgeInsets.only(top: 12, left: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          for (final (i, step) in const [
                            'Open the affected channel in Slack.',
                            'Open channel settings or Integrations and invite the Raft app.',
                            'Return to Raft and select Refresh and recheck.',
                          ].indexed)
                            RaftCssText(
                              '${i + 1}. ${raftText(context, step)}',
                              style: _text(
                                t,
                                size: 13,
                                weight: FontWeight.w600,
                                color: t.colors['warning-strong'],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        ?deliveryRecovery,
        const SizedBox(height: RaftSpace.x4),
        Flex(
          direction: wide ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: wide
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.stretch,
          spacing: RaftSpace.x3,
          children: wide
              ? [for (final cell in cells) Expanded(child: cell)]
              : cells,
        ),
        const SizedBox(height: 16),
        const RaftSeparator(),
        const SizedBox(height: RaftSpace.x3),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: RaftSpace.x2,
          spacing: RaftSpace.x2,
          children: [
            RaftSectionEyebrow(raftText(context, 'Selected channel pairs')),
            if (canManage)
              RaftSettingsRecipeButton(
                key: const ValueKey('slack-bridge-manage'),
                label: 'Manage channel mappings',
                variant: RaftButtonRecipeVariant.outline,
                onPressed: onManage,
              ),
          ],
        ),
        const SizedBox(height: RaftSpace.x2),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x1_5,
          children: [
            for (final label in pairLabels)
              RaftSnappedDecoratedBox(
                padding: const EdgeInsets.symmetric(
                  horizontal: RaftSpace.x3,
                  vertical: RaftSpace.x2,
                ),
                decoration: BoxDecoration(
                  color: raftChromeBlend(t.ui.fillMuted, t.ui.layerCard),
                  borderRadius: BorderRadius.circular(
                    t.size('radius.control', fallback: 10),
                  ),
                ),
                child: RaftCssText(
                  label,
                  style: t.scale(
                    RaftTypeScale.callout,
                    weight: FontWeight.w600,
                    color: t.ui.foreground,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _disconnectConfirmation(BuildContext context, RaftTokens t) =>
      RaftSnappedDecoratedBox(
        key: const ValueKey('slack-bridge-disconnect-confirmation'),
        padding: const EdgeInsets.all(12),
        decoration: _surfaceDecoration(t, t.colors['danger-soft']),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            RaftCssText(
              raftText(
                context,
                "Disconnecting revokes this Raft Server's Slack credential, all channel mappings, outbound authorizations, and identity links. It does not uninstall the app in Slack; reconnecting requires a new authorization.",
              ),
              style: _text(t, weight: FontWeight.w600),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                RaftSettingsRecipeButton(
                  label: 'Stay Connected',
                  variant: RaftButtonRecipeVariant.default_,
                  size: RaftButtonRecipeSize.sm,
                  onPressed: busy ? null : onDisconnectCancel,
                ),
                RaftSettingsRecipeButton(
                  key: const ValueKey('slack-bridge-disconnect-confirm'),
                  label: 'Disconnect Slack workspace',
                  variant: RaftButtonRecipeVariant.danger,
                  size: RaftButtonRecipeSize.sm,
                  onPressed: busy ? null : onDisconnectConfirm,
                ),
              ],
            ),
          ],
        ),
      );
}
