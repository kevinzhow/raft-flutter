import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

/// Web AuthBootstrapStatus (`MAX_AUTH_RESTORE_MS`, authRestoreMachine.ts):
/// how long a restore may run before the page offers a way out.
const maxAuthRestore = Duration(seconds: 30);

/// The startup "Restoring session…" page (Web AuthBootstrapStatus,
/// `view="restoring"`). A timer never signs anyone out: once the restore has
/// run for [maxAuthRestore], the page says so and offers Sign out and Try
/// again side by side. Each restore attempt mounts a new view (keyed by the
/// caller), so Try again starts its own wait.
class SessionRestoringView extends StatefulWidget {
  const SessionRestoringView({
    super.key,
    required this.onRetry,
    required this.onSignOut,
  });
  final VoidCallback onRetry, onSignOut;

  @override
  State<SessionRestoringView> createState() => _SessionRestoringViewState();
}

class _SessionRestoringViewState extends State<SessionRestoringView> {
  late final Timer _slowTimer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(maxAuthRestore, () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _slowTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    return RaftServerResolutionBody(
      label: 'Restoring session…',
      detail: _slow ? tr('This is taking longer than usual.') : null,
      actions: [
        if (_slow) ...[
          RaftButton(
            key: const Key('auth-restore-sign-out'),
            label: tr('Sign out'),
            uiVariant: RaftButtonVariant.standard,
            onPressed: widget.onSignOut,
          ),
          RaftButton(
            key: const Key('auth-restore-retry'),
            label: tr('Try again'),
            uiVariant: RaftButtonVariant.primary,
            onPressed: widget.onRetry,
          ),
        ],
      ],
    );
  }
}
