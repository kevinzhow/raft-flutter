import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

class SsoRequiredPage extends StatelessWidget {
  const SsoRequiredPage(this.client, this.onSignOut, {super.key});

  final RaftClient client;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => RaftAuthResultPage(
    key: const ValueKey('sso-required'),
    title: raftText(context, 'Sign in with SSO'),
    description: raftText(
      context,
      client.ssoRequired ?? RaftClient.ssoRequiredText,
    ),
    gapBeforeButton: RaftSpace.x1,
    buttonLabel: raftText(context, 'Sign out'),
    buttonIcon: RaftGlyph.logOut,
    buttonKey: const ValueKey('sso-required-sign-out'),
    onButton: onSignOut,
  );
}
