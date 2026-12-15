import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_install_expectation.dart';
import '../data/cause_notice.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'connected_app_consent.dart';
import 'management_support.dart';

class ConnectedAppPromptTextPanel extends StatefulWidget {
  const ConnectedAppPromptTextPanel({
    super.key,
    required this.workspace,
    required this.clientId,
    required this.service,
    this.onPendingText,
    this.onConfirmed,
    this.published = false,
  });

  final WorkspaceController workspace;
  final String clientId;
  final String? service;
  final ValueChanged<ConnectedAppPromptText>? onPendingText;
  final VoidCallback? onConfirmed;
  final bool published;

  @override
  State<ConnectedAppPromptTextPanel> createState() =>
      _ConnectedAppPromptTextPanelState();
}

class _ConnectedAppPromptTextPanelState
    extends State<ConnectedAppPromptTextPanel> {
  static const _changed =
      'The text changed while you were looking at it. Review the current text, then try again.';
  late final authority = pageIdentity(widget.workspace);
  late final issue = CauseNotice(scope: () => pageIdentity(widget.workspace));
  Map<String, dynamic> state = {};
  bool busy = false;

  bool get current => mounted && authority == pageIdentity(widget.workspace);
  String get path => '/integrations/clients/${widget.clientId}/prompt-text';
  String get snapshot => 'app-prompt-text:${widget.clientId}';
  RaftClient get client => widget.workspace.client;
  String tr(String message) => raftText(context, message);

  @override
  void initState() {
    super.initState();
    state = managementMap(
      readPageSnapshot(widget.workspace, snapshot)?['state'],
    );
    read(first: true);
  }

  void accept(Map<String, dynamic> next) {
    setState(() => state = next);
    writePageSnapshot(widget.workspace, snapshot, authority, {'state': next});
  }

  Future<void> read({bool first = false}) async {
    Map<String, dynamic> next;
    try {
      next = managementMap(await client.get(path));
    } on RaftApiException {
      next = {};
    }
    if (!current) return;
    accept(next);
    final pending = text(next['pending']);
    if (first && pending != null) widget.onPendingText?.call(pending);
  }

  ConnectedAppPromptText? text(Object? raw) =>
      ConnectedAppPromptText.read(raw, service: widget.service);

  Future<void> confirm(String revision) async {
    if (!current || busy) return;
    setState(() {
      busy = true;
      issue.clear();
    });
    try {
      await client.request(
        'PUT',
        '$path/confirm',
        data: {'expected_revision_id': revision},
      );
      if (current) {
        accept({...state, 'local_confirmed_revision_id': revision});
        widget.onConfirmed?.call();
      }
    } catch (error) {
      if (!current) return;
      if (error is RaftApiException && isAppPermissionsChanged(error)) {
        final moved = error.details['current_text_revision_id'];
        if (moved is String && moved != revision) {
          final fields = managementMap(error.details['current_text']);
          if (text(fields) != null) {
            accept({
              ...state,
              'current': {...fields, 'id': moved},
            });
          } else {
            await read();
          }
          if (current) setState(() => issue.raise(tr(_changed)));
          return;
        }
      }
      final message = userErrorText(
        error,
        fallback: "Couldn't confirm the text.",
        where: path,
      );
      setState(() => issue.raise(tr(message)));
    } finally {
      if (current) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!current || state.isEmpty) return const SizedBox.shrink();
    final active = managementMap(state['current']);
    final pending = managementMap(state['pending']);
    final rejected = managementMap(state['rejected']);
    final activeText = text(active);
    final pendingText = text(pending);
    final activeId = active['id'];
    const pendingBadge = 'Text update pending Raft review';
    final comparison = ConnectedAppPromptComparison(
      before: activeText,
      after: pendingText,
      beforeTitle: 'Live now',
      afterTitle: 'Submitted for review',
    );
    final message = issue.message;
    final needsConfirmation =
        activeId is String &&
        activeText != null &&
        activeId != state['local_confirmed_revision_id'];
    final rejectedText = pendingText == null ? text(rejected) : null;
    if (!widget.published &&
        pendingText == null &&
        rejectedText == null &&
        !needsConfirmation) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        if (widget.published)
          RaftBanner(
            live: false,
            status: RaftBannerRecipeStatus.info,
            description: tr(
              "This app is published, so changes to its name, description and When to use go through Raft review first, then each Server's admins confirm them. Until then, agents keep using the last confirmed text.",
            ),
          ),
        if (pendingText != null) ...[_badge(pendingBadge), comparison],
        if (rejectedText != null) ...[
          RaftBanner(
            live: false,
            description: raftFormat(
              context,
              'Raft rejected the text update, so agents keep using the last confirmed text. Reason: {reason}',
              {'reason': rejected['reject_reason'] ?? ''},
            ),
          ),
          ConnectedAppPromptTextBlock(
            title: 'Rejected text',
            text: rejectedText,
          ),
        ],
        if (needsConfirmation) ...[
          RaftBanner(
            live: false,
            description: tr(
              "An agent changed the text this app adds to agent prompts. Until an admin confirms it, agents keep using the last confirmed version. Confirmed text reaches each agent the next time it starts.",
            ),
            action: widget.workspace.can('manageIntegrations')
                ? RaftButton(
                    label: tr(busy ? 'Confirming...' : 'Confirm text'),
                    tone: RaftButtonRecipeVariant.outline,
                    onPressed: busy ? null : () => confirm(activeId),
                  )
                : null,
          ),
          ConnectedAppPromptTextBlock(
            title: 'After you confirm',
            text: activeText,
          ),
        ],
        if (message != null) RaftErrorBanner(message),
      ],
    );
  }

  Widget _badge(String label) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: RaftBadge(
      label: tr(label),
      appearance: RaftBadgeRecipeAppearance.soft,
      variant: RaftBadgeRecipeVariant.warning,
    ),
  );
}
