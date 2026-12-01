import 'package:flutter/widgets.dart';

import 'auth_page.dart';
import 'design_primitives.dart';
import 'localization.dart';

@immutable
class RaftAuthAccountLink {
  const RaftAuthAccountLink({
    required this.providerLabel,
    required this.passwordSignIn,
    required this.onCancel,
    required this.onRestart,
    this.expired = false,
    this.conflict = false,
  });

  final String providerLabel;

  final bool passwordSignIn;

  final bool expired;

  final bool conflict;

  final VoidCallback? onCancel;

  final VoidCallback? onRestart;

  bool get terminal => expired || conflict;
}

class RaftAuthAccountLinkActions extends StatelessWidget {
  const RaftAuthAccountLinkActions({super.key, required this.link});
  final RaftAuthAccountLink link;

  @override
  Widget build(BuildContext context) {
    final provider = {'provider': link.providerLabel};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (link.expired) ...[
          const SizedBox(height: 16),
          RaftAuthWideButton(
            key: const Key('account-link-restart'),
            label: raftFormat(context, 'Continue with {provider}', provider),
            variant: RaftControlVariant.accent,
            onPressed: link.onRestart,
          ),
        ],
        const SizedBox(height: 16),
        RaftAuthWideButton(
          key: const Key('account-link-cancel'),
          label: link.terminal
              ? raftText(context, 'Back to sign in')
              : raftFormat(context, "Don't connect {provider}", provider),
          variant: RaftControlVariant.outline,
          onPressed: link.onCancel,
        ),
      ],
    );
  }
}
