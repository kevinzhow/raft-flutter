// The desktop Computer detail page: a port of Web
// packages/web/src/components/machine/MachineDetailPanel.tsx (raft-source
// 26f77ef). Every section keeps the Web structure, copy and Tailwind
// geometry (cited per block) so the parity extension suite
// (tool/parity-ext, components.computers.*) can compare it section by
// section. Keys `computer-section-<name>` mark the compared regions.
//
// The view owns only UI state (editing, selection, disclosure, progress);
// the app supplies [RaftComputerDetailData] and performs every request
// through [RaftComputerDetailActions].
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../raft_ui.dart';
import 'name_handle_line.dart';
import 'surface_background_scope.dart';

// ------------------------------------------------------------------- data

/// utils/computerVersionFact.ts kinds.
enum RaftComputerVersionKind { unknown, cannotCheck, current, outdated }

/// The Computer service card's one status sentence + next step.
enum RaftComputerServiceKind {
  reading,
  cannotCheck,
  upToDate,
  upgrading,
  oneClick,
  commands,

  /// Too old for the web to upgrade: the notice at the top has the command.
  reinstall,

  /// Raft Desktop keeps this Computer up to date: a note, no button.
  managedByDesktop,

  /// The server says the web cannot drive this upgrade: the install command.
  manualUpgrade,
}

/// A Computer's upgrade seen from its connection (Web
/// `useComputerUpgradeReconnect`): offline inside the grace is the upgrade's
/// restart, offline past it is an upgrade that did not come back.
enum RaftComputerUpgradeLink { none, reconnecting, overdue }

/// The line under the Computer card's buttons (and in the offline recovery
/// card): the server's verdict on the last web upgrade, or a refused click.
enum RaftComputerUpgradeOutcome {
  none,
  failed,
  noResponse,

  /// No response from a Computer too old to report the outcome (< 1.0.54).
  noResponseOldComputer,
  refusedUnknown,
}

/// MachineAgentList bulk modes.
enum RaftComputerBulk { start, stop, restart, session, full }

/// A failure only the install command on the machine gets past (Web
/// `upgradeRequest.failureHint`): the systemd unit the Computer runs under.
class RaftUpgradeFailureHint {
  const RaftUpgradeFailureHint({
    required this.unsafeKillMode,
    this.unit,
    this.scope,
    this.killMode,
  });

  /// `unsafe_kill_mode`, else `installation_held`.
  final bool unsafeKillMode;
  final String? unit, scope, killMode;
}

class RaftComputerService {
  const RaftComputerService({
    required this.kind,
    required this.sentence,
    this.version,
    this.webUpgradeOn = false,
    this.outcome = RaftComputerUpgradeOutcome.none,
    this.installLines = const [],
    this.failureHint,
    this.recommendRepair = false,
  });
  final RaftComputerServiceKind kind;

  /// Why the last web upgrade failed, beside an offered Upgrade (the install
  /// command is the way out); null when the failure has no special cause.
  final RaftUpgradeFailureHint? failureHint;

  /// The installer state looks unfinished: the install command is recommended
  /// over the offered one-click Upgrade (which stays).
  final bool recommendRepair;

  /// The manual install line(s) a [RaftComputerServiceKind.manualUpgrade]
  /// card shows.
  final List<RaftComputerInstallLine> installLines;
  final String sentence;
  final String? version;
  final bool webUpgradeOn;
  final RaftComputerUpgradeOutcome outcome;
}

class RaftComputerAgent {
  const RaftComputerAgent({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.activity,
    required this.activityText,
    this.avatarUrl,
  });
  final String id, name, subtitle, activity, activityText;
  final String? avatarUrl;
  bool get online => activity != 'offline';
}

class RaftComputerCreator {
  const RaftComputerCreator({
    required this.name,
    required this.handle,
    this.avatarUrl,
  });
  final String name, handle;
  final String? avatarUrl;
}

/// getComputerCommands: the bundle the page shows.
class RaftComputerCommandSet {
  const RaftComputerCommandSet({
    required this.install,
    required this.setup,
    required this.status,
    required this.doctor,
    required this.restart,
    required this.restartService,
  });
  final String install, setup, status, doctor, restart, restartService;
}

class RaftComputerWorkspace {
  const RaftComputerWorkspace({
    required this.directoryName,
    required this.label,
    required this.status,
    required this.sizeLabel,
    required this.filesLabel,
    this.modifiedLabel,
    this.displayPath,
  });
  final String directoryName, label, status, sizeLabel, filesLabel;
  final String? modifiedLabel;

  /// The real directory, reported by daemons from 1.0.46 on (Web
  /// `workspaceLocation`: `ws.displayPath ?? default`, so only an absent
  /// value falls back); older daemons only kept `~/.slock/agents/`.
  final String? displayPath;
  String get location => displayPath ?? '~/.slock/agents/$directoryName/';
}

class RaftComputerDetailData {
  const RaftComputerDetailData({
    required this.id,
    required this.name,
    required this.online,
    required this.isComputer,
    required this.slug,
    required this.runtimes,
    required this.createdLabel,
    required this.agents,
    required this.canManage,
    this.description,
    this.hostname,
    this.os,
    this.platformLine,
    this.windows = false,
    this.computerVersion,
    this.versionKind = RaftComputerVersionKind.unknown,
    this.availableVersion,
    this.creator,
    this.owner,
    this.diskLowTitle,
    this.commands,
    this.service,
    this.upgradeLink = RaftComputerUpgradeLink.none,
    this.upgradeVersion = '',
    this.requestOutcome = RaftComputerUpgradeOutcome.none,
    this.highlightedAgentIds = const {},
    this.runtimeDetection,
    this.canRescanRuntimes = false,
    this.releaseNotes,
    this.versionNotice,
    this.deviceGlyph = RaftGlyph.monitor,
    this.restartProgress,
    this.restartShared = false,
    this.revoked,
  });
  final String id, name, slug, createdLabel;

  /// Every Computer of this machine was revoked (Web `machine.revocation`):
  /// its notice replaces "Migrate to Computer", and the status reads "Key
  /// revoked".
  final RaftComputerRevokedData? revoked;

  /// A restart in flight / just ended that the app shares with the rack row
  /// (Web computerOperationProgress); used when [restartShared]. Otherwise
  /// the page keeps its own progress.
  final ({bool done, String? error})? restartProgress;
  final bool restartShared;

  /// The device shape in the header (Web ComputerDeviceIcon).
  final RaftGlyph deviceGlyph;

  /// The version-floor notice at the top of the page (Web ComputerVersionNotice).
  final RaftComputerVersionNoticeData? versionNotice;

  /// The explicit detection state while it is pending / did not finish (Web
  /// `Machine.runtimeDetection`); null when complete or not reported.
  final RaftRuntimeDetection? runtimeDetection;

  /// Whether the viewer may use the rescan route: the creator or someone with
  /// Edit Machines.
  final bool canRescanRuntimes;

  /// Notes of the version this Computer can upgrade to, when the server sent
  /// them for exactly that version.
  final RaftComputerReleaseNotes? releaseNotes;

  /// Set only while the Computer is offline with an upgrade in flight;
  /// [upgradeVersion] is that request's target.
  final RaftComputerUpgradeLink upgradeLink;
  final String upgradeVersion;

  /// The last web upgrade the server settled as failed / no response, while
  /// the Computer is still below its target (offline recovery card).
  final RaftComputerUpgradeOutcome requestOutcome;
  final String? description, hostname, os, platformLine, computerVersion;
  final String? availableVersion;
  final String? diskLowTitle;
  final bool online, isComputer, windows, canManage;
  final RaftComputerVersionKind versionKind;

  /// Detected Runtimes chips: label (with its availability suffix) and
  /// whether this machine reported it.
  final List<(String, bool)> runtimes;
  final RaftComputerCreator? creator;

  /// Who Raft records as the owner; null is Public.
  final RaftComputerOwner? owner;
  final List<RaftComputerAgent> agents;
  final RaftComputerCommandSet? commands;
  final RaftComputerService? service;
  final Set<String> highlightedAgentIds;
}

/// A failed request whose message the page shows as-is.
/// A computer action failed with copy written for the user (an English
/// catalog source string, localized by the display layer).
class RaftComputerActionError extends RaftUserError {
  const RaftComputerActionError(super.message);
}

class RaftComputerDetailActions {
  const RaftComputerDetailActions({
    required this.rename,
    required this.describe,
    required this.scanWorkspaces,
    required this.deleteWorkspace,
    required this.restart,
    required this.deleteComputer,
    required this.bulk,
    this.upgrade,
    this.openAgent,
    this.createAgent,
    this.runtimeChip,
    this.runtimeChips,
    this.changeModel,
    this.rescanRuntimes,
    this.openCreator,
    this.openOwner,
    this.transferOwner,
    this.makeMine,
    this.confirmDelete,
    this.openInstallGuide,
    this.confirmRestart,
    this.confirmUpgrade,
  });

  /// Web ComputerActionConfirms: the confirmation each Restart / Upgrade click
  /// goes through first. True means confirmed; null skips the confirmation.
  final Future<bool> Function()? confirmRestart;
  final Future<bool> Function(String version)? confirmUpgrade;

  /// Opens the install guide (the version notice's link).
  final VoidCallback? openInstallGuide;

  /// Replaces the built-in Delete Computer confirmation (the app's
  /// DeleteComputerDialog: own-computer key revocation and force unbind).
  final Future<void> Function()? confirmDelete;
  final Future<void> Function(String name) rename;
  final Future<void> Function(String? description) describe;
  final Future<List<RaftComputerWorkspace>> Function() scanWorkspaces;

  final Future<void> Function(String directoryName) deleteWorkspace;

  /// Throws [RaftComputerActionError] with the copy to show.
  final Future<void> Function() restart;
  final Future<void> Function(String version)? upgrade;
  final Future<void> Function() deleteComputer;

  /// Runs [mode] for the agent ids; returns how many failed.
  final Future<int> Function(RaftComputerBulk mode, List<String> agentIds) bulk;
  final ValueChanged<String>? openAgent;
  final VoidCallback? createAgent;

  /// Detected Runtimes chip [index] with its usage hover card
  /// (RuntimeAccountUsageGateChip); null keeps the plain chip.
  final Widget? Function(int index)? runtimeChip;

  /// The whole Detected runtimes row (MachineRuntimeChips groups with "Show
  /// all supported"); replaces the [RaftComputerDetailData.runtimes] chips.
  final Widget Function()? runtimeChips;

  /// Opens the two-step model chooser. True means it finished (including a
  /// partial result), so the view leaves selection mode just like Web.
  final Future<bool> Function(List<String> agentIds)? changeModel;

  /// Asks the Computer which runtimes are installed, right now. Throws
  /// [RaftRuntimeRescanFailure] when the request did not go through.
  final Future<void> Function()? rescanRuntimes;

  /// Opens the creator's profile (the Creator row is a button when set).
  final VoidCallback? openCreator;

  /// The Owner row: opens the owner's profile, opens Transfer owner (set when
  /// the viewer may), claims a Public Computer (set when they connected it).
  final VoidCallback? openOwner;
  final VoidCallback? transferOwner;
  final Future<void> Function()? makeMine;
}

/// Text helpers for the Tailwind classes this page writes in JSX.
class _Ink {
  _Ink(this.t);
  final RaftTokens t;

  Color get strong => t.colors['foreground-strong']!;
  Color muted(double brutalAlpha) =>
      raftPanelInk(t, brutalAlpha, t.colors['foreground-muted']!);
  Color get orange => t.ui['warning-strong'];

  TextStyle body(double size, double line, {Color? color, FontWeight? w}) {
    final slot = switch (size) {
      <= 11 => RaftTypeScale.label,
      <= 12 => RaftTypeScale.caption,
      <= 13 => RaftTypeScale.footnote,
      <= 14 => RaftTypeScale.callout,
      <= 15 => RaftTypeScale.subhead,
      <= 17 => RaftTypeScale.headline,
      _ => RaftTypeScale.title,
    };
    return raftCssText.merge(
      t.scale(slot, color: color, weight: w ?? FontWeight.w400),
    );
  }

  TextStyle mono(double size, double line, {Color? color, FontWeight? w}) {
    final slot = size <= 12 ? RaftTypeScale.monoMeta : RaftTypeScale.monoCode;
    return raftCssText.merge(
      t.scale(slot, mono: true, color: color, weight: w),
    );
  }

  /// `text-xs leading-5 text-foreground-muted`.
  TextStyle get note => body(12, 20, color: muted(.6));
}

/// `border-b border-line-muted theme-brutal:border-black/10` (also border-t).
Color computerPanelRule(RaftTokens t) => raftPanelRuleColor(t);

/// The border takes layout space like CSS (`Container` adds the border
/// dimensions to its padding).
Widget _rule(
  RaftTokens t, {
  Key? key,
  required bool top,
  required Widget child,
}) => Container(
  key: key,
  decoration: BoxDecoration(
    border: top
        ? Border(top: BorderSide(color: computerPanelRule(t)))
        : Border(bottom: BorderSide(color: computerPanelRule(t))),
  ),
  child: child,
);

Widget _gapColumn(double gap, List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) SizedBox(height: gap),
      children[i],
    ],
  ],
);

/// `<Terminal size={16} /> <SectionEyebrow>` header row (`flex items-center
/// gap-2`).
Widget _terminalEyebrow(RaftTokens t, String label) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    RaftIcon(RaftGlyph.terminal, size: 16, color: _Ink(t).strong),
    const SizedBox(width: 8),
    Flexible(child: RaftSectionEyebrow(label)),
  ],
);

/// `<Button size="sm" className="px-2 py-1 text-xs flex items-center
/// gap-1">` with a 12px Lucide icon.
Widget _smallButton(
  String label, {
  Key? key,
  RaftGlyph? glyph,
  RaftButtonRecipeVariant variant = RaftButtonRecipeVariant.outline,
  RaftButtonRecipeVariant? raftVariant,
  VoidCallback? onPressed,
  String? tooltip,
}) {
  final button = Builder(
    builder: (context) => RaftButton(
      key: key,
      label: label,
      glyph: glyph,
      glyphSize: 12,
      uiVariant: RaftButtonVariant.fromRecipe(raftVariant ?? variant),
      uiSize: RaftButtonSize.sm,
      onPressed: onPressed,
    ),
  );
  // A hover tooltip (Web `<Tooltip content>`); the button keeps its own label.
  return tooltip == null
      ? button
      : Builder(
          builder: (context) =>
              RaftTooltip(message: raftText(context, tooltip), child: button),
        );
}

/// `px-3 py-2 text-sm font-bold flex items-center gap-1.5` / `px-4 py-2`
/// action buttons with a 14px icon.
Widget _actionButton(
  String label, {
  Key? key,
  RaftGlyph? glyph,
  RaftButtonRecipeVariant variant = RaftButtonRecipeVariant.outline,
  VoidCallback? onPressed,
  double horizontal = 12,
  RaftButtonRecipeVariant? raftVariant,
  RaftButtonRecipeSize? raftSize,
  String? tooltip,
}) => Builder(
  builder: (context) {
    final sourceSize = raftSize != null;
    return RaftButton(
      key: key,
      label: label,
      glyph: glyph,
      glyphSize: sourceSize ? null : 14,
      uiVariant: RaftButtonVariant.fromRecipe(raftVariant ?? variant),
      uiSize: sourceSize
          ? RaftButtonSize.fromRecipe(raftSize)
          : RaftButtonSize.sm,
      tooltip: tooltip,
      onPressed: onPressed,
    );
  },
);

// ------------------------------------------------------------------ panel

class RaftComputerDetailView extends StatefulWidget {
  const RaftComputerDetailView({
    super.key,
    required this.data,
    required this.actions,
    this.onBack,
    this.onClose,
    this.backKey,
    this.headerKey,
    this.agentNotice,
    this.creatorAction,
    this.infoNotice,
    this.afterInfo,
    this.agentFooter,
  });
  final RaftComputerDetailData data;
  final RaftComputerDetailActions actions;

  /// MachineDetailPanel `onMobileBack`: the boxed Back below md.
  final VoidCallback? onBack;

  /// The docked panel's Close (Web MachinePanelHeader `onClose`, `hidden
  /// md:flex`): an X in the header, named "Close"; null on a phone page,
  /// which has Back instead.
  final VoidCallback? onClose;
  final Key? backKey, headerKey;
  final Widget? agentNotice;

  /// Beside the Creator (Web ComputerHandoverButton).
  final Widget? creatorAction;

  /// Under the Info rows (Web ComputerHandoverNotice).
  final Widget? infoNotice;

  /// A section between Info and the agents (Web MachineWorkerRuntimesSection).
  final Widget? afterInfo;

  /// The attached row under an agent's row outside selection (Web
  /// MachineAgentProcJobs).
  final RaftListRow? Function(String agentId)? agentFooter;
  @override
  State<RaftComputerDetailView> createState() => _RaftComputerDetailViewState();
}

class _RaftComputerDetailViewState extends State<RaftComputerDetailView> {
  RaftComputerDetailData get d => widget.data;
  bool get online => d.online;
  bool get upgrading =>
      !d.online &&
      d.isComputer &&
      d.upgradeLink == RaftComputerUpgradeLink.reconnecting;
  bool get isComputer => d.isComputer;

  bool editingName = false, savingName = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when name editing starts, the name is typed, a save starts or another computer is shown.
  String nameError = '';
  final nameField = TextEditingController();
  bool editingDescription = false, savingDescription = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when description editing starts, the text is typed, a save starts or another computer is shown.
  String descriptionError = '';
  final descriptionField = TextEditingController();

  bool selectionMode = false;
  final selected = <String>{};
  RaftComputerBulk? bulkAction;
  bool changingModel = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when a bulk action starts, selection is cancelled or another computer is shown.
  String bulkError = '';

  bool scanned = false, scanning = false;
  int _scanRevision = 0;
  List<RaftComputerWorkspace> workspaces = const [];

  bool showRecoverySetup = false;
  bool? recoveryGuide;
  String? recoveryKey;

  /// computerOperationProgress: restart in flight / done / error.
  ({bool done, String? error})? operation;
  Timer? operationTimer;
  RaftDialogRoute<bool>? confirmationRoute;

  void closeConfirmation() {
    final route = confirmationRoute;
    confirmationRoute = null;
    if (route?.isActive != true) return;
    // The owner can disappear while its Navigator is building. Remove this
    // exact modal after the frame; never pop whichever page is now on top.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route!.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void didUpdateWidget(RaftComputerDetailView old) {
    super.didUpdateWidget(old);
    if (old.data.id != d.id) {
      closeConfirmation();
      editingName = editingDescription = selectionMode = false;
      // Errors and the in-flight bulk action belong to the previous computer.
      nameError = descriptionError = bulkError = '';
      bulkAction = null;
      changingModel = false;
      selected.clear();
      _scanRevision++;
      scanned = scanning = false;
      workspaces = const [];
      operation = null;
    }
    // Agents that left the machine drop out of the selection.
    selected.removeWhere((id) => !d.agents.any((a) => a.id == id));
  }

  @override
  void dispose() {
    closeConfirmation();
    operationTimer?.cancel();
    nameField.dispose();
    descriptionField.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ actions

  Future<void> saveName() async {
    final next = nameField.text.trim();
    if (next.isEmpty) {
      setState(() => nameError = 'Computer name is required');
      return;
    }
    if (next == d.name) {
      setState(() => editingName = false);
      return;
    }
    final computerId = d.id;
    setState(() {
      nameError = '';
      savingName = true;
    });
    try {
      await widget.actions.rename(next);
      if (mounted && d.id == computerId) setState(() => editingName = false);
    } catch (_) {
      if (mounted && d.id == computerId) {
        setState(() => nameError = 'Failed to rename computer');
      }
    } finally {
      if (mounted) setState(() => savingName = false);
    }
  }

  Future<void> saveDescription() async {
    final next = descriptionField.text.trim();
    if (next.length > 500) {
      setState(
        () => descriptionError = 'Description must be 500 characters or less',
      );
      return;
    }
    if (next == (d.description ?? '')) {
      setState(() => editingDescription = false);
      return;
    }
    final computerId = d.id;
    setState(() {
      descriptionError = '';
      savingDescription = true;
    });
    try {
      await widget.actions.describe(next.isEmpty ? null : next);
      if (mounted && d.id == computerId) {
        setState(() => editingDescription = false);
      }
    } catch (_) {
      if (mounted && d.id == computerId) {
        setState(() => descriptionError = 'Failed to update description');
      }
    } finally {
      if (mounted) setState(() => savingDescription = false);
    }
  }

  Future<void> scan() async {
    if (scanning) return;
    final revision = ++_scanRevision;
    setState(() => scanning = true);
    List<RaftComputerWorkspace>? found;
    try {
      found = await widget.actions.scanWorkspaces();
    } catch (_) {
      // Keep the last workspace list when a refresh fails.
    }
    if (!mounted || revision != _scanRevision) return;
    setState(() {
      if (found != null) workspaces = found;
      scanned = true;
      scanning = false;
    });
  }

  Future<void> deleteWorkspace(RaftComputerWorkspace ws) async {
    final ok = await _confirm(
      title: 'Delete workspace',
      message:
          'Delete workspace for "${ws.label}"? This permanently removes all workspace files (MEMORY.md, notes/, etc.) from the computer.',
      confirmLabel: 'Delete workspace',
      cancelLabel: 'Keep Workspace',
    );
    if (ok != true) return;
    await widget.actions.deleteWorkspace(ws.directoryName);
    if (mounted) {
      setState(
        () => workspaces = [
          for (final e in workspaces)
            if (e.directoryName != ws.directoryName) e,
        ],
      );
    }
  }

  Future<void> restart() async {
    final confirm = widget.actions.confirmRestart;
    if (confirm != null && !await confirm()) return;
    if (!mounted) return;
    if (d.restartShared) {
      // The app owns the progress (shared with the rack row).
      await widget.actions.restart();
      return;
    }
    operationTimer?.cancel();
    setState(() => operation = (done: false, error: null));
    try {
      await widget.actions.restart();
      // Progress stays until the Computer reconnects; the Web gives up
      // after 60s so the buttons come back.
      operationTimer = Timer(const Duration(seconds: 60), () {
        if (!mounted) return;
        setState(
          () => operation = (
            done: true,
            error: 'Restart timed out. Check that the Computer is online and retry.',
          ),
        );
        operationTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => operation = null);
        });
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => operation = (
          done: true,
          error: RaftErrorScope.of(context)(
            e,
            fallback: 'Failed to request restart. The Computer must be online.',
          ),
        ),
      );
      operationTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => operation = null);
      });
    }
  }

  Future<void> upgrade(String target) async {
    final confirm = widget.actions.confirmUpgrade;
    if (confirm != null && !await confirm(target)) return;
    if (!mounted) return;
    await widget.actions.upgrade?.call(target);
  }

  Future<void> deleteComputer() async {
    if (widget.actions.confirmDelete case final confirmDelete?) {
      await confirmDelete();
      return;
    }
    final count = d.agents.length;
    if (count > 0) {
      await _confirm(
        title: 'Cannot delete computer',
        message:
            'This computer has $count ${count == 1 ? 'agent' : 'agents'} assigned. Remove all agents before deleting the computer.',
        confirmLabel: 'Got It',
        variant: RaftButtonRecipeVariant.outline,
        showCancel: false,
      );
      return;
    }
    final computerId = d.id;
    final action = widget.actions.deleteComputer;
    await _confirm(
      title: 'Delete computer',
      message:
          'Delete "${d.name}"? Its connection to this server is removed and its agents can no longer use it.',
      confirmLabel: 'Delete computer',
      cancelLabel: 'Keep Computer',
      onConfirm: () async {
        if (mounted && d.id == computerId) await action();
      },
    );
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    RaftButtonRecipeVariant variant = RaftButtonRecipeVariant.danger,
    bool showCancel = true,
    Future<void> Function()? onConfirm,
  }) async {
    if (confirmationRoute?.isActive == true) return null;
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = RaftDialogRoute<bool>(
      dismissible: false,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      builder: (_) => RaftConfirmDialog(
        surfaceKey: const ValueKey('computer-dialog'),
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        confirmVariant: variant,
        showCancel: showCancel,
        onConfirm: onConfirm,
      ),
    );
    confirmationRoute = route;
    try {
      return await navigator.push(route);
    } finally {
      if (identical(confirmationRoute, route)) confirmationRoute = null;
    }
  }

  Future<void> runBulk(RaftComputerBulk action) async {
    final chosen = d.agents.where((a) => selected.contains(a.id)).toList();
    final targets = action == RaftComputerBulk.start
        ? chosen.where((a) => !a.online).toList()
        : action == RaftComputerBulk.stop
        ? chosen.where((a) => a.online).toList()
        : chosen;
    if (targets.isEmpty) return;
    final computerId = d.id;
    setState(() {
      bulkAction = action;
      bulkError = '';
    });
    final failed = await widget.actions.bulk(action, [
      for (final a in targets) a.id,
    ]);
    // The view moved to another computer: its selection and errors are its own.
    if (!mounted || d.id != computerId) return;
    setState(() {
      bulkAction = null;
      if (failed > 0) {
        // Web `machine.detail.bulkActionFailed` (ICU plural on `total`).
        bulkError = raftFormat(
          context,
          targets.length == 1
              ? '{failed} of {total} agent action failed. Try again or open an agent for details.'
              : '{failed} of {total} agent actions failed. Try again or open an agent for details.',
          {'failed': failed, 'total': targets.length},
        );
      } else {
        selectionMode = false;
        selected.clear();
      }
    });
  }

  Future<void> showStopConfirm() async {
    final count = d.agents
        .where((a) => selected.contains(a.id) && a.online)
        .length;
    final ok = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('computer-dialog'),
        title: "Stop agents?",
        message:
            'Stop $count selected online ${count == 1 ? 'agent' : 'agents'}? They will stop processing messages.',
        confirmLabel: 'Stop agents',
        cancelLabel: 'Keep Working',
        confirmVariant: RaftButtonRecipeVariant.warning,
      ),
    );
    if (ok == true) await runBulk(RaftComputerBulk.stop);
  }

  Future<void> showResetOptions() async {
    final count = selected.length;
    final mode = await showRaftDialog<RaftComputerBulk>(
      context: context,
      // Web `DialogCard` without `closeOnBackdrop`: a stray press on the
      // scrim keeps the choice; Escape and Back still close it.
      barrierDismissible: false,
      builder: (_) => RaftDismissScope(child: _BulkResetDialog(count: count)),
    );
    if (mode != null) await runBulk(mode);
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final manage = d.canManage;
    return RaftPanelTextScope(
      child: Column(
        key: const ValueKey('computer-detail-panel'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, t),
          Expanded(
            child: ColoredBox(
              color: t.colors['layer-panel']!,
              child: SingleChildScrollView(
                key: const Key('fleet-detail'),
                padding: raftScrollPadding(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _identity(t),
                    if (d.versionNotice case final notice?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: RaftComputerVersionNotice(
                          data: notice,
                          onUpgrade: () =>
                              upgrade(notice.upgradeTargetVersion ?? ''),
                          onOpenInstallGuide:
                              widget.actions.openInstallGuide ?? () {},
                        ),
                      ),
                    if (d.diskLowTitle case final diskTitle?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: RaftBanner(
                          key: const ValueKey('computer-disk-low-banner'),
                          title: diskTitle,
                          description: 'Agents on this computer may fail to save work or start. Raft removes its own old migration data automatically; if space stays low, free up space on this computer.',
                          size: RaftBannerRecipeSize.sm,
                          titleGap: 4,
                        ),
                      ),
                    _nameSection(t, manage),
                    _descriptionSection(t, manage),
                    _infoSection(t),
                    ?widget.afterInfo,
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: _gapColumn(RaftSpace.x2, [
                        _gapColumn(RaftSpace.x6, [
                          if (d.revoked case final revoked?)
                            RaftComputerRevokedNotice(data: revoked)
                          else if (!isComputer && manage)
                            ?_migrateBlock(t)
                          else if (!isComputer && !online)
                            _connectionAdminOnly(t),
                          if (isComputer &&
                              !online &&
                              d.upgradeLink ==
                                  RaftComputerUpgradeLink.reconnecting)
                            _reconnectingCard(t, manage)
                          else if (isComputer && !online)
                            _recoveryCard(t, manage),
                          _agentsSection(t, manage),
                        ]),
                        if (online)
                          _rule(
                            t,
                            top: true,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: _workspacesSection(t, manage),
                            ),
                          ),
                        if (manage) _actionsSection(t),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// PanelHeader with the Monitor 18 icon, `iconBg="bg-primary-soft
  /// theme-brutal:bg-soft-signal ..."` and `iconAlwaysVisible`.
  Widget _header(BuildContext context, RaftTokens t) => RaftStatusBarSource(
    color: t.colors['layer-canvas-muted']!,
    child: Container(
      key: widget.headerKey ?? const ValueKey('computer-section-header'),
      // MainLayout's content column (`bg-layer-canvas-muted`) shows through
      // the transparent PanelHeader.
      color: t.colors['layer-canvas-muted'],
      child: RaftPanelHeaderBar(
        title: '${d.name}',
        barHeight: widget.onClose != null
            ? null
            : MediaQuery.sizeOf(context).height <= 600
            ? RaftMetrics.compactPanelHeader
            : RaftMetrics.panelHeader,
        useHostChrome: true,
        iconAlwaysVisible: true,
        onBack: widget.onBack,
        backKey: widget.backKey,
        actions: [
          if (widget.onClose case final close?)
            RaftPanelAction(
              key: const ValueKey('machine-panel-close'),
              glyph: RaftGlyph.x,
              tooltip: raftText(context, 'Close'),
              onPressed: close,
            ),
        ],
        iconSlot: RaftPanelHeaderIconTile(
          glyph: d.deviceGlyph,
          // border-0 bg-fill-muted.
          background: t.colors['fill-muted']!,
          borderless: !false,
        ),
      ),
    ),
  );

  /// raft-ui look of the identity block (MachineDetailPanel): `flex items-start
  /// gap-4 px-5 py-5`, a neutral `IconTile size="lg"`, the PanelTitle, a soft
  /// status `Badge` (square `Status` + one word) and the hostname in
  /// `text-mono-meta text-foreground-hint`.
  Widget _identityRaft(RaftTokens t) {
    final tone = online
        ? RaftStatusVariant.success
        : upgrading
        ? RaftStatusVariant.primary
        : RaftStatusVariant.default_;
    return _rule(
      t,
      key: const ValueKey('computer-section-identity'),
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RaftIconTile(glyph: d.deviceGlyph, size: RaftIconTileSize.lg),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  RaftCssText(
                    '${d.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: raftPanelTitleStyle(t),
                  ),
                  RaftBadge(
                    label: raftText(
                      context,
                      online
                          ? 'Online'
                          : upgrading
                          ? 'Updating…'
                          : d.revoked != null
                          ? 'Key revoked'
                          : 'Offline',
                    ),
                    appearance: RaftBadgeRecipeAppearance.soft,
                    variant: switch (tone) {
                      RaftStatusVariant.success =>
                        RaftBadgeRecipeVariant.success,
                      RaftStatusVariant.primary =>
                        RaftBadgeRecipeVariant.primary,
                      _ => RaftBadgeRecipeVariant.muted,
                    },
                    leading: RaftStatus(variant: tone),
                  ),
                  for (final fact in [d.hostname, d.platformLine].nonNulls)
                    if (fact.isNotEmpty)
                      RaftCssText(
                        fact,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(
                          RaftTypeScale.monoMeta,
                          mono: true,
                          color: t.ui.foregroundHint,
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// `flex items-start gap-4 px-5 py-5 border-b`: Card size-16 + Monitor 28,
  /// name (`text-lg font-bold leading-tight`), status (StatusDot + `text-sm
  /// font-mono` muted/60), hostname (`text-sm font-mono` muted/50).
  Widget _identity(RaftTokens t) => _identityRaft(t);

  /// Eyebrow + pencil row: `flex items-center gap-2 mb-1`.
  Widget _editableEyebrow(
    String label, {
    required bool canEdit,
    required String tooltip,
    required Key key,
    required VoidCallback onEdit,
  }) => Row(
    children: [
      Flexible(child: RaftSectionEyebrow(label)),
      if (canEdit) ...[
        const SizedBox(width: 8),
        RaftButton(
          key: key,
          glyph: RaftGlyph.pencil,
          glyphSize: 14,
          tooltip: tooltip,
          uiVariant: RaftButtonVariant.ghost,
          uiSize: RaftButtonSize.iconMd,
          onPressed: onEdit,
        ),
      ],
    ],
  );

  Widget _section(RaftTokens t, String name, List<Widget> children) => _rule(
    t,
    key: ValueKey('computer-section-$name'),
    top: false,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _saveCancel(bool saving, VoidCallback save, VoidCallback cancel) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _smallButton(
            'Save',
            variant: RaftButtonRecipeVariant.accent,
            onPressed: saving ? null : save,
          ),
          const SizedBox(width: 6),
          _smallButton('Cancel', onPressed: saving ? null : cancel),
        ],
      );

  Widget _nameSection(RaftTokens t, bool manage) {
    final ink = _Ink(t);
    return _section(t, 'name', [
      _editableEyebrow(
        'Name',
        canEdit: manage && !editingName,
        tooltip: 'Edit computer name',
        key: const ValueKey('computer-edit-name'),
        onEdit: () => setState(() {
          nameField.text = '${d.name}';
          nameError = '';
          editingName = true;
        }),
      ),
      const SizedBox(height: 4),
      if (manage && editingName)
        // Escape in the field cancels the rename only; the panel's own Escape
        // (close) is not reached (Web: the field marks it handled).
        RaftDismissScope(
          onDismiss: () => setState(() => editingName = false),
          child: _gapColumn(5, [
            RaftRecipeInput(
              fieldKey: const ValueKey('computer-name-field'),
              controller: nameField,
              placeholder: 'Computer name',
              autofocus: true,
              onChanged: (_) {
                if (nameError.isNotEmpty) setState(() => nameError = '');
              },
              onSubmitted: (_) => saveName(),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: _saveCancel(
                savingName,
                saveName,
                () => setState(() => editingName = false),
              ),
            ),
            if (nameError.isNotEmpty)
              RaftCssText(
                raftText(context, nameError),
                style: ink.body(12, 16, color: ink.orange, w: FontWeight.w700),
              ),
          ]),
        )
      else
        RaftCssText('${d.name}', style: ink.body(14, 20, color: ink.strong)),
    ]);
  }

  Widget _descriptionSection(RaftTokens t, bool manage) {
    final ink = _Ink(t);
    final description = d.description ?? '';
    return _section(t, 'description', [
      _editableEyebrow(
        'Description',
        canEdit: manage && !editingDescription,
        tooltip: 'Edit computer description',
        key: const ValueKey('computer-edit-description'),
        onEdit: () => setState(() {
          descriptionField.text = description;
          descriptionError = '';
          editingDescription = true;
        }),
      ),
      const SizedBox(height: 4),
      if (manage && editingDescription)
        RaftDismissScope(
          onDismiss: () => setState(() => editingDescription = false),
          // Web `save-computer-description` (Mod+Enter) saves the draft.
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter, control: true):
                  saveDescription,
              const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                  saveDescription,
            },
            child: _gapColumn(5, [
              RaftRecipeTextarea(
                fieldKey: const ValueKey('computer-description-field'),
                controller: descriptionField,
                placeholder: 'What is this computer used for?',
                minHeight: 80,
                maxLength: 500,
                autofocus: true,
                onChanged: (_) => setState(() => descriptionError = ''),
              ),
              Row(
                children: [
                  _saveCancel(
                    savingDescription,
                    saveDescription,
                    () => setState(() => editingDescription = false),
                  ),
                  const Spacer(),
                  RaftCssText(
                    '${descriptionField.text.length}/500',
                    style: ink.mono(11, 16, color: ink.muted(.4)),
                  ),
                ],
              ),
              if (descriptionError.isNotEmpty)
                RaftCssText(
                  raftText(context, descriptionError),
                  style: ink.body(
                    12,
                    16,
                    color: ink.orange,
                    w: FontWeight.w700,
                  ),
                ),
            ]),
          ),
        )
      else
        RaftCssText(
          description.isEmpty ? 'No description' : description,
          style: description.isEmpty
              ? ink.body(14, 20, color: t.ui.foregroundHint)
              : ink.body(14, 22.75, color: ink.strong),
        ),
    ]);
  }

  Widget _infoSection(RaftTokens t) {
    final ink = _Ink(t);
    final version = d.computerVersion;

    final creator = d.creator;

    Widget versionValue() {
      if (version is String && version.isNotEmpty) {
        final requiredUpdate = d.versionNotice != null;
        final outdated =
            requiredUpdate || d.versionKind == RaftComputerVersionKind.outdated;
        final status = requiredUpdate
            ? 'Update required'
            : outdated
            ? 'Update available'
            : d.versionKind == RaftComputerVersionKind.current
            ? 'Up to date'
            : null;
        final value = Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'v$version',
                style: ink.mono(
                  14,
                  20,
                  color: outdated ? ink.orange : ink.strong,
                  w: outdated ? FontWeight.w700 : null,
                ),
              ),
              if (status != null)
                TextSpan(
                  text: ' · ${raftText(context, status)}',
                  style: ink.body(
                    12,
                    16,
                    color: outdated ? ink.orange : t.ui.foregroundHint,
                    w: outdated ? FontWeight.w700 : null,
                  ),
                ),
              // Online, the link sits beside the upgrade button instead.
              if (d.releaseNotes case final notes? when !online) ...[
                const TextSpan(text: ' '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: RaftReleaseNotesLink(notes: notes),
                ),
              ],
            ],
          ),
        );
        if (d.availableVersion case final target?
            when !requiredUpdate && outdated) {
          return RaftTooltip(
            message: raftFormat(context, 'Update available: v{version}', {
              'version': target,
            }),
            child: value,
          );
        }
        return value;
      }
      return RaftCssText(
        !online
            ? '—'
            : d.versionNotice != null
            ? 'Version not reported'
            : 'Reading version…',
        style: ink.body(14, 20, color: t.ui.foregroundHint),
      );
    }

    return _section(t, 'info', [
      const RaftSectionEyebrow('Info'),
      const SizedBox(height: 12),
      _gapColumn(12, [
        if ((d.os ?? '').isNotEmpty)
          RaftKeyValueRow(label: 'OS', value: d.os!, mono: true),
        if (isComputer)
          RaftKeyValueRow.child(
            label: 'Computer version',
            child: versionValue(),
          ),
        // Online, not a manager, newer version exists: say who can act (the
        // offline card has its own admin-only line).
        if (isComputer &&
            !d.canManage &&
            online &&
            d.versionKind == RaftComputerVersionKind.outdated)
          RaftCssText(
            raftFormat(
              context,
              'v{version} is available. Ask an admin to upgrade.',
              {'version': d.availableVersion ?? ''},
            ),
            key: const ValueKey('computer-upgrade-ask-admin'),
            style: ink.note,
          ),
        if (online && d.runtimeDetection != null)
          RaftRuntimeDetectionNotice(
            detection: d.runtimeDetection!,
            canRescan:
                d.canRescanRuntimes && widget.actions.rescanRuntimes != null,
            rescan: widget.actions.rescanRuntimes ?? () async {},
          ),
        RaftKeyValueRow.child(
          label: 'Detected runtimes',
          child:
              widget.actions.runtimeChips?.call() ??
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (i, (label, detected)) in d.runtimes.indexed)
                    widget.actions.runtimeChip?.call(i) ??
                        RaftRuntimeChip(label: label, detected: detected),
                ],
              ),
        ),
        // `flex flex-wrap gap-x-8 gap-y-3`.
        Wrap(
          spacing: 32,
          runSpacing: 12,
          children: [
            RaftKeyValueRow(
              label: 'Created',
              mono: true,
              value: d.createdLabel,
            ),
            if (isComputer)
              RaftKeyValueRow.child(
                label: 'Creator',
                child: creator != null
                    ? _creatorLink(
                        creator,
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RaftAvatarSlot(
                              name: creator.name,
                              agent: false,
                              avatarUrl: creator.avatarUrl,
                              slot: RaftAvatarSlotContext.creatorLink,
                            ),
                            const SizedBox(width: 8),
                            // `truncate`: the name gives way to the handle,
                            // then the handle to the line.
                            Flexible(
                              child: NameHandleLine(
                                name: RaftCssText(
                                  creator.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ink.body(
                                    14,
                                    20,
                                    color: ink.strong,
                                    w: FontWeight.w700,
                                  ),
                                ),
                                handle: RaftCssText(
                                  '@${creator.handle}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ink.mono(12, 16, color: ink.muted(.5)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : RaftCssText(
                        'No creator',
                        style: ink.body(14, 20, color: t.ui.foregroundHint),
                      ),
              ),
            // Web ComputerOwnerField: after Creator, for every machine row.
            RaftKeyValueRow.child(
              label: 'Owner',
              child: RaftComputerOwnerValue(
                owner: d.owner,
                openOwner: widget.actions.openOwner,
                transfer: widget.actions.transferOwner,
                makeMine: widget.actions.makeMine,
              ),
            ),
          ],
        ),
      ]),
      if (widget.infoNotice case final notice?) ...[
        const SizedBox(height: RaftSpace.x4),
        notice,
      ],
    ]);
  }

  /// The creator button (Web `openProfile("human", creator.id)`); a plain row
  /// where the app cannot open profiles.
  Widget _creatorLink(RaftComputerCreator creator, Widget row) {
    final open = widget.actions.openCreator;
    final link = open == null
        ? row
        : RaftInteractive(
            key: const ValueKey('computer-creator-link'),
            onPressed: open,
            semanticLabel: '${creator.name} @${creator.handle}',
            builder: (context, state) => row,
          );
    final action = widget.creatorAction;
    return action == null
        ? link
        : Wrap(
            spacing: RaftSpace.x2,
            runSpacing: RaftSpace.x2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [link, action],
          );
  }

  Widget _commandStep(String label, String command, {String? copyLabel}) {
    final ink = _Ink(RaftTokens.of(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftCssText(
          label,
          style: ink.body(12, 16, color: ink.muted(.6), w: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        RaftCopyableCode(
          command,
          copyLabel: copyLabel ?? 'Copy $label command',
        ),
      ],
    );
  }

  Widget? _migrateBlock(RaftTokens t) {
    final c = d.commands;
    if (c == null) return null;
    final windows = d.windows;
    final ink = _Ink(t);
    return Column(
      key: const ValueKey('computer-section-migrate'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftSectionEyebrow(
          'Migrate to Computer${windows ? ' · Windows x64' : ''}',
        ),
        const SizedBox(height: 8),
        RaftCssText(
          "Raft Computer replaces the legacy app — it runs the agents on this computer and keeps itself up to date. Migrating keeps this computer's agents. Run this on the computer itself (${windows ? 'Windows x64 PowerShell' : 'macOS / Linux'}):",
          style: ink.note,
        ),
        const SizedBox(height: 8),
        _gapColumn(12, [
          _commandStep('1. Install', c.install),
          _commandStep('2. Setup', c.setup),
        ]),
      ],
    );
  }

  Widget _connectionAdminOnly(RaftTokens t) {
    final ink = _Ink(t);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RaftSectionEyebrow('Connection'),
        const SizedBox(height: 8),
        RaftCssText(
          'Connect commands and API key rotation are admin-only.',
          style: ink.mono(12, 16, color: ink.muted(.4)),
        ),
      ],
    );
  }

  /// `computer-upgrade-reconnecting`: the restart for an upgrade, not an
  /// outage, so no recovery commands (those return after the grace).
  Widget _reconnectingCard(RaftTokens t, bool manage) {
    final ink = _Ink(t);
    final status = d.commands?.status ?? 'raft-computer status';
    final hint = raftText(
      context,
      "If it doesn't reconnect within a few minutes, run {command} on that machine to check.",
    ).split('{command}');
    return RaftCard(
      key: const ValueKey('computer-upgrade-reconnecting'),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: RaftSpinner(size: 12),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RaftCssText(
                  raftFormat(
                    context,
                    "Upgrading to v{version}. The Computer is restarting and will reconnect when it's done.",
                    {'version': d.upgradeVersion},
                  ),
                  style: ink.body(
                    14,
                    20,
                    color: ink.strong,
                    w: FontWeight.w700,
                  ),
                ),
                if (manage) ...[
                  const SizedBox(height: 4),
                  RaftCssText.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: hint.first),
                        TextSpan(text: status, style: ink.mono(12, 20)),
                        if (hint.length > 1) TextSpan(text: hint.last),
                      ],
                    ),
                    style: ink.note,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// `computer-upgrade-request-outcome`: failed / no response / refused
  /// click, the command in mono (Web `statusCommand`).
  Widget? _outcomeLine(
    RaftTokens t,
    RaftComputerUpgradeOutcome outcome,
    Key key,
  ) {
    if (outcome == RaftComputerUpgradeOutcome.none) return null;
    final ink = _Ink(t);
    final style = ink.body(12, 20, color: t.colors['warning-strong']);
    if (outcome == RaftComputerUpgradeOutcome.refusedUnknown) {
      return RaftCssText(
        raftText(context, "Can't upgrade right now. Try again later."),
        key: key,
        style: style,
      );
    }
    final failed = outcome == RaftComputerUpgradeOutcome.failed;
    final parts = raftFormat(
      context,
      failed
          ? "The upgrade didn't complete; still on v{version}. Run {command} on that machine to check."
          : outcome == RaftComputerUpgradeOutcome.noResponseOldComputer
          ? "This Computer's version is too old to report what happened to the upgrade: it may not be running as a service, or the installer stopped early. Run {command} on that machine; the result shows in the terminal."
          : 'The last upgrade got no response from the Computer. Run {command} on that machine to check.',
      {'version': d.computerVersion ?? ''},
    ).split('{command}');
    return RaftCssText.rich(
      TextSpan(
        children: [
          TextSpan(text: parts.first),
          TextSpan(
            text: d.commands?.status ?? 'raft-computer status',
            style: ink.mono(12, 20),
          ),
          if (parts.length > 1) TextSpan(text: parts.last),
        ],
      ),
      key: key,
      style: style,
    );
  }

  Widget _recoveryCard(RaftTokens t, bool manage) {
    final ink = _Ink(t);
    final c = d.commands;
    final fresh = c;
    final slug = d.slug;
    return Column(
      key: const ValueKey('computer-section-recovery-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _terminalEyebrow(t, 'Bring this computer back online'),
        const SizedBox(height: 8),
        if (d.upgradeLink == RaftComputerUpgradeLink.overdue) ...[
          RaftCssText(
            raftFormat(
              context,
              "It didn't reconnect after the upgrade to v{version}.",
              {'version': d.upgradeVersion},
            ),
            key: const ValueKey('computer-upgrade-reconnect-overdue'),
            style: ink.body(12, 20, color: t.colors['warning-strong']),
          ),
          const SizedBox(height: 8),
        ],
        if (!manage)
          RaftCssText(
            'This computer is offline . Bringing it back online is admin-only.',
            style: ink.body(12, 20, color: ink.muted(.5)),
          )
        else if (c != null)
          _gapColumn(16, [
            // The server already settled the last web upgrade as failed / no
            // response: say so here too, not only on the online card.
            ?_outcomeLine(
              t,
              d.requestOutcome,
              const ValueKey('computer-upgrade-request-outcome'),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RaftCssText(
                  "This computer is set up on /$slug but isn't connected right now. Run this on that computer to bring it back:",
                  style: ink.note,
                ),
                const SizedBox(height: 8),
                RaftCopyableCode(c.restart),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RaftCssText(
                  "Not sure why it's offline? Check with:",
                  style: ink.note,
                ),
                const SizedBox(height: 8),
                _gapColumn(8, [
                  RaftCopyableCode(c.status),
                  RaftCopyableCode(c.doctor),
                ]),
              ],
            ),
            _rule(
              t,
              top: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The inline button sits in its parent's 16px/24px line
                    // box: a 24px row with the 12px text on its baseline.
                    Container(
                      height: 24,
                      alignment: Alignment.topLeft,
                      // ds-allow: Web MachineDetailPanel.tsx inline button in the parent 24px line box (browser baseline offset, no class)
                      padding: const EdgeInsets.only(top: 5),
                      child: RaftUnderlineTextButton(
                        key: const ValueKey('computer-recovery-setup-toggle'),
                        label: showRecoverySetup
                            ? 'Hide Install and Setup Commands'
                            : 'raft-computer: command not found? Install or re-run setup',
                        style: ink.body(
                          12,
                          16,
                          color: ink.muted(.6),
                          w: FontWeight.w700,
                        ),
                        onPressed: () => setState(
                          () => showRecoverySetup = !showRecoverySetup,
                        ),
                      ),
                    ),
                    if (showRecoverySetup && fresh != null) ...[
                      const SizedBox(height: 8),
                      _gapColumn(12, [
                        RaftCssText(
                          'If the command is not installed, run Install first. Then re-run Setup to reconnect this computer.',
                          style: ink.note,
                        ),
                        _commandStep(
                          '1. Install',
                          fresh.install,
                          copyLabel: 'Copy Install Command',
                        ),
                        _commandStep(
                          '2. Setup',
                          fresh.setup,
                          copyLabel: 'Copy Setup Command',
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ]),
      ],
    );
  }

  // ---------------------------------------------------- agents on computer

  Widget _agentsSection(RaftTokens t, bool manage) {
    final ink = _Ink(t);
    final list = d.agents;
    final allSelected = list.isNotEmpty && selected.length == list.length;
    final selectedOnline = list.where(
      (a) => selected.contains(a.id) && a.online,
    );
    final selectedOffline = list.where(
      (a) => selected.contains(a.id) && !a.online,
    );
    // `flex items-center gap-1.5`; the buttons drop to a second line at a
    // large text size instead of overflowing the header.
    final action = Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (manage && list.isNotEmpty) ...[
          if (selectionMode) ...[
            _smallButton(
              allSelected ? 'Clear All' : 'Select all',
              key: const ValueKey('computer-agents-select-all'),
              glyph: RaftGlyph.check,
              onPressed: () => setState(() {
                if (allSelected) {
                  selected.clear();
                } else {
                  selected.addAll([for (final a in list) a.id]);
                }
              }),
            ),
            _smallButton(
              'Cancel',
              raftVariant: RaftButtonRecipeVariant.ghost,
              glyph: RaftGlyph.x,
              onPressed: () => setState(() {
                selectionMode = false;
                selected.clear();
                bulkError = '';
              }),
            ),
          ] else
            _smallButton(
              'Select',
              key: const ValueKey('computer-agents-select'),
              glyph: RaftGlyph.check,
              onPressed: () => setState(() => selectionMode = true),
            ),
        ],
        if (manage && !selectionMode) ...[
          RaftButton(
            label: 'Create agent',
            glyph: RaftGlyph.plus,
            uiVariant: RaftButtonVariant.outline,
            uiSize: RaftButtonSize.md,
            onPressed: widget.actions.createAgent ?? () {},
          ),
        ],
      ],
    );
    Widget row(
      RaftComputerAgent a, {
      required bool wide,
      required double maxWidth,
    }) {
      final subtitle = a.subtitle;
      final name = a.name;
      final activityText = a.activityText;
      final plainPresence =
          activityText == 'Online' ||
          activityText == 'Offline' ||
          activityText == 'Likely online' ||
          (activityText.isEmpty &&
              (a.activity == 'online' || a.activity == 'offline'));
      final dot = RaftStatus(color: raftActivityDotColor(t, a.activity));
      final trailing = wide || plainPresence
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dot,
                if (wide && activityText.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.min(512, maxWidth * .42),
                    ),
                    child: RaftCssText(
                      activityText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ink.mono(12, 16, color: t.ui.foregroundHint),
                    ),
                  ),
                ],
              ],
            )
          : const SizedBox.shrink();
      final avatar = RaftAvatarSlot(
        name: name,
        avatarUrl: a.avatarUrl,
        slot: RaftAvatarSlotContext.listRow,
      );
      final isSelected = selected.contains(a.id);
      final located = d.highlightedAgentIds.contains(a.id);
      final item = RaftListRow(
        key: ValueKey('computer-agent-${a.id}'),
        variant: RaftListRowVariant.standard,
        selected: selectionMode && manage && isSelected,
        located: !selectionMode && located,
        onPressed: selectionMode
            ? () => setState(() {
                if (!selected.remove(a.id)) selected.add(a.id);
              })
            : () => widget.actions.openAgent?.call(a.id),
        children: [
          if (selectionMode)
            RaftCheckboxIndicator(checked: isSelected, previewOnHover: true),
          avatar,
          RaftListRowBody(
            children: [
              RaftListRowTitle(name, cssLineBox: true),
              if (subtitle.isNotEmpty) RaftListRowMeta(subtitle),
              if (!wide && !plainPresence && activityText.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 16,
                        child: Center(
                          child: RaftStatus(
                            color: raftActivityDotColor(t, a.activity),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: RaftCssText(
                          activityText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: ink.mono(12, 16, color: t.ui.foregroundMuted),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (wide || plainPresence) trailing,
        ],
      );
      if (!selectionMode) return item;
      return RaftTooltip(
        message: raftText(
          context,
          isSelected ? 'Deselect agent' : 'Select agent',
        ),
        child: Semantics(
          container: true,
          button: true,
          label: raftFormat(
            context,
            isSelected ? 'Deselect {name}' : 'Select {name}',
            {'name': name},
          ),
          excludeSemantics: true,
          onTap: () => setState(() {
            if (!selected.remove(a.id)) selected.add(a.id);
          }),
          child: item,
        ),
      );
    }

    return Column(
      key: const ValueKey('computer-section-agents'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftSectionHeader(
          label: 'Agents on this computer',
          count: list.length,
          action: action,
          wrap: true,
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          RaftCssText(
            'No agents on this computer yet',
            style: ink
                .body(14, 20, color: ink.muted(.4))
                .copyWith(fontStyle: FontStyle.italic),
          )
        else
          _gapColumn(8, [
            if (widget.agentNotice case final notice?) notice,
            if (manage && selected.isNotEmpty)
              RaftCard.item(
                selected: true,
                interactive: false,
                selectedBackground: t.colors['layer-canvas-muted'],
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // `flex flex-wrap items-center gap-2`, eyebrow `mr-auto`.
                    // The eyebrow is `mr-auto`: it takes the left of the first
                    // line and the actions the right; they wrap under it when
                    // the line is too narrow.
                    // `flex flex-wrap items-center gap-2`, eyebrow `mr-auto`.
                    RaftAutoMarginWrap(
                      children: [
                        RaftSectionEyebrow(
                          '${selected.length} selected',
                          color: ink.strong,
                        ),
                        _smallButton(
                          bulkAction == RaftComputerBulk.start
                              ? 'Starting…'
                              : 'Start',
                          glyph: RaftGlyph.play,
                          variant: RaftButtonRecipeVariant.success,
                          tooltip: online
                              ? 'Start selected offline agents'
                              : 'Computer must be online to start agents',
                          onPressed:
                              bulkAction == null &&
                                  selectedOffline.isNotEmpty &&
                                  online
                              ? () => runBulk(RaftComputerBulk.start)
                              : null,
                        ),
                        _smallButton(
                          'Stop',
                          key: const ValueKey('computer-bulk-stop'),
                          tooltip: 'Stop selected online agents',
                          glyph: RaftGlyph.square,
                          onPressed:
                              bulkAction == null && selectedOnline.isNotEmpty
                              ? showStopConfirm
                              : null,
                        ),
                        _smallButton(
                          'Restart / reset',
                          key: const ValueKey('computer-bulk-restart-reset'),
                          tooltip: online ? 'Restart or reset selected agents' : 'Computer must be online to restart or reset agents',
                          glyph: RaftGlyph.rotateCcw,
                          onPressed: bulkAction == null && online
                              ? showResetOptions
                              : null,
                        ),
                        if (widget.actions.changeModel != null)
                          _smallButton(
                            'Change Model',
                            key: const ValueKey('computer-bulk-change-model'),
                            tooltip: 'Change runtime and model for the selected agents',
                            glyph: RaftGlyph.arrowLeftRight,
                            onPressed: bulkAction != null || changingModel
                                ? null
                                : () async {
                                    final machineId = d.id;
                                    setState(() => changingModel = true);
                                    final finished = await widget
                                        .actions
                                        .changeModel!(selected.toList());
                                    if (!mounted || d.id != machineId) return;
                                    setState(() {
                                      changingModel = false;
                                      if (finished) {
                                        selected.clear();
                                        selectionMode = false;
                                      }
                                    });
                                  },
                          ),
                      ],
                    ),
                    if (bulkError.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      RaftBanner(
                        description: bulkError,
                        descriptionWeight: FontWeight.w700,
                        size: RaftBannerRecipeSize.sm,
                      ),
                    ],
                  ],
                ),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 448;
                return RaftListRowGroup(
                  children: [
                    for (final a in list) ...[
                      row(a, wide: wide, maxWidth: constraints.maxWidth),
                      if (!selectionMode) ?widget.agentFooter?.call(a.id),
                    ],
                  ],
                );
              },
            ),
          ]),
      ],
    );
  }

  // ------------------------------------------------------- workspaces

  Widget _workspacesSection(RaftTokens t, bool manage) {
    final ink = _Ink(t);
    const order = {'orphan': 0, 'deleted': 1, 'stopped': 2, 'active': 3};
    final sorted = [...workspaces]
      ..sort((a, b) => (order[a.status] ?? 3).compareTo(order[b.status] ?? 3));
    final orphan = workspaces.where((e) => e.status == 'orphan').length;
    final deleted = workspaces.where((e) => e.status == 'deleted').length;
    String plural(int n, String one, String other) => n == 1 ? one : other;
    return Column(
      key: const ValueKey('computer-section-workspaces'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftSectionHeader(
          label: 'Agent workspaces',
          icon: RaftIcon(
            RaftGlyph.folderOpen,
            size: 14,
            color: t.ui.foregroundMuted,
          ),
          action: RaftButton(
            key: const ValueKey('computer-workspaces-scan'),
            label: scanning
                ? 'Scanning…'
                : scanned
                ? 'Rescan'
                : 'Scan',
            glyph: RaftGlyph.refreshCw,
            glyphSize: 16,
            uiVariant: RaftButtonVariant.outline,
            uiSize: RaftButtonSize.md,
            onPressed: scanning ? null : scan,
          ),
        ),
        const SizedBox(height: 8),
        if (!scanned && !scanning)
          RaftCssText(
            'Click Scan to check for workspace directories on this computer.',
            style: ink.body(13, 18, color: t.ui.foregroundMuted),
          ),
        if (scanned && workspaces.isEmpty)
          RaftCssText(
            'No workspace directories yet',
            style: ink.body(13, 18, color: t.ui.foregroundHint),
          ),
        if (scanned && orphan > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: RaftBanner(
              size: RaftBannerRecipeSize.sm,
              description:
                  '$orphan orphaned ${plural(orphan, 'workspace', 'workspaces')} found — no matching agent record exists for these directories.',
              strongPrefix: '$orphan orphaned',
            ),
          ),
        if (scanned && deleted > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _DeletedWorkspaceNote(count: deleted),
          ),
        if (sorted.isNotEmpty)
          _gapColumn(6, [
            for (final ws in sorted)
              _WorkspaceRow(
                key: ValueKey('computer-workspace-${ws.directoryName}'),
                ws: ws,
                onDelete: manage ? () => deleteWorkspace(ws) : null,
              ),
          ]),
      ],
    );
  }

  // ----------------------------------------------------------- actions

  Widget _actionsSection(RaftTokens t) {
    final c = d.commands;
    final freshInstall = d.commands;
    return _rule(
      t,
      top: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RaftSectionEyebrow('Actions'),
            const SizedBox(height: 12),
            if (isComputer && online) ...[
              _serviceCard(t, c),
              const SizedBox(height: 12),
            ],
            if (isComputer && c != null && freshInstall != null) ...[
              _recoveryGuide(t, c),
              const SizedBox(height: 12),
            ],
            RaftCard(
              key: const ValueKey('computer-section-delete'),
              padding: const EdgeInsets.all(16),
              child: _deleteRow(t),
            ),
          ],
        ),
      ),
    );
  }

  /// The Delete computer card: its copy and button side by side (Web), the
  /// button under the copy where it would leave the copy too little room.
  Widget _deleteRow(RaftTokens t) => _BesideOrBelow(
    copy: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RaftCssText(
          'Delete computer',
          style: _Ink(t)
              .body(14, 20, color: _Ink(t).strong, w: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        RaftCssText(
          'Permanently remove this computer. All agents must be deleted first.',
          style: _Ink(t).body(12, 16, color: _Ink(t).muted(.6)),
        ),
      ],
    ),
    action: _actionButton(
      'Delete computer',
      key: const ValueKey('computer-delete'),
      glyph: RaftGlyph.trash2,
      variant: RaftButtonRecipeVariant.danger,
      horizontal: 16,
      onPressed: deleteComputer,
    ),
  );

  Widget _serviceCard(RaftTokens t, RaftComputerCommandSet? c) {
    final ink = _Ink(t);
    final service = d.service;
    final kind = service?.kind ?? RaftComputerServiceKind.reading;
    final version = service?.version;
    final sentence = service?.sentence ?? '';
    final webUpgradeOn = service?.webUpgradeOn ?? false;
    final upgradeCommands = kind == RaftComputerServiceKind.commands ? c : null;
    final progress = d.restartShared ? d.restartProgress : operation;
    return RaftCard(
      key: const ValueKey('computer-section-service'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftCssText(
            'Computer',
            style: ink.body(14, 20, color: ink.strong, w: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          if (progress != null)
            progress.done
                ? Row(
                    children: [
                      RaftIcon(
                        progress.error != null
                            ? RaftGlyph.triangleAlert
                            : RaftGlyph.checkCircle,
                        size: 14,
                        color: progress.error != null
                            ? t.ui['warning-strong']
                            : ink.muted(.7),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RaftCssText(
                          raftText(context, progress.error ?? 'Restarted.'),
                          style: ink.mono(
                            12,
                            16,
                            color: progress.error != null
                                ? t.ui['warning-strong']
                                : ink.muted(.7),
                          ),
                        ),
                      ),
                    ],
                  )
                : const RaftProgressBar(
                    tone: RaftProgressRecipeVariant.information,
                    label: 'Restarting…',
                  )
          else ...[
            RaftCssText(
              sentence,
              key: const ValueKey('computer-upgrade-status'),
              style: ink.note,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (kind != RaftComputerServiceKind.upgrading)
                  _actionButton(
                    'Restart',
                    key: const ValueKey('computer-restart'),
                    glyph: RaftGlyph.rotateCcw,
                    tooltip: "Use this to restart when the Computer isn't responding.",
                    onPressed: restart,
                  ),
                if (kind == RaftComputerServiceKind.upToDate && webUpgradeOn)
                  _actionButton(
                    'Up to Date',
                    glyph: RaftGlyph.checkCircle,
                    variant: RaftButtonRecipeVariant.accent,
                  ),
                if (kind == RaftComputerServiceKind.oneClick)
                  _actionButton(
                    service?.failureHint != null
                        ? 'Try again from the web'
                        : (service?.recommendRepair ?? false)
                        ? 'Try upgrading from the web anyway'
                        : 'Upgrade to v$version',
                    key: const ValueKey('computer-upgrade'),
                    glyph: RaftGlyph.play,
                    variant: RaftButtonRecipeVariant.accent,
                    onPressed: () => upgrade(version!),
                  ),
                if (kind == RaftComputerServiceKind.upgrading)
                  _actionButton(
                    'Updating…',
                    glyph: RaftGlyph.play,
                    variant: RaftButtonRecipeVariant.accent,
                  ),
                if (d.releaseNotes case final notes?)
                  RaftReleaseNotesLink(notes: notes),
              ],
            ),
            if (_outcomeLine(
                  t,
                  service?.outcome ?? RaftComputerUpgradeOutcome.none,
                  const ValueKey('computer-upgrade-request-outcome'),
                )
                case final line?) ...[
              const SizedBox(height: 8),
              line,
            ],
            ..._upgradeAdvice(t, service),
            if (kind == RaftComputerServiceKind.manualUpgrade &&
                (service?.installLines.isNotEmpty ?? false)) ...[
              const SizedBox(height: 12),
              _gapColumn(8, [
                for (final line in service!.installLines)
                  RaftCopyableCode(
                    key: const ValueKey('computer-upgrade-manual'),
                    line.command,
                    copyLabel: line.copyLabel,
                  ),
              ]),
            ],
            if (upgradeCommands != null) ...[
              const SizedBox(height: 12),
              _gapColumn(12, [
                _commandStep(
                  '1. Install the latest version',
                  upgradeCommands.install,
                  copyLabel: 'Copy Install Command',
                ),
                _commandStep(
                  '2. Restart',
                  upgradeCommands.restartService,
                  copyLabel: 'Copy Restart After Fresh Install Command',
                ),
              ]),
            ],
          ],
          if (c != null) ...[
            const SizedBox(height: 16),
            _rule(
              t,
              top: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _terminalEyebrow(t, "Verify from this computer's terminal"),
                    const SizedBox(height: 8),
                    RaftCssText(
                      'If this page and the computer seem to disagree, ask the computer itself:',
                      style: ink.note,
                    ),
                    const SizedBox(height: 8),
                    _gapColumn(8, [
                      RaftCopyableCode(c.status),
                      RaftCopyableCode(c.doctor),
                    ]),
                    const SizedBox(height: 12),
                    RaftCssText(
                      'Web buttons not responding? Restart from the terminal:',
                      style: ink.note,
                    ),
                    const SizedBox(height: 8),
                    RaftCopyableCode(c.restart),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Beside an offered one-click Upgrade (Web ComputerServiceActionsCard): the
  /// repair advice when the installer state looks unfinished; after a failed or
  /// refused request the way that does not depend on the web, naming the
  /// systemd unit when the failure did. Each with the install line(s).
  List<Widget> _upgradeAdvice(RaftTokens t, RaftComputerService? service) {
    if (service == null || service.kind != RaftComputerServiceKind.oneClick) {
      return const [];
    }
    final ink = _Ink(t);
    final hint = service.failureHint;
    final failedOrRefused = service.outcome != RaftComputerUpgradeOutcome.none;
    final repair = service.recommendRepair && hint == null;
    final fallback =
        failedOrRefused && (hint != null || !service.recommendRepair);
    if (!repair && !fallback) return const [];
    Widget lines(String key) => Column(
      key: ValueKey(key),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        for (final line in service.installLines) ...[
          RaftCopyableCode(line.command, copyLabel: line.copyLabel),
          const SizedBox(height: 8),
        ],
      ],
    );
    return [
      const SizedBox(height: 12),
      if (repair) ...[
        RaftBanner(
          key: const ValueKey('computer-upgrade-repair-hint'),
          size: RaftBannerRecipeSize.sm,
          description: raftFormat(
            context,
            'An earlier installation on this computer was not finished, and upgrading from the web may fail until it is repaired. Recommended: run the install command on that machine once; it repairs the installation and installs v{version}.',
            {'version': service.version ?? ''},
          ),
        ),
        lines('computer-upgrade-repair'),
      ] else ...[
        if (hint != null)
          RaftBanner(
            key: const ValueKey('computer-upgrade-failure-hint'),
            size: RaftBannerRecipeSize.sm,
            descriptionBuilder: (style) =>
                RaftUpgradeFailureHintText(hint: hint, style: style),
          )
        else
          RaftCssText(
            raftText(context, 'Or upgrade on that machine with this command:'),
            style: ink.note,
          ),
        lines('computer-upgrade-failure-manual'),
      ],
    ];
  }

  Widget _recoveryGuide(RaftTokens t, RaftComputerCommandSet c) {
    final ink = _Ink(t);
    final key = '${d.id}|${d.online}';
    if (recoveryKey != key) {
      recoveryKey = key;
      recoveryGuide = null;
    }
    final open = recoveryGuide ?? !online;
    final windows = d.windows;
    Widget step(
      String title,
      String description,
      String command,
      String copy,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftCssText(
          title,
          style: ink.body(12, 16, color: ink.strong, w: FontWeight.w700),
        ),
        RaftCssText(description, style: ink.note),
        const SizedBox(height: 8),
        RaftCopyableCode(command, copyLabel: copy),
      ],
    );
    return RaftCard(
      key: const ValueKey('computer-section-recovery-guide'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftInteractive(
            key: const ValueKey('computer-recovery-guide-toggle'),
            semanticLabel: open ? 'Hide Recovery Guide' : 'Show Recovery Guide',
            onPressed: () => setState(() => recoveryGuide = !open),
            builder: (context, _) => Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _terminalEyebrow(t, 'Recovery guide'),
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedRotation(
                  turns: open ? .25 : 0,
                  duration: Duration.zero,
                  child: RaftIcon(
                    RaftGlyph.chevronRight,
                    size: 16,
                    color: ink.muted(.6),
                  ),
                ),
              ],
            ),
          ),
          if (open) ...[
            const SizedBox(height: 12),
            _rule(
              t,
              top: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RaftCssText(
                      'Start with the lightest recovery step and move down only if the problem continues.',
                      style: ink.note,
                    ),
                    const SizedBox(height: 16),
                    _gapColumn(16, [
                      step(
                        '1. Restart',
                        'Use this first when the service is stuck or an upgrade is not taking effect.',
                        c.restart,
                        'Copy Command',
                      ),
                      step(
                        '2. Fresh install${windows ? ' · Windows x64' : ''}',
                        "Reinstall the binary and supervisor without removing this computer's identity or credentials.",
                        c.install,
                        'Copy Fresh Install Command',
                      ),
                      step(
                        '3. Restart after install',
                        'Run this after the fresh install finishes so the service reloads the newly installed binary.',
                        c.restartService,
                        'Copy Restart After Fresh Install Command',
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// `mb-2 border-2 border-line-muted theme-brutal:border-black bg-fill-muted
/// theme-brutal:bg-gray-200 px-3 py-2 text-xs text-foreground-strong`.
class _DeletedWorkspaceNote extends StatelessWidget {
  const _DeletedWorkspaceNote({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => RaftBanner(
    status: RaftBannerRecipeStatus.info,
    size: RaftBannerRecipeSize.sm,
    live: false,
    descriptionBuilder: (style) => RaftCssText.rich(
      TextSpan(
        style: style,
        // `machine.detail.deletedWorkspaceBanner`: the count is bold.
        children: raftRichText(
          context,
          count == 1
              ? '<strong>{count} archived-agent</strong> workspace found — the agent is archived but its files are still on this Computer. Delete them if they are no longer needed.'
              : '<strong>{count} archived-agent</strong> workspaces found — the agent is archived but its files are still on this Computer. Delete them if they are no longer needed.',
          {
            'strong': (inner) => TextSpan(
              text: inner,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          },
          values: {'count': count},
        ),
      ),
    ),
  );
}

/// WorkspacesSection row: `flex items-center gap-3 rounded-container border border-line-hairline px-3 py-2.5`.
class _WorkspaceRow extends StatelessWidget {
  const _WorkspaceRow({super.key, required this.ws, this.onDelete});
  final RaftComputerWorkspace ws;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final status = ws.status;
    final fill = switch (status) {
      'orphan' => t.colors['warning-soft'],
      'deleted' => t.ui.fillMuted,
      _ => t.ui.layerCard,
    };
    final parentSurface =
        RaftSurfaceBackgroundScope.of(context) ?? t.ui.layerCanvas;
    final backdrop = fill != null && fill.a < 1
        ? raftChromeBlend(fill, parentSurface)
        : (fill ?? parentSurface);
    final borderColor = t.ui.lineHairline.a < 1
        ? raftChromeBlend(t.ui.lineHairline, backdrop)
        : t.ui.lineHairline;
    final containerRadius = t.size('radius.container', fallback: 10);
    final meta = t.scale(
      RaftTypeScale.monoMeta,
      mono: true,
      color: t.ui.foregroundHint,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backdrop,
        borderRadius: BorderRadius.circular(containerRadius),
        border: Border.all(color: borderColor),
      ),
      child: RaftSurfaceBackgroundScope(
        color: backdrop,
        child: Row(
          children: [
            RaftIcon(
              RaftGlyph.folderOpen,
              size: 16,
              color: t.ui.foregroundMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: RaftCssText(
                          ws.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.scale(
                            RaftTypeScale.callout,
                            weight: FontWeight.w600,
                            color: t.ui.foreground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      RaftBadge(
                        label: status == 'deleted'
                            ? raftText(context, 'archived')
                            : status,
                        appearance: RaftBadgeRecipeAppearance.soft,
                        variant: switch (status) {
                          'active' => RaftBadgeRecipeVariant.success,
                          'orphan' => RaftBadgeRecipeVariant.warning,
                          _ => RaftBadgeRecipeVariant.default_,
                        },
                        leading: RaftStatus(
                          variant: switch (status) {
                            'active' => RaftStatusVariant.success,
                            'orphan' => RaftStatusVariant.warning,
                            _ => RaftStatusVariant.default_,
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  RaftCssText(ws.location, style: meta),
                  if (status == 'deleted' || status == 'orphan') ...[
                    const SizedBox(height: 2),
                    RaftCssText(
                      status == 'deleted'
                          ? raftText(
                              context,
                              'Agent archived. Workspace still on this Computer.',
                            )
                          : raftText(context, 'No matching agent record'),
                      style: t.scale(
                        RaftTypeScale.caption,
                        weight: status == 'orphan'
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: status == 'orphan'
                            ? t.ui['warning-strong']
                            : t.ui.foregroundMuted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 12,
                    children: [
                      RaftCssText(ws.sizeLabel, style: meta),
                      RaftCssText(ws.filesLabel, style: meta),
                      if (ws.modifiedLabel != null)
                        RaftCssText(ws.modifiedLabel!, style: meta),
                    ],
                  ),
                ],
              ),
            ),
            if (onDelete != null)
              RaftButton(
                key: ValueKey('computer-workspace-delete-${ws.directoryName}'),
                uiVariant: RaftButtonVariant.outline,
                uiSize: RaftButtonSize.iconMd,
                glyph: RaftGlyph.trash2,
                tooltip: 'Delete workspace',
                semanticLabel: 'Delete workspace',
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

/// MachineAgentList `Restart N Agents` DialogCard: three option cards, the
/// full-reset warning, Cancel + the mode's action.
class _BulkResetDialog extends StatefulWidget {
  const _BulkResetDialog({required this.count});
  final int count;
  @override
  State<_BulkResetDialog> createState() => _BulkResetDialogState();
}

class _BulkResetDialogState extends State<_BulkResetDialog> {
  RaftComputerBulk mode = RaftComputerBulk.restart;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ink = _Ink(t);
    final options = [
      (
        RaftComputerBulk.restart,
        'Restart',
        'Stop and restart the selected agents. Runtime sessions and workspace files are preserved.',
        t.colors['info-soft']!,
      ),
      (
        RaftComputerBulk.session,
        'Reset session & restart',
        'Clear runtime sessions and restart the selected agents. Workspace files are preserved.',
        t.colors['warning-soft']!,
      ),
      (
        RaftComputerBulk.full,
        'Full reset & restart',
        'Clear runtime sessions, delete workspace files, and restart the selected agents.',
        t.colors['danger-soft']!,
      ),
    ];
    // ignore: raft_lints/avoid_render_where_without_or_else -- `options` is a fixed list holding every mode the state can take.
    final current = options.firstWhere((o) => o.$1 == mode);
    final actions = [
      _actionButton(
        'Cancel',
        raftVariant: RaftButtonRecipeVariant.ghost,
        raftSize: RaftButtonRecipeSize.lg,
        horizontal: 16,
        onPressed: () => Navigator.of(context).pop(),
      ),
      _actionButton(
        current.$2,
        raftSize: RaftButtonRecipeSize.lg,
        raftVariant: mode == RaftComputerBulk.full
            ? RaftButtonRecipeVariant.danger
            : RaftButtonRecipeVariant.warning,
        glyph: RaftGlyph.rotateCcw,
        horizontal: 16,
        variant: mode == RaftComputerBulk.full
            ? RaftButtonRecipeVariant.danger
            : mode == RaftComputerBulk.session
            ? RaftButtonRecipeVariant.warning
            : RaftButtonRecipeVariant.information,
        onPressed: () => Navigator.of(context).pop(mode),
      ),
    ];
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: RaftDialog.card(
            key: const ValueKey('computer-dialog'),
            title: raftFormat(
              context,
              widget.count == 1
                  ? 'Restart or reset {count} Agent'
                  : 'Restart or reset {count} Agents',
              {'count': widget.count},
            ),
            onClose: () => Navigator.of(context).pop(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _gapColumn(12, [
                  for (final (value, label, description, tint) in options)
                    RaftOptionCard(
                      selected: mode == value,
                      selectedFill: tint,
                      onPressed: () => setState(() => mode = value),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RaftCssText(
                            label,
                            style: ink.body(
                              14,
                              20,
                              color: ink.strong,
                              w: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          RaftCssText(
                            description,
                            style: ink.body(12, 16, color: ink.muted(.6)),
                          ),
                        ],
                      ),
                    ),
                ]),
                if (mode == RaftComputerBulk.full) ...[
                  const SizedBox(height: 12),
                  const RaftBanner(
                    size: RaftBannerRecipeSize.sm,
                    description: 'Full reset permanently deletes workspace files including MEMORY.md and notes/. This cannot be undone.',
                  ),
                ],
                const SizedBox(height: 20),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: RaftSpace.x2,
                  overflowSpacing: RaftSpace.x2,
                  children: actions,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Web ProfilePanel's missing computer (`layout.main.computerNotFound`): the
/// panel's header with its Close, and an empty state with MonitorX.
class RaftComputerNotFoundPanel extends StatelessWidget {
  const RaftComputerNotFoundPanel({super.key, this.onBack, this.onClose});
  final VoidCallback? onBack, onClose;
  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('computer-not-found'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RaftPanelHeaderBar(
        useHostChrome: true,
        title: '',
        onBack: onBack,
        actions: [
          if (onClose != null)
            RaftButton(
              key: const ValueKey('machine-panel-close'),
              glyph: RaftGlyph.x,
              tooltip: raftText(context, 'Close'),
              semanticLabel: raftText(context, 'Close'),
              tone: RaftButtonRecipeVariant.ghost,
              size: RaftButtonRecipeSize.iconMd,
              onPressed: onClose,
            ),
        ],
      ),
      Expanded(
        child: RaftEmptyState(
          title: raftText(context, 'Computer not found'),
          detail: '',
          glyph: RaftGlyph.monitorX,
        ),
      ),
    ],
  );
}

/// Web `flex items-center justify-between` of [copy] (`min-w-0 flex-1`) and
/// [action] (`ml-4 shrink-0`) while the action, at its own width, leaves the
/// copy room for its longest word; otherwise (large text on a phone) the
/// action goes under the copy, scaled down if it is wider than the card.
/// Decided from the measured widths in layout, so every text scale and width
/// gets the side-by-side look exactly where it fits.
class _BesideOrBelow extends MultiChildRenderObjectWidget {
  _BesideOrBelow({required Widget copy, required Widget action})
    : super(
        children: [
          copy,
          FittedBox(fit: BoxFit.scaleDown, child: action),
        ],
      );

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBesideOrBelow(Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderBesideOrBelow renderObject,
  ) => renderObject.textDirection = Directionality.of(context);
}

class _BesideOrBelowData extends ContainerBoxParentData<RenderBox> {}

class _RenderBesideOrBelow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BesideOrBelowData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BesideOrBelowData> {
  _RenderBesideOrBelow(this._textDirection);

  /// `ml-4` beside the copy; 12 between the copy and the action under it.
  static const _besideGap = 16.0, _belowGap = 12.0;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _copy => firstChild!;
  RenderBox get _action => lastChild!;

  double get _actionWidth => _action.getMaxIntrinsicWidth(double.infinity);

  bool _beside(double width) =>
      _actionWidth + _besideGap + _copy.getMinIntrinsicWidth(double.infinity) <=
      width;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BesideOrBelowData) {
      child.parentData = _BesideOrBelowData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _copy.getMinIntrinsicWidth(double.infinity),
    _action.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _copy.getMaxIntrinsicWidth(double.infinity) + _besideGap + _actionWidth;

  double _height(double width, double Function(RenderBox, double) height) {
    final action = math.min(_actionWidth, width);
    return _beside(width)
        ? math.max(
            height(_copy, width - action - _besideGap),
            height(_action, action),
          )
        : height(_copy, width) + _belowGap + height(_action, action);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (child, w) => child.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (child, w) => child.getMaxIntrinsicHeight(w));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    Size measure(RenderBox child, BoxConstraints c) {
      if (dry) return child.getDryLayout(c);
      child.layout(c, parentUsesSize: true);
      return child.size;
    }

    void place(RenderBox child, double x, double y) =>
        (child.parentData! as _BesideOrBelowData).offset = Offset(x, y);

    final width = constraints.maxWidth;
    final rtl = _textDirection == TextDirection.rtl;
    final action = measure(_action, BoxConstraints(maxWidth: width));
    if (_beside(width)) {
      final copyWidth = width - action.width - _besideGap;
      final copy = measure(_copy, BoxConstraints.tightFor(width: copyWidth));
      final height = math.max(copy.height, action.height);
      if (!dry) {
        place(_copy, rtl ? width - copyWidth : 0, (height - copy.height) / 2);
        place(
          _action,
          rtl ? 0 : width - action.width,
          (height - action.height) / 2,
        );
      }
      return constraints.constrain(Size(width, height));
    }
    final copy = measure(_copy, BoxConstraints.tightFor(width: width));
    if (!dry) {
      place(_copy, 0, 0);
      place(_action, rtl ? width - action.width : 0, copy.height + _belowGap);
    }
    return constraints.constrain(
      Size(width, copy.height + _belowGap + action.height),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
