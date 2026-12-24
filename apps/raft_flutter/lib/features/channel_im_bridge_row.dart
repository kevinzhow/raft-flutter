// Web v1.71.2 channel settings' one "IM bridge" row (features/settings/im-bridges/
// ChannelImBridgeRow.tsx + channelImBridgeRowShown.ts): whatever IM the channel
// is linked to — the provider and the IM side on its second line; when the link
// isn't syncing, a badge, the reason and its next step; Connect or Change at its
// end (owners and admins). A member sees the row only when the channel is
// linked, with no buttons and "· An owner or admin can fix it". With no IM
// connected on the server, only an owner or admin sees it, pointing to
// Settings › IM bridges.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/im_bridge_copy.dart';
import '../data/im_bridge_link_display.dart';
import '../data/feature_flag_client_facts.dart';
import '../data/im_bridge_surface_gate.dart';
import '../data/im_bridges.dart';
import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import 'management_support.dart' show cachedServerFlag;
import 'im_bridge_link_changes.dart';
import 'im_bridge_link_dialog.dart';

/// What a channel's providers offer it: one to link now (or to fix first), or
/// only IMs still to connect in Settings.
({
  bool offerable,
  List<ImBridgeChannelProvider> connectable,
  bool noneConnected,
})
channelImBridgeOffer(List<ImBridgeChannelProvider> providers) {
  final offerable = providers.any(
    (p) =>
        p.usable ||
        p.unusableReason == 'needs_attention' ||
        p.unusableReason == 'unavailable',
  );
  // The server has an IM on, but none connected yet. A provider whose flag is
  // off (`disabled`) is never named.
  final connectable = [
    for (final p in providers)
      if (p.unusableReason == 'not_connected' ||
          p.unusableReason == 'setting_up')
        p,
  ];
  return (
    offerable: offerable,
    connectable: connectable,
    noneConnected: !offerable && connectable.isNotEmpty,
  );
}

/// Whether the row draws anything for this read, so channel settings counts
/// it as a row only then: a linked channel for everyone; for an owner or
/// admin, a channel an IM can be offered for, a pointer to Settings, or a read
/// that failed. Nothing while it loads, and nothing for a member when the
/// channel isn't linked.
bool channelImBridgeRowShown({
  required bool loading,
  required bool failed,
  required ImBridgeChannelState? channel,
  required bool canManageHint,
}) {
  if (loading) return false;
  if (failed) return canManageHint;
  if (channel == null) return false;
  if (channel.link != null) return true;
  if (!channel.canManage) return false;
  final offer = channelImBridgeOffer(channel.providers);
  return offer.offerable || offer.noneConnected;
}

class ChannelImBridgeRow extends StatefulWidget {
  const ChannelImBridgeRow({
    super.key,
    required this.controller,
    required this.channelId,
    required this.channelLabel,
    required this.canManageHint,
    this.disabled = false,
    this.onCloseParent,
  });

  final WorkspaceController controller;
  final String channelId;

  /// "#design".
  final String channelLabel;

  /// The channel's own authority says this viewer manages it: a failed read is
  /// said to them, not to members.
  final bool canManageHint;
  final bool disabled;

  /// Closes the channel settings surface when leaving for Settings.
  final VoidCallback? onCloseParent;

  @override
  State<ChannelImBridgeRow> createState() => _ChannelImBridgeRowState();
}

class _ChannelImBridgeRowState extends State<ChannelImBridgeRow> {
  WorkspaceController get w => widget.controller;

  ImBridgesSurfaceGate? _gate;
  ImBridgeChannelState? _channel;
  bool _loading = true, _failed = false, _stale = false;
  bool _dialogOpen = false;
  int _read = 0;
  late final ImBridgeLinkChanges _changes = ImBridgeLinkChanges(
    ImBridgesApi(w.client),
  );

  @override
  void initState() {
    super.initState();
    _changes.addListener(_changed);
    unawaited(_start());
  }

  @override
  void dispose() {
    _changes.removeListener(_changed);
    _changes.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    // The workspace shell already evaluates these flags for the server and
    // remembers them (Web useServerFeatureFlag's store); an unresolved flag
    // fails closed, as the Web store does while loading.
    final slack = cachedServerFlag(w, RaftFeatureFlags.slackBridge);
    final feishu = cachedServerFlag(w, RaftFeatureFlags.feishuBridge);
    final gate = imBridgesSurfaceGate(
      slack: (resolved: slack != null, enabled: slack == true),
      feishu: feishuBridgeGate((
        resolved: feishu != null,
        enabled: feishu == true,
      ), w.server?.string('role')),
    );
    if (!mounted) return;
    setState(() => _gate = gate);
    if (!gate.enabled) return;
    await _reload();
  }

  /// Reads the channel's IM bridge; returns false when the read failed.
  Future<bool> _reload() async {
    final mine = ++_read;
    try {
      final next = await ImBridgesApi(w.client).channelState(widget.channelId);
      if (!mounted || mine != _read) return false;
      setState(() {
        _channel = next;
        _loading = false;
        _failed = false;
        _stale = false;
      });
      return true;
    } catch (_) {
      if (!mounted || mine != _read) return false;
      setState(() {
        _loading = false;
        _failed = _channel == null;
        _stale = _channel != null;
      });
      return false;
    }
  }

  void _openConnection(String provider, {String? section}) {
    widget.onCloseParent?.call();
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: RaftRoute.settings,
        settingsPath: ['im-bridges', provider],
      ),
    );
    // perf-allow: navigation to Settings repaints the workspace shell's location.
    w.notifyListeners();
  }

  void _openSettings() {
    widget.onCloseParent?.call();
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: RaftRoute.settings,
        settingsPath: const ['im-bridges'],
      ),
    );
    // perf-allow: navigation to Settings repaints the workspace shell's location.
    w.notifyListeners();
  }

  @override
  Widget build(BuildContext context) {
    final gate = _gate;
    if (gate == null || !gate.enabled) return const SizedBox.shrink();
    if (w.server?.string('role') == 'guest') return const SizedBox.shrink();
    final channel = _channel;
    if (!channelImBridgeRowShown(
      loading: _loading,
      failed: _failed,
      channel: channel,
      canManageHint: widget.canManageHint,
    )) {
      return const SizedBox.shrink();
    }
    final t = RaftTokens.of(context);
    if (_failed || channel == null) {
      return RaftListRow(
        key: const ValueKey('channel-settings-im-bridge'),
        variant: RaftListRowVariant.plain,
        interactive: false,
        children: [
          Expanded(
            child: RaftListRowBody(
              children: [
                RaftListRowTitle(raftText(context, 'IM bridge')),
                RaftListRowDescription(
                  raftText(context, "Couldn't load this channel's IM bridge."),
                  wrap: true,
                ),
              ],
            ),
          ),
          RaftButton(
            key: const ValueKey('channel-settings-im-bridge-read-again'),
            label: raftText(context, 'Try again'),
            uiVariant: RaftButtonVariant.outline,
            uiSize: RaftButtonSize.md,
            onPressed: () => unawaited(_reload()),
          ),
        ],
      );
    }
    final link = channel.link;
    final providers = channel.providers;
    final offer = channelImBridgeOffer(providers);
    final canManage = channel.canManage;
    final linkProvider = link == null
        ? null
        : providers.where((p) => p.id == link.provider).firstOrNull;
    final pausable = linkProvider?.capabilities.pausable == true;
    final waitingAnswer = _changes.waiting[widget.channelId];
    final shownLink = link == null
        ? null
        : withImBridgeWaitingAnswer(link, waitingAnswer);
    final display = shownLink == null
        ? null
        : imBridgeLinkDisplay(shownLink, pausable: pausable);
    final step = display?.action;
    final rowStep =
        step != null &&
            step != ImBridgeLinkAction.change &&
            step != ImBridgeLinkAction.disconnect
        ? step
        : null;
    final notice = _changes.notice;
    final busy =
        widget.disabled ||
        _stale ||
        _changes.busy.contains(widget.channelId) ||
        _changes.busy.isNotEmpty;

    void openDialog() => setState(() => _dialogOpen = true);

    if (shownLink == null) {
      return RaftListRow(
        key: const ValueKey('channel-settings-im-bridge'),
        variant: RaftListRowVariant.plain,
        interactive: false,
        children: [
          Expanded(
            child: RaftListRowBody(
              children: [
                RaftListRowTitle(
                  raftText(context, 'IM bridge'),
                  localize: true,
                ),
                RaftListRowDescription(
                  offer.noneConnected
                      ? raftFormat(
                          context,
                          'Connect {providers} in Settings › IM bridges first.',
                          {
                            'providers': imBridgeProvidersSelect(context, [
                              for (final p in offer.connectable) p.id,
                            ]),
                          },
                        )
                      : raftText(context, 'Not connected'),
                  wrap: true,
                ),
              ],
            ),
          ),
          RaftButton(
            key: const ValueKey('channel-settings-im-bridge-open'),
            label: raftText(
              context,
              offer.noneConnected ? 'Open settings' : 'Connect',
            ),
            uiVariant: RaftButtonVariant.outline,
            uiSize: RaftButtonSize.md,
            onPressed: widget.disabled
                ? null
                : offer.noneConnected
                ? _openSettings
                : openDialog,
          ),
          if (_dialogOpen)
            ImBridgeLinkDialog(
              controller: w,
              channelId: widget.channelId,
              channelLabel: widget.channelLabel,
              onClose: () => setState(() => _dialogOpen = false),
              onChanged: (answer) {
                if (answer != null) {
                  _changes.remember(widget.channelId, answer);
                }
                unawaited(_reload());
              },
              onOpenConnection: (provider, {section}) =>
                  _openConnection(provider, section: section),
            ),
        ],
      );
    }

    final values = imBridgeReasonValues(
      context,
      shownLink.provider,
      shownLink.remoteName,
    );
    final reason = display?.reason == null
        ? null
        : raftFormat(context, display!.reason!, values);
    final suffix = !canManage && (display?.needsManager ?? false)
        ? raftText(context, 'An owner or admin can fix it')
        : null;
    final reasonLine = imBridgeReasonLine(reason, suffix);
    final badge = display?.badge;

    return RaftListRow(
      key: const ValueKey('channel-settings-im-bridge'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        Expanded(
          child: RaftListRowBody(
            children: [
              RaftListRowTitle(raftText(context, 'IM bridge')),
              RaftListRowSubtitle(
                imBridgeRemoteLabel(
                  context,
                  shownLink.provider,
                  shownLink.remoteName,
                ),
              ),
              if (badge != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: RaftSpace.x1),
                  child: RaftBadge(
                    label: raftText(context, badge.label),
                    variant: badge.variant == 'muted'
                        ? RaftBadgeRecipeVariant.muted
                        : RaftBadgeRecipeVariant.warning,
                  ),
                ),
                if (canManage && rowStep != null)
                  Padding(
                    padding: const EdgeInsets.only(top: RaftSpace.x1),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: RaftButton(
                        key: ValueKey(
                          'channel-settings-im-bridge-step-${rowStep.name}',
                        ),
                        label: raftFormat(
                          context,
                          imBridgeLinkActionLabels[rowStep] ?? rowStep.name,
                          values,
                        ),
                        uiVariant: RaftButtonVariant.outline,
                        uiSize: RaftButtonSize.sm,
                        onPressed: busy
                            ? null
                            : () {
                                if (rowStep ==
                                    ImBridgeLinkAction.openConnection) {
                                  _openConnection(shownLink.provider);
                                } else {
                                  unawaited(
                                    _changes.run(
                                      switch (rowStep) {
                                        ImBridgeLinkAction.enable =>
                                          ImBridgeLinkChange.enable,
                                        ImBridgeLinkAction.retry =>
                                          ImBridgeLinkChange.retry,
                                        ImBridgeLinkAction.resume =>
                                          ImBridgeLinkChange.resume,
                                        _ => ImBridgeLinkChange.retry,
                                      },
                                      shownLink,
                                      onSettled: _reload,
                                    ),
                                  );
                                }
                              },
                      ),
                    ),
                  ),
                if (reasonLine != null)
                  Padding(
                    padding: const EdgeInsets.only(top: RaftSpace.x1),
                    child: Text(
                      reasonLine,
                      style: t.scale(RaftTypeScale.footnote, color: t.muted),
                    ),
                  ),
              ],
              if (_stale) ...[
                Padding(
                  padding: const EdgeInsets.only(top: RaftSpace.x2),
                  child: Wrap(
                    spacing: RaftSpace.x2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        imBridgeNoticeText(
                          context,
                          notice is ImBridgeLinkUnreadNotice && !notice.changed
                              ? notice
                              : const ImBridgeLinkUnreadNotice(changed: false),
                        ),
                        key: const ValueKey(
                          'channel-settings-im-bridge-notice-unread',
                        ),
                        style: t.scale(
                          RaftTypeScale.footnote,
                          color: t.colors['warning-strong'] ?? t.strong,
                        ),
                      ),
                      RaftButton(
                        label: raftText(context, 'Try again'),
                        uiVariant: RaftButtonVariant.outline,
                        uiSize: RaftButtonSize.sm,
                        onPressed: () => unawaited(_reload()),
                      ),
                    ],
                  ),
                ),
              ] else if (notice != null &&
                  notice is! ImBridgeLinkUnreadNotice) ...[
                Padding(
                  padding: const EdgeInsets.only(top: RaftSpace.x2),
                  child: Text(
                    imBridgeNoticeText(context, notice),
                    key: const ValueKey('channel-settings-im-bridge-notice'),
                    style: t.scale(
                      RaftTypeScale.footnote,
                      color: t.colors['warning-strong'] ?? t.strong,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (canManage)
          RaftButton(
            key: const ValueKey('channel-settings-im-bridge-open'),
            label: raftText(context, 'Change'),
            uiVariant: RaftButtonVariant.outline,
            uiSize: RaftButtonSize.md,
            onPressed: widget.disabled ? null : openDialog,
          ),
        if (_dialogOpen)
          ImBridgeLinkDialog(
            controller: w,
            channelId: widget.channelId,
            channelLabel: widget.channelLabel,
            onClose: () => setState(() => _dialogOpen = false),
            onChanged: (answer) {
              if (answer != null) {
                _changes.remember(widget.channelId, answer);
              }
              unawaited(_reload());
            },
            onOpenConnection: (provider, {section}) =>
                _openConnection(provider, section: section),
          ),
      ],
    );
  }
}
