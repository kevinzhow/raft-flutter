import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'server_data_privacy_section.dart' show serverDataExportMount;

/// Web `DeleteServerConfirmDialog`: the one delete-server confirmation (type
/// the slug to confirm), shared by the Settings danger zone and the blocking
/// server-setup footer so both doors to the same irreversible action ask the
/// same question. Deletes the current workspace when confirmed.
Future<void> confirmDeleteServer(
  BuildContext context,
  WorkspaceController w,
) async {
  final server = w.server;
  if (server == null) return;
  final matches = ValueNotifier(false);
  // ConfirmDialog onConfirm: the delete runs in the dialog (Deleting…), which
  // stays open with the error when it fails.
  await RaftConfirmDialog.show(
    context,
    RaftConfirmDialog(
      title: 'Delete server',
      confirmLabel: 'Delete server',
      loadingLabel: 'Deleting…',
      surfaceKey: const ValueKey('server-danger-dialog'),
      confirmKey: const Key('server-delete-confirm-button'),
      content: _DeleteServerConfirm(
        controller: w,
        name: server.name,
        slug: server.string('slug'),
        matches: matches,
      ),
      confirmEnabled: matches,
      onConfirm: () async {
        await w.client.exitServer(server.id, delete: true);
        w.sessionScope.revokeServer(server.id);
        await w.recoverMembership();
      },
    ),
  );
  matches.dispose();
}

/// SetupSessionFooter "Delete this server": owners only (Web
/// `useServerPermissions().isOwner`), and not while the step is busy. Null
/// hides the link.
VoidCallback? setupDeleteServerAction(
  BuildContext context,
  WorkspaceController w, {
  bool busy = false,
}) => w.server?.string('role') == 'owner' && !busy
    ? () => confirmDeleteServer(context, w)
    : null;

/// The setup surfaces' session links ("Switch server", owner-only "Delete this
/// server"); null when neither applies.
Widget? setupSessionActions(
  BuildContext context,
  WorkspaceController w, {
  required VoidCallback? onSwitchServer,
  required bool busy,
}) => onSwitchServer == null && !setupShowsDeleteServer(w)
    ? null
    : RaftCindySessionFooter(
        onSwitchServer: busy ? null : onSwitchServer,
        onDeleteServer: setupDeleteServerAction(context, w, busy: busy),
        showDeleteServer: setupShowsDeleteServer(w),
      );

/// Whether the setup footer shows the link at all (it stays visible, dimmed,
/// while a step is busy).
bool setupShowsDeleteServer(WorkspaceController w) =>
    w.server?.string('role') == 'owner';

/// DangerZoneSection delete confirmation body: `space-y-4`, warning copy
/// with the bold server name, the export hint while this owner may still
/// export the server, then "Type `slug` to confirm:" over SlugInput.
class _DeleteServerConfirm extends StatefulWidget {
  const _DeleteServerConfirm({
    required this.controller,
    required this.name,
    required this.slug,
    required this.matches,
  });
  final WorkspaceController controller;
  final String name, slug;
  final ValueNotifier<bool> matches;
  @override
  State<_DeleteServerConfirm> createState() => _DeleteServerConfirmState();
}

class _DeleteServerConfirmState extends State<_DeleteServerConfirm> {
  /// Whether this owner may export this server, so the warning can point at
  /// Data & privacy first: no page reaches a closed server (Web
  /// `useServerDataExportOffered`).
  bool exportOffered = false;

  @override
  void initState() {
    super.initState();
    unawaited(readExportOffered());
  }

  Future<void> readExportOffered() async {
    final mount = serverDataExportMount(widget.controller);
    if (mount == null) return;
    try {
      final listed = await widget.controller.client.listDataExports(mount);
      if (mounted && listed?.available == true) {
        setState(() => exportOffered = true);
      }
    } catch (_) {
      // The hint is an offer, not a warning: a failed read leaves it out.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final inherited = DefaultTextStyle.of(context).style;
    final bold = inherited.copyWith(
      fontWeight: raftFontWeight(
        t.size('type.confirmName.weight', fallback: 700),
      ),
      color: t.colors['foreground-confirm-name'] ?? inherited.color,
    );
    final prompt = RaftTypography.inherited(
      t,
      size: t.size('type.confirmPrompt.size', fallback: 14),
      line: t.size('type.confirmPrompt.line', fallback: 20),
      weight: raftFontWeight(
        t.size('type.confirmPrompt.weight', fallback: 400),
      ),
      color: t.colors['foreground-confirm-prompt'] ?? t.muted,
    );
    final mono =
        RaftTypography.mono(
          t,
          size: t.size('type.confirmSlug.size', fallback: 14),
          line: 20,
          color: t.colors['foreground-confirm-slug'] ?? t.strong,
        ).copyWith(
          fontWeight: raftFontWeight(
            t.size('type.confirmSlug.weight', fallback: 700),
          ),
        );
    final chip = t.option('confirm.slug', or: 'text') == 'chip';
    final InlineSpan slug = chip
        ? WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: RaftConfirmSlug(text: widget.slug, style: mono),
          )
        : TextSpan(text: widget.slug, style: mono);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: raftText(context, 'This will permanently delete '),
              ),
              TextSpan(text: widget.name, style: bold),
              TextSpan(
                text: raftText(
                  context,
                  ' and all its data (agents, channels, messages). This cannot be undone.',
                ),
              ),
            ],
          ),
        ),
        if (exportOffered) ...[
          const SizedBox(height: RaftSpace.x4),
          Text(
            key: const ValueKey('server-delete-export-hint'),
            raftText(
              context,
              "Want a copy? Export the server's data before you delete it, in Settings › Administration › Data & privacy.",
            ),
          ),
        ],
        const SizedBox(height: RaftSpace.x4),
        Text.rich(
          // CSS gives the inline mono span the paragraph's 20px line box.
          strutStyle: chip
              ? null
              : StrutStyle.fromTextStyle(prompt, forceStrutHeight: true),
          TextSpan(
            style: prompt,
            children: [
              TextSpan(text: raftText(context, 'Type ')),
              slug,
              TextSpan(text: raftText(context, ' to confirm:')),
            ],
          ),
        ),
        const SizedBox(height: RaftSpace.x2),
        RaftSettingsPrefixedInput(
          key: const Key('server-delete-slug-input'),
          prefix: '/',
          placeholder: widget.slug,
          mono: true,
          autofocus: true,
          // Inherits the confirm copy's `text-foreground-muted`.
          textColor:
              t.colors['foreground-confirm-input'] ??
              RaftConfirmDialog.messageStyle(t).color,
          onChanged: (v) => widget.matches.value = v == widget.slug,
        ),
      ],
    );
  }
}
