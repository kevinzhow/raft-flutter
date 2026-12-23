// Web 1.45 McpAppDetail as a member reads it (R15, while the Server's MCP
// App accounts are on): the same details as every other App, Overview alone
// (mcpAppTabs.ts: a member has one tab, so no tab row), with nothing to edit:
// its head, what it is, their own accounts for it (McpAppMemberAccounts), its
// tools and its basic information.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/managed_mcp_apps.dart';
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_read.dart';
import '../data/mcp_accounts.dart';
import '../data/mcp_agent_accounts.dart';
import '../data/workspace_controller.dart';
import 'integrations_views.dart'
    show
        integrationCategoryDisplay,
        integrationCategoryLabel,
        integrationDomain,
        integrationInitials;
import 'management_support.dart';
import 'mcp_account_agents_dialog.dart';
import 'mcp_account_words.dart';
import 'mcp_model_accounts_section.dart';
import 'mcp_web_sign_in.dart';
import 'resource_cards.dart' show resourceRelativeTime;
import 'sender_avatar_projection.dart';

/// 32rem: narrower than this, an account row's agents and actions go under
/// it instead of beside it (Web's three columns from `@lg/mcp-accounts`).
const double _stackBelow = 512;

class McpAppDetail extends StatefulWidget {
  const McpAppDetail({
    super.key,
    required this.controller,
    required this.listItem,
    required this.onClose,
  });

  final WorkspaceController controller;

  /// The App as `GET /mcp/apps` lists it: the head while its view is read.
  final McpJson listItem;
  final VoidCallback onClose;

  @override
  State<McpAppDetail> createState() => _McpAppDetailState();
}

class _McpAppDetailState extends ManagementState<McpAppDetail> {
  @override
  WorkspaceController get w => widget.controller;
  late final api = McpAccountsApi(ManagedMcpAppsApi(w.client));
  late final modelApi = McpAccountModelApi(w.client);
  McpModelReadController<McpModelAccountsView>? _model;
  ManagedMcpApp? app;

  String get id => '${widget.listItem['id']}';

  /// The App is the Server's it opened on; another Server never reads it.
  late final String _openedOn;

  @override
  void initState() {
    super.initState();
    _openedOn = authority;
    // An Agent whose name arrives with a later directory read is named then,
    // not left as the head of its id.
    w.services.entityDirectory.addListener(_directoryChanged);
    _model = McpModelReadController<McpModelAccountsView>(
      client: w.client,
      serverId: w.server?.id ?? '',
      key: id,
      fetcher: () async => modelApi.fetchAccounts(id),
    )..addListener(_modelChanged);
    unawaited(_model!.start());
    startManagement();
  }

  @override
  void dispose() {
    _model?.removeListener(_modelChanged);
    _model?.dispose();
    w.services.entityDirectory.removeListener(_directoryChanged);
    super.dispose();
  }

  void _modelChanged() {
    if (mounted) setState(() {});
  }

  void _directoryChanged() {
    if (mounted) setState(() {});
  }

  @override
  void clearData() => app = null;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  @override
  Future<void> loadData(int request, int generation) async {
    if (authority != _openedOn) return;
    final next = ManagedMcpApp(
      await ManagedMcpAppsApi(w.client)
          .request('GET', ManagedMcpAppsApi.app(id)),
    );
    if (mounted && accepts(generation, request)) setState(() => app = next);
  }

  /// Throws unless the page still shows the server and session [source] was
  /// read under: a write never lands on another server.
  void _guard(String source) {
    if (!mounted || source != authority) {
      throw const RaftUserError('The active server changed. Reopen this form.');
    }
  }

  /// Null while nobody is signed in: then no account reads as the viewer's.
  String? get _viewer => w.client.user?.id;

  String _unnamed() => raftText(context, 'Unnamed connection');

  String _label(McpConnection row) => row.label ?? _unnamed();

  /// Flutter has no in-app OAuth: every MCP sign-in hops to Raft Web
  /// (mcp_web_sign_in.dart). That stands in for Web's Use my account and
  /// Sign in again, which open `POST /mcp/apps/:id/connections/oauth/start`
  /// in a popup this client has deliberately not built.
  Future<void> _signIn() => run(() => openMcpWebSignIn(w), refresh: false);

  Future<void> _editAgents(McpConnection row) => run(() async {
    final saved = await scopedRaftModal<bool>(
      form: true,
      formScrollbar: false,
      (modal) => McpAccountAgentsDialog(
        workspace: w,
        appId: id,
        appName: app?.name ?? '',
        connectionId: row.id,
        kind: row.kind,
        accountLabel: _label(row),
        isDefault: false,
        initial: {for (final agent in row.agents) agent.agentId},
        onSaved: () => Navigator.of(modal).pop(true),
        onClose: () => Navigator.of(modal).pop(false),
      ),
    );
    if (saved == true && mounted) {
      showRaftToast(context, 'Saved.', tone: RaftToastRecipeTone.success);
    }
  });

  Future<void> _disconnect(McpConnection row) => run(() async {
    final source = authority;
    final appName = app?.name ?? '';
    final done = await confirm(
      raftFormat(context, 'Disconnect your {app} account', {'app': appName}),
      raftText(
        context,
        "Its agents stop using it right away. They can use another account if they're given one.",
      ),
      () async {
        _guard(source);
        await api.disconnect(row.id);
      },
      submit: 'Disconnect',
      destructive: true,
    );
    if (!done || !mounted || source != authority) return;
    // Web names the account, not the App (`settings.mcpApp.connections
    // .deleted` with `mcpAccountLabel`): a member can have several.
    showRaftToast(
      context,
      raftFormat(context, '{name} was deleted.', {'name': _label(row)}),
      tone: RaftToastRecipeTone.success,
    );
  });

  Future<void> _signOut(McpConnection row) => run(() async {
    final source = authority;
    final name = _label(row);
    final done = await confirm(
      raftFormat(context, 'Sign out of {name}?', {'name': name}),
      raftText(
        context,
        "The account stays, but its sign-in is removed. Its agents can't use this App until its owner signs in again; they don't switch to a team account.",
      ),
      () async {
        _guard(source);
        await api.signOut(id, row.id);
      },
      submit: 'Sign out',
      destructive: true,
    );
    if (!done || !mounted || source != authority) return;
    showRaftToast(
      context,
      raftFormat(context, '{name} was signed out.', {'name': name}),
      tone: RaftToastRecipeTone.success,
    );
  });

  @override
  Widget build(BuildContext context) {
    String tr(String text) => raftText(context, text);
    final app = this.app;
    final profile = app?.profile ?? mcpObject(widget.listItem['profile']);
    final source = app?.source ?? mcpObject(widget.listItem['source']);
    final name =
        app?.name ??
        profile['name'] as String? ??
        widget.listItem['name'] as String? ??
        '';
    final homepage =
        (profile['homepageUrl'] ?? widget.listItem['homepageUrl']) as String?;
    final whenToUse = (profile['whenToUse'] as String?)?.trim() ?? '';
    final description = (profile['description'] as String?)?.trim() ?? '';
    final publisher = source['publisherName'] as String?;
    return RaftConnectedAppDetailCard(
      key: const ValueKey('mcp-app-detail'),
      head: RaftConnectedAppDetailHead(
        name: name,
        initials: integrationInitials(name),
        logoUrl: (profile['logoUrl'] ?? widget.listItem['logoUrl']) as String?,
        tagline: whenToUse,
        byline: publisher != null && publisher.isNotEmpty
            ? publisher
            : tr(
                source['maintainedByRaft'] == true
                    ? 'Maintained by Raft'
                    : 'Custom',
              ),
        link: homepage == null || homepage.trim().isEmpty
            ? null
            : RaftConnectedAppUrlLink(
                url: homepage,
                label: integrationDomain(homepage),
                onOpen: () => managementLaunch(homepage),
              ),
      ),
      closeLabel: tr('Close app detail'),
      onClose: widget.onClose,
      error: error,
      dismiss: RaftConnectedAppButton(
        label: tr('Close'),
        variant: RaftButtonRecipeVariant.outline,
        size: RaftButtonRecipeSize.lg,
        onPressed: widget.onClose,
      ),
      sections: app == null
          ? [if (loading) RaftConnectedAppParagraph(tr('Loading'))]
          : [
              // Not when it only repeats the head's when-to-use line.
              if (description.isNotEmpty && description != whenToUse)
                RaftConnectedAppParagraph(description),
              // Web McpAppDetail.tsx:246-253: between what it is and its
              // tools, and only while the App signs in at all. While the
              // account model is on (`mcp_account_model`) its section takes
              // the accounts' place; off, or answering that it is off, the
              // older accounts UI stays unchanged.
              if (app.auth != McpAuthKind.none)
                switch (_model?.read) {
                  McpModelReadReady<McpModelAccountsView>(:final data) =>
                    McpModelAccountsSection(
                      key: ValueKey(('mcp-model-accounts', id)),
                      workspace: w,
                      api: modelApi,
                      appId: id,
                      appName: name,
                      view: data,
                      headerNames: app.headerNames,
                      onReload: () async => _model?.reload(),
                    ),
                  McpModelReadError<McpModelAccountsView>() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RaftBanner(
                        key: const ValueKey('mcp-model-load-failed'),
                        description: tr("Couldn't load the accounts."),
                        status: RaftBannerRecipeStatus.warning,
                        size: RaftBannerRecipeSize.sm,
                      ),
                      const SizedBox(height: RaftSpace.x2),
                      RaftButton(
                        key: const ValueKey('mcp-model-load-retry'),
                        label: tr('Retry'),
                        tone: RaftButtonRecipeVariant.outline,
                        size: RaftButtonRecipeSize.md,
                        onPressed: () => _model?.reload(),
                      ),
                    ],
                  ),
                  McpModelReadOff<McpModelAccountsView>() ||
                  null => _accounts(context, app),
                  McpModelReadLoading<McpModelAccountsView>() =>
                    const SizedBox.shrink(),
                },
              RaftMcpAppTools(
                serverName: publisher != null && publisher.isNotEmpty
                    ? publisher
                    : name,
                health: app.health,
                toolCount: (app.server['toolCount'] as num? ?? app.tools.length)
                    .toInt(),
                tools: app.tools,
                checked: switch (mcpObject(app.server['health'])['checkedAt']) {
                  final String at => resourceRelativeTime(
                    at,
                    locale: Localizations.maybeLocaleOf(context)
                        ?.toLanguageTag(),
                  ),
                  _ => null,
                },
                error: mcpObject(app.server['health'])['error'] as String?,
              ),
              _information(context, app),
            ],
    );
  }

  /// Web McpAppMemberAccounts: what the member's own Agents use for this App
  /// and the accounts of their own they can manage. Read-only otherwise: no
  /// team accounts, no default, no Members can connect switch (admins only).
  Widget _accounts(BuildContext context, ManagedMcpApp app) {
    final t = RaftTokens.of(context);
    // Personal accounts are OAuth only (G10), and only while the App lets
    // members connect their own.
    final canConnect = app.auth == McpAuthKind.oauth && app.membersCanConnect;
    return RaftConnectedAppDetailSection(
      key: const ValueKey('mcp-member-accounts'),
      title: 'Accounts',
      description: raftText(
        context,
        canConnect
            ? 'An agent you give your own account uses it. Below, each of your agents shows the account it uses.'
            : 'Only admins connect accounts for this app.',
      ),
      child: RaftGapColumn(
        gap: RaftSpace.x4,
        children: [
          if (canConnect)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RaftButton(
                key: const ValueKey('mcp-member-account-connect'),
                label: raftText(context, 'Use my account'),
                uiSize: RaftButtonSize.md,
                uiVariant: RaftButtonVariant.standard,
                onPressed: busy ? null : _signIn,
              ),
            ),
          _group(context, 'Your agents', [
            if (app.myAgents.isEmpty)
              Text(
                raftText(context, "You don't have agents of your own yet."),
                style: t.scale(
                  RaftTypeScale.caption,
                  color: t.ui.foregroundMuted,
                ),
              )
            else
              RaftListRowGroup(
                children: [
                  for (final agent in app.myAgents) _agentRow(context, agent),
                ],
              ),
          ]),
          // The server sends a member only their own accounts, so an empty
          // list is nothing of theirs to manage.
          if (app.connections.isNotEmpty)
            _group(context, 'Your accounts', [
              LayoutBuilder(
                builder: (context, constraints) {
                  final stack =
                      RaftScaled.grows(context) ||
                      constraints.maxWidth < _stackBelow;
                  return RaftListRowGroup(
                    children: [
                      for (final row in app.connections)
                        _accountRow(context, row, stack: stack),
                    ],
                  );
                },
              ),
            ]),
        ],
      ),
    );
  }

  /// One part of the section: its bold line, then its rows.
  Widget _group(BuildContext context, String title, List<Widget> children) =>
      RaftGapColumn(
        gap: RaftSpace.x2,
        children: [
          Text(
            raftText(context, title),
            style: RaftTokens.of(context)
                .scale(RaftTypeScale.subhead, weight: FontWeight.w700),
          ),
          ...children,
        ],
      );

  /// One of the member's own Agents and the account it uses now.
  Widget _agentRow(BuildContext context, McpMyAgent agent) {
    final name = mcpAgentName(w, agent.agentId);
    final directory = w.services.entityDirectory.agent(agent.agentId);
    final avatar = projectSenderAvatar(
      origin: w.client.origin,
      senderId: agent.agentId,
      senderType: 'agent',
      agents: [?directory],
      members: const [],
    );
    return RaftListRow(
      key: ValueKey('mcp-member-agent-${agent.agentId}'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        ExcludeSemantics(
          child: RaftAvatar(
            name: name,
            size: 24,
            kind: RaftAvatarKind.agent,
            content: RaftAvatarContent(
              name: name,
              kind: RaftAvatarContentKind.agent,
              uploadedUrl: avatar.uploadedUrl,
              pixelKey: avatar.pixelKey,
            ),
          ),
        ),
        RaftListRowBody(
          children: [
            RaftListRowTitle(name, localize: false),
            RaftListRowDescription(
              mcpAccountLineText(
                context,
                mcpAgentAccountLine(agent.account, viewerUserId: _viewer),
              ),
              wrap: true,
            ),
          ],
        ),
      ],
    );
  }

  /// One account of the member's own (Web McpAccountRow for `mine`): what it
  /// is called and whose it is, the Agents using it, then Edit (or Sign in
  /// again once the sign-in ran out) and the ⋯ menu. Rename, the account's
  /// own OAuth client and the agents-using faces are not ported: each needs
  /// the in-app OAuth flow or a popover this client does not have.
  Widget _accountRow(
    BuildContext context,
    McpConnection row, {
    required bool stack,
  }) {
    final t = RaftTokens.of(context);
    final muted = t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted);
    final who = row.who(_viewer);
    final label = _label(row);
    final oauth = row.auth == McpAuthKind.oauth;
    // Sign in again takes the row's one button once the sign-in ran out, and
    // Edit moves into the menu as Edit agents.
    final renew = row.expired && oauth;
    final agents = mcpAccountAgentsText(context, [
      for (final agent in row.agents) mcpAgentName(w, agent.agentId),
    ]);
    final menu = [
      if (renew)
        RaftMenuEntry(
          label: raftText(context, 'Edit agents'),
          onPressed: () => _editAgents(row),
        ),
      if (oauth && !renew)
        RaftMenuEntry(
          label: raftText(context, 'Sign in again'),
          onPressed: _signIn,
        ),
      // Signed out already: there is no sign-in left to remove.
      if (oauth && row.status != 'needs_auth')
        RaftMenuEntry(
          label: raftText(context, 'Sign out'),
          onPressed: () => _signOut(row),
        ),
      RaftMenuEntry(
        label: raftText(context, 'Disconnect'),
        onPressed: () => _disconnect(row),
      ),
    ];
    final actions = RaftButtonWrap(
      children: [
        if (renew)
          RaftButton(
            key: ValueKey('mcp-account-sign-in-${row.id}'),
            label: raftText(context, 'Sign in again'),
            semanticLabel: raftFormat(context, 'Sign in again to {name}', {
              'name': label,
            }),
            uiSize: RaftButtonSize.md,
            uiVariant: RaftButtonVariant.standard,
            onPressed: busy ? null : _signIn,
          )
        else
          RaftButton(
            key: ValueKey('mcp-account-edit-${row.id}'),
            label: raftText(context, 'Edit'),
            semanticLabel: raftFormat(context, 'Edit who uses {name}', {
              'name': label,
            }),
            uiSize: RaftButtonSize.md,
            uiVariant: RaftButtonVariant.outline,
            onPressed: busy ? null : () => _editAgents(row),
          ),
        RaftDropdownMenu(
          key: ValueKey('mcp-account-actions-${row.id}'),
          label: raftFormat(context, 'More actions for {name}', {
            'name': label,
          }),
          surfaceKey: const ValueKey('mcp-account-menu'),
          triggerBuilder: (context, focus, press) => RaftButton(
            glyph: RaftGlyph.ellipsis,
            tooltip: raftFormat(context, 'More actions for {name}', {
              'name': label,
            }),
            uiSize: RaftButtonSize.iconMd,
            uiVariant: RaftButtonVariant.ghost,
            focusNode: focus,
            onPressed: press,
          ),
          align: RaftDropdownAlign.end,
          enabled: !busy,
          entries: menu,
        ),
      ],
    );
    final account = [
      RaftListRowTitle(label, localize: false),
      RaftListRowDescription(
        mcpAccountWhoText(context, who, row.ownerName),
        wrap: true,
      ),
      if (row.expired)
        RaftFlowRow(
          gapX: RaftSpace.x1_5,
          gapY: RaftSpace.x1,
          children: [
            RaftBadge(
              key: ValueKey('mcp-account-status-${row.id}'),
              label: raftText(context, 'Sign-in expired'),
              variant: RaftBadgeRecipeVariant.warning,
            ),
            Text(
              mcpAccountSignInText(context, who, row.ownerName),
              style: muted,
            ),
          ],
        )
      else if (row.status == 'pending' || row.status == 'error')
        RaftBadge(
          key: ValueKey('mcp-account-status-${row.id}'),
          label: raftText(context, row.statusLabel),
          variant: RaftBadgeRecipeVariant.warning,
        ),
      if (row.lastError case final failure? when failure.trim().isNotEmpty)
        Text(
          failure,
          style: t.scale(RaftTypeScale.caption, color: t.ui.dangerStrong),
        ),
    ];
    final agentsColumn = RaftListRowDescription(agents, wrap: true);
    return RaftListRow(
      key: ValueKey('mcp-account-row-${row.id}'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        RaftListRowBody(
          children: [
            ...account,
            if (stack) ...[
              agentsColumn,
              Padding(
                padding: const EdgeInsets.only(top: RaftSpace.x2),
                child: actions,
              ),
            ],
          ],
        ),
        // Account · Agents · actions from 32rem, each account on its own
        // lines below that (Web's `@lg/mcp-accounts` columns).
        if (!stack) ...[
          RaftListRowBody(children: [agentsColumn]),
          actions,
        ],
      ],
    );
  }

  /// Web McpAppServerInformation for a member: where it connects, how it
  /// signs in, its category (transport and protocol are an admin's).
  Widget _information(BuildContext context, ManagedMcpApp app) =>
      RaftConnectedAppDetailSection(
        key: const ValueKey('connected-app-information'),
        title: 'Basic information',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RaftConnectedAppDetailRow(
              first: true,
              label: 'MCP server',
              child: Wrap(
                spacing: RaftSpace.x2,
                runSpacing: RaftSpace.x1,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  RaftConnectedAppMonoValue(app.endpoint),
                  if (app.maintained)
                    RaftBadge(
                      label: raftText(context, 'Maintained by Raft'),
                      variant: RaftBadgeRecipeVariant.success,
                    ),
                ],
              ),
            ),
            RaftConnectedAppDetailRow(
              label: 'Sign-in',
              child: Text(
                [
                  raftText(context, app.auth.label),
                  if (app.auth == McpAuthKind.headers) ...app.headerNames,
                ].join('  '),
              ),
            ),
            RaftConnectedAppDetailRow(
              label: 'Category',
              child: Text(
                raftText(
                  context,
                  integrationCategoryDisplay(
                    integrationCategoryLabel(
                      app.profile['category'] as String?,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
