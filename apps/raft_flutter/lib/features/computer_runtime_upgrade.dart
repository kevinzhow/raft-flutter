// Web v1.45 useRuntimeUpgrade, runtimeUpgradeOutcomeCopy and
// RuntimeVersionLine: Upgrade on a runtime's card on the Computer page runs
// the runtime's own updater there (POST …/runtimes/:runtime/upgrade), only on
// the person's press, where the server offers it (runtime_upgrade_button,
// evaluated by the server, a viewer who may act, a Computer that runs the
// runtime's updater). The version line shows the Computer's update check,
// then the outcome. This is not the Computer's own upgrade (the in-process
// runtime chips' "Upgrade to v…", askComputerUpgrade), which Web keeps as is.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/runtime_auth.dart';
import 'computer_runtime_install.dart'
    show RuntimeRequestRefusal, runtimeRequestRefusal;

/// What one press of Upgrade has learned so far (RuntimeUpgradeState).
sealed class RuntimeUpgradeState {
  const RuntimeUpgradeState();
}

class RuntimeUpgradeIdle extends RuntimeUpgradeState {
  const RuntimeUpgradeIdle();
}

class RuntimeUpgradeRunning extends RuntimeUpgradeState {
  const RuntimeUpgradeRunning();
}

class RuntimeUpgradeDone extends RuntimeUpgradeState {
  const RuntimeUpgradeDone(this.result);
  final RuntimeUpgradeResult result;
}

class RuntimeUpgradeRefused extends RuntimeUpgradeState {
  const RuntimeUpgradeRefused(this.reason);
  final RuntimeRequestRefusal reason;
}

/// runtimeUpgradeCopy: one sentence per outcome and whether it helped; null
/// while idle or running.
({String text, bool success})? runtimeUpgradeCopy(
  BuildContext context,
  RuntimeUpgradeState state,
  String runtime,
) {
  ({String text, bool success}) say(
    String source, {
    bool success = false,
    Map<String, Object> values = const {},
  }) => (
    text: raftFormat(context, source, {'runtime': runtime, ...values}),
    success: success,
  );
  return switch (state) {
    RuntimeUpgradeIdle() || RuntimeUpgradeRunning() => null,
    RuntimeUpgradeRefused(:final reason) => switch (reason) {
      RuntimeRequestRefusal.computerUpgradeRequired => say(
        'This Computer is too old to upgrade runtimes from here. Update the Computer first.',
      ),
      RuntimeRequestRefusal.computerOffline => say('This Computer is offline.'),
      RuntimeRequestRefusal.computerTimeout => say(
        "The Computer didn't answer in time. The upgrade may still finish there; check the runtime's version on the Computer's page.",
      ),
      // Pressing again won't help for a while, so this is not "try again".
      RuntimeRequestRefusal.rateLimited => say(
        'Too many attempts on this Computer. Try again in a few minutes.',
      ),
      RuntimeRequestRefusal.failed => say(
        "Couldn't upgrade {runtime}. Try again.",
      ),
    },
    RuntimeUpgradeDone(:final result) => switch (result) {
      RuntimeUpgraded(:final from?, :final to?) => say(
        'Upgraded {runtime} from {from} to {to}.',
        success: true,
        values: {'from': from, 'to': to},
      ),
      RuntimeUpgraded() => say('Upgraded {runtime}.', success: true),
      RuntimeUpgradeCurrent(:final version?) => say(
        '{runtime} {version} is already the latest version.',
        success: true,
        values: {'version': version},
      ),
      RuntimeUpgradeCurrent() => say(
        '{runtime} is already the latest version.',
        success: true,
      ),
      RuntimeUpgradeUnchanged() => say(
        "The updater ran, but {runtime}'s version did not change. Update it on the Computer.",
      ),
      RuntimeUpgradeFailed() => say(
        "{runtime}'s updater failed. Update it on the Computer.",
      ),
      RuntimeUpgradeUnsupported(requiresTerminal: true) => say(
        "{runtime}'s updater needs a terminal. Update it on the Computer.",
      ),
      RuntimeUpgradeUnsupported() => say(
        "This copy of {runtime} can't be upgraded from here. Update it on the Computer.",
      ),
      RuntimeUpgradeNotInstalled() => say(
        '{runtime} is not installed on this Computer.',
      ),
      RuntimeUpgradeError(code: RuntimeOperationErrorCode.inProgress) => say(
        '{runtime} is already being upgraded on this Computer.',
      ),
      RuntimeUpgradeError() => say("Couldn't upgrade {runtime}. Try again."),
    },
  };
}

/// upgradeAgainAfter: Upgrade comes back after an outcome only where a
/// second press may fix it (the request failed, the Computer was offline,
/// an error other than one already running).
bool runtimeUpgradeAgainAfter(RuntimeUpgradeState state) => switch (state) {
  RuntimeUpgradeRefused(:final reason) =>
    reason == RuntimeRequestRefusal.failed ||
        reason == RuntimeRequestRefusal.computerOffline,
  RuntimeUpgradeDone(result: RuntimeUpgradeError(:final code)) =>
    code != RuntimeOperationErrorCode.inProgress,
  _ => false,
};

/// runtimeUpgradeButtonShown: where the Computer found a newer version, or
/// said nothing (an older Computer or server); always while one runs and
/// for a CLI too old to sign in.
bool runtimeUpgradeButtonShown(
  RuntimeUpdateCheck? update,
  RuntimeUpgradeState state, {
  required bool tooOld,
}) {
  if (state is RuntimeUpgradeRunning || tooOld || update == null) return true;
  return update is RuntimeUpdateCheckOk && update.updateAvailable;
}

final _placeholder = RegExp(r'\{(\w+)\}');

/// Splits [source]'s `{name}` placeholders into mono runs (the versions).
List<RaftRuntimeVersionSpan> _spans(
  BuildContext context,
  String source,
  Map<String, String> values,
) {
  final text = raftText(context, source);
  final spans = <RaftRuntimeVersionSpan>[];
  var at = 0;
  for (final match in _placeholder.allMatches(text)) {
    final value = values[match.group(1)];
    if (value == null) continue;
    if (match.start > at) {
      spans.add((text: text.substring(at, match.start), mono: false));
    }
    spans.add((text: value, mono: true));
    at = match.end;
  }
  if (at < text.length) spans.add((text: text.substring(at), mono: false));
  return spans;
}

/// runtimeUpdateCheckCopy: the check's line in place of the bare version;
/// null with no check (the bare version shows).
List<RaftRuntimeVersionSpan>? runtimeUpdateCheckSpans(
  BuildContext context,
  RuntimeUpdateCheck? update,
  String? version,
) => switch (update) {
  null => null,
  RuntimeUpdateCheckOk(
    :final installed,
    :final latest,
    updateAvailable: true,
  ) =>
    _spans(context, '{installed} → {latest} available', {
      'installed': installed,
      'latest': latest,
    }),
  RuntimeUpdateCheckOk(:final installed) => _spans(
    context,
    '{version} · Latest',
    {'version': installed},
  ),
  // A deliberate choice (a package manager, updates turned off): not a
  // failure to check.
  RuntimeUpdateCheckUnavailable(managedElsewhere: true) =>
    version != null
        ? _spans(context, '{version} · Updates are managed outside Raft', {
            'version': version,
          })
        : _spans(context, 'Updates are managed outside Raft', const {}),
  RuntimeUpdateCheckUnavailable() =>
    version != null
        ? _spans(context, "{version} · Couldn't check for updates", {
            'version': version,
          })
        : _spans(context, "Couldn't check for updates", const {}),
};

/// RuntimeVersionLine: the outcome, else the update check, else the bare
/// version, then Upgrade where it is offered now. Null where nothing shows.
RaftRuntimeVersionLineData? runtimeVersionLine(
  BuildContext context, {
  required String runtimeName,
  required String? version,
  required RuntimeUpdateCheck? update,
  required RuntimeUpgradeState state,
  required bool tooOld,
  required VoidCallback onUpgrade,
}) {
  final outcome = runtimeUpgradeCopy(context, state, runtimeName);
  final running = state is RuntimeUpgradeRunning;
  final offer = outcome != null
      ? runtimeUpgradeAgainAfter(state)
      : runtimeUpgradeButtonShown(update, state, tooOld: tooOld);
  // `runtimeVersion?.trim() || null`: a blank version is none.
  final trimmed = version?.trim();
  final bare = trimmed == null || trimmed.isEmpty ? null : trimmed;
  final check = runtimeUpdateCheckSpans(context, update, bare);
  final (spans, key, tone) = outcome != null
      ? (
          [(text: outcome.text, mono: false)],
          const ValueKey('runtime-upgrade-outcome'),
          outcome.success
              ? RaftRuntimeVersionTone.success
              : RaftRuntimeVersionTone.warning,
        )
      : check != null
      ? (
          check,
          const ValueKey('runtime-update-check'),
          RaftRuntimeVersionTone.hint,
        )
      : bare != null
      ? (
          [(text: bare, mono: true)],
          const ValueKey('runtime-usage-version'),
          RaftRuntimeVersionTone.hint,
        )
      : (const <RaftRuntimeVersionSpan>[], null, RaftRuntimeVersionTone.hint);
  if (spans.isEmpty && !offer) return null;
  return RaftRuntimeVersionLineData(
    spans: spans,
    textKey: key,
    tone: tone,
    upgradeLabel: offer
        ? raftText(context, running ? 'Upgrading…' : 'Upgrade')
        : null,
    upgradeBusy: running,
    onUpgrade: onUpgrade,
  );
}

/// useRuntimeUpgrade: one runtime's Upgrade on one Computer. The state
/// belongs to its subject; [reset] on a change of subject. [start] pins the
/// subject and the session across the wait and drops an answer for another.
class RuntimeUpgradeRunner {
  RuntimeUpgradeRunner({required this.onChange});
  final VoidCallback onChange;
  RuntimeUpgradeState state = const RuntimeUpgradeIdle();
  int _subject = 0;

  void reset() {
    _subject++;
    state = const RuntimeUpgradeIdle();
  }

  void dispose() => _subject++;

  Future<void> start({
    required RuntimeAuthClient client,
    required String server,
    required String machine,
    required String runtime,
    required bool Function() sameSession,
  }) async {
    if (state is RuntimeUpgradeRunning) return;
    final ticket = _subject;
    state = const RuntimeUpgradeRunning();
    onChange();
    RuntimeUpgradeState next;
    try {
      next = RuntimeUpgradeDone(
        await client.upgradeRuntime(server, machine, runtime),
      );
    } catch (error) {
      next = RuntimeUpgradeRefused(
        runtimeRequestRefusal(runtimeAuthRequestError(error).code),
      );
    } finally {
      // The Computer re-detects its runtimes after an updater ran.
      client.invalidate(server, machine);
    }
    if (ticket != _subject) return;
    // Another session on the same subject: its outcome is not this one's.
    state = sameSession() ? next : const RuntimeUpgradeIdle();
    onChange();
  }
}
