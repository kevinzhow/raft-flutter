// Web 1.45 McpAppDetail as a member reads it (R15, while the Server's MCP
// App accounts are on): the same details as every other App, Overview alone
// (mcpAppTabs.ts: a member has one tab, so no tab row), with nothing to edit:
// its head, what it is, its tools and its basic information. A member's own
// accounts (McpAppMemberAccounts) are not here yet: they are actions on
// endpoints this client doesn't call (W45-10-03 to 10-05).
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/managed_mcp_apps.dart';
import '../data/workspace_controller.dart';
import 'integrations_views.dart'
    show
        integrationCategoryDisplay,
        integrationCategoryLabel,
        integrationDomain,
        integrationInitials;
import 'management_support.dart';
import 'resource_cards.dart' show resourceRelativeTime;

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
  ManagedMcpApp? app;

  String get id => '${widget.listItem['id']}';

  /// The App is the Server's it opened on; another Server never reads it.
  late final String _openedOn;

  @override
  void initState() {
    super.initState();
    _openedOn = authority;
    startManagement();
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
