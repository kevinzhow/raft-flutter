import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/account_device_sessions.dart';
import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/password_disconnect_preview.dart';
import '../data/user_error.dart';
import 'account_disconnect_computer_list.dart';
import 'account_security_answer.dart';
import 'account_security_dialogs.dart';
import 'icu_message.dart';
import 'resource_cards.dart';
import 'second_factor_step_up.dart';

typedef AccountDeviceSignOutOutcome = (
  DeviceSignOutResult result,
  bool didSignOut,
);

Future<AccountDeviceSignOutOutcome?> showAccountDeviceSignOut(
  BuildContext context, {
  required RaftClient client,
  required DeviceSignOutTarget target,
  required LostDeviceReach reach,
  required bool leftovers,
  required bool Function() accepts,
  required Listenable accountChanges,
  required Future<bool?> Function() passwordConfigured,
  required Future<bool> Function(BuildContext context, bool? hasPassword)
  onReauthenticate,
}) => showRaftForm<AccountDeviceSignOutOutcome>(
  context,
  label: signOutTitle(context, target, reach, leftovers),
  policy: RaftPresentationPolicy.confirm,
  dialogMaxWidth: 448,
  dismissible: false,
  dragDismissible: false,
  guardUnsaved: false,
  builder: (_) => ListenableBuilder(
    listenable: accountChanges,
    builder: (context, _) {
      if (!accepts()) {
        return SecondFactorStepDialog(
          title: 'Account changed',
          actions: [secondFactorDone(context)],
          children: [
            RaftDialogDescription(
              raftText(
                context,
                'The active account changed. Reopen this form.',
              ),
            ),
          ],
        );
      }
      return _AccountDeviceSignOutDialog(
        client: client,
        target: target,
        reach: reach,
        leftovers: leftovers,
        accepts: accepts,
        passwordConfigured: passwordConfigured,
        onReauthenticate: onReauthenticate,
      );
    },
  ),
);

String signedInDeviceLabel(BuildContext context, AccountDeviceSession device) =>
    raftText(context, switch (device.platform) {
      'browser' || 'pwa' => 'Web',
      'desktop_app' => 'Desktop',
      'ios' => 'iOS',
      'android' => 'Android',
      'harmonyos' => 'HarmonyOS',
      _ => 'Unknown device',
    });

String signOutTitle(
  BuildContext context,
  DeviceSignOutTarget target,
  LostDeviceReach reach,
  bool leftovers,
) {
  if (leftovers) {
    return raftText(context, 'Disconnect what signed-out devices approved?');
  }
  if (target.session case final session?) {
    return raftFormat(
      context,
      reach.hasEffects ? 'Sign out of {device}' : 'Sign out of {device}?',
      {'device': signedInDeviceLabel(context, session)},
    );
  }
  return raftText(
    context,
    reach.hasEffects
        ? 'Sign out of all other devices'
        : 'Sign out of all other devices?',
  );
}

class _AccountDeviceSignOutDialog extends StatefulWidget {
  const _AccountDeviceSignOutDialog({
    required this.client,
    required this.target,
    required this.reach,
    required this.leftovers,
    required this.accepts,
    required this.passwordConfigured,
    required this.onReauthenticate,
  });

  final RaftClient client;
  final DeviceSignOutTarget target;
  final LostDeviceReach reach;
  final bool leftovers;
  final bool Function() accepts;
  final Future<bool?> Function() passwordConfigured;
  final Future<bool> Function(BuildContext context, bool? hasPassword)
  onReauthenticate;

  @override
  State<_AccountDeviceSignOutDialog> createState() =>
      _AccountDeviceSignOutDialogState();
}

class _AccountDeviceSignOutDialogState
    extends State<_AccountDeviceSignOutDialog> {
  late DeviceSignOutReason reason = widget.leftovers
      ? DeviceSignOutReason.lostDevice
      : DeviceSignOutReason.signOut;
  AccountDeviceDisconnectPreview? preview;
  bool busy = false;
  bool offerPasswordOnly = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- A failed attempt remains actionable until a new choice or retry.
  String? failure;

  bool get accepts => mounted && widget.accepts();
  bool get lost => reason == DeviceSignOutReason.lostDevice;
  bool get showChoice => widget.reach.hasEffects && !widget.leftovers;

  @override
  void initState() {
    super.initState();
    if (widget.reach.computers > 0) unawaited(loadPreview());
  }

  Future<void> loadPreview() async {
    final result = await readDeviceDisconnectPreview(
      widget.client,
      widget.target,
    );
    if (accepts) setState(() => preview = result);
  }

  void changeReason(DeviceSignOutReason next) {
    setState(() {
      reason = next;
      failure = null;
      offerPasswordOnly = false;
    });
  }

  void finish(DeviceSignOutResult result, {required bool didSignOut}) {
    if (!accepts) return;
    // The busy shield prevents user dismissal, not the accepted result.
    setState(() => busy = false);
    Navigator.of(context).pop((result, didSignOut));
  }

  Future<void> commit({bool signOutInstead = false}) async {
    if (busy || !accepts) return;
    final choice = signOutInstead ? DeviceSignOutReason.signOut : reason;
    setState(() {
      busy = true;
      failure = null;
      offerPasswordOnly = false;
    });
    try {
      if (signOutInstead) {
        final configured = await widget.passwordConfigured();
        if (!mounted || !accepts || configured != true) return;
        if (!await widget.onReauthenticate(context, true)) return;
      }
      final result = await send(choice, reauthenticated: signOutInstead);
      if (result != null) finish(result, didSignOut: true);
    } on SecondFactorStepUpCancelled {
      if (!accepts ||
          widget.leftovers ||
          choice != DeviceSignOutReason.lostDevice) {
        return;
      }
      // The caller may explicitly choose a password-only sign-out. An
      // unsuccessful second factor never silently changes the server action.
      final configured = await widget.passwordConfigured();
      if (accepts && configured == true) {
        setState(() => offerPasswordOnly = true);
      }
    } catch (error) {
      if (!accepts) return;
      if (SecondFactorFailure.of(error).status == 404) {
        finish(
          const DeviceSignOutResult(cascade: DeviceSignOutCascade.none),
          didSignOut: false,
        );
        return;
      }
      setState(() {
        failure = userErrorText(
          error,
          fallback: "Couldn't sign out. Try again.",
          where: 'account device sign-out',
        );
      });
    } finally {
      if (mounted && busy) setState(() => busy = false);
    }
  }

  Future<DeviceSignOutResult?> send(
    DeviceSignOutReason choice, {
    required bool reauthenticated,
  }) async {
    final source = widget.client;
    Future<DeviceSignOutResult?> write() async {
      if (!accepts) return null;
      return signOutAccountDevices(source, widget.target, choice);
    }

    Future<DeviceSignOutResult?> withProof() =>
        choice == DeviceSignOutReason.lostDevice
        ? withSecondFactorStepUp(
            context,
            source,
            write,
            reason: StepUpReason.signOutDevice,
          )
        : write();

    try {
      return await withProof();
    } catch (error) {
      if (reauthenticated ||
          SecondFactorFailure.of(error).code != 'reauth_required') {
        rethrow;
      }
      final hasPassword = await widget.passwordConfigured();
      if (!mounted ||
          !accepts ||
          !await widget.onReauthenticate(context, hasPassword)) {
        return null;
      }
      return withProof();
    }
  }

  String lostConsequence(BuildContext context) {
    final one = !widget.target.isOthers;
    final count = widget.reach.computers;
    if (count == 0) {
      return raftText(
        context,
        widget.leftovers
            ? 'Disconnects what devices you signed out earlier approved.'
            : one
            ? 'Also disconnects what was approved from this device.'
            : 'Also disconnects what was approved from any device but this one.',
      );
    }
    return icuText(
      context,
      widget.leftovers
          ? 'Disconnects {computers, plural, one {# computer} other {# computers}} that devices you signed out earlier approved.'
          : one
          ? 'Also disconnects {computers, plural, one {# computer} other {# computers}} approved from this device.'
          : 'Also disconnects {computers, plural, one {# computer} other {# computers}} approved from any device but this one.',
      {'computers': count},
    );
  }

  Widget choices(BuildContext context) {
    final one = !widget.target.isOthers;
    final tokens = RaftTokens.of(context);
    final muted = tokens.scale(RaftTypeScale.footnote, color: tokens.muted);
    final semibold = RaftScale.fontWeight['semibold']?.toDouble();
    final bold = tokens
        .scale(RaftTypeScale.subhead)
        .copyWith(
          fontWeight: semibold == null ? null : raftFontWeight(semibold),
        );
    RaftRadioGroupItem<DeviceSignOutReason> choice(
      DeviceSignOutReason value,
      String title,
      List<String> notes,
    ) => RaftRadioGroupItem<DeviceSignOutReason>(
      value: value,
      minHeight: 44,
      crossAxisAlignment: CrossAxisAlignment.start,
      markInset: const EdgeInsets.only(top: RaftSpace.x1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(raftText(context, title), style: bold),
          for (final note in notes) Text(note, style: muted),
        ],
      ),
    );
    return RaftRadioGroup<DeviceSignOutReason>(
      value: reason,
      semanticLabel: raftText(context, 'How to sign out'),
      onChanged: busy ? null : changeReason,
      children: [
        choice(DeviceSignOutReason.signOut, 'Sign out', [
          raftText(
            context,
            one
                ? 'It has to sign in again. What was approved from it keeps working.'
                : 'They have to sign in again. What was approved from them keeps working.',
          ),
          raftText(
            context,
            one
                ? "If this device might be in someone else's hands, choose “I no longer have it”, or change your password later."
                : "If one of them might be in someone else's hands, choose “I no longer have one of them”, or change your password later.",
          ),
        ]),
        choice(
          DeviceSignOutReason.lostDevice,
          one ? 'I no longer have it' : 'I no longer have one of them',
          [lostConsequence(context)],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    final session = target.session;
    final date = session == null ? null : DateTime.tryParse(session.createdAt);
    final active = resourceRelativeTime(
      session?.lastActiveAt,
      now: sourceTimeNow(),
      locale: Localizations.localeOf(context).toLanguageTag(),
    );
    final computers = preview?.computers;
    return PopScope(
      canPop: !busy,
      child: RaftDialog(
        key: const ValueKey('signed-in-devices-dialog'),
        title: signOutTitle(context, target, widget.reach, widget.leftovers),
        closeEnabled: !busy,
        onClose: () => Navigator.of(context).pop(),
        actions: [
          secondFactorCancel(context, busy: busy),
          secondFactorCommit(
            context,
            key: const ValueKey('signed-in-devices-confirm'),
            label: widget.leftovers
                ? 'Disconnect'
                : lost
                ? 'Sign out and disconnect'
                : 'Sign out',
            variant: lost
                ? RaftButtonRecipeVariant.danger
                : RaftButtonRecipeVariant.warning,
            busy: busy,
            onPressed: commit,
          ),
        ],
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x4,
          children: [
            if (date != null && active.isNotEmpty)
              RaftDialogDescription(
                raftFormat(context, 'Signed in {date}, last active {time}.', {
                  'date': secondFactorCompactDate(context, widget.client, date),
                  'time': active,
                }),
              ),
            if (widget.leftovers)
              RaftDialogDescription(lostConsequence(context))
            else if (showChoice)
              choices(context)
            else
              RaftDialogDescription(
                raftText(
                  context,
                  target.isOthers
                      ? "They have to sign in again. If one of them might be in someone else's hands, change your password too."
                      : "It has to sign in again. If it might be in someone else's hands, change your password too.",
                ),
              ),
            if (lost && computers != null && computers.isNotEmpty)
              AccountDisconnectComputerList(
                computers: [
                  for (final computer in computers)
                    (
                      id: computer.id,
                      name: computer.name,
                      serverName: computer.serverName,
                      agentCount: computer.agentCount,
                    ),
                ],
                style: RaftTokens.of(context).scale(RaftTypeScale.subhead),
              ),
            if (offerPasswordOnly) ...[
              RaftDialogDescription(
                raftText(
                  context,
                  'You can still sign it out now with your password alone. What it approved keeps working until you disconnect it with your second step.',
                ),
              ),
              RaftTextLink(
                label: raftText(context, 'Sign it out now with your password'),
                variant: RaftTextLinkVariant.strong,
                onPressed: busy ? null : () => commit(signOutInstead: true),
              ),
            ],
            if (failure case final message?)
              RaftBanner(size: RaftBannerRecipeSize.sm, description: message),
          ],
        ),
      ),
    );
  }
}
