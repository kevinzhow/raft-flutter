// Web v1.45 MachineRuntimeChips with useRuntimeInstall, runtimeInstallCopy,
// RuntimeInstallDialog and RuntimeInstallOutcome: the Computer page's
// Detected runtimes row, where a runtime the Computer does not have and can
// install from here (the server offers it to this viewer) opens a card with
// Install. Install reads what the Computer would run (the plan) and puts it
// before the person; only their confirm runs it. Only the runtime is sent.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/runtime_auth.dart';
import '../data/workspace_controller.dart';
import 'computer_runtime_chip_groups.dart';
import 'computer_runtime_sign_in_notice.dart'
    show RuntimeAuthViewWatch, runtimeAuthClientOf;
import 'computer_runtime_sign_out_dialog.dart' show runtimeComputerName;

/// What one press of Install on this Computer has learned so far
/// (RuntimeInstallState). [runtime] is the runtime-auth id the install names,
/// [name] its display name.
sealed class RuntimeInstallState {
  const RuntimeInstallState();
}

class RuntimeInstallIdle extends RuntimeInstallState {
  const RuntimeInstallIdle();
}

sealed class RuntimeInstallFor extends RuntimeInstallState {
  const RuntimeInstallFor(this.runtime, this.name);
  final String runtime, name;
}

/// The Computer is reading what it would run.
class RuntimeInstallPlanning extends RuntimeInstallFor {
  const RuntimeInstallPlanning(super.runtime, super.name);
}

/// The person reads the commands and confirms or cancels.
class RuntimeInstallConfirm extends RuntimeInstallFor {
  const RuntimeInstallConfirm(super.runtime, super.name, this.plan);
  final RuntimeInstallRunnablePlan plan;
}

/// The Computer will not run them, but gives the steps to run by hand.
class RuntimeInstallManual extends RuntimeInstallFor {
  const RuntimeInstallManual(super.runtime, super.name, this.plan, this.steps);
  final RuntimeInstallUnsupportedPlan plan;
  final List<String> steps;
}

/// The installer runs on the Computer.
class RuntimeInstallRunning extends RuntimeInstallFor {
  const RuntimeInstallRunning(super.runtime, super.name);
}

/// The Computer's outcome, with the plan that ran (a failed install offers
/// its steps to run by hand).
class RuntimeInstallDone extends RuntimeInstallFor {
  const RuntimeInstallDone(super.runtime, super.name, this.result, {this.plan});
  final RuntimeInstallResult result;
  final RuntimeInstallRunnablePlan? plan;
}

/// The request got no outcome from the Computer.
class RuntimeInstallRefused extends RuntimeInstallFor {
  const RuntimeInstallRefused(super.runtime, super.name, this.reason);
  final RuntimeRequestRefusal reason;
}

enum RuntimeRequestRefusal {
  computerUpgradeRequired,
  computerOffline,
  computerTimeout,
  rateLimited,
  failed,
}

/// runtimeInstallRefusal / runtimeUpgradeRefusal: the request's own failure, by the server's code.
RuntimeRequestRefusal runtimeRequestRefusal(String? code) => switch (code) {
  'computer_upgrade_required' => RuntimeRequestRefusal.computerUpgradeRequired,
  'computer_offline' => RuntimeRequestRefusal.computerOffline,
  'computer_timeout' => RuntimeRequestRefusal.computerTimeout,
  'rate_limited' => RuntimeRequestRefusal.rateLimited,
  _ => RuntimeRequestRefusal.failed,
};

/// runtimeInstallStateForPlan: the confirm, the manual steps, or an outcome
/// to say at once.
RuntimeInstallState runtimeInstallStateForPlan(
  String runtime,
  String name,
  RuntimeInstallPlan plan,
) => switch (plan) {
  RuntimeInstallRunnablePlan() => RuntimeInstallConfirm(runtime, name, plan),
  RuntimeInstallUnsupportedPlan(:final steps?) when steps.isNotEmpty =>
    RuntimeInstallManual(runtime, name, plan, steps),
  RuntimeInstallUnsupportedPlan(:final reason) => RuntimeInstallDone(
    runtime,
    name,
    RuntimeInstallUnsupported(reason),
  ),
  RuntimeInstallPlanError() => RuntimeInstallDone(
    runtime,
    name,
    const RuntimeInstallError(RuntimeOperationErrorCode.internal),
  ),
};

/// runtimeInstallUnsupportedCopyId.
String runtimeInstallUnsupportedSource(RuntimeInstallUnsupportedReason r) =>
    switch (r) {
      RuntimeInstallUnsupportedReason.platform =>
        "{runtime}'s installer doesn't run on this Computer's system.",
      RuntimeInstallUnsupportedReason.requiresPrivileges => "{runtime}'s installer needs administrator rights, so it can't run from here.",
      RuntimeInstallUnsupportedReason.requiresGui => "{runtime} installs through a desktop app, so it can't be installed from here.",
      RuntimeInstallUnsupportedReason.missingTool =>
        "{runtime}'s installer needs a tool this Computer doesn't have.",
      RuntimeInstallUnsupportedReason.locationUnknown => "Raft can't tell where {runtime}'s installer would put it on this Computer.",
      RuntimeInstallUnsupportedReason.configuration => "This Computer's settings keep {runtime}'s installer from running from here.",
      RuntimeInstallUnsupportedReason.bundled ||
      RuntimeInstallUnsupportedReason.lineRequired ||
      RuntimeInstallUnsupportedReason.unknownLine =>
        "{runtime} can't be installed from here.",
    };

/// runtimeInstallCopy: one sentence per outcome, and whether it helped; null
/// while nothing is known yet or the person is deciding.
({String text, bool success})? runtimeInstallCopy(
  BuildContext context,
  RuntimeInstallState state,
) {
  final name = state is RuntimeInstallFor ? state.name : '';
  ({String text, bool success}) say(
    String source, {
    bool success = false,
    Map<String, Object> values = const {},
  }) => (
    text: raftFormat(context, source, {'runtime': name, ...values}),
    success: success,
  );
  return switch (state) {
    RuntimeInstallRefused(:final reason) => switch (reason) {
      RuntimeRequestRefusal.computerUpgradeRequired => say(
        'This Computer is too old to install runtimes from here. Update the Computer first.',
      ),
      RuntimeRequestRefusal.computerOffline => say('This Computer is offline.'),
      RuntimeRequestRefusal.computerTimeout => say(
        "The Computer didn't answer in time. The install may still finish there; check this page again in a few minutes.",
      ),
      // Pressing again won't help for a while, so this is not "try again".
      RuntimeRequestRefusal.rateLimited => say(
        'Too many attempts on this Computer. Try again in a few minutes.',
      ),
      RuntimeRequestRefusal.failed => say(
        "Couldn't install {runtime}. Try again.",
      ),
    },
    RuntimeInstallDone(:final result) => switch (result) {
      RuntimeInstalled(:final version?) => say(
        'Installed {runtime} {version}.',
        success: true,
        values: {'version': version},
      ),
      RuntimeInstalled() => say('Installed {runtime}.', success: true),
      RuntimeAlreadyInstalled() => say(
        '{runtime} is already installed on this Computer.',
        success: true,
      ),
      RuntimeInstallFailed(:final exitCode, :final reason) => _failedCopy(
        say,
        exitCode,
        reason,
      ),
      RuntimeInstallUnsupported(:final reason) => say(
        runtimeInstallUnsupportedSource(reason),
      ),
      RuntimeInstallError(code: RuntimeOperationErrorCode.inProgress) => say(
        '{runtime} is already being installed on this Computer.',
      ),
      RuntimeInstallError() => say("Couldn't install {runtime}. Try again."),
    },
    _ => null,
  };
}

/// failedCopy / exitCodeCopy: OAR's reason when the Computer sends one this
/// build knows, else the exit code alone.
({String text, bool success}) _failedCopy(
  ({String text, bool success}) Function(
    String source, {
    bool success,
    Map<String, Object> values,
  })
  say,
  int? exitCode,
  String? reason,
) {
  final minutes = {'minutes': runtimeInstallTimeout.inMinutes};
  switch (reason) {
    case 'download_failed':
      return say(
        "Couldn't download {runtime}'s installer, so nothing was installed.",
      );
    case 'non_script_response':
      return say(
        "The download for {runtime}'s installer wasn't an installer script (for example a web page or a network block), so nothing was run.",
      );
    case 'timed_out':
      return say(
        "{runtime}'s installer was stopped at the {minutes}-minute limit, so it is still not installed.",
        values: minutes,
      );
    case 'installer_failed':
      return exitCode == null
          ? say(
              "{runtime}'s installer was stopped or couldn't start, so it is still not installed.",
            )
          : say(
              "{runtime}'s installer stopped with error code {code}, so it is still not installed.",
              values: {'code': exitCode},
            );
    case 'not_found_after_install':
      return say(
        "{runtime}'s installer finished, but {runtime} still isn't on this Computer.",
      );
    case 'unusable_after_install':
      return say(
        "{runtime}'s installer finished, but the {runtime} on this Computer can't be used.",
      );
  }
  if (exitCode == null) {
    return say(
      "{runtime}'s installer was stopped before it finished (by the {minutes}-minute limit or by the system), so it is still not installed.",
      values: minutes,
    );
  }
  if (exitCode == 0) {
    return say(
      "{runtime}'s installer finished, but {runtime} still isn't on this Computer.",
    );
  }
  return say(
    "{runtime}'s installer stopped with error code {code}, so it is still not installed.",
    values: {'code': exitCode},
  );
}

/// The plan's steps and the vendor's page (RuntimeInstallSteps); the keys
/// are `<prefix>-steps` and `<prefix>-source`.
RaftRuntimeInstallSteps runtimeInstallSteps(
  BuildContext context,
  List<String> steps,
  String? source, {
  required String prefix,
}) => RaftRuntimeInstallSteps(
  steps: steps,
  stepsKey: ValueKey('$prefix-steps'),
  source: source,
  sourceKey: ValueKey('$prefix-source'),
  sourceLabel: raftText(context, 'Installer documentation'),
  externalLabel: raftText(context, '(opens in a new tab)'),
  onOpenSource: source == null
      ? null
      : () => unawaited(
          launchUrl(Uri.parse(source), mode: LaunchMode.externalApplication),
        ),
);

/// RuntimeInstallDialog for a [RuntimeInstallConfirm] (the exact commands
/// before anything runs; Install is pink: it does a thing) or a
/// [RuntimeInstallManual] (the steps to run by hand; Close only). True only
/// when the person pressed Install. The opener keeps the route to close it
/// when its Computer is no longer the one shown.
RaftDialogRoute<bool> runtimeInstallDialogRoute(
  BuildContext context, {
  required RuntimeInstallFor planned,
  required String computer,
}) {
  final values = {'runtime': planned.name, 'computer': computer};
  final t = RaftTokens.of(context);
  final muted = RaftConfirmDialog.messageStyle(t);
  final manual = planned is RuntimeInstallManual ? planned : null;
  final (steps, source) = switch (planned) {
    RuntimeInstallConfirm(:final plan) => (plan.steps, plan.source),
    RuntimeInstallManual(:final steps, :final plan) => (steps, plan.source),
    _ => (const <String>[], null),
  };
  // Built here, from the caller's context, while it is still mounted: the
  // route may rebuild after the caller is gone (until the row removes it at
  // the end of that frame), and a lookup through a deactivated context throws.
  final dialog = RaftConfirmDialog(
    surfaceKey: const ValueKey('runtime-install-dialog'),
    title: raftFormat(
      context,
      manual != null ? 'Install {runtime} yourself' : 'Install {runtime}?',
      values,
    ),
    plainMessage: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x3,
      children: [
        RaftCssText(
          manual != null
              ? raftFormat(
                  context,
                  runtimeInstallUnsupportedSource(manual.plan.reason),
                  values,
                )
              : raftFormat(
                  context,
                  "{computer} will run {runtime}'s official installer, which downloads the latest version:",
                  values,
                ),
          style: muted,
        ),
        if (manual?.plan.detail case final detail?)
          RaftCssText(
            detail,
            key: const ValueKey('runtime-install-detail'),
            style: muted,
          ),
        if (manual != null)
          RaftCssText(
            raftFormat(
              context,
              'To install it, run these on {computer} yourself:',
              values,
            ),
            style: muted,
          ),
        runtimeInstallSteps(context, steps, source, prefix: 'runtime-install'),
      ],
    ),
    confirmLabel: raftText(context, manual != null ? 'Close' : 'Install'),
    confirmVariant: manual != null
        ? RaftButtonRecipeVariant.outline
        : RaftButtonRecipeVariant.primary,
    confirmKey: const ValueKey('runtime-install-confirm'),
    showCancel: manual == null,
    cancelLabel: raftText(context, 'Cancel'),
  );
  // RaftConfirmDialog.show's route.
  return RaftDialogRoute<bool>(
    dismissible: false,
    motionDuration: Duration.zero,
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: Navigator.of(context, rootNavigator: true).context,
    ),
    builder: (_) => dialog,
  );
}

/// The Computer page's Detected runtimes row (MachineRuntimeChips): the
/// detected and update-computer chips as the page draws them, the
/// not-installed ones behind "Show all supported", each with Install where
/// the server offers it, and what the last Install learned under them. The
/// install state belongs to its subject (server, Computer): another Computer
/// starts idle.
class ComputerRuntimeChips extends StatefulWidget {
  const ComputerRuntimeChips({
    super.key,
    required this.controller,
    required this.serverId,
    required this.machineId,
    required this.canView,
    required this.detected,
    required this.updateComputer,
    required this.notInstalled,
    required this.notInstalledLabel,
  });
  final WorkspaceController controller;
  final String serverId, machineId;

  /// The viewer may see this Computer's runtime accounts (the runtime-auth
  /// read would answer 403 otherwise).
  final bool canView;
  final List<Widget> detected, updateComputer;
  final List<ComputerRuntimeOption> notInstalled;
  final String Function(ComputerRuntimeOption option) notInstalledLabel;

  @override
  State<ComputerRuntimeChips> createState() => _ComputerRuntimeChipsState();
}

class _ComputerRuntimeChipsState extends State<ComputerRuntimeChips> {
  late final authWatch = RuntimeAuthViewWatch(onChange: _changed);
  late RuntimeAuthClient client;
  RuntimeInstallState state = const RuntimeInstallIdle();

  /// "Show all supported": the not-installed chips are shown, and only then
  /// is Install read for (Web MachineRuntimeChips `showAll`).
  bool showAll = false;

  /// The open RuntimeInstallDialog; closed when its Computer goes.
  RaftDialogRoute<bool>? dialog;

  /// Bumped on a change of subject and on dispose: an answer for an earlier
  /// one is dropped.
  int subject = 0;

  WorkspaceController get w => widget.controller;
  bool get busy =>
      state is RuntimeInstallPlanning || state is RuntimeInstallRunning;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(ComputerRuntimeChips old) {
    super.didUpdateWidget(old);
    if (!identical(old.controller, widget.controller) ||
        old.serverId != widget.serverId ||
        old.machineId != widget.machineId) {
      subject++;
      state = const RuntimeInstallIdle();
      showAll = false;
      _closeDialog();
      _watch();
    } else if (old.canView != widget.canView ||
        old.notInstalled.isEmpty != widget.notInstalled.isEmpty) {
      _watch();
    }
  }

  @override
  void dispose() {
    subject++;
    _closeDialog();
    authWatch.dispose();
    super.dispose();
  }

  /// Removes this row's own dialog (never whichever route is now on top),
  /// after the frame: the Navigator may be building.
  void _closeDialog() {
    final route = dialog;
    dialog = null;
    if (route?.isActive != true) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route!.isActive) route.navigator?.removeRoute(route);
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Install is offered by the runtime-auth read; read only once the
  /// not-installed runtimes are shown and the viewer may see them.
  void _watch() {
    client = runtimeAuthClientOf(w);
    authWatch.start(
      client,
      widget.serverId,
      widget.machineId,
      enabled:
          widget.canView &&
          widget.serverId.isNotEmpty &&
          showAll &&
          widget.notInstalled.isNotEmpty,
    );
  }

  /// The pinned subject is still the one shown, on the same session.
  bool _current(int ticket, int generation, String server, String machine) =>
      mounted &&
      ticket == subject &&
      generation == w.client.generation &&
      server == widget.serverId &&
      machine == widget.machineId;

  /// An answer for an earlier session on the same Computer: what it was
  /// doing is no longer known here, so the row goes back to idle.
  void _abandon(int ticket) {
    if (mounted && ticket == subject) _set(const RuntimeInstallIdle());
  }

  void _set(RuntimeInstallState next) {
    if (mounted) setState(() => state = next);
  }

  /// useRuntimeInstall `start` then `confirm`: reads the plan, shows it, and
  /// runs the installer only on the person's confirm.
  Future<void> install(String runtime, String name) async {
    if (busy) return;
    final ticket = subject, generation = w.client.generation;
    final server = widget.serverId, machine = widget.machineId;
    bool current() => _current(ticket, generation, server, machine);
    _set(RuntimeInstallPlanning(runtime, name));
    RuntimeInstallState planned;
    try {
      final plan = await client.runtimeInstallPlan(server, machine, runtime);
      planned = runtimeInstallStateForPlan(runtime, name, plan);
    } catch (error) {
      planned = RuntimeInstallRefused(
        runtime,
        name,
        runtimeRequestRefusal(runtimeAuthRequestError(error).code),
      );
    }
    if (!mounted || !current()) return _abandon(ticket);
    _set(planned);
    if (planned is! RuntimeInstallConfirm && planned is! RuntimeInstallManual) {
      return;
    }
    final route = dialog = runtimeInstallDialogRoute(
      context,
      planned: planned as RuntimeInstallFor,
      computer: computer,
    );
    final bool? confirmed;
    try {
      confirmed = await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      if (identical(dialog, route)) dialog = null;
    }
    if (!current()) return _abandon(ticket);
    if (planned is! RuntimeInstallConfirm || confirmed != true) {
      _set(const RuntimeInstallIdle());
      return;
    }
    _set(RuntimeInstallRunning(runtime, name));
    RuntimeInstallState after;
    try {
      final result = await client.installRuntime(server, machine, runtime);
      after = RuntimeInstallDone(runtime, name, result, plan: planned.plan);
    } catch (error) {
      after = RuntimeInstallRefused(
        runtime,
        name,
        runtimeRequestRefusal(runtimeAuthRequestError(error).code),
      );
    } finally {
      // The Computer re-detects its runtimes after an install.
      client.invalidate(server, machine);
    }
    if (!current()) return _abandon(ticket);
    _set(after);
  }

  String get computer =>
      runtimeComputerName(w, widget.machineId) ??
      raftText(context, 'this Computer');

  /// RuntimeInstallOutcome: "Installing…" while it runs, then what it
  /// learned; nothing otherwise.
  Widget? _outcome() {
    final s = state;
    if (s is RuntimeInstallRunning) {
      return RaftRuntimeInstallOutcome(
        text: raftFormat(
          context,
          'Installing {runtime} on this Computer. This can take a few minutes.',
          {'runtime': s.name},
        ),
        muted: true,
      );
    }
    final copy = runtimeInstallCopy(context, s);
    if (copy == null) return null;
    final failed = s is RuntimeInstallDone && s.result is RuntimeInstallFailed
        ? s.result as RuntimeInstallFailed
        : null;
    final plan = failed != null ? (s as RuntimeInstallDone).plan : null;
    return RaftRuntimeInstallOutcome(
      text: copy.text,
      success: copy.success,
      outputTailLabel: raftText(context, 'Last lines of the install output:'),
      outputTail: failed?.outputTail,
      manualLabel: raftFormat(
        context,
        'To install it yourself, run this on {computer}. If it fails there too, its output says why:',
        {'computer': computer},
      ),
      manual: plan == null
          ? null
          : runtimeInstallSteps(
              context,
              plan.steps,
              plan.source,
              prefix: 'runtime-install-failed',
            ),
    );
  }

  Widget _notInstalledChip(ComputerRuntimeOption option) {
    final label = widget.notInstalledLabel(option);
    final runtime = runtimeAuthRuntimeFor(option.id);
    final view = authWatch.view;
    if (view == null || !view.installOffered(runtime)) {
      return RaftBadge(
        key: ValueKey('machine-runtime-chip-${option.id}'),
        label: label,
        appearance: RaftBadgeRecipeAppearance.soft,
        variant: RaftBadgeRecipeVariant.muted,
      );
    }
    final s = state;
    final mine = s is RuntimeInstallFor && s.runtime == runtime;
    return RaftRuntimeInstallChip(
      key: ValueKey('machine-runtime-chip-${option.id}'),
      cardKey: ValueKey('machine-runtime-chip-${option.id}-card'),
      installKey: ValueKey('machine-runtime-install-${option.id}'),
      label: label,
      runtimeName: option.name,
      description: raftFormat(
        context,
        '{runtime} is not installed on this Computer.',
        {'runtime': option.name},
      ),
      installLabel: raftText(
        context,
        mine && s is RuntimeInstallRunning ? 'Installing…' : 'Install',
      ),
      busy: busy && mine,
      disabled: busy && !mine,
      onInstall: () => unawaited(install(runtime!, option.name)),
    );
  }

  @override
  Widget build(BuildContext context) => RaftRuntimeChipsRow(
    key: ValueKey('machine-runtime-chips-${widget.machineId}'),
    detected: widget.detected,
    updateComputer: widget.updateComputer,
    notInstalled: [for (final r in widget.notInstalled) _notInstalledChip(r)],
    showAll: showAll,
    onShowAll: () {
      setState(() => showAll = !showAll);
      _watch();
    },
    footer: _outcome(),
  );
}
