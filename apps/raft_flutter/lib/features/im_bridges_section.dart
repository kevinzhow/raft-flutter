// Web v1.71.2 Settings › IM bridges (components/settings/IMBridgesSettingsSection.tsx,
// features/settings/im-bridges/ImBridgesOverviewPage.tsx): the server's IM
// connections from one GET /im-bridges, shown when Slack's or Feishu's flag is
// on for this server; the provider's connection page is the settings sub-page
// `/settings/im-bridges/<provider>` (Web ImBridgeConnectionPage).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/im_bridge_providers.dart';
import '../data/im_bridge_surface_gate.dart';
import '../data/im_bridges.dart';
import '../data/workspace_controller.dart';
import 'icu_message.dart';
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

  ImBridgesSurfaceGate? _gate;
  ImBridgesOverview? _overview;
  List<ImBridgeLink> _links = const [];
  bool _failed = false, _stale = false;
  int _read = 0, _attempt = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_readGate());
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
  Future<void> _reload() async {
    final mine = ++_read;
    try {
      final next = await ImBridgesApi(w.client).overview();
      if (!mounted || mine != _read) return;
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
    } catch (_) {
      if (!mounted || mine != _read) return;
      setState(() {
        _failed = _overview == null;
        _stale = _overview != null;
      });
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
      for (final link in _links)
        if (byId.containsKey(link.provider)) link,
    ];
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
        if (_stale)
          RaftBanner(
            key: const ValueKey('im-bridges-notice-unread'),
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.alertTriangle,
            description: raftText(
              context,
              "Couldn't load the latest state of IM bridges.",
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
                        onOpen: provider.id == 'slack'
                            ? () => openSettingsSubPage(
                                context,
                                'im-bridges/slack',
                              )
                            : null,
                      )
                  else
                    for (final definition in imBridgeProviderDefinitions)
                      if (byId[definition.id]?.canManage == true &&
                          definition.id == 'slack')
                        _ConnectableRow(
                          key: ValueKey(
                            'im-bridges-connectable-${definition.id}',
                          ),
                          definition: definition,
                          onConnect: _connectSlack,
                        ),
                ],
              ),
          ],
        ),
        if (links.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              RaftSettingsSectionHeader(
                label: raftText(context, 'Connected channels'),
                glyph: RaftGlyph.messageSquare,
                bottom: 0,
              ),
              RaftListRowGroup(
                key: const ValueKey('im-bridges-links'),
                children: [
                  for (final link in links)
                    _LinkRow(
                      key: ValueKey('im-bridge-link-${link.bindingId}'),
                      link: link,
                      channelId: link.raftChannelId,
                      channelName: channelNames[link.raftChannelId],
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

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    super.key,
    required this.link,
    required this.channelId,
    required this.channelName,
  });

  final ImBridgeLink link;
  final String channelId;
  final String? channelName;

  @override
  Widget build(BuildContext context) {
    final provider = _providerName(link.provider);
    final channel = channelName == null
        ? raftText(context, "A channel you can't see")
        : '#$channelName';
    final remote = link.remoteName == null
        ? provider
        : raftFormat(context, '{provider} · {remote}', {
            'provider': provider,
            'remote': link.provider == 'slack'
                ? '#${link.remoteName}'
                : link.remoteName!,
          });
    final status = switch (link.status) {
      'pending' => raftText(context, 'Waiting to enable'),
      'paused' => raftText(context, 'Sync paused'),
      'stuck' => raftText(context, 'Sync blocked'),
      _ => null,
    };
    return RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      semanticLabel: '$channel, $remote',
      children: [
        Expanded(
          child: RaftListRowBody(
            children: [RaftListRowTitle(channel), RaftListRowSubtitle(remote)],
          ),
        ),
        if (status != null)
          RaftBadge(
            label: status,
            variant: link.status == 'paused'
                ? RaftBadgeRecipeVariant.muted
                : RaftBadgeRecipeVariant.warning,
          ),
      ],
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
    return Column(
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
                        raftText(context, _providerName(widget.provider)),
                      ),
                      RaftListRowSubtitle(
                        raftText(context, _providerName(widget.provider)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        if (widget.provider == 'slack')
          IMBridgesView(controller: w, embedded: true),
      ],
    );
  }
}
