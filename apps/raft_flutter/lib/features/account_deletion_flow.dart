import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'account_security_answer.dart';

sealed class AccountDeletionOutcome {
  const AccountDeletionOutcome();
}

class AccountDeletionMoved extends AccountDeletionOutcome {
  const AccountDeletionMoved();
}

class AccountDeletionNeedsSignIn extends AccountDeletionOutcome {
  const AccountDeletionNeedsSignIn();
}

class AccountDeletionFailed extends AccountDeletionOutcome {
  const AccountDeletionFailed(this.error);
  final Object error;
}

typedef AccountDeletionSubmit = Future<AccountDeletionOutcome> Function(
  AccountDeletionProof proof,
);

const _stepUpFailureCodes = {
  'password_incorrect',
  'reauth_locked',
  'second_factor_locked',
};

({String? field, String? banner, bool signInAgain}) accountDeletionFailure(
  BuildContext context,
  RaftClient client,
  AccountDeletionOutcome? outcome,
  SecondFactorAnswerKind kind,
) {
  if (outcome == null || outcome is AccountDeletionMoved) {
    return (field: null, banner: null, signInAgain: false);
  }
  if (outcome is AccountDeletionNeedsSignIn) {
    return (field: null, banner: null, signInAgain: true);
  }
  final error = (outcome as AccountDeletionFailed).error;
  final code = SecondFactorFailure.of(error).code;
  if (code == 'email_code_invalid') {
    return (
      field: raftText(
        context,
        "That code didn't work. Check the email or ask for a new code.",
      ),
      banner: null,
      signInAgain: false,
    );
  }
  if (code != null && _stepUpFailureCodes.contains(code)) {
    final text = secondFactorFailureText(context, client, error, kind);
    final underField = secondFactorFailureUnderField(error);
    return (
      field: underField ? text : null,
      banner: underField ? null : text,
      signInAgain: false,
    );
  }
  return (
    field: null,
    banner: raftText(context, "Couldn't delete your account. Try again."),
    signInAgain: false,
  );
}

class AccountDeletionSignInAgainBanner extends StatelessWidget {
  const AccountDeletionSignInAgainBanner({super.key, required this.onSignOut});
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => RaftBanner(
    key: const ValueKey('account-deletion-sign-in-again'),
    status: RaftBannerRecipeStatus.warning,
    size: RaftBannerRecipeSize.sm,
    description: raftText(
      context,
      "This sign-in can't be used to delete your account. Sign in again, then try once more.",
    ),
    action: RaftButton(
      key: const ValueKey('account-deletion-sign-in-again-button'),
      label: raftText(context, 'Sign in again'),
      variant: RaftControlVariant.outline,
      onPressed: onSignOut,
    ),
  );
}
