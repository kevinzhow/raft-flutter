// Web v1.71.2 Settings › IM bridges (components/settings/IMBridgesSettingsSection.tsx,
// features/settings/im-bridges/ImBridgesOverviewPage.tsx): the server's IM
// connections from one GET /im-bridges, shown when Slack's or Feishu's flag is
// on for this server; the provider's connection page is the settings sub-page
// `/settings/im-bridges/<provider>` (Web ImBridgeConnectionPage).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/im_bridge_providers.dart';
import '../data/im_bridge_surface_gate.dart';
import '../data/im_bridge_copy.dart';
import '../data/im_bridge_link_display.dart';
import '../data/im_bridges.dart';
import '../data/workspace_controller.dart';
import 'icu_message.dart';
import 'im_bridge_link_changes.dart';
import 'im_bridge_link_dialog.dart';
import 'im_bridge_link_row.dart';
import 'feishu_bridge_card.dart';
import 'im_bridges_view.dart';
import 'management_support.dart' show managementLaunch;
import 'slack_bridge_contract.dart';
import 'settings_sub_pages.dart';

String _providerName(String id) => imBridgeProviderDefinition(id)?.name ?? id;

/// The IM bridges tab when the feature is on: the overview, or nothing while
/// its flags are unresolved (Web `gatedTabPending` shows the tab waiting; the
/// shell shows nothing when every provider is off).
class ImBridgesSettingsSection extends StatefulWidget {
  const ImBridgesSettingsSection({super.key, required this.controller});

  final WorkspaceController controller;

  @override
  State<ImBridgesSettingsSection> createState() =>
      _ImBridgesSettingsSectionState();
}

class _ImBridgesSettingsSectionState extends State<ImBridgesSettingsSection> {
  WorkspaceController get w => widget.controller;

  late final ImBridgeLinkChanges _changes = ImBridgeLinkChanges(
    ImBridgesApi(w.client),
  );

  ImBridgesSurfaceGate? _gate;
  ImBridgesOverview? _overview;
  List<ImBridgeLink> _links = const [];
  bool _failed = false, _stale = false;
  int _read = 0, _attempt = 0;

  @override
  void initState() {
    super.initState();
    _changes.addListener(_changesChanged);
    unawaited(_readGate());
  }

  @override
  void dispose() {
    _changes.removeListener(_changesChanged);
    _changes.dispose();
    super.dispose();
  }

  void _changesChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _readGate() async {
    final attempt = ++_attempt;
    final serverId = w.server?.id, role = w.server?.string('role');
    try {
      final gate = await evaluateImBridgesSurfaceGate(
        w.client,
        serverId: serverId,
        role: role,
      );
      if (!mounted || attempt != _attempt) return;
      setState(() => _gate = gate);
      if (gate.enabled) await _reload();
    } catch (_) {
      if (mounted && attempt == _attempt) {
        setState(
          () => _gate = (resolved: true, enabled: false, providers: const []),
        );
      }
    }
  }

  /// Reads the overview; a refresh keeps what is shown until the answer comes,
  /// and a failed refresh keeps the last good read marked stale.
  Future<bool> _reload() async {
    final mine = ++_read;
    try {
      final next = await ImBridgesApi(w.client).overview();
      if (!mounted || mine != _read) return false;
      final names = {for (final c in w.channels) c.id: c.name};
      final sorted = [...next.links]
        ..sort(
          (a, b) => (names[a.raftChannelId] ?? '').compareTo(
            names[b.raftChannelId] ?? '',
          ),
        );
      setState(() {
        _overview = next;
        _links = sorted;
        _failed = false;
        _stale = false;
      });
      return true;
    } catch (_) {
      if (!mounted || mine != _read) return false;
      setState(() {
        _failed = _overview == null;
        _stale = _overview != null;
      });
      return false;
    }
  }

  /// Slack's Connect from the overview: connect, then leave for its OAuth
  /// (Web `connectSlack`); an install already past authorization opens its
  /// connection page.
  Future<bool> _connectSlack() async {
    final serverId = w.server?.id;
    try {
      final next = SlackBridgeProjection.parse(
        await w.client.post('/slack-bridge/provisioning/connect'),
      );
      if (next.stage == 'oauth') {
        final authority = next.oauthAuthority;
        if (authority != null) {
          final url = SlackBridgeProjection.oauthUrl(
            await w.client.post('/slack-bridge/oauth/start', data: authority),
          );
          await managementLaunch(url);
        }
      } else if (mounted && w.server?.id == serverId) {
        if (context.mounted) {
          openSettingsSubPage(context, 'im-bridges/slack');
        }
      }
      if (mounted) unawaited(_reload());
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Connect an IM (Web `ImBridgeProviderChooser`): one row per provider
  /// this person can manage, a provider already connected can't be chosen
  /// again. Continue runs Slack's connect or opens the provider's page.
  Future<void> _openChooser(List<ImBridgeProviderEntry> providers) async {
    await showRaftDialog<void>(
      context: context,
      builder: (dialogContext) => _ProviderChooserDialog(
        providers: providers,
        onClose: () => Navigator.of(dialogContext).pop(),
        onContinue: (provider) async {
          if (provider == 'slack') return _connectSlack();
          Navigator.of(dialogContext).pop();
          if (mounted) _openConnection(provider);
          return true;
        },
      ),
    );
  }

  /// "#design", as every channel is named on screen; null when this
  /// workspace doesn't know the channel.
  String? _channelLabel(String? channelId) {
    if (channelId == null) return null;
    final channel = w.channels.where((c) => c.id == channelId).firstOrNull;
    return channel == null ? null : '#${channel.name}';
  }

  /// Leaves for the provider's connection page; a provider whose page is not
  /// ported yet has none.
  void _openConnection(String provider, {String? section}) {
    final page = imBridgeConnectionSubPage(provider, section: section);
    if (page == null) return;
    openSettingsSubPage(context, page);
  }

  Future<void> _refreshAfterLink() async {
    await _reload();
  }

  /// The channel IM bridge dialog (Web `linking`): one channel's dialog, or
  /// "Connect a channel" with the channel picker above it. Picking another
  /// channel in the picker swaps in that channel's dialog.
  Future<void> _openLinkDialog({
    required String? channelId,
    required bool choosable,
  }) async {
    final linkedChannelIds = {
      for (final link in _overview?.links ?? const <ImBridgeLink>[])
        link.raftChannelId,
    };
    final channels = [...w.channels]
      ..sort((a, b) => '#${a.name}'.compareTo('#${b.name}'));
    await showRaftDialog<void>(
      context: context,
      builder: (dialogContext) {
        var chosen = channelId;
        return StatefulBuilder(
          builder: (context, setLocal) {
            final label =
                _channelLabel(chosen) ??
                raftText(
                  context,
                  chosen == null ? 'a channel' : "A channel you can't see",
                );
            return ImBridgeLinkDialog(
              key: ValueKey('im-bridge-dialog-${chosen ?? 'none'}'),
              controller: w,
              channelId: chosen,
              channelLabel: label,
              channelField: choosable
                  ? _ImBridgeChannelField(
                      channels: channels,
                      linkedChannelIds: linkedChannelIds,
                      value: chosen,
                      onChanged: (id) => setLocal(() => chosen = id),
                    )
                  : null,
              onClose: () => Navigator.of(dialogContext).pop(),
              onChanged: (answer) {
                if (answer != null) {
                  _changes.remember(
                    answer.link?.raftChannelId ?? chosen ?? '',
                    answer,
                  );
                }
                unawaited(_refreshAfterLink());
              },
              onOpenConnection: (provider, {section}) {
                Navigator.of(dialogContext).pop();
                _openConnection(provider, section: section);
              },
            );
          },
        );
      },
    );
  }

  Future<void> _askDisconnect(ImBridgeLink link) async {
    final channel =
        _channelLabel(link.raftChannelId) ??
        raftText(context, "A channel you can't see");
    final remote = imBridgeConversationLabel(
      link.provider,
      link.remoteName,
      raftText(context, 'the channel'),
    );
    await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: raftFormat(context, 'Disconnect {channel} from {remote}?', {
          'channel': channel,
          'remote': remote,
        }),
        message: raftText(
          context,
          'The two stop syncing; messages already synced stay.',
        ),
        confirmLabel: raftText(context, 'Disconnect'),
        loadingLabel: raftText(context, 'Disconnecting…'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        confirmKey: const ValueKey('im-bridge-disconnect-confirm'),
        onConfirm: () async {
          await _changes.run(
            ImBridgeLinkChange.disconnect,
            link,
            onSettled: _reload,
          );
        },
      ),
    );
  }

  void _onLinkIntent(ImBridgeLinkRowIntent intent, ImBridgeLink link) {
    switch (intent) {
      case ImBridgeLinkRowIntent.openChannel:
        final channel = w.channels
            .where((c) => c.id == link.raftChannelId)
            .firstOrNull;
        if (channel != null) unawaited(w.selectChannel(channel));
      case ImBridgeLinkRowIntent.openConnection:
        _openConnection(link.provider);
      case ImBridgeLinkRowIntent.disconnect:
        unawaited(_askDisconnect(link));
      case ImBridgeLinkRowIntent.change:
        unawaited(
          _openLinkDialog(channelId: link.raftChannelId, choosable: false),
        );
      case ImBridgeLinkRowIntent.pause:
        unawaited(
          _changes.run(ImBridgeLinkChange.pause, link, onSettled: _reload),
        );
      case ImBridgeLinkRowIntent.enable:
        unawaited(
          _changes.run(ImBridgeLinkChange.enable, link, onSettled: _reload),
        );
      case ImBridgeLinkRowIntent.retry:
        unawaited(
          _changes.run(ImBridgeLinkChange.retry, link, onSettled: _reload),
        );
      case ImBridgeLinkRowIntent.resume:
        unawaited(
          _changes.run(ImBridgeLinkChange.resume, link, onSettled: _reload),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gate = _gate;
    if (gate == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: RaftSpace.x6),
        child: Center(child: RaftSpinner()),
      );
    }
    if (!gate.enabled) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final overview = _overview;
    if (_failed && overview == null) {
      return RaftBanner(
        key: const ValueKey('im-bridges-overview-failed'),
        status: RaftBannerRecipeStatus.warning,
        size: RaftBannerRecipeSize.lg,
        glyph: RaftGlyph.alertTriangle,
        description: raftText(context, "Couldn't load IM bridges."),
        actions: [
          RaftButton(
            onPressed: () => unawaited(_reload()),
            label: raftText(context, 'Try again'),
          ),
        ],
      );
    }
    final providers = [
      for (final p in overview?.providers ?? const <ImBridgeProviderEntry>[])
        if (p.enabled) p,
    ];
    final byId = {for (final p in providers) p.id: p};
    final canManage = providers.any((p) => p.canManage);
    final connected = [
      for (final p in providers)
        if (p.connection != null || p.error != null) p,
    ];
    final channelNames = {for (final c in w.channels) c.id: c.name};
    final links = [
      for (final (i, link) in _links.indexed)
        if (byId[link.provider] case final provider?)
          (i: i, link: link, provider: provider),
    ];
    final canConnectChannel = providers.any(
      (p) =>
          p.canManage &&
          p.connection != null &&
          p.connection!.state != 'setting_up',
    );
    final canChooseMore =
        canManage &&
        providers.any(
          (p) => p.canManage && p.connection == null && p.error == null,
        );
    final notice = _changes.notice;
    if (overview != null && !canManage && connected.isEmpty) {
      return RaftEmptyState(
        key: const ValueKey('im-bridges-member-empty'),
        glyph: RaftGlyph.arrowLeftRight,
        title: raftText(context, 'No IMs connected yet'),
        detail: raftFormat(
          context,
          'A server owner or admin can connect {providers}.',
          {
            'providers': [for (final id in gate.providers) _providerName(id)]
                .join(' or '),
          },
        ),
      );
    }
    return Column(
      key: const ValueKey('im-bridges-overview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x6,
      children: [
        if (notice != null && notice is! ImBridgeLinkUnreadNotice)
          RaftBanner(
            key: ValueKey(
              'im-bridges-notice-${notice is ImBridgeLinkChangedNotice ? 'changed' : 'failed'}',
            ),
            status: notice is ImBridgeLinkChangedNotice
                ? RaftBannerRecipeStatus.info
                : RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.alertTriangle,
            description: imBridgeNoticeText(context, notice),
            onClose: _changes.dismiss,
            closeLabel: raftText(context, 'Close'),
          ),
        if (_stale)
          RaftBanner(
            key: const ValueKey('im-bridges-notice-unread'),
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.alertTriangle,
            description: imBridgeNoticeText(
              context,
              notice is ImBridgeLinkUnreadNotice
                  ? notice
                  : const ImBridgeLinkUnreadNotice(changed: false),
            ),
            actions: [
              RaftButton(
                onPressed: () => unawaited(_reload()),
                label: raftText(context, 'Try again'),
              ),
            ],
          ),
        if (!canManage)
          Text(
            raftText(context, 'Only a server owner or admin can change these.'),
            key: const ValueKey('im-bridges-read-only'),
            style: t.scale(RaftTypeScale.footnote, color: t.muted),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x3,
          children: [
            RaftSettingsSectionHeader(
              label: raftText(context, 'Connections'),
              glyph: RaftGlyph.arrowLeftRight,
              bottom: 0,
              action: canChooseMore && connected.isNotEmpty
                  ? RaftTextLink(
                      key: const ValueKey('im-bridges-connect-im'),
                      label: raftText(context, 'Connect an IM'),
                      variant: RaftTextLinkVariant.strong,
                      onPressed: () => unawaited(_openChooser(providers)),
                    )
                  : null,
            ),
            if (overview == null)
              const RaftSkeleton(height: 48)
            else
              RaftListRowGroup(
                key: const ValueKey('im-bridges-connections'),
                children: [
                  if (connected.isNotEmpty)
                    for (final provider in connected)
                      _ConnectionRow(
                        key: ValueKey('im-bridges-connection-${provider.id}'),
                        provider: provider,
                        onRetry: () => unawaited(_reload()),
                        onOpen: imBridgeConnectionSubPage(provider.id) == null
                            ? null
                            : () {
                                final page = imBridgeConnectionSubPage(
                                  provider.id,
                                );
                                if (page != null) {
                                  openSettingsSubPage(context, page);
                                }
                              },
                      )
                  else
                    for (final definition in imBridgeProviderDefinitions)
                      if (byId[definition.id]?.canManage == true)
                        _ConnectableRow(
                          key: ValueKey(
                            'im-bridges-connectable-${definition.id}',
                          ),
                          definition: definition,
                          onConnect: definition.id == 'slack'
                              ? _connectSlack
                              : () async {
                                  _openConnection(definition.id);
                                  return true;
                                },
                        ),
                ],
              ),
          ],
        ),
        if (links.isNotEmpty || canConnectChannel)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              RaftSettingsSectionHeader(
                label: raftText(context, 'Connected channels'),
                glyph: RaftGlyph.messageSquare,
                bottom: 0,
                action: canConnectChannel
                    ? RaftTextLink(
                        key: const ValueKey('im-bridges-connect-channel'),
                        label: raftText(context, 'Connect a channel'),
                        variant: RaftTextLinkVariant.strong,
                        onPressed: () => unawaited(
                          _openLinkDialog(channelId: null, choosable: true),
                        ),
                      )
                    : null,
              ),
              if (links.isEmpty)
                Text(
                  raftText(context, 'No channels are connected yet.'),
                  key: const ValueKey('im-bridges-links-empty'),
                  style: t.scale(RaftTypeScale.footnote, color: t.muted),
                )
              else
                RaftListRowGroup(
                  key: const ValueKey('im-bridges-links'),
                  children: [
                    for (final row in links)
                      ImBridgeLinkRow(
                        key: ValueKey('im-bridge-link-${row.link.bindingId}'),
                        link: withImBridgeWaitingAnswer(
                          row.link,
                          _changes.waiting[row.link.raftChannelId],
                        ),
                        channelLabel:
                            channelNames[row.link.raftChannelId] == null
                            ? null
                            : '#${channelNames[row.link.raftChannelId]}',
                        pausable: row.provider.capabilities.pausable,
                        canManage: row.provider.canManage,
                        busy:
                            _stale ||
                            _changes.busy.contains(row.link.raftChannelId),
                        canChange: true,
                        onIntent: _onLinkIntent,
                        topRule: row.i > 0,
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

class _ConnectionRow extends StatelessWidget {
  const _ConnectionRow({
    super.key,
    required this.provider,
    required this.onRetry,
    required this.onOpen,
  });

  final ImBridgeProviderEntry provider;
  final VoidCallback onRetry;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final name = _providerName(provider.id);
    final connection = provider.connection;
    if (provider.error != null || connection == null) {
      return RaftListRow(
        variant: RaftListRowVariant.plain,
        interactive: false,
        children: [
          const RaftIconTile(glyph: RaftGlyph.arrowLeftRight),
          Expanded(
            child: RaftListRowBody(
              children: [
                RaftListRowTitle(name),
                RaftListRowDescription(
                  raftFormat(
                    context,
                    "Can't read {provider}'s status, so its channels aren't listed below for now",
                    {'provider': name},
                  ),
                  wrap: true,
                ),
              ],
            ),
          ),
          RaftButton(
            uiVariant: RaftButtonVariant.outline,
            uiSize: RaftButtonSize.sm,
            onPressed: onRetry,
            label: raftText(context, 'Try again'),
          ),
        ],
      );
    }
    final badge = switch (connection.state) {
      'setting_up' => raftText(context, 'Setup not finished'),
      'needs_attention' => raftText(context, 'Needs attention'),
      _ => null,
    };
    final problem = connection.state == 'connected'
        ? null
        : _connectionProblem(context, provider.id, connection.healthReason);
    final subtitle = [
      name,
      icuText(context, '{count, plural, one {# channel} other {# channels}}', {
        'count': connection.linkCount,
      }),
    ].join(' · ');
    final content = [
      const RaftIconTile(glyph: RaftGlyph.arrowLeftRight),
      Expanded(
        child: RaftListRowBody(
          children: [
            RaftListRowTitle(connection.accountName ?? name),
            RaftListRowSubtitle(subtitle),
            if (badge != null || problem != null)
              Padding(
                padding: const EdgeInsets.only(top: RaftSpace.x1),
                child: Wrap(
                  spacing: RaftSpace.x2,
                  runSpacing: RaftSpace.x1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (badge != null)
                      RaftBadge(
                        label: badge,
                        variant: RaftBadgeRecipeVariant.warning,
                      ),
                    if (problem != null)
                      Text(
                        problem,
                        style: t.scale(RaftTypeScale.footnote, color: t.muted),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (onOpen != null) const RaftListRowChevron(),
    ];
    return RaftListRow(
      interactive: onOpen != null,
      onPressed: onOpen,
      semanticLabel: connection.accountName ?? name,
      children: content,
    );
  }

  static String? _connectionProblem(
    BuildContext context,
    String provider,
    String reason,
  ) => switch ((provider, reason)) {
    ('feishu', 'reauth_required') => raftText(
      context,
      'Feishu no longer accepts the App Secret',
    ),
    ('feishu', 'permission_missing') => raftText(
      context,
      'Feishu app is missing a permission',
    ),
    ('feishu', 'binding_quarantined') => raftText(
      context,
      'Sync is blocked in a channel',
    ),
    ('feishu', 'callback_unverified') => raftText(
      context,
      'Next: add the callback URL',
    ),
    ('slack', 'install_missing') => raftText(
      context,
      'No Slack install exists for this server.',
    ),
    ('slack', 'oauth_pending') => raftText(
      context,
      'Slack authorization has not completed.',
    ),
    ('slack', 'reauth_required') => raftText(
      context,
      'The install needs a new Slack authorization.',
    ),
    ('slack', 'install_disconnected') => raftText(
      context,
      'The Slack install is disconnected.',
    ),
    ('slack', 'credential_missing') => raftText(
      context,
      'No active bridge credential is available.',
    ),
    ('slack', 'binding_required') => raftText(
      context,
      'Pair at least one channel.',
    ),
    ('slack', 'audience_mismatch') => raftText(
      context,
      "A paired Slack channel can't sync. Check that the channel still exists and the Raft app is still in it.",
    ),
    ('slack', 'scope_mismatch') => raftText(
      context,
      'Raft needs new Slack permissions.',
    ),
    ('slack', 'connection_failed') => raftText(
      context,
      "The connection check didn't pass.",
    ),
    _ => null,
  };
}

class _ConnectableRow extends StatefulWidget {
  const _ConnectableRow({
    super.key,
    required this.definition,
    required this.onConnect,
  });

  final ImBridgeProviderDefinition definition;
  final Future<bool> Function() onConnect;

  @override
  State<_ConnectableRow> createState() => _ConnectableRowState();
}

class _ConnectableRowState extends State<_ConnectableRow> {
  bool _busy = false, _failed = false;

  Future<void> _connect() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final started = await widget.onConnect();
    if (mounted) {
      setState(() {
        _busy = false;
        _failed = !started;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.definition;
    return RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        const RaftIconTile(glyph: RaftGlyph.arrowLeftRight),
        Expanded(
          child: RaftListRowBody(
            children: [
              RaftListRowTitle(raftText(context, d.name)),
              RaftListRowSubtitle(
                raftFormat(context, '{how}, {duration}', {
                  'how': raftText(context, d.howToConnect),
                  'duration': raftText(context, d.duration),
                }),
              ),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.only(top: RaftSpace.x1),
                  child: RaftListRowDescription(
                    raftText(
                      context,
                      "Couldn't start connecting. Try again in a moment.",
                    ),
                    wrap: true,
                  ),
                ),
            ],
          ),
        ),
        RaftButton(
          uiVariant: RaftButtonVariant.outline,
          uiSize: RaftButtonSize.md,
          loading: _busy,
          onPressed: _busy ? null : _connect,
          label: raftText(context, _failed ? 'Try again' : 'Connect'),
        ),
      ],
    );
  }
}

/// Settings' "Connect a channel" (Web `ImBridgeChannelField`): the Raft
/// channel above the channel's own IM bridge dialog. Only this server's
/// regular channels that are not archived and not linked yet; the server
/// checks again on save.
class _ImBridgeChannelField extends StatelessWidget {
  const _ImBridgeChannelField({
    required this.channels,
    required this.linkedChannelIds,
    required this.value,
    required this.onChanged,
  });

  final List<RaftChannel> channels;
  final Set<String> linkedChannelIds;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final channel in channels)
        if ((channel.type == 'channel' || channel.type == 'private') &&
            !channel.archived &&
            !linkedChannelIds.contains(channel.id))
          (value: channel.id, label: '#${channel.name}'),
    ];
    return RaftField(
      label: 'Raft channel',
      child: RaftSelectField<String>(
        key: const ValueKey('im-bridge-dialog-raft-channel'),
        value: value,
        placeholder: raftText(context, 'Choose a channel'),
        items: [
          for (final item in items)
            RaftSelectItem(value: item.value, label: item.label),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }
}

/// A provider's connection page (Web `ImBridgeConnectionPage`): the provider
/// head, then its own connection section (for Slack today, the existing setup
/// wizard). A provider whose flag is off shows the overview instead.
class ImBridgesConnectionPage extends StatefulWidget {
  const ImBridgesConnectionPage({
    super.key,
    required this.controller,
    required this.provider,
  });

  final WorkspaceController controller;
  final String provider;

  @override
  State<ImBridgesConnectionPage> createState() =>
      _ImBridgesConnectionPageState();
}

class _ImBridgesConnectionPageState extends State<ImBridgesConnectionPage> {
  ImBridgesSurfaceGate? _gate;
  ImBridgesOverview? _overview;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_readGate());
  }

  Future<void> _readGate() async {
    final attempt = ++_attempt;
    final w = widget.controller;
    try {
      final gate = await evaluateImBridgesSurfaceGate(
        w.client,
        serverId: w.server?.id,
        role: w.server?.string('role'),
      );
      if (mounted && attempt == _attempt) setState(() => _gate = gate);
      if (!gate.enabled) return;
      final overview = await ImBridgesApi(w.client).overview();
      if (mounted && attempt == _attempt) {
        setState(() => _overview = overview);
      }
    } catch (_) {
      if (mounted && attempt == _attempt) {
        setState(
          () => _gate = (resolved: true, enabled: false, providers: const []),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gate = _gate;
    if (gate == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: RaftSpace.x6),
        child: Center(child: RaftSpinner()),
      );
    }
    if (!gate.providers.contains(widget.provider)) {
      // Only a provider that is on gets a connection page; an address for one
      // that is off shows the overview (SettingsPanel `imBridgeConnection`).
      return ImBridgesSettingsSection(controller: widget.controller);
    }
    final w = widget.controller;
    final entry = _overview?.provider(widget.provider);
    final providerName = raftText(context, _providerName(widget.provider));
    return Column(
      key: ValueKey('im-bridge-connection-page-${widget.provider}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x6,
      children: [
        RaftListRowGroup(
          children: [
            RaftListRow(
              variant: RaftListRowVariant.plain,
              interactive: false,
              children: [
                const RaftIconTile(glyph: RaftGlyph.arrowLeftRight),
                Expanded(
                  child: RaftListRowBody(
                    children: [
                      RaftListRowTitle(
                        entry?.connection?.accountName ?? providerName,
                        localize: false,
                      ),
                      RaftListRowSubtitle(providerName, localize: false),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        if (widget.provider == 'slack')
          IMBridgesView(controller: w, embedded: true),
        if (widget.provider == 'feishu')
          FeishuBridgeCard(
            key: ValueKey('feishu-bridge-card-${w.server?.id ?? 'none'}'),
            controller: w,
            canManage: entry?.canManage == true,
            healthReason: entry?.connection?.healthReason,
          ),
      ],
    );
  }
}

/// Web `ImBridgeProviderChooser`: connect an IM from the overview. One row
/// per provider that is on for this server, with how it connects and about
/// how long it takes; a provider already connected (or whose state can't be
/// read) can't be chosen. The primary button names where it goes.
class _ProviderChooserDialog extends StatefulWidget {
  const _ProviderChooserDialog({
    required this.providers,
    required this.onContinue,
    required this.onClose,
  });

  final List<ImBridgeProviderEntry> providers;
  final Future<bool> Function(String provider) onContinue;
  final VoidCallback onClose;

  @override
  State<_ProviderChooserDialog> createState() => _ProviderChooserDialogState();
}

class _ProviderChooserDialogState extends State<_ProviderChooserDialog> {
  String? _chosen;
  bool _busy = false, _failed = false;

  bool _isOpen(ImBridgeProviderEntry entry) =>
      entry.connection == null && entry.error == null;

  @override
  void initState() {
    super.initState();
    for (final definition in imBridgeProviderDefinitions) {
      final entry = widget.providers
          .where((p) => p.id == definition.id && p.canManage)
          .firstOrNull;
      if (entry != null && _isOpen(entry)) {
        _chosen = entry.id;
        break;
      }
    }
  }

  Future<void> _proceed() async {
    final chosen = _chosen;
    if (chosen == null) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final done = await widget.onContinue(chosen);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !done;
    });
    if (done) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final choices = [
      for (final definition in imBridgeProviderDefinitions)
        if (widget.providers
                .where((p) => p.id == definition.id && p.canManage)
                .firstOrNull
            case final entry?)
          (definition: definition, entry: entry),
    ];
    final chosenDefinition = choices
        .where((choice) => choice.definition.id == _chosen)
        .firstOrNull
        ?.definition;
    return RaftDialog.card(
      title: raftText(context, 'Connect an IM'),
      onClose: _busy ? () {} : widget.onClose,
      closeEnabled: !_busy,
      contentKey: const ValueKey('im-bridge-provider-chooser'),
      footer: RaftButtonWrap(
        children: [
          RaftButton(
            key: const ValueKey('im-bridge-provider-chooser-cancel'),
            label: raftText(context, 'Cancel'),
            uiVariant: RaftButtonVariant.outline,
            onPressed: _busy ? null : widget.onClose,
          ),
          RaftButton(
            key: const ValueKey('im-bridge-provider-chooser-continue'),
            label: raftText(
              context,
              chosenDefinition?.continueLabel ?? 'Continue',
            ),
            loadingLabel: raftText(context, 'Continuing…'),
            busy: _busy,
            uiVariant: RaftButtonVariant.accent,
            onPressed: chosenDefinition == null || _busy ? null : _proceed,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x3,
          children: [
            RaftListRowGroup(
              children: [
                for (final choice in choices)
                  Builder(
                    builder: (context) {
                      final definition = choice.definition;
                      final entry = choice.entry;
                      final name = raftText(context, definition.name);
                      final open = _isOpen(entry);
                      final connected = entry.connection != null;
                      final meta = connected
                          ? raftFormat(context, 'Connected · {name}', {
                              'name': entry.connection?.accountName ?? name,
                            })
                          : !open
                          ? raftText(context, "Can't read its status right now")
                          : raftFormat(context, '{how}, {duration}', {
                              'how': raftText(context, definition.howToConnect),
                              'duration': raftText(
                                context,
                                definition.duration,
                              ),
                            });
                      final selected = _chosen == definition.id;
                      return RaftListRow(
                        key: ValueKey('im-bridge-choose-${definition.id}'),
                        variant: RaftListRowVariant.plain,
                        selected: selected,
                        disabled: !open || _busy,
                        onPressed: !open || _busy
                            ? null
                            : () => setState(() => _chosen = definition.id),
                        children: [
                          Expanded(
                            child: RaftListRowBody(
                              children: [
                                RaftListRowTitle(name, localize: false),
                                RaftListRowDescription(meta, wrap: true),
                              ],
                            ),
                          ),
                          if (selected)
                            const RaftIcon(RaftGlyph.check, size: 16),
                        ],
                      );
                    },
                  ),
              ],
            ),
            if (_failed)
              RaftBanner(
                key: const ValueKey('im-bridge-provider-chooser-failed'),
                status: RaftBannerRecipeStatus.warning,
                size: RaftBannerRecipeSize.sm,
                glyph: RaftGlyph.alertTriangle,
                description: raftText(
                  context,
                  "Couldn't start connecting. Try again in a moment.",
                ),
              ),
          ],
        ),
      ),
    );
  }
}
