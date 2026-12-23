// App detail › 账号 in the MCP account model (Web v1.71.2
// components/settings/mcpApps/accountModel/McpModelAccountsSection.tsx): one
// row per account, the shared ones first, then people's own, 「连接账号」 while
// there is something left to connect, and 「成员可以连接自己的账号」 for App
// managers. Every button follows the server's answer.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/managed_mcp_apps.dart' show McpAuthKind, mcpAppError;
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_view.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'mcp_model_agent_choice_dialog.dart';
import 'mcp_model_agent_items.dart';
import 'mcp_model_connect_dialog.dart';
import 'mcp_model_shared_change_dialog.dart';
import 'icu_message.dart';
import 'mcp_model_words.dart';
import 'management_support.dart';
import '../platform/content_links.dart';

bool _isStale(Object error) =>
    error is RaftApiException && (error.status == 404 || error.status == 403);

sealed class _Dialog {
  const _Dialog();
}

final class _ConnectOpen extends _Dialog {
  const _ConnectOpen({this.initialKind, this.replaceAccountId});

  final String? initialKind;
  final String? replaceAccountId;
}

final class _ExclusionsOpen extends _Dialog {
  const _ExclusionsOpen();
}

final class _GiveOpen extends _Dialog {
  const _GiveOpen(this.account);

  final McpModelPersonalAccount account;
}

final class _NamedOpen extends _Dialog {
  const _NamedOpen(this.accountId, this.initial);

  final String accountId;
  final List<String> initial;
}

final class _TakeBackOpen extends _Dialog {
  const _TakeBackOpen(this.account, this.agentId);

  final McpModelPersonalAccount account;
  final String agentId;
}

final class _TakeOffOpen extends _Dialog {
  const _TakeOffOpen(this.accountId, this.agentId);

  final String accountId;
  final String agentId;
}

final class _SharedChangeOpen extends _Dialog {
  const _SharedChangeOpen(this.kind, this.account);

  final McpModelSharedChangeKind kind;
  final McpModelSharedAccount account;
}

final class _RemovePersonalOpen extends _Dialog {
  const _RemovePersonalOpen(this.account);

  final McpModelPersonalAccount account;
}

/// One action of an account row: its words, its glyph and what it does.
class _RowAction {
  const _RowAction({
    required this.label,
    required this.testId,
    required this.onSelect,
    this.glyph,
    this.ariaLabel,
  });

  final String label;
  final String testId;
  final VoidCallback onSelect;
  final RaftGlyph? glyph;
  final String? ariaLabel;
}

class McpModelAccountsSection extends StatefulWidget {
  const McpModelAccountsSection({
    super.key,
    required this.workspace,
    required this.api,
    required this.appId,
    required this.appName,
    required this.view,
    required this.headerNames,
    required this.onReload,
  });

  final WorkspaceController workspace;
  final McpAccountModelApi api;
  final String appId;
  final String appName;
  final McpModelAccountsView view;

  /// An API-key App's header names, for a shared account's key.
  final List<String> headerNames;
  final Future<void> Function() onReload;

  @override
  State<McpModelAccountsSection> createState() =>
      McpModelAccountsSectionState();
}

class McpModelAccountsSectionState extends State<McpModelAccountsSection>
    with WidgetsBindingObserver {
  _Dialog? _dialog;
  final _noticeText = CauseNotice();
  bool _showWarningTone = false;
  final _errorNotice = CauseNotice();
  bool _showAll = false;
  bool _busy = false;

  /// Waiting for an OAuth sign-in done in the system browser (the Web handoff).
  bool _signInWaiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _signInWaiting) {
      unawaited(_finishSignIn());
    }
  }

  McpModelAccountsView get _view => widget.view;

  String? get _error => _errorNotice.message;

  void _raiseError(String? message) => _errorNotice.raise(message);

  void _raiseNotice(List<String> lines, {bool warning = false}) {
    _showWarningTone = warning;
    _noticeText.raise(lines.join('\n'));
  }

  void _clearNotices() {
    _errorNotice.clear();
    _noticeText.clear();
  }

  // ── lookups ────────────────────────────────────────────────────────────

  List<McpModelAgentItem> _agentItems(Set<String> ticked) => mcpModelAgentItems(
    _allAgentIds,
    _lookup,
    ticked,
    note: (id) => _setByLine(id),
  );

  List<String> get _allAgentIds {
    final ids = [for (final agent in _view.agents) agent.agentId];
    final known = ids.toSet();
    return [
      ...ids,
      ..._view.excludedAgentIds.where((id) => !known.contains(id)),
    ];
  }

  McpModelAgentInfo Function(String) get _lookup {
    final directory = widget.workspace.services.entityDirectory;
    final rows = directory.rows(WorkspaceEntityKind.agents);
    return mcpModelAgentLookup([
      for (final row in rows)
        McpModelStoreAgent(
          id: '${row['id']}',
          name: '${row['name'] ?? ''}',
          displayName: row['displayName'] as String?,
          avatarUrl: row['avatarUrl'] as String?,
          managedByAppInstallId: row['managedByAppInstallId'] as String?,
        ),
    ]);
  }

  String _nameOf(String agentId) => _lookup(agentId).name;

  /// Who turned the App off for an Agent, where its creator did (Web
  /// `setByLine`).
  String? _setByLine(String agentId) {
    McpExclusionSetBy? setBy;
    if (_view.exclusions.isNotEmpty) {
      setBy = _view.exclusions
          .where((exclusion) => exclusion.agentId == agentId)
          .firstOrNull
          ?.setBy;
    } else {
      final agent = _view.agents
          .where((item) => item.agentId == agentId)
          .firstOrNull;
      if (agent?.uses case final McpModelAgentUsesNone uses
          when uses.reason == 'excluded') {
        setBy = uses.setBy;
      }
    }
    return setBy == McpExclusionSetBy.creator
        ? raftText(context, 'Turned off by its creator')
        : null;
  }

  // ── flows ──────────────────────────────────────────────────────────────

  void _open(_Dialog? next) => setState(() {
    _dialog = next;
    _raiseError(null);
  });

  void _closeDialog() => setState(() => _dialog = null);

  void _stale() {
    setState(() {
      _dialog = null;
      _raiseError(null);
      _raiseNotice([
        raftText(context, 'The list was updated: someone just changed it.'),
      ]);
    });
    unawaited(widget.onReload());
  }

  Future<void> _runWrite(Future<void> Function() write) async {
    setState(() {
      _busy = true;
      _clearNotices();
    });
    try {
      await write();
      await widget.onReload();
    } catch (failure) {
      if (!mounted) return;
      if (_isStale(failure)) {
        _stale();
      } else {
        setState(() => _raiseError(mcpAppError(failure)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// OAuth sign-in is finished in the system browser on the Web App page,
  /// like the rest of this client's MCP sign-ins (Web's own desktop handoff).
  Future<void> _startSignIn() async {
    setState(() {
      _raiseError(null);
      _signInWaiting = true;
    });
    try {
      final origin = ContentLinks.originFor(widget.workspace.client.origin);
      final slug = widget.workspace.server?.string('slug').trim();
      final target = mcpModelAccountsLocation(slug, appId: widget.appId);
      await managementLaunch(origin.resolve(target.toString()).toString());
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _signInWaiting = false;
        _raiseError(mcpAppError(failure));
      });
    }
  }

  Future<void> _finishSignIn() async {
    setState(() => _signInWaiting = false);
    await widget.onReload();
  }

  Future<void> _saveExclusions(List<String> included) async {
    final kept = included.toSet();
    await _runWrite(() async {
      await widget.api.putExclusions(widget.appId, [
        for (final id in _allAgentIds)
          if (!kept.contains(id)) id,
      ]);
    });
  }

  Future<void> _saveGive(String accountId, List<String> agentIds) async {
    McpGiveOutcome? outcome;
    try {
      final result = await widget.api.putAccountAgents(accountId, agentIds);
      outcome = result.outcome;
    } catch (failure) {
      if (_isStale(failure)) {
        _stale();
        return;
      }
      rethrow;
    }
    if (!mounted) return;
    final lines = mcpGiveOutcomeWords(context, outcome, _nameOf);
    setState(() {
      if (lines.isEmpty) {
        _noticeText.clear();
      } else {
        _raiseNotice(lines);
      }
    });
    await widget.onReload();
  }

  Future<void> _saveMembersCanConnect(bool value) async {
    await _runWrite(() async {
      await widget.api.putMembersCanConnect(widget.appId, value);
    });
  }

  void _sharedChangeDone(
    McpModelSharedChangeKind kind,
    McpSharedAccountChange change,
  ) {
    setState(() {
      _dialog = null;
      _raiseNotice(
        mcpModelSharedChangeDoneWords(context, kind, change, widget.appName),
      );
    });
    unawaited(widget.onReload());
  }

  void _connected(McpGiveOutcome? outcome, {String? addedSharedAccountId}) {
    setState(() {
      _raiseError(null);
      _dialog = addedSharedAccountId != null
          ? _NamedOpen(addedSharedAccountId, const [])
          : null;
      _raiseNotice(
        outcome != null
            ? mcpGiveOutcomeWords(context, outcome, _nameOf)
            : [raftText(context, 'Connected.')],
      );
    });
    unawaited(widget.onReload());
  }

  void _sharedTaken() {
    setState(() {
      _dialog = null;
      _raiseError(null);
      _raiseNotice([
        raftText(
          context,
          'Someone else just set up the shared account. The accounts are up to date now.',
        ),
      ], warning: true);
    });
    unawaited(widget.onReload());
  }

  // ── build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final noSignIn = view.authMode == McpAuthKind.none;
    final oauth = view.authMode == McpAuthKind.oauth;
    final sharedAccounts = mcpModelSharedAccounts(view);
    final ordered = mcpModelPersonalOrder(view.personal);
    final folded = !_showAll && ordered.length > mcpModelPersonalShown;
    final shownPersonal = folded
        ? ordered.sublist(0, mcpModelPersonalShown)
        : ordered;
    final empty = !noSignIn && sharedAccounts.isEmpty && view.personal.isEmpty;
    final noDefault =
        !noSignIn &&
        sharedAccounts.isNotEmpty &&
        !sharedAccounts.any((account) => account.isDefault);
    final canFixDefault = sharedAccounts.any(
      (account) => account.canMakeDefault,
    );
    final connectKinds = mcpModelConnectKinds(view);
    final canConnect = connectKinds.shared || connectKinds.personal;
    final connectButton = noSignIn || empty || !canConnect
        ? null
        : Align(
            alignment: Alignment.centerLeft,
            child: RaftButton(
              key: const ValueKey('mcp-model-connect'),
              label: raftText(context, 'Connect account'),
              tone: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.md,
              onPressed: _busy ? null : () => _open(const _ConnectOpen()),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        Text(
          raftText(context, noSignIn ? 'Agents' : 'Accounts'),
          key: const ValueKey('mcp-model-accounts-heading'),
          style: RaftTokens.of(context)
              .scale(RaftTypeScale.subhead, weight: FontWeight.w600),
        ),
        if (_error case final error?)
          RaftBanner(
            key: const ValueKey('mcp-model-error'),
            description: error,
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
          ),
        if (_noticeText.message case final notice?)
          RaftBanner(
            key: const ValueKey('mcp-model-outcome'),
            description: notice,
            status: _showWarningTone
                ? RaftBannerRecipeStatus.warning
                : RaftBannerRecipeStatus.info,
            size: RaftBannerRecipeSize.sm,
          ),
        if (_signInWaiting)
          _SignInWaiting(
            appName: widget.appName,
            onOpenInBrowser: _startSignIn,
            onCancel: () => setState(() => _signInWaiting = false),
          ),
        if (noDefault)
          Text(
            raftFormat(
              context,
              canFixDefault
                  ? 'No default shared account: new agents and agents not named on one can\'t use {app}. Choose Make default in a shared account\'s ⋯ menu.'
                  : 'No default shared account: new agents and agents not named on one can\'t use {app}.',
              {'app': widget.appName},
            ),
            key: const ValueKey('mcp-model-no-default'),
            style: RaftTokens.of(context).scale(
              RaftTypeScale.footnote,
              color: RaftTokens.of(context).muted,
            ),
          ),
        if (noSignIn)
          RaftListRowGroup(
            children: [
              RaftListRow(
                key: const ValueKey('mcp-model-no-sign-in-row'),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  RaftListRowBody(
                    children: [
                      RaftListRowTitle(
                        mcpModelReachWords(
                          context,
                          view.excludedAgentIds,
                          _nameOf,
                        ),
                        localize: false,
                      ),
                    ],
                  ),
                  if (view.can.manageExclusions)
                    RaftButton(
                      key: const ValueKey('mcp-model-no-sign-in-edit'),
                      label: raftText(context, 'Choose agents'),
                      tone: RaftButtonRecipeVariant.outline,
                      size: RaftButtonRecipeSize.md,
                      onPressed: _busy
                          ? null
                          : () => _open(const _ExclusionsOpen()),
                    ),
                ],
              ),
            ],
          )
        else if (empty)
          RaftListRowGroup(
            children: [
              RaftListRow(
                key: const ValueKey('mcp-model-empty'),
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  RaftListRowBody(
                    children: [
                      RaftListRowDescription(
                        raftFormat(
                          context,
                          'No accounts yet. Agents can\'t use {app}.',
                          {'app': widget.appName},
                        ),
                        wrap: true,
                      ),
                    ],
                  ),
                  if (canConnect)
                    RaftButton(
                      key: const ValueKey('mcp-model-connect'),
                      label: raftText(context, 'Connect account'),
                      tone: RaftButtonRecipeVariant.outline,
                      size: RaftButtonRecipeSize.md,
                      onPressed: _busy
                          ? null
                          : () => _open(const _ConnectOpen()),
                    ),
                ],
              ),
            ],
          )
        else
          RaftListRowGroup(
            children: [
              if (sharedAccounts.isEmpty)
                _SharedNoneRow(
                  view: view,
                  appName: widget.appName,
                  busy: _busy,
                  onConnect: () =>
                      _open(const _ConnectOpen(initialKind: 'shared')),
                ),
              for (final account in sharedAccounts) ..._sharedRows(account),
              for (final account in shownPersonal)
                ..._personalRows(account, oauth),
              if (folded)
                RaftListRow(
                  key: const ValueKey('mcp-model-show-all'),
                  variant: RaftListRowVariant.plain,
                  onPressed: () => setState(() => _showAll = true),
                  children: [
                    RaftListRowBody(
                      children: [
                        RaftListRowTitle(
                          icuText(
                            context,
                            "{count, plural, one {# more person's account} other {# more people's accounts}}",
                            {'count': ordered.length - mcpModelPersonalShown},
                          ),
                          localize: false,
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ?connectButton,
        if (!noSignIn && view.can.manageExclusions)
          _MembersCanConnectRow(
            appId: widget.appId,
            value: view.membersCanConnect,
            onChanged: _saveMembersCanConnect,
          ),
        ?_dialogBuilder(),
      ],
    );
  }

  Widget? _dialogBuilder() {
    final dialog = _dialog;
    if (dialog == null) return null;
    final view = _view;
    switch (dialog) {
      case _ConnectOpen(:final initialKind, :final replaceAccountId):
        return McpModelConnectDialog(
          workspace: widget.workspace,
          api: widget.api,
          appId: widget.appId,
          appName: widget.appName,
          view: view,
          headerNames: widget.headerNames,
          initialKind: initialKind,
          replaceAccountId: replaceAccountId,
          onConnected: _connected,
          onSharedTaken: _sharedTaken,
          onOAuthStart: _startSignIn,
          onClose: _closeDialog,
        );
      case _ExclusionsOpen():
        final excluded = view.excludedAgentIds.toSet();
        final initial = [
          for (final id in _allAgentIds)
            if (!excluded.contains(id)) id,
        ];
        final noSignIn = view.authMode == McpAuthKind.none;
        return McpModelAgentChoiceDialog(
          title: noSignIn
              ? raftFormat(context, 'Agents that can use {app}', {
                  'app': widget.appName,
                })
              : raftText(context, 'Agents that use the shared account'),
          note: noSignIn
              ? raftFormat(context, 'New agents can use {app} too.', {
                  'app': widget.appName,
                })
              : raftText(context, 'New agents use the shared account too.'),
          items: _agentItems(initial.toSet()),
          initial: initial,
          onSave: _saveExclusions,
          onClose: _closeDialog,
          testId: 'mcp-model-exclusions-dialog',
        );
      case _GiveOpen(:final account):
        final initial = [for (final agent in account.agents) agent.agentId];
        return McpModelAgentChoiceDialog(
          title: raftText(context, 'Agents that use my account'),
          note: raftText(
            context,
            'Anyone who talks to these agents can use them to act in your account.',
          ),
          items: _agentItems(initial.toSet()),
          initial: initial,
          requireOne: false,
          onSave: (ids) => _saveGive(account.accountId, ids),
          onClose: _closeDialog,
          testId: 'mcp-model-give-dialog',
        );
      case _NamedOpen(:final accountId, :final initial):
        return McpModelAgentChoiceDialog(
          title: raftText(context, 'Agents that use this shared account'),
          note: raftText(
            context,
            'Only the agents you choose use it. New agents don\'t.',
          ),
          items: _agentItems(initial.toSet()),
          initial: initial,
          onSave: (ids) => _saveGive(accountId, ids),
          onClose: _closeDialog,
          testId: 'mcp-model-named-dialog',
        );
      case _SharedChangeOpen(:final kind, :final account):
        return McpModelSharedChangeDialog(
          api: widget.api,
          kind: kind,
          account: account,
          view: view,
          appName: widget.appName,
          nameOf: _nameOf,
          onDone: _sharedChangeDone,
          onStale: () async => _stale(),
          onClose: _closeDialog,
        );
      case _TakeOffOpen(:final accountId, :final agentId):
        return _Confirm(
          title: raftFormat(
            context,
            'Stop {agent} using this shared account?',
            {'agent': _nameOf(agentId)},
          ),
          message: mcpModelAfterRemovalWords(
            context,
            view,
            [agentId],
            widget.appName,
            _nameOf,
            leaving: accountId,
          ).join(' '),
          confirmLabel: raftText(context, 'Stop using this account'),
          destructive: true,
          testId: 'mcp-model-take-off-confirm',
          onConfirm: () => _runWrite(
            () => widget.api.deleteAccountAgent(accountId, agentId),
          ),
          onClose: _closeDialog,
        );
      case _TakeBackOpen(:final account, :final agentId):
        final owner = mcpModelPersonWords(context, account.owner.displayName);
        final lines = [
          raftFormat(context, '{owner} will be told.', {'owner': owner}),
          ...mcpModelAfterRemovalWords(
            context,
            view,
            [agentId],
            widget.appName,
            _nameOf,
          ),
        ];
        return _Confirm(
          title: raftFormat(context, 'Stop {agent} using {owner}\'s account?', {
            'agent': _nameOf(agentId),
            'owner': owner,
          }),
          message: lines.join(' '),
          confirmLabel: raftText(context, 'Stop using this account'),
          destructive: true,
          testId: 'mcp-model-take-back-confirm',
          onConfirm: () => _runWrite(
            () => widget.api.deleteAccountAgent(account.accountId, agentId),
          ),
          onClose: _closeDialog,
        );
      case _RemovePersonalOpen(:final account):
        final owner = mcpModelPersonWords(context, account.owner.displayName);
        final title = account.isMine
            ? raftFormat(context, 'Remove my {app} account?', {
                'app': widget.appName,
              })
            : raftFormat(context, 'Remove {owner}\'s {app} account?', {
                'owner': owner,
                'app': widget.appName,
              });
        final after = mcpModelAfterRemovalWords(
          context,
          view,
          [for (final agent in account.agents) agent.agentId],
          widget.appName,
          _nameOf,
        );
        return _Confirm(
          title: title,
          message: after.isEmpty
              ? raftText(context, 'It isn\'t given to any agent.')
              : after.join(' '),
          confirmLabel: raftText(context, 'Remove'),
          destructive: true,
          testId: 'mcp-model-remove-confirm',
          onConfirm: () =>
              _runWrite(() => widget.api.deleteAccount(account.accountId)),
          onClose: _closeDialog,
        );
    }
  }

  List<Widget> _sharedRows(McpModelSharedAccount account) {
    final view = _view;
    final oauth = view.authMode == McpAuthKind.oauth;
    final expired = account.status == McpModelAccountStatus.needsSignIn;
    final label = oauth ? _trimmed(account.label) : null;
    final suffix = account.isDefault ? '' : '-${account.accountId}';
    final accounts = mcpModelSharedAccounts(view);
    final accountName = mcpModelSharedAccountNameWords(
      context,
      account,
      accounts,
      view.authMode,
      _nameOf,
    );
    final alone = accounts.length <= 1;
    final canEdit = account.isDefault
        ? view.can.manageExclusions
        : account.canEditAgents;
    final edit = canEdit
        ? _RowAction(
            label: raftText(context, 'Choose agents'),
            ariaLabel: account.isDefault && alone
                ? raftFormat(
                    context,
                    "Choose agents for {app}'s shared account",
                    {'app': widget.appName},
                  )
                : raftFormat(
                    context,
                    "Choose agents for {app}'s shared account {account}",
                    {'app': widget.appName, 'account': accountName},
                  ),
            glyph: RaftGlyph.usersRound,
            testId: 'mcp-model-shared-edit$suffix',
            onSelect: account.isDefault
                ? () => _open(const _ExclusionsOpen())
                : () => _open(
                    _NamedOpen(account.accountId, [
                      for (final agent in account.agents) agent.agentId,
                    ]),
                  ),
          )
        : null;
    final makeDefault = !account.isDefault && account.canMakeDefault
        ? _RowAction(
            label: raftText(context, 'Make default'),
            glyph: RaftGlyph.star,
            testId: 'mcp-model-shared-make-default$suffix',
            onSelect: () => _open(
              _SharedChangeOpen(McpModelSharedChangeKind.makeDefault, account),
            ),
          )
        : null;
    final signIn = account.canSignIn && oauth
        ? _RowAction(
            label: raftText(context, 'Sign in again'),
            glyph: RaftGlyph.logIn,
            testId: mcpModelSharedSignInAgainId(account),
            onSelect: _startSignIn,
          )
        : null;
    final replace =
        view.authMode == McpAuthKind.headers && view.can.connectShared
        ? _RowAction(
            label: raftText(context, 'Replace the shared account'),
            glyph: RaftGlyph.keyRound,
            testId: 'mcp-model-shared-replace$suffix',
            onSelect: () => _open(
              _ConnectOpen(
                initialKind: 'shared',
                replaceAccountId: account.accountId,
              ),
            ),
          )
        : null;
    final remove = account.canRemove
        ? _RowAction(
            label: raftText(context, 'Remove'),
            glyph: RaftGlyph.trash2,
            testId: 'mcp-model-shared-remove$suffix',
            onSelect: () => _open(
              _SharedChangeOpen(
                account.isDefault
                    ? McpModelSharedChangeKind.removeDefault
                    : McpModelSharedChangeKind.removeNamed,
                account,
              ),
            ),
          )
        : null;
    final actions = <_RowAction?>[
      ...(expired
          ? [signIn, edit, makeDefault, replace, remove]
          : [edit, makeDefault, signIn, replace, remove]),
    ].whereType<_RowAction>().toList();
    final listed = account.isDefault
        ? const <McpModelSharedAgent>[]
        : [
            for (final agent in account.agents)
              if (agent.block != null ||
                  (agent.canTakeOff && !account.canEditAgents))
                agent,
          ];
    final description = [
      mcpModelSharedRowWords(context, account, view.excludedAgentIds, _nameOf),
      if (expired) raftText(context, 'Sign-in expired'),
    ].join(' · ');
    return [
      RaftListRow(
        key: ValueKey('mcp-model-shared-row-${account.accountId}'),
        variant: RaftListRowVariant.plain,
        interactive: false,
        children: [
          RaftListRowBody(
            children: [
              RaftFlowRow(
                gapX: RaftSpace.x2,
                gapY: RaftSpace.x1,
                children: [
                  RaftListRowTitle(
                    raftText(context, 'Shared account'),
                    localize: false,
                  ),
                  if (account.isDefault)
                    RaftBadge(
                      key: const ValueKey('mcp-model-shared-default'),
                      label: raftText(context, 'Default'),
                      variant: RaftBadgeRecipeVariant.information,
                    ),
                ],
              ),
              if (label != null) RaftListRowSubtitle(label, localize: false),
              RaftListRowDescription(description, wrap: true),
            ],
          ),
          _RowActions(accountName: accountName, actions: actions, busy: _busy),
        ],
      ),
      for (final agent in listed)
        _GivenAgentRow(
          accountId: account.accountId,
          agentId: agent.agentId,
          name: _nameOf(agent.agentId),
          avatarUrl: _lookup(agent.agentId).avatarUrl,
          canTakeBack: agent.canTakeOff && !account.canEditAgents,
          note: switch (agent.block) {
            McpModelSharedAgentBlock.creator => raftText(
              context,
              'Its creator turned this App off',
            ),
            McpModelSharedAgentBlock.personal => raftText(
              context,
              'Uses its own account',
            ),
            McpModelSharedAgentBlock.other => raftText(
              context,
              'Can\'t use this account',
            ),
            null => null,
          },
          warning: agent.block == McpModelSharedAgentBlock.creator,
          busy: _busy,
          onTakeBack: () =>
              _open(_TakeOffOpen(account.accountId, agent.agentId)),
        ),
    ];
  }

  List<Widget> _personalRows(McpModelPersonalAccount account, bool oauth) {
    final expired = account.status == McpModelAccountStatus.needsSignIn;
    final ownerName = mcpModelPersonWords(context, account.owner.displayName);
    final title = account.isMine
        ? raftText(context, 'My account')
        : raftFormat(context, "{owner}'s account", {'owner': ownerName});
    final label = _trimmed(account.label);
    final edit = account.canEdit
        ? _RowAction(
            label: raftText(context, 'Choose agents'),
            ariaLabel: account.isMine
                ? raftFormat(context, 'Choose agents for my {app} account', {
                    'app': widget.appName,
                  })
                : raftFormat(
                    context,
                    "Choose agents for {owner}'s {app} account",
                    {'owner': ownerName, 'app': widget.appName},
                  ),
            glyph: RaftGlyph.usersRound,
            testId: 'mcp-model-personal-edit-${account.accountId}',
            onSelect: () => _open(_GiveOpen(account)),
          )
        : null;
    final signIn = account.canSignIn && oauth
        ? _RowAction(
            label: raftText(context, 'Sign in again'),
            glyph: RaftGlyph.logIn,
            testId: mcpModelPersonalSignInAgainId(account),
            onSelect: _startSignIn,
          )
        : null;
    final remove = account.canRemove
        ? _RowAction(
            label: raftText(context, 'Remove'),
            glyph: RaftGlyph.trash2,
            testId: 'mcp-model-personal-remove-${account.accountId}',
            onSelect: () => _open(_RemovePersonalOpen(account)),
          )
        : null;
    final actions = <_RowAction?>[
      ...(expired ? [signIn, edit, remove] : [edit, signIn, remove]),
    ].whereType<_RowAction>().toList();
    final given = [for (final agent in account.agents) agent.agentId];
    final description = [
      given.isNotEmpty
          ? raftFormat(context, 'Given to {names}', {
              'names': _names(context, given),
            })
          : raftText(context, 'Not given to any agent yet'),
      if (expired) raftText(context, 'Sign-in expired'),
    ].join(' · ');
    final listed = [
      for (final agent in account.agents)
        if (agent.block != null || (!account.isMine && agent.canTakeBack))
          agent,
    ];
    return [
      RaftListRow(
        key: ValueKey('mcp-model-personal-row-${account.accountId}'),
        variant: RaftListRowVariant.plain,
        interactive: false,
        children: [
          RaftListRowBody(
            children: [
              RaftListRowTitle(title, localize: false),
              if (label != null) RaftListRowSubtitle(label, localize: false),
              RaftListRowDescription(description, wrap: true),
            ],
          ),
          _RowActions(accountName: title, actions: actions, busy: _busy),
        ],
      ),
      for (final agent in listed)
        _GivenAgentRow(
          accountId: account.accountId,
          agentId: agent.agentId,
          name: _nameOf(agent.agentId),
          avatarUrl: _lookup(agent.agentId).avatarUrl,
          canTakeBack: !account.isMine && agent.canTakeBack,
          note: switch (agent.block) {
            McpModelGivenAgentBlock.admin => raftText(
              context,
              "Excluded, can't use this account",
            ),
            McpModelGivenAgentBlock.creator => raftText(
              context,
              "Its creator turned this App off, can't use this account",
            ),
            McpModelGivenAgentBlock.other => raftText(
              context,
              "Can't use this account",
            ),
            null => null,
          },
          warning: agent.block != null,
          busy: _busy,
          onTakeBack: () => _open(_TakeBackOpen(account, agent.agentId)),
        ),
    ];
  }

  String _names(BuildContext context, List<String> ids) {
    final short = [for (final id in ids) _nameOf(id)];
    return short.join(
      Localizations.localeOf(context).languageCode == 'zh' ? '、' : ', ',
    );
  }

  static String? _trimmed(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}

class _SharedNoneRow extends StatelessWidget {
  const _SharedNoneRow({
    required this.view,
    required this.appName,
    required this.busy,
    required this.onConnect,
  });

  final McpModelAccountsView view;
  final String appName;
  final bool busy;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) => RaftListRow(
    key: const ValueKey('mcp-model-shared-row-none'),
    variant: RaftListRowVariant.plain,
    interactive: false,
    children: [
      RaftListRowBody(
        children: [
          RaftListRowTitle(
            raftText(context, 'Shared account'),
            localize: false,
          ),
          RaftListRowDescription(
            '${raftText(context, 'No shared account yet')} · '
            '${raftFormat(context, "Other agents can't use {app}", {'app': appName})}',
            wrap: true,
          ),
        ],
      ),
      if (view.can.connectShared)
        RaftButton(
          key: const ValueKey('mcp-model-shared-connect'),
          label: raftText(context, 'Connect'),
          tone: RaftButtonRecipeVariant.outline,
          size: RaftButtonRecipeSize.md,
          onPressed: busy ? null : onConnect,
        ),
    ],
  );
}

class _RowActions extends StatelessWidget {
  const _RowActions({
    required this.accountName,
    required this.actions,
    required this.busy,
  });

  final String accountName;
  final List<_RowAction> actions;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final first = actions.first;
    final rest = actions.skip(1).toList();
    final button = RaftButton(
      key: ValueKey(first.testId),
      label: first.label,
      glyph: first.glyph,
      tone: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.md,
      semanticLabel: first.ariaLabel,
      onPressed: busy ? null : first.onSelect,
    );
    if (rest.isEmpty) return button;
    final more = raftFormat(context, 'More for {account}', {
      'account': accountName,
    });
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        RaftDropdownMenu(
          label: more,
          triggerBuilder: (context, focusNode, open) => RaftButton(
            key: ValueKey('${first.testId}-more'),
            label: more,
            glyph: RaftGlyph.ellipsisVertical,
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            semanticLabel: more,
            focusNode: focusNode,
            onPressed: busy ? null : open,
          ),
          entries: [
            for (final action in rest)
              RaftMenuEntry(
                label: action.label,
                glyph: action.glyph,
                onPressed: busy ? null : action.onSelect,
              ),
          ],
        ),
      ],
    );
  }
}

class _GivenAgentRow extends StatelessWidget {
  const _GivenAgentRow({
    required this.accountId,
    required this.agentId,
    required this.name,
    required this.avatarUrl,
    required this.canTakeBack,
    required this.note,
    required this.warning,
    required this.busy,
    required this.onTakeBack,
  });

  final String accountId;
  final String agentId;
  final String name;
  final String? avatarUrl;
  final bool canTakeBack;
  final String? note;
  final bool warning;
  final bool busy;
  final VoidCallback onTakeBack;

  @override
  Widget build(BuildContext context) => RaftListRow(
    key: ValueKey('mcp-model-given-agent-$agentId'),
    variant: RaftListRowVariant.plain,
    interactive: false,
    attached: true,
    children: [
      RaftAvatarSlot(
        name: name,
        slot: RaftAvatarSlotContext.listRow,
        agent: true,
        avatarUrl: avatarUrl,
      ),
      RaftListRowBody(
        children: [
          RaftListRowTitle(name, localize: false),
          if (note case final note?) RaftListRowDescription(note, wrap: true),
        ],
      ),
      if (canTakeBack)
        RaftButton(
          key: ValueKey('mcp-model-take-back-$agentId'),
          label: raftText(context, 'Stop using this account'),
          tone: RaftButtonRecipeVariant.outline,
          size: RaftButtonRecipeSize.md,
          semanticLabel: raftFormat(
            context,
            'Stop {agent} using this account',
            {'agent': name},
          ),
          onPressed: busy ? null : onTakeBack,
        ),
    ],
  );
}

class _MembersCanConnectRow extends StatefulWidget {
  const _MembersCanConnectRow({
    required this.appId,
    required this.value,
    required this.onChanged,
  });

  final String appId;
  final bool value;
  final Future<void> Function(bool value) onChanged;

  @override
  State<_MembersCanConnectRow> createState() => _MembersCanConnectRowState();
}

class _MembersCanConnectRowState extends State<_MembersCanConnectRow> {
  bool? _pending;
  bool _failed = false;

  Future<void> _change(bool next) async {
    setState(() {
      _pending = next;
      _failed = false;
    });
    try {
      await widget.onChanged(next);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) => RaftListRowGroup(
    children: [
      RaftListRow(
        key: const ValueKey('mcp-model-members-can-connect'),
        variant: RaftListRowVariant.plain,
        interactive: false,
        children: [
          RaftListRowBody(
            children: [
              RaftListRowTitle(
                raftText(context, 'Members can connect their own account'),
                localize: false,
              ),
              RaftListRowDescription(
                raftText(
                  context,
                  "When off, members can't connect their own account; accounts already in use keep working. Excluded agents also can no longer use this App through a member's account.",
                ),
                wrap: true,
              ),
              if (_failed)
                RaftListRowDescription(
                  raftText(context, "Couldn't save. Try again."),
                  wrap: true,
                ),
            ],
          ),
          RaftSwitch(
            key: const ValueKey('mcp-model-members-can-connect-switch'),
            value: _pending ?? widget.value,
            enabled: _pending == null,
            semanticLabel: raftText(
              context,
              'Members can connect their own account',
            ),
            onChanged: _change,
          ),
        ],
      ),
    ],
  );
}

class _SignInWaiting extends StatelessWidget {
  const _SignInWaiting({
    required this.appName,
    required this.onOpenInBrowser,
    required this.onCancel,
  });

  final String appName;
  final VoidCallback onOpenInBrowser;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: RaftSpace.x2,
    children: [
      RaftBanner(
        key: const ValueKey('mcp-model-sign-in-waiting'),
        description: raftText(
          context,
          'Sign in from Raft in your web browser.',
        ),
        status: RaftBannerRecipeStatus.info,
        size: RaftBannerRecipeSize.sm,
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: RaftSpace.x2,
        children: [
          RaftButton(
            key: const ValueKey('mcp-model-sign-in-open-browser'),
            label: raftText(context, 'Open in browser'),
            tone: RaftButtonRecipeVariant.outline,
            size: RaftButtonRecipeSize.md,
            onPressed: onOpenInBrowser,
          ),
          RaftButton(
            key: const ValueKey('mcp-model-sign-in-cancel'),
            label: raftText(context, 'Cancel'),
            uiVariant: RaftButtonVariant.ghost,
            onPressed: onCancel,
          ),
        ],
      ),
    ],
  );
}

/// A small confirmation dialog with an async action that stays open, saying
/// why, when the action is refused.
class _Confirm extends StatefulWidget {
  const _Confirm({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.testId,
    required this.onConfirm,
    required this.onClose,
    this.destructive = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String testId;
  final Future<void> Function() onConfirm;
  final VoidCallback onClose;
  final bool destructive;

  @override
  State<_Confirm> createState() => _ConfirmState();
}

class _ConfirmState extends State<_Confirm> {
  bool _saving = false;
  final _failure = CauseNotice();

  Future<void> _confirm() async {
    setState(() {
      _saving = true;
      _failure.clear();
    });
    try {
      await widget.onConfirm();
      if (mounted) widget.onClose();
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure.raise(mcpAppError(failure));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirm = RaftButton(
      key: ValueKey(widget.testId),
      label: widget.confirmLabel,
      tone: widget.destructive
          ? RaftButtonRecipeVariant.danger
          : RaftButtonRecipeVariant.primary,
      busy: _saving,
      onPressed: _saving ? null : _confirm,
    );
    return RaftDialog.card(
      title: widget.title,
      onClose: widget.onClose,
      closeEnabled: !_saving,
      contentKey: ValueKey('${widget.testId}-dialog'),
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
