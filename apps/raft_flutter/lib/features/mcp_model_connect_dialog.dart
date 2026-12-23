// 「连接 Notion 账号」 in the account model (Web v1.71.2
// components/settings/mcpApps/accountModel/McpModelConnectDialog.tsx): whose
// account (shared or mine, only where the viewer can still connect both) and
// which Agents. An OAuth sign-in is finished in the system browser on the Web
// App page (this client's MCP sign-in handoff, Web's own desktop fallback);
// an API-key App connects in place with its key fields.

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/managed_mcp_apps.dart' show McpAuthKind, mcpAppError;
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_view.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'mcp_model_agent_items.dart';

const int _searchFrom = 6;

class McpModelConnectDialog extends StatefulWidget {
  const McpModelConnectDialog({
    super.key,
    required this.workspace,
    required this.api,
    required this.appId,
    required this.appName,
    required this.view,
    required this.headerNames,
    this.initialKind,
    this.replaceAccountId,
    required this.onConnected,
    required this.onSharedTaken,
    required this.onOAuthStart,
    required this.onClose,
  });

  final WorkspaceController workspace;
  final McpAccountModelApi api;
  final String appId;
  final String appName;
  final McpModelAccountsView view;
  final List<String> headerNames;
  final String? initialKind;
  final String? replaceAccountId;

  /// Connected: what giving it did (my account), or null (a shared account);
  /// [addedSharedAccountId] for another shared account just added.
  final void Function(McpGiveOutcome? outcome, {String? addedSharedAccountId})
  onConnected;

  /// A shared connect lost a race (409): someone else just set the shared
  /// account up.
  final VoidCallback onSharedTaken;

  /// Starts the browser handoff: opens the Web App's accounts page.
  final Future<void> Function() onOAuthStart;
  final VoidCallback onClose;

  @override
  State<McpModelConnectDialog> createState() => _McpModelConnectDialogState();
}

class _McpModelConnectDialogState extends State<McpModelConnectDialog> {
  late String _kind;
  final Set<String> _agentIds = {};
  final Map<String, TextEditingController> _keys = {};
  final search = TextEditingController();
  final searchFocus = FocusNode();
  bool _saving = false;
  final _failure = CauseNotice();

  bool get _headers => widget.view.authMode == McpAuthKind.headers;
  bool get _replacing => widget.replaceAccountId != null;

  late final _kinds = mcpModelConnectKinds(widget.view);
  bool get _adding => !_replacing && _kinds.addShared;
  bool get _canShared => _replacing || _kinds.shared;
  bool get _canPersonal => !_replacing && _kinds.personal;

  @override
  void initState() {
    super.initState();
    _kind = (widget.initialKind == 'shared' && _canShared) || !_canPersonal
        ? 'shared'
        : 'personal';
    for (final name in widget.headerNames) {
      _keys[name] = TextEditingController();
    }
  }

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    for (final controller in _keys.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<McpModelStoreAgent> _storeAgents() {
    final rows = widget.workspace.services.entityDirectory.rows(
      WorkspaceEntityKind.agents,
    );
    return [
      for (final row in rows)
        McpModelStoreAgent(
          id: '${row['id']}',
          name: '${row['name'] ?? ''}',
          displayName: row['displayName'] as String?,
          avatarUrl: row['avatarUrl'] as String?,
          managedByAppInstallId: row['managedByAppInstallId'] as String?,
        ),
    ];
  }

  bool get _keysReady =>
      widget.headerNames.isNotEmpty &&
      widget.headerNames.every(
        (name) => (_keys[name]?.text.trim() ?? '').isNotEmpty,
      );

  bool get _ready =>
      _kind == 'shared' ? (!_headers || _keysReady) : _agentIds.isNotEmpty;

  void _fail(Object failure) {
    if (failure is RaftApiException &&
        _kind == 'shared' &&
        isMcpSharedAccountConflict(failure)) {
      widget.onSharedTaken();
      return;
    }
    final code = failure is RaftApiException && failure.structured
        ? failure.message
        : null;
    setState(() {
      _saving = false;
      _failure.raise(
        code == 'managed_mcp_account_exists'
            ? raftFormat(
                context,
                "You've already connected your own {app} account.",
                {'app': widget.appName},
              )
            : mcpAppError(failure),
      );
    });
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _failure.clear();
    });
    if (_headers && _kind == 'shared') {
      try {
        final sent = <String, String>{
          for (final name in widget.headerNames) name: _keys[name]?.text ?? '',
        };
        final answer = await widget.api.createAccount(
          widget.appId,
          kind: 'shared',
          headers: sent,
          accountId: widget.replaceAccountId,
          add: _adding ? true : null,
        );
        if (!mounted) return;
        for (final controller in _keys.values) {
          controller.clear();
        }
        widget.onConnected(
          null,
          addedSharedAccountId: _adding && answer is McpModelCreateReady
              ? answer.accountId
              : null,
        );
      } catch (failure) {
        if (mounted) _fail(failure);
      }
      return;
    }
    // OAuth: the browser handoff signs in on the Web App page; the accounts
    // are re-read when the person comes back.
    setState(() => _saving = false);
    await widget.onOAuthStart();
    if (mounted) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    String tr(String text) => raftText(context, text);
    final storeAgents = _storeAgents();
    final lookup = mcpModelAgentLookup(storeAgents);
    final ids = [for (final agent in widget.view.agents) agent.agentId];
    final items = mcpModelAgentItems(ids, lookup, _agentIds);
    final query = search.text.trim().toLowerCase();
    final visible = [
      for (final item in items)
        if (query.isEmpty || item.name.toLowerCase().contains(query)) item,
    ];
    final sharedLabel = _replacing
        ? tr('Replace the shared account')
        : _adding
        ? tr('Add another shared account')
        : tr('Shared account');
    final title = _canPersonal || !(_replacing || _adding)
        ? raftFormat(context, 'Connect a {app} account', {
            'app': widget.appName,
          })
        : sharedLabel;
    final oauthHandoff = !_headers;
    final submitLabel = oauthHandoff ? tr('Open in browser') : tr('Connect');
    final submit = RaftButton(
      key: const ValueKey('mcp-model-connect-submit'),
      label: submitLabel,
      busy: _saving,
      onPressed: _saving || !_ready ? null : _submit,
    );
    return RaftDialog.card(
      title: title,
      onClose: widget.onClose,
      closeEnabled: !_saving,
      contentKey: const ValueKey('mcp-model-connect-dialog'),
      footer: RaftButtonWrap(
        children: [
          RaftButton(
            key: const ValueKey('mcp-model-connect-cancel'),
            label: tr(oauthHandoff ? 'Close' : 'Cancel'),
            uiVariant: RaftButtonVariant.ghost,
            onPressed: _saving ? null : widget.onClose,
          ),
          submit,
        ],
      ),
      sheetCommit: submit,
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftGapColumn(
          gap: RaftSpace.x3,
          children: [
            if (oauthHandoff)
              RaftBanner(
                key: const ValueKey('mcp-model-connect-desktop'),
                description: tr('Sign in from Raft in your web browser.'),
                status: RaftBannerRecipeStatus.info,
                size: RaftBannerRecipeSize.sm,
              )
            else ...[
              if (_failure.message case final error?)
                RaftBanner(
                  key: const ValueKey('mcp-model-connect-error'),
                  description: error,
                  status: RaftBannerRecipeStatus.warning,
                  size: RaftBannerRecipeSize.sm,
                ),
              if (_canShared && _canPersonal) ...[
                Text(
                  tr('Whose account'),
                  style: RaftTokens.of(context)
                      .scale(RaftTypeScale.subhead, weight: FontWeight.w600),
                ),
                RaftRadioGroup<String>(
                  value: _kind,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _kind = value),
                  children: [
                    RaftRadioGroupItem<String>(
                      key: const ValueKey('mcp-model-connect-kind-shared'),
                      value: 'shared',
                      enabled: !_saving,
                      child: Text(sharedLabel),
                    ),
                    RaftRadioGroupItem<String>(
                      key: const ValueKey('mcp-model-connect-kind-personal'),
                      value: 'personal',
                      enabled: !_saving,
                      child: Text(tr('My account')),
                    ),
                  ],
                ),
              ],
              if (!(_kind == 'shared' && _replacing)) ...[
                Text(
                  tr('For which agents'),
                  style: RaftTokens.of(context)
                      .scale(RaftTypeScale.subhead, weight: FontWeight.w600),
                ),
                if (_kind == 'shared')
                  Text(
                    _adding
                        ? tr("Choose which agents use it once it's added.")
                        : tr('All agents (you can exclude some later)'),
                    key: ValueKey(
                      _adding
                          ? 'mcp-model-connect-add-shared'
                          : 'mcp-model-connect-all-agents',
                    ),
                    style: RaftTokens.of(context).scale(RaftTypeScale.callout),
                  )
                else ...[
                  if (items.length >= _searchFrom)
                    RaftSearchInput(
                      controller: search,
                      focusNode: searchFocus,
                      hint: tr('Search agents'),
                      clearLabel: tr('Clear search'),
                      onChanged: (_) => setState(() {}),
                      onClear: () => setState(search.clear),
                    ),
                  if (visible.isEmpty)
                    RaftAppEditorFootnote(
                      items.isEmpty ? 'No agents yet' : 'No matching agents',
                    )
                  else
                    RaftListRowGroup(
                      children: [
                        for (final item in visible)
                          RaftListRow(
                            key: ValueKey(
                              'mcp-model-connect-agent-${item.agentId}',
                            ),
                            variant: RaftListRowVariant.plain,
                            disabled: _saving,
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                    if (!_agentIds.remove(item.agentId)) {
                                      _agentIds.add(item.agentId);
                                    }
                                  }),
                            children: [
                              RaftListRowBody(
                                children: [
                                  RaftListRowTitle(item.name, localize: false),
                                ],
                              ),
                              RaftCheckbox(
                                key: ValueKey(
                                  'mcp-model-connect-check-${item.agentId}',
                                ),
                                value: _agentIds.contains(item.agentId),
                                semanticLabel: item.name,
                                onChanged: _saving
                                    ? null
                                    : (next) => setState(() {
                                        if (next) {
                                          _agentIds.add(item.agentId);
                                        } else {
                                          _agentIds.remove(item.agentId);
                                        }
                                      }),
                              ),
                            ],
                          ),
                      ],
                    ),
                  Text(
                    tr(
                      'Anyone who talks to these agents can use them to act in your account.',
                    ),
                    key: const ValueKey('mcp-model-connect-acts-as-you'),
                    style: RaftTokens.of(context).scale(
                      RaftTypeScale.footnote,
                      color: RaftTokens.of(context).muted,
                    ),
                  ),
                ],
              ],
              if (_headers && _kind == 'shared') ...[
                for (final name in widget.headerNames)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RaftSpace.x2),
                    child: RaftField(
                      label: name,
                      child: RaftTextInput(
                        key: ValueKey('mcp-model-connect-key-$name'),
                        controller: _keys[name],
                        enabled: !_saving,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                Text(
                  tr('The key is kept on the server and never shown again.'),
                  style: RaftTokens.of(context).scale(
                    RaftTypeScale.footnote,
                    color: RaftTokens.of(context).muted,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
