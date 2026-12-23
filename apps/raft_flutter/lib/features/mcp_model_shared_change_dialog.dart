// 设为默认 or 移除 on a shared account (Web v1.71.2
// components/settings/mcpApps/accountModel/McpModelSharedChangeDialog.tsx):
// asks the server first what it would do (?dryRun=1), then confirms with that
// impact in sentences. Nothing affected: the plain question alone.

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/managed_mcp_apps.dart' show mcpAppError;
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_view.dart';
import 'mcp_model_words.dart';

typedef _DryRun = ({McpSharedAccountChange? change, String? error});

bool _isStaleWrite(Object error) =>
    error is RaftApiException && (error.status == 404 || error.status == 403);

class McpModelSharedChangeDialog extends StatefulWidget {
  const McpModelSharedChangeDialog({
    super.key,
    required this.api,
    required this.kind,
    required this.account,
    required this.view,
    required this.appName,
    required this.nameOf,
    required this.onDone,
    required this.onStale,
    required this.onClose,
  });

  final McpAccountModelApi api;
  final McpModelSharedChangeKind kind;
  final McpModelSharedAccount account;

  /// For the other shared accounts (`hasDefault`, `othersRemain`, the name).
  final McpModelAccountsView view;
  final String appName;
  final String Function(String) nameOf;
  final void Function(
    McpModelSharedChangeKind kind,
    McpSharedAccountChange change,
  )
  onDone;

  /// A refusal because it changed meanwhile: say so and re-read.
  final Future<void> Function() onStale;
  final VoidCallback onClose;

  @override
  State<McpModelSharedChangeDialog> createState() =>
      _McpModelSharedChangeDialogState();
}

class _McpModelSharedChangeDialogState
    extends State<McpModelSharedChangeDialog> {
  _DryRun dry = (change: null, error: null);
  bool loading = true;
  bool saving = false;
  final _failure = CauseNotice();

  bool get makeDefault => widget.kind == McpModelSharedChangeKind.makeDefault;

  @override
  void initState() {
    super.initState();
    _dryRun();
  }

  Future<McpSharedAccountChange> _write({required bool dryRun}) async {
    final id = widget.account.accountId;
    if (makeDefault) {
      final change = await widget.api.putDefaultAccount(id, dryRun: dryRun);
      return change;
    }
    final change = await widget.api.deleteAccount(id, dryRun: dryRun);
    return change ??
        McpSharedAccountChange(
          accountId: id,
          dryRun: dryRun,
          impact: McpSharedAccountImpact.empty,
        );
  }

  Future<void> _dryRun() async {
    try {
      final change = await _write(dryRun: true);
      if (!mounted) return;
      setState(() {
        dry = (change: change, error: null);
        loading = false;
      });
    } catch (failure) {
      if (!mounted) return;
      if (_isStaleWrite(failure)) {
        await widget.onStale();
        return;
      }
      setState(() {
        dry = (change: null, error: mcpAppError(failure));
        loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    if (saving || dry.change == null) return;
    setState(() {
      saving = true;
      _failure.clear();
    });
    try {
      final change = await _write(dryRun: false);
      if (!mounted) return;
      widget.onDone(widget.kind, change);
    } catch (failure) {
      if (!mounted) return;
      if (_isStaleWrite(failure)) {
        await widget.onStale();
        return;
      }
      setState(() {
        saving = false;
        _failure.raise(mcpAppError(failure));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String tr(String text) => raftText(context, text);
    final accounts = mcpModelSharedAccounts(widget.view);
    final accountId = widget.account.accountId;
    final lines = dry.change == null
        ? const <String>[]
        : mcpModelImpactPlanWords(
            context,
            kind: widget.kind,
            change: dry.change!,
            appName: widget.appName,
            hasDefault: accounts.any(
              (item) => item.isDefault && item.accountId != accountId,
            ),
            othersRemain: accounts.any((item) => item.accountId != accountId),
            leavesWithoutAccount: widget.account.removalLeavesWithoutAccount,
            nameOf: widget.nameOf,
          );
    final loses = (dry.change?.impact.lostAccess ?? 0) > 0;
    final accountName = mcpModelSharedAccountNameWords(
      context,
      widget.account,
      accounts,
      widget.view.authMode,
      widget.nameOf,
    );
    final title = raftFormat(
      context,
      makeDefault ? 'Make “{account}” the default?' : 'Remove “{account}”?',
      {'account': accountName},
    );
    final confirm = RaftButton(
      key: ValueKey(
        makeDefault
            ? 'mcp-model-make-default-confirm'
            : 'mcp-model-remove-confirm',
      ),
      label: makeDefault ? tr('Make default') : tr('Remove'),
      tone: makeDefault
          ? (loses
                ? RaftButtonRecipeVariant.warning
                : RaftButtonRecipeVariant.primary)
          : RaftButtonRecipeVariant.danger,
      busy: saving,
      onPressed: loading || dry.change == null || saving ? null : _confirm,
    );
    return RaftDialog.card(
      title: title,
      onClose: widget.onClose,
      closeEnabled: !saving,
      contentKey: ValueKey(
        makeDefault ? 'mcp-model-make-default' : 'mcp-model-remove-shared',
      ),
      footer: RaftButtonWrap(
        children: [
          RaftButton(
            label: tr('Cancel'),
            uiVariant: RaftButtonVariant.ghost,
            onPressed: saving ? null : widget.onClose,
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
            if (_failure.message case final message?)
              RaftBanner(
                key: const ValueKey('mcp-model-shared-change-error'),
                description: message,
                size: RaftBannerRecipeSize.sm,
              ),
            if (dry.error case final message?)
              RaftBanner(
                key: const ValueKey('mcp-model-shared-change-failed'),
                description: message,
                status: RaftBannerRecipeStatus.warning,
                size: RaftBannerRecipeSize.sm,
              )
            else if (loading)
              Align(
                alignment: Alignment.centerLeft,
                child: RaftAppEditorFootnote(tr('Loading…')),
              )
            else
              for (final line in lines)
                Text(
                  line,
                  style: RaftTokens.of(context).scale(RaftTypeScale.callout),
                ),
          ],
        ),
      ),
    );
  }
}
