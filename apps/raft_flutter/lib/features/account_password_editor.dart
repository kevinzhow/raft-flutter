import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/password_disconnect_preview.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'icu_message.dart';
import 'second_factor_step_up.dart';

/// Source SettingsPanel inline password form. Credentials remain in controllers
/// only and are cleared on collapse, accepted save, account change and disposal.
class AccountPasswordEditor extends StatefulWidget {
  const AccountPasswordEditor({
    super.key,
    required this.controller,
    this.onUpdated,
  });
  final WorkspaceController controller;
  final VoidCallback? onUpdated;
  @override
  State<AccountPasswordEditor> createState() => _AccountPasswordEditorState();
}

class _AccountPasswordEditorState extends State<AccountPasswordEditor> {
  final current = TextEditingController(),
      next = TextEditingController(),
      confirmation = TextEditingController();
  bool expanded = false, saving = false, saved = false;
  int previewRevision = 0;
  List<PasswordDisconnectComputer>? disconnectPreview;

  /// A rejected save (server text). Cleared when the next save starts.
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next save starts, a validation attempt runs, the form is collapsed or the account changes.
  String? error;

  /// The form was submitted incomplete: the problem is then shown live and
  /// ends as soon as the fields stop having it.
  bool attempted = false;

  /// Web hides "Password updated!" after 2 seconds.
  Timer? savedTimer;
  late String scope;
  String get authority {
    final client = widget.controller.client;
    return '${identityHashCode(client)}|${client.origin}|${client.generation}|${client.authenticationGeneration}|${client.user?.id}';
  }

  bool accepts(String captured) =>
      mounted && captured == scope && captured == authority;
  @override
  void initState() {
    super.initState();
    scope = authority;
    widget.controller.addListener(accountChanged);
    for (final c in [current, next, confirmation]) {
      c.addListener(fieldChanged);
    }
  }

  void fieldChanged() {
    if (attempted && mounted) setState(() {});
  }

  String? get problem => current.text.isEmpty
      ? 'Enter your current password.'
      : next.text.length < 8
      ? 'New password must be at least 8 characters'
      : next.text != confirmation.text
      ? 'Passwords do not match'
      : null;

  void clearSaved() {
    savedTimer?.cancel();
    savedTimer = null;
    saved = false;
  }

  void clearCredentials() {
    current.clear();
    next.clear();
    confirmation.clear();
  }

  void clearPreview() {
    previewRevision++;
    disconnectPreview = null;
  }

  Future<void> loadPreview() async {
    final client = widget.controller.client;
    final captured = authority;
    final revision = ++previewRevision;
    if (!expanded || client.user == null || !accepts(captured)) return;
    final preview = await readPasswordDisconnectPreview(client);
    if (accepts(captured) && expanded && revision == previewRevision) {
      setState(() => disconnectPreview = preview);
    }
  }

  void toggle() {
    setState(() {
      expanded = !expanded;
      clearPreview();
      clearSaved();
      error = null;
      attempted = false;
      if (!expanded) clearCredentials();
    });
    if (expanded) unawaited(loadPreview());
  }

  void accountChanged() {
    if (scope == authority) return;
    scope = authority;
    clearCredentials();
    clearSaved();
    setState(() {
      expanded = false;
      saving = false;
      error = null;
      attempted = false;
      clearPreview();
    });
  }

  @override
  void didUpdateWidget(AccountPasswordEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(accountChanged);
      widget.controller.addListener(accountChanged);
    }
    accountChanged();
  }

  @override
  void dispose() {
    widget.controller.removeListener(accountChanged);
    savedTimer?.cancel();
    for (final c in [current, next, confirmation]) {
      c.removeListener(fieldChanged);
    }
    clearCredentials();
    current.dispose();
    next.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final captured = authority;
    if (saving || !accepts(captured)) return;
    if (problem != null) {
      setState(() {
        attempted = true;
        error = null;
      });
      return;
    }
    clearSaved();
    setState(() {
      saving = true;
      error = null;
      attempted = false;
    });
    try {
      final client = widget.controller.client;
      await withSecondFactorStepUp(
        context,
        client,
        () => client.patch(
          '/auth/me',
          data: {'currentPassword': current.text, 'newPassword': next.text},
        ),
        reason: StepUpReason.signInMethod,
      );
      if (!accepts(captured)) return;
      clearCredentials();
      setState(() {
        saved = true;
        clearPreview();
      });
      unawaited(loadPreview());
      savedTimer = Timer(const Duration(seconds: 2), () {
        savedTimer = null;
        if (mounted) setState(() => saved = false);
      });
      widget.onUpdated?.call();
    } catch (cause) {
      if (accepts(captured) && !isSecondFactorStepUpCancelled(cause)) {
        setState(
          () => error = userErrorText(
            cause,
            fallback: 'Failed to change password',
            where: 'change password',
          ),
        );
      }
    } finally {
      if (accepts(captured)) setState(() => saving = false);
    }
  }

  Widget previewNotice(BuildContext context) {
    final preview = disconnectPreview;
    const key = ValueKey('account-password-device-login-notice');
    const everywhere = 'Changing your password signs you out everywhere.';
    if (preview == null || preview.isEmpty) {
      return RaftBanner(
        key: key,
        status: RaftBannerRecipeStatus.info,
        size: RaftBannerRecipeSize.sm,
        browserFillBlend: true,
        description: preview == null
            ? "Changing your password signs you out everywhere. Computers and agent credentials set up through a device login (Raft Computer, the raft CLI) stop working too, so you'll need to log in on them again."
            : everywhere,
      );
    }
    final semibold = RaftScale.fontWeight['semibold']?.toDouble();
    return RaftBanner(
      key: key,
      status: RaftBannerRecipeStatus.warning,
      size: RaftBannerRecipeSize.sm,
      live: false,
      title: everywhere,
      descriptionBuilder: (style) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x2,
        children: [
          Text(
            raftText(context, 'This will disconnect:'),
            style: style.copyWith(
              fontWeight: semibold == null ? null : raftFontWeight(semibold),
            ),
          ),
          RaftListRowGroup(
            children: [
              for (final computer in preview)
                RaftListRow(
                  key: ValueKey(computer.id),
                  variant: RaftListRowVariant.plain,
                  interactive: false,
                  children: [
                    RaftListRowBody(
                      children: [
                        RaftListRowTitle(computer.name, localize: false),
                        RaftListRowSubtitle(
                          icuText(
                            context,
                            '{server} · {agents, plural, =0 {No agents on it} one {# agent stops} other {# agents stop}}',
                            {
                              'server': computer.serverName,
                              'agents': computer.agentCount,
                            },
                          ),
                          localize: false,
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
          Text(
            raftText(
              context,
              'To reconnect a Computer, run raft-computer setup --machine on it and approve the sign-in with an owner or admin account: its page under Computers shows the exact command, and its agents come back with it.',
            ),
            style: style,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    // SettingsPanel FormField (labelStyle plain, size compact) + raft-ui Input `w-full text-sm`.
    Widget field(
      String label,
      TextEditingController controller,
      String hint,
      Key fieldKey,
    ) => RaftSettingsField(
      label: label,
      child: RaftRecipeInput(
        fieldKey: fieldKey,
        controller: controller,
        placeholder: hint.isEmpty ? null : tr(hint),
        obscure: true,
        enabled: !saving,
        onSubmitted: (_) => submit(),
      ),
    );
    final strong = RaftTypography.heading(tokens, size: 14, line: 20);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // `flex items-center gap-2 text-sm font-bold` button with a 14px chevron (rotated 90deg when open).
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            key: const ValueKey('account-change-password'),
            behavior: HitTestBehavior.opaque,
            onTap: saving ? null : toggle,
            child: Semantics(
              button: true,
              label: tr('Change password'),
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RaftIcon(
                    expanded ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                    size: 14,
                    color: strong.color,
                  ),
                  const SizedBox(width: RaftSpace.x2),
                  Text(tr('Change password'), style: strong),
                ],
              ),
            ),
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: RaftSpace.x3),
          field(
            'Current password',
            current,
            '',
            const ValueKey('account-current-password'),
          ),
          const SizedBox(height: RaftSpace.x3),
          field(
            'New password',
            next,
            'Min 8 characters',
            const ValueKey('account-new-password'),
          ),
          const SizedBox(height: RaftSpace.x3),
          field(
            'Confirm password',
            confirmation,
            '',
            const ValueKey('account-confirm-password'),
          ),
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x3),
            child: previewNotice(context),
          ),
          if (error ?? (attempted ? problem : null) case final shown?)
            Padding(
              padding: const EdgeInsets.only(top: RaftSpace.x3),
              child: RaftErrorBanner(shown, small: true, bold: true),
            ),
          if (saved)
            Padding(
              padding: const EdgeInsets.only(top: RaftSpace.x3),
              child: Semantics(
                liveRegion: true,
                child: RaftSettingsSavedNote(tr('Password updated!')),
              ),
            ),
          const SizedBox(height: RaftSpace.x3),
          Align(
            alignment: Alignment.centerLeft,
            child: RaftSettingsRecipeButton(
              key: const ValueKey('account-password-submit'),
              label: saving ? 'Updating…' : 'Change password',
              variant: RaftButtonRecipeVariant.accent,
              size: RaftButtonRecipeSize.sm,
              onPressed: saving ? null : submit,
            ),
          ),
        ],
      ],
    );
  }
}
