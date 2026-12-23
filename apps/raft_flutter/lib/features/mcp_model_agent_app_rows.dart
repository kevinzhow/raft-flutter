// The MCP Apps on an Agent's 应用 tab in the account model (Web v1.71.2
// components/settings/mcpApps/accountModel/McpModelAgentAppRows.tsx): one row
// per App the viewer can see, saying which account the Agent uses for it,
// each a link to that App's 账号 at the account's row; a switch only where
// the server says the viewer may turn the App off or on for this Agent.
// `fallback` (today's rows, with their writes) shows only while the Server
// says the model is off.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_read.dart';
import '../data/mcp_account_model_view.dart';
import '../data/raft_location.dart' show RaftLocation;
import '../data/workspace_controller.dart';
import 'integrations_views.dart' show integrationInitials;
import 'mcp_model_words.dart';

class McpModelAgentAppRows extends StatefulWidget {
  const McpModelAgentAppRows({
    super.key,
    required this.workspace,
    required this.api,
    required this.agentId,
    required this.agentName,
    required this.fallback,
  });

  final WorkspaceController workspace;
  final McpAccountModelApi api;
  final String agentId;

  /// The Agent's name, for the switch's name and an admin's exclusion line.
  final String agentName;

  /// Today's rows (with their writes): shown while the model is off.
  final List<Widget> fallback;

  @override
  State<McpModelAgentAppRows> createState() => _McpModelAgentAppRowsState();
}

class _McpModelAgentAppRowsState extends State<McpModelAgentAppRows> {
  late final McpModelReadController<List<McpModelAgentApp>> _model;

  @override
  void initState() {
    super.initState();
    _model = McpModelReadController<List<McpModelAgentApp>>(
      client: widget.workspace.client,
      serverId: widget.workspace.server?.id ?? '',
      key: widget.agentId,
      fetcher: () => widget.api.fetchAgentApps(widget.agentId),
    )..addListener(_changed);
    unawaited(_model.start());
  }

  @override
  void dispose() {
    _model.removeListener(_changed);
    _model.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final read = _model.read;
    switch (read) {
      case McpModelReadOff<List<McpModelAgentApp>>():
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.fallback,
        );
      case McpModelReadLoading<List<McpModelAgentApp>>():
        return const SizedBox.shrink();
      case McpModelReadError<List<McpModelAgentApp>>():
        return RaftListRow(
          key: const ValueKey('mcp-model-agent-apps-load-failed'),
          variant: RaftListRowVariant.plain,
          interactive: false,
          children: [
            RaftListRowBody(
              children: [
                RaftListRowDescription(
                  raftText(context, "Couldn't load this Agent's MCP Apps."),
                  wrap: true,
                ),
              ],
            ),
            RaftButton(
              key: const ValueKey('mcp-model-agent-apps-retry'),
              label: raftText(context, 'Retry'),
              tone: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.md,
              onPressed: () => _model.reload(),
            ),
          ],
        );
      case McpModelReadReady<List<McpModelAgentApp>>(:final data):
        final slug = widget.workspace.server?.string('slug').trim();
        final viewerUserId = widget.workspace.client.user?.id;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final app in data)
              _AgentAppRow(
                key: ValueKey('mcp-model-agent-app-${app.appId}'),
                api: widget.api,
                app: app,
                agentId: widget.agentId,
                agentName: widget.agentName,
                viewerUserId: viewerUserId,
                onOpen: () => widget.workspace.navigation.navigate(
                  RaftLocation.fromUri(
                    mcpModelAccountsLocation(
                      slug == null || slug.isEmpty ? null : slug,
                      appId: app.appId,
                      account: _accountParamOf(app.uses),
                    ),
                  ),
                ),
                onChanged: _model.reload,
              ),
          ],
        );
    }
  }
}

/// The account row an Agent's row points at: the default shared one
/// (`shared`), a named shared one or a personal one by id, or none.
String? _accountParamOf(McpModelAgentUses uses) => switch (uses) {
  McpModelAgentUsesShared() =>
    mcpModelUsesNamedShared(uses) ? uses.accountId : 'shared',
  McpModelAgentUsesPersonal(:final accountId) when accountId.isNotEmpty =>
    accountId,
  _ => null,
};

bool _isExcluded(McpModelAgentUses uses) =>
    uses is McpModelAgentUsesNone && uses.reason == 'excluded';

/// Which account the Agent uses, in its row's words (Web `agentAppLineOf`).
String? _agentAppLine(
  BuildContext context,
  McpModelAgentApp app,
  String agentName,
  String? viewerUserId,
) {
  final uses = app.uses;
  switch (uses) {
    case McpModelAgentUsesShared():
      if (!mcpModelUsesNamedShared(uses)) {
        return raftText(context, 'On the shared account');
      }
      final label = uses.label?.trim() ?? '';
      return label.isNotEmpty
          ? raftFormat(context, 'On the shared account ({label})', {
              'label': label,
            })
          : raftText(context, 'On a shared account named for it');
    case McpModelAgentUsesPersonal(:final ownerUserId, :final ownerDisplayName):
      if (ownerUserId != null && ownerUserId == viewerUserId) {
        return raftText(context, 'On my account');
      }
      return raftFormat(context, "On {owner}'s account", {
        'owner': mcpModelPersonWords(context, ownerDisplayName),
      });
    case McpModelAgentUsesNone(:final reason, :final setBy):
      final who = app.creatorOff
          ? McpExclusionSetBy.creator
          : app.adminExcluded
          ? McpExclusionSetBy.admin
          : (app.setBy ?? setBy);
      if (reason == 'excluded' && who == McpExclusionSetBy.creator) {
        return raftText(context, 'Turned off');
      }
      if (reason == 'excluded' &&
          who == McpExclusionSetBy.admin &&
          !app.canUnexclude) {
        return raftFormat(context, 'An admin excluded {agent} from this App.', {
          'agent': agentName,
        });
      }
      return switch (reason) {
        'excluded' => raftText(context, "Can't use: excluded"),
        'no_shared_account' => raftText(context, "Can't use: no account"),
        'app_disabled' => raftText(context, "Can't use: App turned off"),
        _ => raftText(context, "Can't use"),
      };
    case McpModelAgentUsesNoSignIn():
      return raftText(context, 'No sign-in needed');
    case McpModelAgentUsesUnknown():
      return null;
  }
}

class _AgentAppRow extends StatefulWidget {
  const _AgentAppRow({
    super.key,
    required this.api,
    required this.app,
    required this.agentId,
    required this.agentName,
    required this.viewerUserId,
    required this.onOpen,
    required this.onChanged,
  });

  final McpAccountModelApi api;
  final McpModelAgentApp app;
  final String agentId;
  final String agentName;
  final String? viewerUserId;
  final VoidCallback onOpen;
  final Future<void> Function() onChanged;

  @override
  State<_AgentAppRow> createState() => _AgentAppRowState();
}

class _AgentAppRowState extends State<_AgentAppRow> {
  bool? _pending;
  final _failure = CauseNotice();

  Future<void> _toggle(bool next) async {
    setState(() {
      _pending = next;
      _failure.clear();
    });
    try {
      if (next) {
        await widget.api.deleteAgentExclusion(widget.app.appId, widget.agentId);
      } else {
        await widget.api.putAgentExclusion(widget.app.appId, widget.agentId);
      }
      // What it is now is the server's: read it again, never inferred.
      await widget.onChanged();
    } catch (failure) {
      // Changed meanwhile (gone, already back on, or now an admin's): what
      // holds now is the answer, not a failure.
      if (isMcpExclusionStale(failure)) {
        await widget.onChanged();
      } else if (mounted) {
        setState(
          () => _failure.raise(raftText(context, "Couldn't save. Try again.")),
        );
      }
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final name = app.app.name;
    final line = _agentAppLine(
      context,
      app,
      widget.agentName,
      widget.viewerUserId,
    );
    final expired = app.status == McpModelAccountStatus.needsSignIn;
    final description = line == null
        ? null
        : [line, if (expired) raftText(context, 'Sign-in expired')].join(' · ');
    final on = !(app.excluded ?? _isExcluded(app.uses));
    final switchable = on ? app.canExclude : app.canUnexclude;
    final openLabel = raftFormat(context, '{app} accounts', {'app': name});
    final initials = RaftAvatarInitials(
      integrationInitials(name),
      size: RaftAvatarSize.md,
    );
    final logo = app.app.logoUrl;
    final leading = RaftAvatar(
      name: name,
      uiSize: RaftAvatarSize.md,
      content: logo == null || logo.trim().isEmpty
          ? initials
          : RaftSizedImage.avatar(
              logo,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => initials,
            ),
    );
    final body = RaftListRowBody(
      children: [
        RaftListRowTitle(name, localize: false),
        if (description != null)
          RaftListRowDescription(description, wrap: true),
        if (_failure.message case final failed?)
          RaftListRowDescription(failed, wrap: true),
      ],
    );
    if (!switchable) {
      return RaftListRow(
        key: ValueKey('mcp-model-agent-app-row-${app.appId}'),
        variant: RaftListRowVariant.plain,
        semanticLabel: openLabel,
        onPressed: widget.onOpen,
        children: [leading, body, const RaftListRowChevron()],
      );
    }
    return RaftListRow(
      key: ValueKey('mcp-model-agent-app-row-${app.appId}'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        leading,
        body,
        RaftSwitch(
          key: ValueKey('mcp-model-agent-app-switch-${app.appId}'),
          value: _pending ?? on,
          enabled: _pending == null,
          semanticLabel: raftFormat(context, '{agent} can use {app}', {
            'agent': widget.agentName,
            'app': name,
          }),
          onChanged: _toggle,
        ),
        RaftButton(
          key: ValueKey('mcp-model-agent-app-open-${app.appId}'),
          label: openLabel,
          glyph: RaftGlyph.chevronRight,
          uiVariant: RaftButtonVariant.ghost,
          size: RaftButtonRecipeSize.md,
          semanticLabel: openLabel,
          onPressed: widget.onOpen,
        ),
      ],
    );
  }
}
