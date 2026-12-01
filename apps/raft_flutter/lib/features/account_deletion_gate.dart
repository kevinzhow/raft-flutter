import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/workspace_controller.dart';
import 'account_deletion_pending_page.dart';
import 'account_deletion_requested_page.dart';

class AccountDeletionGateView extends StatefulWidget {
  const AccountDeletionGateView(
    this.client,
    this.onCancelled,
    this.onSignOut, {
    super.key,
  });
  final RaftClient client;

  final VoidCallback onCancelled;

  final VoidCallback onSignOut;

  @override
  State<AccountDeletionGateView> createState() =>
      _AccountDeletionGateViewState();
}

class _AccountDeletionGateViewState extends State<AccountDeletionGateView> {
  AccountDeletionGate get gate => widget.client.accountDeletion;

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    gate.addListener(changed);
  }

  @override
  void didUpdateWidget(AccountDeletionGateView old) {
    super.didUpdateWidget(old);
    if (!identical(old.client, widget.client)) {
      old.client.accountDeletion.removeListener(changed);
      gate.addListener(changed);
    }
  }

  @override
  void dispose() {
    gate.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => gate.requested
      ? AccountDeletionRequestedPage(
          scheduledFor: gate.requestedScheduledFor,
          onOk: widget.onSignOut,
        )
      : AccountDeletionPendingPage(
          key: ValueKey(widget.client),
          client: widget.client,
          onCancelled: widget.onCancelled,
          onSignOut: widget.onSignOut,
        );
}

Future<Uri> accountSettingsAfterCancel(
  WorkspaceController? old,
  String lastServerKey,
) async {
  final prefs = await SharedPreferences.getInstance();
  final slug = old?.server?.string('slug') ?? prefs.getString(lastServerKey);
  return Uri(path: slug == null ? '/' : '/s/$slug/settings/account');
}
