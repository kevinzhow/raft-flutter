// Settings › App authorizations (Web 1.45 AppAuthorizationsTab,
// AuthorizedAccountsTab, AuthorizedAccountsSections, AuthorizedAccountRow):
// the accounts the viewer connected for agents, with an admin's Team accounts
// and Members' accounts after them, while the Server's MCP App accounts are
// on (the `mcp_personal_accounts` flag, then `GET /mcp/accounts` says
// `personalAccounts`); then the viewer's own link previews. Sign in again opens Raft Web, as every OAuth sign-in here
// does (mcp_web_sign_in.dart).
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_install_expectation.dart' show serverFlagOn;
import '../data/feature_flag_client_facts.dart';
import '../data/managed_mcp_apps.dart';
import '../data/mcp_account_model.dart';
import '../data/mcp_accounts.dart';
import '../data/mcp_agent_accounts.dart' show mcpConnectionOwner;
import '../data/workspace_controller.dart';
import 'integrations_views.dart' show integrationInitials;
import 'link_preview_switches.dart';
import 'management_support.dart';
import 'mcp_account_agents_dialog.dart';
import 'mcp_account_words.dart';
import 'mcp_model_my_accounts.dart';
import 'mcp_web_sign_in.dart';

/// The parts of the page: the viewer's own, the team's and other members'.
enum _Part { mine, shared, members }

/// 32rem: narrower than this, an account row's actions go under it.
const double _stackBelow = 512;

class AppAuthorizationsView extends StatefulWidget {
  const AppAuthorizationsView({super.key, required this.controller});

  final WorkspaceController controller;

  @override
  State<AppAuthorizationsView> createState() => _AppAuthorizationsState();
}

class _AppAuthorizationsState extends ManagementState<AppAuthorizationsView> {
  @override
  WorkspaceController get w => widget.controller;
  late final api = McpAccountsApi(ManagedMcpAppsApi(w.client));
  late final modelApi = McpAccountModelApi(w.client);
  McpAccounts? accounts;

  /// The Server's `mcp_account_model` flag; null until read. While on, 我授权
  /// 的账号 (McpModelMyAccounts) takes Connected accounts' place.
  bool? modelOn;

  /// The Server's `mcp_personal_accounts` flag; null until read. Accounts
  /// are only asked for (and waited on) while it is on, as Web's
  /// AppAuthorizationsTab mounts AuthorizedAccountsTab only then.
  bool? accountsOn;

  @override
  void initState() {
    super.initState();
    startManagement();
  }

  @override
  void clearData() {
    accounts = null;
    accountsOn = null;
    modelOn = null;
  }

  @override
  Future<void> loadData(int request, int generation) async {
    final serverId = w.server?.id;
    final on =
        serverId != null &&
        await serverFlagOn(
          w.client,
          serverId,
          RaftFeatureFlags.mcpPersonalAccounts,
        );
    final model =
        serverId != null &&
        await serverFlagOn(
          w.client,
          serverId,
          RaftFeatureFlags.mcpAccountModel,
        );
    if (!accepts(generation, request)) return;
    setState(() {
      accountsOn = on;
      modelOn = model;
    });
    if (!on) return;
    final next = await api.accounts();
    if (accepts(generation, request)) setState(() => accounts = next);
  }

  /// Throws unless the page still shows the server and session [source]
  /// was read under: a write never lands on another server.
  void _guard(String source) {
    if (!mounted || source != authority) {
      throw const RaftUserError('The active server changed. Reopen this form.');
    }
  }

  String _unnamed() => raftText(context, 'Unnamed connection');

  String _owner(McpAccount row) =>
      mcpAccountOwnerText(context, mcpConnectionOwner(row.owner));

  Future<void> _editAgents(McpAccount row) => run(() async {
    final saved = await scopedRaftModal<bool>(
      form: true,
      formScrollbar: false,
      (modal) => McpAccountAgentsDialog(
        workspace: w,
        appId: row.appId,
        appName: row.appName,
        connectionId: row.connectionId,
        kind: row.kind,
        accountLabel: row.labelOr(_unnamed()),
        isDefault: row.kind == McpAccountKind.shared && row.allAgents,
        initial: {for (final agent in row.agents) agent.agentId},
        onSaved: () => Navigator.of(modal).pop(true),
        onClose: () => Navigator.of(modal).pop(false),
      ),
    );
    if (saved == true && mounted) {
      showRaftToast(context, 'Saved.', tone: RaftToastRecipeTone.success);
    }
  });

  Future<void> _disconnect(McpAccount row, {required bool member}) =>
      run(() async {
        final source = authority;
        final owner = _owner(row);
        final done = await confirm(
          member
              ? raftFormat(context, "Disconnect {owner}'s {app} account?", {
                  'owner': owner,
                  'app': row.appName,
                })
              : raftFormat(context, 'Disconnect your {app} account', {
                  'app': row.appName,
                }),
          member
              ? raftFormat(
                  context,
                  'This signs the account out, removes it from every agent that uses it, and tells {owner}. Only {owner} can connect it again.',
                  {'owner': owner},
                )
              : raftText(
                  context,
                  "Its agents stop using it right away. They can use another account if they're given one.",
                ),
          () async {
            _guard(source);
            await api.disconnect(row.connectionId);
          },
          submit: 'Disconnect',
          destructive: true,
        );
        if (!done || !mounted || source != authority) return;
        showRaftToast(
          context,
          member
              ? raftFormat(
                  context,
                  "{owner}'s {app} account was disconnected.",
                  {'owner': owner, 'app': row.appName},
                )
              : raftFormat(context, 'Your {app} account was disconnected.', {
                  'app': row.appName,
                }),
          tone: RaftToastRecipeTone.success,
        );
      });

  Future<void> _signOut(McpAccount row) => run(() async {
    final source = authority;
    final name = row.labelOr(_unnamed());
    final done = await confirm(
      raftFormat(context, 'Sign out of {name}?', {'name': name}),
      [
        raftText(
          context,
          'The connection stays, but its sign-in is removed. Agents pinned to this connection are refused until someone signs in again with Reauthorize.',
        ),
        if (row.allAgents)
          raftText(
            context,
            'This is the server default: Agents that follow the default are refused too, until someone signs in again or you choose another default.',
          ),
      ].join('\n\n'),
      () async {
        _guard(source);
        await api.signOut(row.appId, row.connectionId);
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

  Future<void> _signIn() => run(() => openMcpWebSignIn(w), refresh: false);

  @override
  Widget build(BuildContext context) {
    final accounts = this.accounts;
    final accountChildren = <Widget>[
      if (accountsOn == true) ...[
        if (accounts == null && error != null)
          RaftLoadError(
            "Couldn't load the accounts.",
            expand: false,
            onRetry: reload,
          )
        else if (accounts == null)
          const Center(child: RaftSpinner())
        else if (accounts.personalAccounts) ...[
          if (error case final message?) RaftErrorBanner(message, small: true),
          ..._parts(accounts),
        ],
      ],
    ];
    final legacyAccounts = accountChildren.isEmpty
        ? const SizedBox.shrink()
        : Column(
            key: const ValueKey('app-authorizations-accounts'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const RaftSeparator(),
              const SizedBox(height: RaftSpace.x3),
              RaftGapColumn(gap: RaftSpace.x6, children: accountChildren),
            ],
          );
    return RaftGapColumn(
      key: const ValueKey('app-authorizations-page'),
      gap: RaftSpace.x6,
      children: [
        LinkPreviewSwitches(
          key: ValueKey(('link-preview-switches', authority)),
          workspace: w,
        ),
        // Web AppAuthorizationsTab: with the account model on (its Server flag
        // `mcp_account_model`), 我授权的账号 takes Connected accounts' place;
        // while it says the model is off, today's accounts show as they are.
        if (modelOn == true)
          McpModelMyAccounts(
            key: ValueKey(('mcp-model-my-accounts-section', authority)),
            workspace: w,
            api: modelApi,
            fallback: legacyAccounts,
          )
        else
          legacyAccounts,
      ],
    );
  }

  /// A part with no account isn't drawn; with none in any part, the
  /// viewer's own part stays and says where one is connected.
  List<Widget> _parts(McpAccounts accounts) {
    final ownInUse = accounts.appsWithOwnAccountsInUse;
    final serverName = w.server?.name ?? '';
    return [
      if (accounts.mine.isNotEmpty || accounts.empty)
        _section(
          _Part.mine,
          'Accounts you connected',
          raftFormat(
            context,
            'Your own accounts you connected to apps, for agents to work as you. They disconnect if you leave {serverName}.',
            {'serverName': serverName},
          ),
          accounts.mine,
          ownInUse,
        ),
      if (accounts.shared case final shared? when shared.isNotEmpty)
        _section(
          _Part.shared,
          'Team accounts',
          raftText(
            context,
            'One account for the whole server. Only admins see this part.',
          ),
          shared,
          ownInUse,
        ),
      if (accounts.members case final members? when members.isNotEmpty)
        _section(
          _Part.members,
          "Members' accounts",
          raftFormat(
            context,
            "Accounts other members signed in to for agents in {serverName}. Only admins see this part. Disconnecting signs the account out and takes it away from every agent; the member is told.",
            {'serverName': serverName},
          ),
          members,
          ownInUse,
        ),
    ];
  }

  Widget _section(
    _Part part,
    String title,
    String description,
    List<McpAccount> rows,
    Set<String> ownInUse,
  ) => _Section(
    key: ValueKey('authorized-accounts-${part.name}'),
    title: raftText(context, title),
    description: description,
    // Web AuthorizedAccountRow: below 32rem of the list's width the actions
    // go under the account instead of squeezing it (a phone); larger text
    // reaches that point sooner.
    child: LayoutBuilder(
      builder: (context, constraints) => _rows(
        part,
        rows,
        ownInUse,
        stack: RaftScaled.grows(context) || constraints.maxWidth < _stackBelow,
      ),
    ),
  );

  Widget _rows(
    _Part part,
    List<McpAccount> rows,
    Set<String> ownInUse, {
    required bool stack,
  }) => RaftListRowGroup(
    children: rows.isEmpty
        ? [
            RaftListRow(
              variant: RaftListRowVariant.plain,
              interactive: false,
              children: [
                RaftListRowBody(
                  children: [
                    RaftListRowDescription(
                      raftText(
                        context,
                        "You haven't connected an account of your own to any app yet. Connect one from an app in Apps, or when an agent asks for it.",
                      ),
                      wrap: true,
                    ),
                  ],
                ),
              ],
            ),
          ]
        : [
            for (final row in rows)
              _row(
                part,
                row,
                someUseOwn: ownInUse.contains(row.appId),
                stack: stack,
              ),
          ],
  );

  /// Who uses the account: "All agents" for a team default, else up to
  /// three names and "and N more".
  String _agentsLine(McpAccount row, {required bool someUseOwn}) {
    if (row.kind == McpAccountKind.shared && row.allAgents) {
      return '${raftText(context, 'All agents')} · ${raftText(context, someUseOwn ? 'Some use their own account' : 'New agents get it too')}';
    }
    return mcpAccountAgentsText(context, [
      for (final agent in row.agents) mcpAgentName(w, agent.agentId),
    ]);
  }

  RaftListRow _row(
    _Part part,
    McpAccount row, {
    required bool someUseOwn,
    required bool stack,
  }) {
    final label = row.labelOr(_unnamed());
    final accountName = '${row.appName} · $label';
    final members = part == _Part.members;
    final canSignIn = !members && row.signsIn;
    final id = row.connectionId;
    final status = row.expired
        ? 'Sign-in expired'
        : switch (row.status) {
            'pending' => 'Signing in',
            'error' => 'Error',
            _ => null,
          };
    final menu = [
      if (canSignIn && !row.expired)
        RaftMenuEntry(
          label: raftText(context, 'Sign in again'),
          onPressed: _signIn,
        ),
      if (part == _Part.shared &&
          row.signsIn &&
          row.status != 'needs_auth' &&
          row.status != 'pending')
        RaftMenuEntry(
          label: raftText(context, 'Sign out'),
          onPressed: () => _signOut(row),
        ),
    ];
    final actions = RaftButtonWrap(
      children: [
        if (canSignIn && row.expired)
          RaftButton(
            key: ValueKey('authorized-account-sign-in-$id'),
            label: raftText(context, 'Sign in again'),
            semanticLabel: raftFormat(context, 'Sign in again to {name}', {
              'name': accountName,
            }),
            uiSize: RaftButtonSize.md,
            uiVariant: RaftButtonVariant.standard,
            onPressed: busy ? null : _signIn,
          ),
        if (!members)
          RaftButton(
            key: ValueKey('authorized-account-edit-$id'),
            label: raftText(context, 'Edit agents'),
            semanticLabel: raftFormat(context, 'Edit agents of {name}', {
              'name': accountName,
            }),
            uiSize: RaftButtonSize.md,
            uiVariant: RaftButtonVariant.ghost,
            onPressed: busy ? null : () => _editAgents(row),
          ),
        if (part != _Part.shared)
          RaftButton(
            key: ValueKey('authorized-account-disconnect-$id'),
            label: raftText(context, 'Disconnect'),
            semanticLabel: raftFormat(context, 'Disconnect {name}', {
              'name': accountName,
            }),
            uiSize: RaftButtonSize.md,
            uiVariant: RaftButtonVariant.ghost,
            onPressed: busy ? null : () => _disconnect(row, member: members),
          ),
        if (menu.isNotEmpty)
          RaftDropdownMenu(
            key: ValueKey('authorized-account-actions-$id'),
            label: raftFormat(context, 'More actions for {name}', {
              'name': accountName,
            }),
            surfaceKey: const ValueKey('authorized-account-menu'),
            triggerBuilder: (context, focus, press) => RaftButton(
              glyph: RaftGlyph.ellipsis,
              tooltip: raftFormat(context, 'More actions for {name}', {
                'name': accountName,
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
    return RaftListRow(
      key: ValueKey('authorized-account-$id'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        ExcludeSemantics(
          child: RaftAppLogo(
            initials: integrationInitials(row.appName),
            logoUrl: row.appLogo,
            size: RaftAppLogoSize.xs,
          ),
        ),
        RaftListRowBody(
          children: [
            RaftFlowRow(
              children: [
                RaftListRowTitle(row.appName, localize: false),
                if (status != null)
                  RaftBadge(
                    key: ValueKey('authorized-account-status-$id'),
                    label: raftText(context, status),
                    variant: RaftBadgeRecipeVariant.warning,
                  ),
              ],
            ),
            RaftListRowDescription(
              members
                  ? '$label · ${raftFormat(context, 'Signed in by {name}', {'name': _owner(row)})}'
                  : label,
              wrap: true,
            ),
            if (row.expired && part == _Part.shared && !row.signsIn)
              RaftListRowDescription(
                raftFormat(context, "Fix it from {app}'s page in Apps.", {
                  'app': row.appName,
                }),
                wrap: true,
              ),
            RaftListRowDescription(
              _agentsLine(row, someUseOwn: someUseOwn),
              wrap: true,
            ),
            if (stack)
              Padding(
                padding: const EdgeInsets.only(top: RaftSpace.x2),
                child: actions,
              ),
          ],
        ),
        if (!stack) actions,
      ],
    );
  }
}

/// Web FormSection (title, description, then the part's list), drawn with
/// the described section header: FormSection's own family is unresolved in
/// the design system.
class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.description,
    required this.child,
  });

  final String title, description;
  final Widget child;

  @override
  Widget build(BuildContext context) => RaftGapColumn(
    gap: RaftSpace.x3,
    children: [
      RaftDescribedSectionHeader(label: title, description: description),
      child,
    ],
  );
}
