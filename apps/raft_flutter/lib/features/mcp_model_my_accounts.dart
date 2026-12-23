// Settings › 我授权的账号 in the MCP account model (Web v1.71.2
// features/settings/authorizedAccounts/McpModelMyAccounts.tsx): the viewer's
// own accounts, one row each (the App, its sign-in identity, who has it),
// 改 (the App's own 账号 at that row) and 收回 (taken off every Agent and
// removed, the confirmation saying where the Agents go). `fallback` (today's
// Connected accounts) shows only while the Server says the model is off.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/managed_mcp_apps.dart' show mcpAppError;
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_read.dart';
import '../data/mcp_account_model_view.dart';
import '../data/raft_location.dart' show RaftLocation;
import '../data/source_list_format.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'integrations_views.dart' show integrationInitials;
import 'mcp_model_words.dart';

class McpModelMyAccounts extends StatefulWidget {
  const McpModelMyAccounts({
    super.key,
    required this.workspace,
    required this.api,
    required this.fallback,
  });

  final WorkspaceController workspace;
  final McpAccountModelApi api;

  /// Today's Connected accounts: shown while the Server says the model is off.
  final Widget fallback;

  @override
  State<McpModelMyAccounts> createState() => _McpModelMyAccountsState();
}

class _McpModelMyAccountsState extends State<McpModelMyAccounts> {
  late final String _serverId = widget.workspace.server?.id ?? '';
  late final McpModelReadController<List<McpModelMyAccount>> _model;

  McpModelMyAccount? _revoking;
  McpModelAccountsView? _revokeView;
  bool _revokeLookupFailed = false;

  @override
  void initState() {
    super.initState();
    _model = McpModelReadController<List<McpModelMyAccount>>(
      client: widget.workspace.client,
      serverId: _serverId,
      key: _serverId,
      fetcher: widget.api.fetchMyAccounts,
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

  String _nameOf(String agentId) {
    final directory = widget.workspace.services.entityDirectory;
    final rows = directory.rows(WorkspaceEntityKind.agents);
    final lookup = mcpModelAgentLookup([
      for (final row in rows)
        McpModelStoreAgent(
          id: '${row['id']}',
          name: '${row['name'] ?? ''}',
          displayName: row['displayName'] as String?,
          avatarUrl: row['avatarUrl'] as String?,
          managedByAppInstallId: row['managedByAppInstallId'] as String?,
        ),
    ]);
    return lookup(agentId).name;
  }

  String _names(List<String> ids) => joinConjunction([
    for (final id in ids) _nameOf(id),
  ], chinese: Localizations.localeOf(context).languageCode == 'zh');

  Future<void> _revoke(McpModelMyAccount account) async {
    setState(() {
      _revoking = account;
      _revokeView = null;
      _revokeLookupFailed = false;
    });
    try {
      final view = await widget.api.fetchAccounts(account.app.id);
      if (mounted && _revoking?.accountId == account.accountId) {
        setState(() => _revokeView = view);
      }
    } catch (_) {
      if (mounted && _revoking?.accountId == account.accountId) {
        setState(() => _revokeLookupFailed = true);
      }
    }
  }

  String _revokeLines() {
    final account = _revoking;
    if (account == null) return '';
    if (_revokeView case final view?) {
      return mcpModelAfterRemovalWords(
        context,
        view,
        account.agentIds,
        account.app.name,
        _nameOf,
      ).join(' ');
    }
    if (_revokeLookupFailed) {
      return account.agentIds.isEmpty
          ? ''
          : raftFormat(context, 'Given to {names}', {
              'names': _names(account.agentIds),
            });
    }
    return '';
  }

  /// Deletes the account; null when it worked, else the message to show.
  Future<String?> _confirmRevoke() async {
    final account = _revoking;
    if (account == null) return null;
    try {
      await widget.api.deleteAccount(account.accountId);
    } catch (failure) {
      return mcpAppError(failure);
    }
    if (mounted) setState(() => _revoking = null);
    await _model.reload();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final read = _model.read;
    switch (read) {
      case McpModelReadOff<List<McpModelMyAccount>>():
        return widget.fallback;
      case McpModelReadLoading<List<McpModelMyAccount>>():
        return const SizedBox.shrink();
      case McpModelReadError<List<McpModelMyAccount>>():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RaftSeparator(),
            const SizedBox(height: RaftSpace.x3),
            RaftBanner(
              key: const ValueKey('mcp-model-my-accounts-failed'),
              description: raftText(context, "Couldn't load the accounts."),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
            ),
            const SizedBox(height: RaftSpace.x2),
            RaftButton(
              key: const ValueKey('mcp-model-my-accounts-retry'),
              label: raftText(context, 'Retry'),
              tone: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.md,
              onPressed: () => _model.reload(),
            ),
          ],
        );
      case McpModelReadReady<List<McpModelMyAccount>>(:final data):
        if (data.isEmpty) return const SizedBox.shrink();
        return _section(context, data);
    }
  }

  Widget _section(BuildContext context, List<McpModelMyAccount> accounts) {
    final slug = widget.workspace.server?.string('slug').trim();
    final revoking = _revoking;
    return Column(
      key: const ValueKey('mcp-model-my-accounts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        const RaftSeparator(),
        const SizedBox(height: RaftSpace.x1),
        Text(
          raftText(context, "Accounts I've authorized"),
          style: RaftTokens.of(context)
              .scale(RaftTypeScale.subhead, weight: FontWeight.w600),
        ),
        RaftListRowGroup(
          children: [
            for (final account in accounts)
              _MyAccountRow(
                account: account,
                nameOf: _nameOf,
                onEdit: () => widget.workspace.navigation.navigate(
                  RaftLocation.fromUri(
                    mcpModelAccountsLocation(
                      slug == null || slug.isEmpty ? null : slug,
                      appId: account.app.id,
                      account: account.accountId,
                    ),
                  ),
                ),
                onRevoke: () => _revoke(account),
              ),
          ],
        ),
        if (revoking != null)
          _RevokeConfirm(
            title: raftFormat(context, 'Revoke your {app} account?', {
              'app': revoking.app.name,
            }),
            message: () {
              final lines = _revokeLines();
              if (lines.isNotEmpty) return lines;
              if (_revokeView == null && !_revokeLookupFailed) {
                return raftText(context, 'Loading…');
              }
              if (revoking.agentIds.isEmpty) {
                return raftText(context, "It isn't given to any agent.");
              }
              return '';
            }(),
            confirmLabel: raftText(context, 'Revoke'),
            onConfirm: _confirmRevoke,
            onClose: () => setState(() => _revoking = null),
          ),
      ],
    );
  }
}

class _MyAccountRow extends StatelessWidget {
  const _MyAccountRow({
    required this.account,
    required this.nameOf,
    required this.onEdit,
    required this.onRevoke,
  });

  final McpModelMyAccount account;
  final String Function(String) nameOf;
  final VoidCallback onEdit;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final label = account.label?.trim() ?? '';
    final expired = account.status == McpModelAccountStatus.needsSignIn;
    final description = [
      account.agentIds.isNotEmpty
          ? raftFormat(context, 'Given to {names}', {
              'names': joinConjunction([
                for (final id in account.agentIds) nameOf(id),
              ], chinese: Localizations.localeOf(context).languageCode == 'zh'),
            })
          : raftText(context, 'Not given to any agent yet'),
      if (expired) raftText(context, 'Sign-in expired'),
    ].join(' · ');
    final initials = RaftAvatarInitials(
      integrationInitials(account.app.name),
      size: RaftAvatarSize.md,
    );
    final logo = account.app.logoUrl;
    return RaftListRow(
      key: ValueKey('mcp-model-my-account-${account.accountId}'),
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        RaftAvatar(
          name: account.app.name,
          uiSize: RaftAvatarSize.md,
          content: logo == null || logo.trim().isEmpty
              ? initials
              : RaftSizedImage.avatar(
                  logo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => initials,
                ),
        ),
        RaftListRowBody(
          children: [
            RaftListRowTitle(account.app.name, localize: false),
            if (label.isNotEmpty) RaftListRowSubtitle(label, localize: false),
            RaftListRowDescription(description, wrap: true),
          ],
        ),
        RaftButton(
          key: ValueKey('mcp-model-my-account-edit-${account.accountId}'),
          label: raftText(context, 'Adjust'),
          tone: RaftButtonRecipeVariant.outline,
          size: RaftButtonRecipeSize.md,
          semanticLabel: raftFormat(context, 'Adjust {account}', {
            'account': account.app.name,
          }),
          onPressed: onEdit,
        ),
        RaftButton(
          key: ValueKey('mcp-model-my-account-revoke-${account.accountId}'),
          label: raftText(context, 'Revoke'),
          uiVariant: RaftButtonVariant.ghost,
          size: RaftButtonRecipeSize.md,
          semanticLabel: raftFormat(context, 'Revoke my {app} account', {
            'app': account.app.name,
          }),
          onPressed: onRevoke,
        ),
      ],
    );
  }
}

/// The revoke confirmation: stays open, saying why, when the revoke is refused.
class _RevokeConfirm extends StatefulWidget {
  const _RevokeConfirm({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onConfirm,
    required this.onClose,
  });

  final String title;
  final String message;
  final String confirmLabel;

  /// Runs the revoke; null when it worked, else the message to show.
  final Future<String?> Function() onConfirm;
  final VoidCallback onClose;

  @override
  State<_RevokeConfirm> createState() => _RevokeConfirmState();
}

class _RevokeConfirmState extends State<_RevokeConfirm> {
  bool _saving = false;
  final _failure = CauseNotice();

  Future<void> _confirm() async {
    setState(() {
      _saving = true;
      _failure.clear();
    });
    final error = await widget.onConfirm();
    if (!mounted) return;
    if (error == null) {
      widget.onClose();
      return;
    }
    setState(() {
      _saving = false;
      _failure.raise(error);
    });
  }

  @override
  Widget build(BuildContext context) {
    final confirm = RaftButton(
      key: const ValueKey('mcp-model-my-account-revoke-confirm'),
      label: widget.confirmLabel,
      tone: RaftButtonRecipeVariant.danger,
      busy: _saving,
      onPressed: _saving ? null : _confirm,
    );
    return RaftDialog.card(
      title: widget.title,
      onClose: widget.onClose,
      closeEnabled: !_saving,
      contentKey: const ValueKey('mcp-model-my-account-revoke-dialog'),
      footer: RaftButtonWrap(
        children: [
          RaftButton(
            label: raftText(context, 'Cancel'),
            uiVariant: RaftButtonVariant.ghost,
            onPressed: _saving ? null : widget.onClose,
          ),
          confirm,
        ],
      ),
      sheetCommit: confirm,
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftGapColumn(
          gap: RaftSpace.x3,
          children: [
            if (_failure.message case final error?)
              RaftBanner(
                description: error,
                status: RaftBannerRecipeStatus.warning,
                size: RaftBannerRecipeSize.sm,
              )
            else if (widget.message.isNotEmpty)
              Text(
                widget.message,
                style: RaftTokens.of(context).scale(RaftTypeScale.callout),
              ),
          ],
        ),
      ),
    );
  }
}
