import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

Future<void> confirmDeleteServer(
  BuildContext context,
  WorkspaceController w,
) async {
  final server = w.server;
  if (server == null) return;
  final matches = ValueNotifier(false);
  await RaftConfirmDialog.show(
    context,
    RaftConfirmDialog(
      title: 'Delete server',
      confirmLabel: 'Delete server',
      loadingLabel: 'Deleting…',
      surfaceKey: const ValueKey('server-danger-dialog'),
      confirmKey: const Key('server-delete-confirm-button'),
      content: _DeleteServerConfirm(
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

VoidCallback? setupDeleteServerAction(
  BuildContext context,
  WorkspaceController w, {
  bool busy = false,
}) => w.server?.string('role') == 'owner' && !busy
    ? () => confirmDeleteServer(context, w)
    : null;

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

bool setupShowsDeleteServer(WorkspaceController w) =>
    w.server?.string('role') == 'owner';

class _DeleteServerConfirm extends StatefulWidget {
  const _DeleteServerConfirm({
    required this.name,
    required this.slug,
    required this.matches,
  });
  final String name, slug;
  final ValueNotifier<bool> matches;
  @override
  State<_DeleteServerConfirm> createState() => _DeleteServerConfirmState();
}

class _DeleteServerConfirmState extends State<_DeleteServerConfirm> {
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
        const SizedBox(height: RaftSpace.x4),
        Text.rich(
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
          textColor:
              t.colors['foreground-confirm-input'] ??
              RaftConfirmDialog.messageStyle(t).color,
          onChanged: (v) => widget.matches.value = v == widget.slug,
        ),
      ],
    );
  }
}
