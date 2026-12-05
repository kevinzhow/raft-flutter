import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show SessionRestoreException;
import 'package:raft_ui/raft_ui.dart';

/// Web AuthBootstrapStatus (`MAX_AUTH_RESTORE_MS`, authRestoreMachine.ts):
/// how long a restore may run before the page offers a way out.
const maxAuthRestore = Duration(seconds: 30);

/// The startup session restore: whether one runs, why the last one failed
/// and its retry with backoff. Try again and Sign out on the restoring page
/// abandon the restore in flight (Web reloads the page), so its late answer
/// cannot land.
class SessionRestoreRun {
  static const backoff = <Duration>[
    Duration(seconds: 3),
    Duration(seconds: 6),
    Duration(seconds: 12),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

  /// The restoring page shows.
  bool active = true;

  /// Set when stored credentials may exist but the session could not be
  /// confirmed: the recovery page shows.
  SessionRestoreException? failure;
  bool retrying = false;
  Timer? _retry;
  int _failures = 0;
  int _generation = 0;

  /// Starts a restore. The check says a later restore or a sign-out
  /// abandoned it.
  bool Function() begin() {
    final generation = ++_generation;
    cancelRetry();
    return () => generation != _generation;
  }

  void succeeded() {
    failure = null;
    _failures = 0;
  }

  /// The restore is over (signed in, or the form is next).
  void settle() {
    active = false;
    retrying = false;
  }

  /// Keep the stored credentials and show recovery. A transient failure
  /// retries with backoff; an explained refusal waits for the user.
  void fail(SessionRestoreException failed, VoidCallback retry) {
    failure = failed;
    settle();
    final delay = backoff[_failures.clamp(0, backoff.length - 1)];
    _failures++;
    cancelRetry();
    if (failed.refusalReason == null) _retry = Timer(delay, retry);
  }

  void abandon() {
    _generation++;
    active = false;
    cancelRetry();
  }

  void clearFailure() {
    cancelRetry();
    failure = null;
  }

  void cancelRetry() {
    _retry?.cancel();
    _retry = null;
  }
}

/// The startup "Restoring session…" page (Web AuthBootstrapStatus,
/// `view="restoring"`). A timer never signs anyone out: once the restore has
/// run for [maxAuthRestore], the page says so and offers Sign out and Try
/// again side by side. Try again starts the wait over.
class SessionRestoringView extends StatefulWidget {
  const SessionRestoringView({
    super.key,
    required this.onRetry,
    required this.onSignOut,
  });
  final Future<void> Function() onRetry, onSignOut;

  @override
  State<SessionRestoringView> createState() => _SessionRestoringViewState();
}

class _SessionRestoringViewState extends State<SessionRestoringView> {
  Timer? _slowTimer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  void _wait() {
    _slowTimer?.cancel();
    _slowTimer = Timer(maxAuthRestore, () => setState(() => _slow = true));
  }

  void _retry() {
    setState(() => _slow = false);
    _wait();
    unawaited(widget.onRetry());
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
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
            onPressed: () => unawaited(widget.onSignOut()),
          ),
          RaftButton(
            key: const Key('auth-restore-retry'),
            label: tr('Try again'),
            uiVariant: RaftButtonVariant.primary,
            onPressed: _retry,
          ),
        ],
      ],
    );
  }
}
