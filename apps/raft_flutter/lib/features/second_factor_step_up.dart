// Web v1.24.0 step-up for sensitive actions (components/settings/
// secondFactorStepUp.ts, SecondFactorStepUpHost.tsx, VerifyItsYouDialog.tsx):
// with two-step verification on, the server refuses changing the password,
// connecting or disconnecting a sign-in method, creating an agent key or a
// machine key, a new app secret, giving an app access, executing an action
// card whose kind needs a second factor (and more) with 403
// `second_factor_step_up_required` and the methods, unless this sign-in
// passed the second step in the last 10 minutes. [withSecondFactorStepUp]
// runs the request; on that refusal it opens "Verify it's you", and once POST
// /auth/second-factor/step-up passed it sends the request once more.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/second_factor_last_method.dart';
import '../platform/native_passkey_step_up.dart';
import 'account_security_answer.dart';

/// What the dialog says the step-up is for (Web `StepUpReason`,
/// SecondFactorStepUpHost `DESCRIPTION_IDS`).
enum StepUpReason {
  signInMethod(
    'Changing how you sign in needs a fresh second step. It lasts 10 minutes.',
  ),
  agentKey(
    'Generating a login token needs a fresh second step. It lasts 10 minutes.',
  ),
  appAccess(
    'Giving an app access to your account needs a sign-in that passed the second step.',
  ),
  agentAccess(
    'Letting an app act as an agent needs a sign-in that passed the second step.',
  ),
  // Web settings.twoStep.stepUpPrivateNetworkDescription.
  privateNetwork(
    'Letting agents reach a private address needs a sign-in that passed the second step.',
  ),
  secret(
    'Creating a new secret needs a fresh second step. It lasts 10 minutes.',
  ),
  actionCard('This action needs your second step first.'),
  signOutDevice(
    'Signing out a lost device and disconnecting what it approved needs a fresh second step. It lasts 10 minutes.',
  ),
  dataExport(
    'Exporting your data needs a fresh second step. It lasts 10 minutes.',
  ),
  other('This needs a fresh second step. It lasts 10 minutes.');

  const StepUpReason(this.description);
  final String description;
}

/// "Verify it's you" was closed: callers do nothing and show no error.
class SecondFactorStepUpCancelled implements Exception {
  const SecondFactorStepUpCancelled();
  @override
  String toString() => 'second_factor_step_up_cancelled';
}

bool isSecondFactorStepUpCancelled(Object? error) =>
    error is SecondFactorStepUpCancelled;

/// One dialog for every refused request at the same time (Web `inFlight`).
Future<void>? _inFlight;

/// [request], and after a step-up the same request once more (a second
/// refusal goes to the caller like any other error). People without two-step
/// verification are never refused, so for them this is just the request.
Future<T> withSecondFactorStepUp<T>(
  BuildContext context,
  RaftClient client,
  Future<T> Function() request, {
  StepUpReason reason = StepUpReason.other,
  bool Function()? accepts,
}) async {
  final generation = client.authenticationGeneration;
  bool current() =>
      client.authenticationGeneration == generation &&
      (accepts?.call() ?? true);
  try {
    return await request();
  } catch (error) {
    final methods = stepUpRequiredMethods(error);
    if (methods == null || !context.mounted) rethrow;
    if (!current()) throw const SecondFactorStepUpCancelled();
    await (_inFlight ??= _stepUp(
      context,
      client,
      methods,
      reason,
      current,
    ).whenComplete(() => _inFlight = null));
    if (!current()) throw const SecondFactorStepUpCancelled();
    return request();
  }
}

/// SecondFactorStepUpHost: POST /step-up with the answer; turned off
/// meanwhile, the request goes as it is. "Sign in again" (403
/// `session_family_required`) closes the dialog and signs out.
Future<void> _stepUp(
  BuildContext context,
  RaftClient client,
  List<SecondFactorMethod> listed,
  StepUpReason reason,
  bool Function() accepts,
) async {
  final verified = await showVerifyItsYou(
    context,
    client,
    methods: listed,
    description: reason.description,
    centered:
        reason == StepUpReason.appAccess ||
        reason == StepUpReason.signOutDevice,
    onSignInAgain: () => unawaited(client.logout()),
    acceptsBrowser:
        reason == StepUpReason.signOutDevice &&
            supportsNativePasskeyStepUp &&
            listed.contains(SecondFactorMethod.passkey)
        ? accepts
        : null,
    onAnswer: (answer) async {
      try {
        await client.stepUpSecondFactor(
          code: answer.code,
          backupCode: answer.backupCode,
        );
      } catch (error) {
        if (SecondFactorFailure.of(error).code != 'second_factor_not_enabled') {
          rethrow;
        }
      }
    },
  );
  if (!verified) throw const SecondFactorStepUpCancelled();
}

/// Web VerifyItsYouDialog: a code or a backup code among the `methods` the
/// server listed, the others as links. An eligible lost-device request can
/// verify an earlier passkey in the browser. [onAnswer] sends a typed code.
/// Refusals stay in the dialog. Returns true when verified, false when closed.
Future<bool> showVerifyItsYou(
  BuildContext context,
  RaftClient client, {
  required List<SecondFactorMethod> methods,
  required String description,
  required Future<void> Function(StepUpAnswer answer) onAnswer,
  VoidCallback? onSignInAgain,
  bool centered = false,
  bool Function()? acceptsBrowser,
}) async {
  var signInAgain = false;
  final verified = await showRaftForm<bool>(
    context,
    label: raftText(context, "Verify it's you"),
    policy: centered
        ? RaftPresentationPolicy.confirm
        : RaftPresentationPolicy.form,
    dialogMaxWidth: centered ? 400 : 560,
    // Web StepDialog `<Dialog disablePointerDismissal>`: a stray tap must
    // not cancel the step-up and drop the typed code.
    dismissible: false,
    dragDismissible: false,
    // Web closes the dialog at once: a typed code is not a draft.
    guardUnsaved: false,
    builder: (_) => _VerifyItsYouDialog(
      client: client,
      methods: usableSecondFactorMethods(methods).methods,
      description: description,
      onAnswer: onAnswer,
      onSignInAgain: onSignInAgain == null ? null : () => signInAgain = true,
      acceptsBrowser: acceptsBrowser,
    ),
  );
  if (signInAgain) onSignInAgain?.call();
  return verified == true;
}

class _VerifyItsYouDialog extends StatefulWidget {
  const _VerifyItsYouDialog({
    required this.client,
    required this.methods,
    required this.description,
    required this.onAnswer,
    this.onSignInAgain,
    this.acceptsBrowser,
  });
  final RaftClient client;
  final List<SecondFactorMethod> methods;
  final String description;
  final Future<void> Function(StepUpAnswer answer) onAnswer;
  final VoidCallback? onSignInAgain;
  final bool Function()? acceptsBrowser;

  @override
  State<_VerifyItsYouDialog> createState() => _VerifyItsYouDialogState();
}

class _VerifyItsYouDialogState extends State<_VerifyItsYouDialog> {
  /// Web `initialMethod`: the way this device answered with last.
  late SecondFactorMethod? method = initialSecondFactorMethod(widget.methods);

  /// 403 `session_family_required`: the banner offers Sign in again.
  bool signInAgain = false;
  NativePasskeyStepUp? browser;
  final browserFailure = CauseNotice();

  @override
  void dispose() {
    browser?.cancel();
    super.dispose();
  }

  Future<void> verifyInBrowser() async {
    final accepts = widget.acceptsBrowser;
    if (browser != null || accepts == null || !accepts()) return;
    final attempt = NativePasskeyStepUp();
    setState(() {
      browser = attempt;
      browserFailure.clear();
      signInAgain = false;
    });
    try {
      final verified = await attempt.verifyLostDevice(
        widget.client,
        accepts: () =>
            mounted && accepts() && ModalRoute.of(context)?.isCurrent == true,
      );
      if (verified && mounted && ModalRoute.of(context)?.isCurrent == true) {
        rememberSecondFactorMethod(SecondFactorMethod.passkey);
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted || !accepts()) return;
      final code = SecondFactorFailure.of(error).code;
      setState(() {
        signInAgain = code == 'session_family_required';
        browserFailure.raise(switch (code) {
          'not_enabled' || 'passkey_not_found' => raftText(
            context,
            "Passkey verification isn't available here. Use another way, or open Raft in a browser that has your passkey.",
          ),
          'session_family_required' => raftText(
            context,
            "This sign-in can't be verified. Sign in again, then try once more.",
          ),
          _ => raftText(
            context,
            'Could not complete verification in the browser. Try again.',
          ),
        }, whileTrue: accepts);
      });
    } finally {
      if (mounted) setState(() => browser = null);
    }
  }

  Future<void> answer(Map<String, String> values) async {
    final current = method;
    if (current == null || browser != null) return;
    final entered = normalizeSecondFactorCode(values[current.wire] ?? '');
    final backup = current == SecondFactorMethod.backupCode;
    if (signInAgain) setState(() => signInAgain = false);
    try {
      await widget.onAnswer(
        backup ? StepUpAnswer.backupCode(entered) : StepUpAnswer.code(entered),
      );
      rememberSecondFactorMethod(current);
    } catch (error) {
      if (!mounted) rethrow;
      final code = SecondFactorFailure.of(error).code;
      if (widget.onSignInAgain != null && code == 'session_family_required') {
        setState(() => signInAgain = true);
        throw RaftUserError(
          raftText(
            context,
            "This sign-in can't be verified. Sign in again, then try once more.",
          ),
        );
      }
      final text = secondFactorFailureText(
        context,
        widget.client,
        error,
        backup
            ? SecondFactorAnswerKind.backupCode
            : SecondFactorAnswerKind.totp,
      );
      // Web `FailureCopy`: a wrong or used code under the field (gone once it
      // is edited), a lock or anything else in the banner.
      if (secondFactorFailureUnderField(error)) {
        throw RaftFieldError(current.wire, text);
      }
      throw RaftUserError(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = method;
    final canVerifyInBrowser = widget.acceptsBrowser?.call() ?? false;
    final others = [
      for (final other in widget.methods)
        if (other != current) other,
    ];
    final showsMethodLinks =
        others.isNotEmpty || canVerifyInBrowser && browser == null;
    return RaftFormDialog(
      // Web `AnswerField key={method}` and `reset()` on a switch: the other
      // way starts empty, without the last failure.
      key: ValueKey('step-up-${current?.wire}'),
      title: "Verify it's you",
      introduction: RaftDialogDescription(widget.description),
      dialogSize: RaftDialogSize.sm,
      submitLabel: 'Verify',
      submitEnabled: current != null && browser == null,
      // Web `disabled={!normalizeEnteredCode(value)}`.
      submitWhenFilled: true,
      fields: [
        if (current == SecondFactorMethod.backupCode)
          RaftFormField.typedCode(current!.wire, 'Backup code')
        else if (current != null)
          RaftFormField.oneTimeCode(current.wire, 'Authenticator code'),
      ],
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (current == null && !canVerifyInBrowser)
            RaftBanner(
              status: RaftBannerRecipeStatus.warning,
              description: raftText(
                context,
                "This browser can't use passkeys. Use another way, or open Raft in a browser that has your passkey.",
              ),
            ),
          if (browserFailure.message case final failure?) ...[
            RaftBanner(
              status: RaftBannerRecipeStatus.warning,
              description: failure,
            ),
            if (showsMethodLinks) const SizedBox(height: RaftSpace.x3),
          ],
          if (browser != null)
            RaftDialogDescription(
              raftText(
                context,
                'Finish verifying in your browser, then return to Rafft.',
              ),
            ),
          if (showsMethodLinks)
            Wrap(
              // Web `flex flex-wrap gap-x-4 gap-y-1`.
              spacing: RaftSpace.x4,
              runSpacing: RaftSpace.x1,
              children: [
                for (final other in others)
                  RaftTextLink(
                    key: ValueKey('step-up-use-${other.wire}'),
                    variant: RaftTextLinkVariant.muted,
                    scale: RaftTypeScale.subhead,
                    label: raftText(
                      context,
                      other == SecondFactorMethod.backupCode
                          ? 'Use a backup code'
                          : 'Use authenticator code',
                    ),
                    onPressed: browser != null
                        ? null
                        : () => setState(() {
                            method = other;
                            signInAgain = false;
                            browserFailure.clear();
                          }),
                  ),
                if (canVerifyInBrowser && browser == null)
                  RaftTextLink(
                    key: const ValueKey('step-up-use-earlier-passkey'),
                    variant: RaftTextLinkVariant.muted,
                    scale: RaftTypeScale.subhead,
                    label: raftText(context, 'Use an earlier passkey'),
                    onPressed: verifyInBrowser,
                  ),
              ],
            ),
          if (signInAgain) ...[
            const SizedBox(height: RaftSpace.x3),
            Align(
              alignment: Alignment.centerLeft,
              child: RaftButton(
                key: const ValueKey('step-up-sign-in-again'),
                label: raftText(context, 'Sign in again'),
                secondary: true,
                onPressed: () {
                  widget.onSignInAgain?.call();
                  Navigator.of(context).pop(false);
                },
              ),
            ),
          ],
        ],
      ),
      onSubmit: answer,
    );
  }
}
