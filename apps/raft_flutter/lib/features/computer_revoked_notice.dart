// Web v1.45 shared/src/computerRevocation.ts, computerRevocationCopy.ts and
// ComputerRevokedNotice.tsx (#603): what the Computer page says about a
// machine whose Computers were all revoked. The server sends `revocation` on
// GET /servers/:id/machines for such a machine (null otherwise), with only
// the names this viewer may see.
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import 'icu_message.dart';

/// ComputerRevocation: the latest revoke of the machine.
class ComputerRevocation {
  const ComputerRevocation({
    required this.at,
    this.via,
    this.byUserName,
    this.subjectUserName,
  });

  /// The `revocation` of a machine row; null when it has none or it does
  /// not read (it is additive: a page without it shows the machine as before).
  static ComputerRevocation? of(Map<String, dynamic> machine) {
    final value = machine['revocation'];
    if (value is! Map) return null;
    final at = value['at'];
    final when = at is String ? DateTime.tryParse(at) : null;
    if (when == null) return null;
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return ComputerRevocation(
      at: when,
      via: text(value['via']),
      byUserName: text(value['byUserName']),
      subjectUserName: text(value['subjectUserName']),
    );
  }

  final DateTime at;

  /// COMPUTER_REVOKED_VIAS, or a value this build does not know (said as a
  /// revoke without a reason), or null for one from before #603.
  final String? via;
  final String? byUserName, subjectUserName;
}

/// computerRevokedCause: why its key was revoked, one sentence. An unknown or
/// unrecorded cause says only that it was.
String computerRevokedCause(BuildContext context, ComputerRevocation r) {
  final name = r.subjectUserName, by = r.byUserName;
  String say(String source, [Map<String, Object?> values = const {}]) =>
      raftFormat(context, source, values);
  return switch (r.via) {
    'member_left' when name != null => say(
      "{name} left the server, so this Computer's key was revoked.",
      {'name': name},
    ),
    'member_left' => say(
      "The person who attached it left the server, so this Computer's key was revoked.",
    ),
    'member_removed' when name != null && by != null => say(
      "{by} removed {name} from the server, so this Computer's key was revoked.",
      {'name': name, 'by': by},
    ),
    'member_removed' when name != null => say(
      "{name} was removed from the server, so this Computer's key was revoked.",
      {'name': name},
    ),
    'member_removed' => say(
      "The person who attached it was removed from the server, so this Computer's key was revoked.",
    ),
    'account_deleted' when name != null => say(
      "{name} deleted their account, so this Computer's key was revoked.",
      {'name': name},
    ),
    'account_deleted' => say(
      'An account linked to this Computer was deleted, so its key was revoked.',
    ),
    'key_revoked_manually' when by != null => say(
      "{by} revoked this Computer's key.",
      {'by': by},
    ),
    'key_revoked_manually' => say("Someone revoked this Computer's key."),
    'revoke_link' => say(
      "This Computer's key was revoked with the link emailed when it was attached.",
    ),
    'computer_detached' => say(
      'This Computer was disconnected from the server on its own machine, which revoked its key.',
    ),
    'session_revoked' => say(
      'The sign-in that attached this Computer was signed out (for example, by a password change or its revoke link), which revoked its key.',
    ),
    'approver_session_revoked' => say(
      'The sign-in that approved this Computer was signed out for security, which revoked its key.',
    ),
    'setup_reset' => say(
      "This Computer's key was revoked when the server's setup was reset.",
    ),
    _ => say("This Computer's key was revoked."),
  };
}

/// ComputerRevokedNotice's copy for [r]: [agentCount] agents went offline
/// with it; [setupCommand] reattaches it (the command carries `--machine`).
RaftComputerRevokedData computerRevokedData(
  BuildContext context,
  ComputerRevocation r, {
  required int agentCount,
  required String? setupCommand,
}) {
  final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag() ?? 'en';
  final date = DateFormat.yMMMd(locale).format(r.at.toLocal());
  final cause = computerRevokedCause(context, r);
  final setupLabel = raftText(context, '2. Setup');
  return RaftComputerRevokedData(
    title: raftFormat(context, 'Disconnected on {date}', {'date': date}),
    cause: agentCount > 0
        ? '$cause ${icuText(context, '{count, plural, one {# agent on it is offline.} other {# agents on it are offline.}}', {'count': agentCount})}'
        : cause,
    recoverTitle: raftText(context, 'Bring it back'),
    reattach: raftText(
      context,
      'Reattach it: on that machine, run this command and approve the sign-in with an owner or admin account. It comes back as the same Computer with its agents, and the person who approves becomes its Attached by.',
    ),
    moveAgents: raftText(
      context,
      "Or move its agents to another computer, from each agent's page.",
    ),
    setupLabel: setupLabel,
    setupCommand: setupCommand,
    copyLabel: raftFormat(context, 'Copy {label} command', {
      'label': setupLabel,
    }),
  );
}
