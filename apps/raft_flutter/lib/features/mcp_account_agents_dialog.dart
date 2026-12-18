// Who uses one account of an MCP App (Web 1.45 McpAccountEditAgentsDialog
// with McpAccountAgentPicker): the Agents the viewer can find
// (`GET /mcp/apps/:id/account-agents`), a checkbox each, and on every row what
// choosing it does. Save replaces the account's Agents
// (`PUT /mcp/connections/:id/agents`, only `agentIds`: the default is never
// set here), then turns the App on for chosen Agents that don't have it (a
// team account: pinning never grants the App).
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/managed_mcp_apps.dart';
import '../data/mcp_accounts.dart';
import '../data/workspace_controller.dart';
import 'management_support.dart';

/// Search shows from this many Agents (`MCP_PICKER_SEARCH_FROM`).
const _searchFrom = 9;

class McpAccountAgentsDialog extends StatefulWidget {
  const McpAccountAgentsDialog({
    super.key,
    required this.workspace,
    required this.appId,
    required this.appName,
    required this.connectionId,
    required this.kind,
    required this.accountLabel,
    required this.isDefault,
    required this.initial,
    required this.onSaved,
    required this.onClose,
  });

  final WorkspaceController workspace;
  final String appId, appName, connectionId, accountLabel;
  final McpAccountKind kind;

  /// A team account that is the App's default.
  final bool isDefault;

  /// The Agents the account is given (personal) or pinned to it (team).
  final Set<String> initial;
  final VoidCallback onSaved, onClose;

  @override
  State<McpAccountAgentsDialog> createState() => _McpAccountAgentsState();
}

class _McpAccountAgentsState extends State<McpAccountAgentsDialog> {
  late final api = McpAccountsApi(ManagedMcpAppsApi(widget.workspace.client));

  /// The server and session this dialog was opened for: an answer or a
  /// write under any other is dropped.
  late final scope = pageIdentity(widget.workspace);
  late final _notice = CauseNotice(scope: () => pageIdentity(widget.workspace));
  late final chosen = {...widget.initial};
  final search = TextEditingController();
  final searchFocus = FocusNode();
  List<McpAccountAgent>? agents;
  bool saving = false;

  String? get error => _notice.message;
  set error(String? message) => _notice.raise(message);
  bool get live => mounted && pageIdentity(widget.workspace) == scope;
  bool get shared => widget.kind == McpAccountKind.shared;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await api.accountAgents(widget.appId);
      if (live) setState(() => agents = rows);
    } catch (failure) {
      if (live) setState(() => error = mcpAppErrorOrNull(failure));
    }
  }

  Future<void> _save() async {
    final agents = this.agents;
    if (!live || saving || agents == null) return;
    final summary = mcpPickerSummary(
      widget.kind,
      widget.connectionId,
      agents,
      chosen,
    );
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await api.setAgents(widget.connectionId, [...chosen]);
      if (!live) return;
      // One Agent at a time, each only while the server is still this one:
      // a switch mid-way must not turn the App on over there.
      for (final agent in summary.needsEnable) {
        if (!shared) break;
        await api.enable(widget.appId, agent.agentId);
        if (!live) return;
      }
      widget.onSaved();
    } catch (failure) {
      if (live) setState(() => error = mcpAppErrorOrNull(failure));
    } finally {
      if (live) setState(() => saving = false);
    }
  }

  void _toggle(String agentId, bool on) => setState(() {
    chosen.remove(agentId);
    if (on) chosen.add(agentId);
  });

  ({String name, String? description}) _agent(String id) {
    final agent = widget.workspace.services.entityDirectory.agent(id);
    final name = agent?['displayName'] ?? agent?['name'];
    final description = agent?['description'];
    return (
      name: name is String && name.isNotEmpty
          ? name
          : id.substring(0, id.length < 8 ? id.length : 8),
      description: description is String && description.trim().isNotEmpty
          ? description.trim()
          : null,
    );
  }

  /// What choosing the row does, as words on it (McpAccountAgentPicker
  /// `noteLines`).
  List<String> _notes(McpPickerRow row, {required bool locked}) {
    String f(String text, [Map<String, Object?> values = const {}]) =>
        raftFormat(context, text, values);
    final lines = <String>[];
    final elsewhere = row.elsewhere;
    if (elsewhere case McpElsewherePersonal(:final grant)) {
      final owner = grant.ownerDisplayName ?? f('another member');
      if (row.personalSignedOut) {
        lines.add(
          grant.isViewer
              ? f(
                  "Your account is signed out; this agent can't use the App until you sign in again",
                )
              : f(
                  "{owner}'s account is signed out; this agent can't use the App until they sign in again",
                  {'owner': owner},
                ),
        );
      } else if (!row.personalTakesPriority &&
          !grant.usable &&
          !grant.isViewer) {
        lines.add(
          f("{owner}'s account no longer works; saving switches it to yours", {
            'owner': owner,
          }),
        );
      } else if (row.personalTakesPriority) {
        lines.add(
          grant.isViewer
              ? f('Your own account takes priority')
              : f("{owner}'s own account takes priority", {'owner': owner}),
        );
      } else {
        lines.add(
          grant.isViewer
              ? f('Uses your other account')
              : f("Uses {owner}'s account", {'owner': owner}),
        );
      }
    } else if (elsewhere case McpElsewhereShared(:final name)) {
      lines.add(
        f('Uses {account}', {'account': name ?? f('another team account')}),
      );
    }
    if (row.agent.appExplicitlyOff) {
      lines.add(
        f(
          shared && !locked
              ? 'The App is turned off for this agent; saving turns it on'
              : 'The App is turned off for this agent',
        ),
      );
    } else if (row.needsApp && !locked) {
      lines.add(f("Doesn't have this App yet; saving turns it on"));
    }
    return lines;
  }

  RaftListRow _row(McpAccountAgent agent) {
    final row = McpPickerRow(widget.kind, widget.connectionId, agent);
    final on = chosen.contains(agent.agentId);
    final locked = row.locked(on);
    final (:name, :description) = _agent(agent.agentId);
    final change = saving || locked
        ? null
        : (bool next) => _toggle(agent.agentId, next);
    return RaftListRow(
      key: ValueKey('mcp-account-picker-row-${agent.agentId}'),
      variant: RaftListRowVariant.plain,
      disabled: locked,
      onPressed: change == null ? null : () => change(!on),
      children: [
        RaftListRowBody(
          children: [
            RaftFlowRow(
              gapX: RaftSpace.x1_5,
              gapY: RaftSpace.x1,
              children: [
                RaftListRowTitle(name, localize: false),
                if (agent.inExternalChannels)
                  RaftBadge(
                    label: raftText(context, 'In external channels'),
                    variant: RaftBadgeRecipeVariant.information,
                  ),
              ],
            ),
            if (description != null)
              RaftListRowSubtitle(description, localize: false),
            for (final line in _notes(row, locked: locked))
              RaftListRowDescription(line, wrap: true),
          ],
        ),
        RaftCheckbox(
          key: ValueKey('mcp-account-picker-check-${agent.agentId}'),
          value: on,
          indeterminate: !on && row.mixed,
          semanticLabel: name,
          onChanged: change,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String tr(String text) => raftText(context, text);
    final agents = this.agents;
    final query = search.text.trim().toLowerCase();
    final visible = [
      for (final agent in agents ?? const <McpAccountAgent>[])
        if (query.isEmpty ||
            _agent(agent.agentId).name.toLowerCase().contains(query))
          agent,
    ];
    final summary = agents == null
        ? null
        : mcpPickerSummary(widget.kind, widget.connectionId, agents, chosen);
    String names(List<McpAccountAgent> list) =>
        [for (final agent in list) _agent(agent.agentId).name].join(', ');
    final title = tr(
      shared ? 'Who uses the team account' : 'Who uses your account',
    );
    final save = RaftButton(
      key: const ValueKey('mcp-account-edit-save'),
      label: tr('Save'),
      busy: saving,
      onPressed: agents == null || saving ? null : _save,
    );
    return RaftDialog.card(
      title: title,
      onClose: widget.onClose,
      closeEnabled: !saving,
      contentKey: const ValueKey('mcp-account-edit-dialog'),
      footer: RaftButtonWrap(
        children: [
          RaftButton(
            label: tr('Cancel'),
            uiVariant: RaftButtonVariant.ghost,
            onPressed: saving ? null : widget.onClose,
          ),
          save,
        ],
      ),
      sheetCommit: save,
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftGapColumn(
          gap: RaftSpace.x3,
          children: [
            RaftDialogDescription(
              raftFormat(context, '{app} · {account}', {
                'app': widget.appName,
                'account': widget.accountLabel,
              }),
            ),
            if (shared && widget.isDefault)
              const RaftAppEditorFootnote(
                'This is the default: agents without an account picked use it.',
              ),
            if (error case final message?) RaftConnectedAppsError(message),
            if (agents == null) ...[
              if (error == null) const Center(child: RaftSpinner()),
            ] else ...[
              if (agents.length >= _searchFrom)
                RaftSearchInput(
                  controller: search,
                  focusNode: searchFocus,
                  hint: tr('Search agents by name'),
                  clearLabel: tr('Clear search'),
                  onChanged: (_) => setState(() {}),
                  onClear: () => setState(search.clear),
                ),
              if (visible.isEmpty)
                RaftAppEditorFootnote(
                  agents.isEmpty ? 'No agents' : 'No agents match',
                )
              else
                RaftListRowGroup(children: [for (final a in visible) _row(a)]),
              if (summary case (:final needsEnable, moved: _)
                  when needsEnable.isNotEmpty)
                RaftAppEditorFootnote(
                  raftFormat(context, 'Also turns {app} on for {names}.', {
                    'app': widget.appName,
                    'names': names(needsEnable),
                  }),
                ),
              if (summary case (:final moved, needsEnable: _)
                  when moved.isNotEmpty)
                RaftAppEditorFootnote(
                  raftFormat(context, '{names} will move to this account.', {
                    'names': names(moved),
                  }),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
