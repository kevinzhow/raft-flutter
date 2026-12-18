// Computer detail data and requests for raft_ui RaftComputerDetailView (the
// port of Web MachineDetailPanel.tsx). Product rules (version fact, upgrade
// card state, command bundle, runtime availability) live here; the view
// owns only presentation and UI state.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/computer_upgrade_in_flight.dart';
import '../data/raft_location.dart' show RaftProfileKind;
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'agent_runtime_labels.dart'
    show RuntimeDeprecatedHereState, runtimeLabelWithStatus;
import 'agent_avatar_projection.dart' show agentStatusWordActivity;
import 'agent_metadata_projection.dart';

import 'package:url_launcher/url_launcher.dart';

import 'computer_delete_dialog.dart';
import 'computer_handover.dart';
import 'computer_owner.dart';
import 'computer_private_network_section.dart';
import 'computer_proc_jobs.dart';
import 'computer_worker_runtimes.dart';
import 'computers_rack/computers_rack_actions.dart'
    show askComputerRestart, askComputerUpgrade;
import 'computer_restart_request.dart';
import 'computer_upgrade_hint.dart';
import 'computer_runtime_chip_groups.dart';
import 'computer_runtime_detection.dart';
import 'computer_runtime_install.dart';
import 'computer_revoked_notice.dart';
import 'computer_version_tier.dart';
import 'computers_rack/computers_rack_model.dart' show hostProviderLabels;
import 'computers_rack/computers_rack_view.dart'
    show rackDeviceGlyph, rackOsName;
import 'computer_setup_commands.dart';
import 'model_label_catalog.dart';
import 'computer_upgrade_outcome.dart';
import 'runtime_usage_chip.dart';
import 'bulk_agent_model_change.dart';
import 'bulk_agent_model_dialog.dart';
import 'management_support.dart'
    show pageIdentity, readPageSnapshot, writePageSnapshot;
import '../data/runtime_account_usage.dart';

// ------------------------------------------------------------------ model

final _semver = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$');
final _platformWhitespace = RegExp(r'\s+');

/// shared compareComputerVersions / isComputerSemver.
bool isComputerSemver(String? v) => v != null && _semver.hasMatch(v);
int compareComputerVersions(String a, String b) {
  final x = _semver.firstMatch(a)!, y = _semver.firstMatch(b)!;
  for (var i = 1; i <= 3; i++) {
    final d = int.parse(x[i]!).compareTo(int.parse(y[i]!));
    if (d != 0) return d;
  }
  if (x[4] == y[4]) return 0;
  if (x[4] == null) return 1;
  if (y[4] == null) return -1;
  return x[4]!.compareTo(y[4]!);
}

/// utils/computerVersionFact.ts: unknown | cannotCheck | current | outdated.
sealed class ComputerVersionFact {
  const ComputerVersionFact();
}

class ComputerVersionUnknown extends ComputerVersionFact {
  const ComputerVersionUnknown();
}

class ComputerVersionCannotCheck extends ComputerVersionFact {
  const ComputerVersionCannotCheck();
}

class ComputerVersionCurrent extends ComputerVersionFact {
  const ComputerVersionCurrent();
}

class ComputerVersionOutdated extends ComputerVersionFact {
  const ComputerVersionOutdated(this.available);
  final String available;
}

const _releaseLookupFailed = {
  'source_unparseable',
  'platform_unknown',
  'hands_unavailable',
  'hands_response_invalid',
  'hands_artifact_missing',
};

ComputerVersionFact computerVersionFact(Map m, String? latest) {
  final version = '${m['computerVersion'] ?? ''}'.trim();
  if (version.isEmpty) return const ComputerVersionUnknown();
  if (!isComputerSemver(version)) return const ComputerVersionCannotCheck();
  final policy = m['computerBroadcastPolicy'];
  final target = policy is Map && policy['eligibility'] == 'eligible'
      ? policy['targetVersion']
      : null;
  if (target is String &&
      isComputerSemver(target) &&
      compareComputerVersions(target, version) > 0) {
    return ComputerVersionOutdated(target);
  }
  final l = latest?.trim();
  if (l == null || l.isEmpty || !isComputerSemver(l)) {
    return const ComputerVersionCannotCheck();
  }
  if (compareComputerVersions(l, version) <= 0) {
    return const ComputerVersionCurrent();
  }
  if (policy is Map && _releaseLookupFailed.contains(policy['reasonCode'])) {
    return const ComputerVersionCannotCheck();
  }
  return ComputerVersionOutdated(l);
}

String? _computerPlatformName(String? os) {
  final reported = os?.trim() ?? '';
  if (reported.isEmpty) return null;
  final parts = reported.split(_platformWhitespace);
  final platform = parts.first.toLowerCase();
  final name = switch (platform) {
    'macos' => 'macOS',
    _ when platform.startsWith('darwin') => 'macOS',
    _ when platform.startsWith('win') => 'Windows',
    _ when platform.startsWith('linux') => 'Linux',
    _ => null,
  };
  return name == null ? reported : [name, ...parts.skip(1)].join(' ');
}

/// getComputerAvailableVersion: the `→ vX` a list row points at.
String? computerAvailableVersion(Map m, String? latest) {
  if (m['isComputer'] != true) return null;
  final fact = computerVersionFact(m, latest);
  if (fact is ComputerVersionOutdated) return fact.available;
  final policy = m['computerBroadcastPolicy'];
  if (fact is ComputerVersionUnknown &&
      m['computerUpgradeAvailable'] == true &&
      policy is Map &&
      policy['eligibility'] == 'eligible' &&
      policy['targetVersion'] is String) {
    return policy['targetVersion'] as String;
  }
  return null;
}

/// utils/machineRunLabel.ts (Web 1.24 wording: "Offline", "v1.2" or
/// "legacy v1.2", "Online").
(String, bool) computerRunLabel(Map m) {
  if (m['status'] != 'online') return ('Offline', true);
  final version = m['isComputer'] == true
      ? m['computerVersion']
      : m['daemonVersion'];
  if (version is String && version.isNotEmpty) {
    return (m['isComputer'] == true ? 'v$version' : 'legacy v$version', false);
  }
  return ('Online', false);
}

/// Sidebar `ComputerRowBody` status: offline while its upgrade restarts reads
/// "Updating…" with a cyan dot (the detail page says the same), not "offline".
({String label, bool offline, RaftComputerDot dot}) computerRowStatus(
  Map m,
  String? available,
  ComputerUpgradeReconnect reconnect,
) {
  if (reconnect.reconnecting) {
    return (label: 'Updating…', offline: false, dot: RaftComputerDot.upgrading);
  }
  final (label, offline) = computerRunLabel(m);
  return (
    label: label,
    offline: offline,
    dot: available != null
        ? RaftComputerDot.upgrade
        : m['status'] == 'online'
        ? RaftComputerDot.online
        : RaftComputerDot.offline,
  );
}

/// utils/fileSizePresentation.ts formatFileSizeBytes (en).
String computerFileSize(num bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}

/// utils/fileSizePresentation.ts formatDiskSizeBytes: decimal units, as the
/// disks are sold (1 KB = 1000 B).
String computerDiskSize(num bytes) {
  if (!bytes.isFinite || bytes <= 0) return '0 B';
  if (bytes < 1000) return '${bytes.toInt()} B';
  if (bytes < 1000 * 1000) return '${(bytes / 1000).toStringAsFixed(1)} KB';
  if (bytes < 1000 * 1000 * 1000) {
    return '${(bytes / (1000 * 1000)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1000 * 1000 * 1000)).toStringAsFixed(1)} GB';
}

/// machineDiskLowPresentation: online and < 10% (and < the shared byte cap)
/// free. Returns (free, total) said with the whole ("4.2 GB", "460.0 GB") or
/// null.
(String, String)? computerDiskLow(Map m) {
  final disk = m['diskStatus'];
  if (m['status'] != 'online' || disk is! Map) return null;
  final available = disk['availableBytes'], total = disk['totalBytes'];
  if (available is! num || total is! num || total <= 0) return null;
  final percent = available / total * 100;
  // shared MACHINE_DISK_LOW_FREE_PERCENT 10, MAX_AVAILABLE_BYTES 20 GiB.
  if (percent >= 10 || available >= 20 * 1024 * 1024 * 1024) return null;
  return (computerDiskSize(available), computerDiskSize(total));
}

/// The Web agent row status text (utils/activity.ts formatActivityText via
/// resolveAgentDisplayState): [agentActivityText] over the row's ambient
/// display, so typed detail kinds and external presence apply.
String computerAgentActivityText(
  Map a, {
  DateTime? now,
  String Function(String source, Map<String, Object?> values)? translate,
  String Function(DateTime seen)? relativeTime,
}) {
  final display = agentRowAmbientDisplay(a, now: now);
  final seen = a['lastSeenAt'] is String
      ? DateTime.tryParse(a['lastSeenAt'] as String)
      : null;
  return translate == null
      ? agentDisplayText(display, lastSeenAt: seen, relativeTime: relativeTime)
      : agentDisplayText(
          display,
          lastSeenAt: seen,
          relativeTime: relativeTime,
          translate: translate,
        );
}

/// The activity a Computer's agent row lights its dot with (Web
/// MachineAgentRow `StatusDot runningWorkers`): working through its Workers
/// lights busy, as working does.
String computerAgentDotActivity(Map a, {DateTime? now}) =>
    agentStatusWordActivity(agentRowAmbientDisplay(a, now: now));

// ------------------------------------------------------------------ panel

/// Binds one machine row of the workspace directory to
/// [RaftComputerDetailView]: projects the row into view data and performs
/// every request (PATCH name/description, workspaces, restart, upgrade,
/// delete, bulk agent lifecycle).
class ComputerDetailPanel extends StatefulWidget {
  const ComputerDetailPanel({
    super.key,
    required this.controller,
    required this.machine,
    this.onClose,
    this.onOpenAgent,
    this.onCreateAgent,
    this.now,
    this.deployment = const String.fromEnvironment(
      'RAFT_DEPLOYMENT_ENV',
      defaultValue: 'production',
    ),
  });

  final WorkspaceController controller;
  final Map<String, dynamic> machine;
  final VoidCallback? onClose;
  final ValueChanged<String>? onOpenAgent;
  final VoidCallback? onCreateAgent;
  final DateTime Function()? now;

  /// VITE_DEPLOYMENT_ENV equivalent for the command bundle.
  final String deployment;

  @override
  State<ComputerDetailPanel> createState() => _ComputerDetailPanelState();
}

class _ComputerDetailPanelState extends State<ComputerDetailPanel>
    with RuntimeDeprecatedHereState<ComputerDetailPanel> {
  WorkspaceController get w => widget.controller;
  @override
  WorkspaceController get runtimeCatalogWorkspace => w;
  Map<String, dynamic> get m => widget.machine;
  String get id => m['id'] as String;
  String get serverId => w.server?.id ?? '';
  DateTime _now() => widget.now?.call() ?? DateTime.now();
  bool get online => m['status'] == 'online';
  bool get isComputer => m['isComputer'] == true;

  /// A refused one-click upgrade (Web upgradeRefusalFromCode), held until
  /// the machine changes.
  String? upgradeRefusal;

  /// The identity the page last drew for; a change rebuilds it. Bulk
  /// "Change model" is on for everyone (Web 1.24 MachineAgentList.tsx:232,
  /// 421; `bulk_change_model_web_v0` is retired).
  late String bulkScope;
  final receiptTimer = RaftIdleTimer(yieldToAnimation: false);

  /// "Online, no version yet" waits [unreportedVersionGrace] before it reads
  /// as a reinstall (useComputerVersionTier); the machine the wait ran out for.
  final graceTimer = RaftIdleTimer(yieldToAnimation: false);
  String? graceWaitingFor, graceElapsedFor;
  String get receiptKey => 'bulk-model-receipt:$id';
  BulkModelReceipt? get receipt =>
      readPageSnapshot(w, receiptKey)?['receipt'] as BulkModelReceipt?;

  @override
  void initState() {
    super.initState();
    w.services.entityDirectory.addListener(_changed);
    w.addListener(_authorityChanged);
    w.services.entityDirectory.ensure([WorkspaceEntityKind.agents]);
    // The agent rows name their models from the server's catalog, which the
    // session loads once (Web watchModelLabelCatalog); this page only reads.
    modelLabels = ModelLabelCatalogStore.of(w)..addListener(_changed);
    bulkScope = pageIdentity(w);
    _scheduleReceipt();
    _watchProcJobs();
    _watchHandover();
  }

  late ModelLabelCatalogStore modelLabels;
  late ComputerProcJobs procJobs = ComputerProcJobs(w)..addListener(_changed);
  void _watchProcJobs() => procJobs.watch(
    serverId: serverId,
    machineId: id,
    online: online,
    canStop: canControlComputer(w, m),
  );
  late ComputerHandover handover = ComputerHandover(w)..addListener(_changed);
  void _watchHandover() => handover.watch(
    serverId: serverId,
    machineId: id,
    isComputer: m['isComputer'] == true,
  );

  /// The page route's cover: another page pushed over this one (a phone
  /// opening another Computer) closes this page's dialogs, as leaving it
  /// does.
  Animation<double>? cover;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ModalRoute.of(context)?.secondaryAnimation;
    if (identical(next, cover)) return;
    cover?.removeStatusListener(_covered);
    cover = next?..addStatusListener(_covered);
  }

  void _covered(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) return;
    procJobs.closeDialog();
    handover.closeDialog();
  }

  @override
  void didUpdateWidget(ComputerDetailPanel old) {
    super.didUpdateWidget(old);
    if (!identical(old.controller, w)) {
      old.controller.services.entityDirectory.removeListener(_changed);
      old.controller.removeListener(_authorityChanged);
      modelLabels.removeListener(_changed);
      w.services.entityDirectory.addListener(_changed);
      w.addListener(_authorityChanged);
      w.services.entityDirectory.ensure([WorkspaceEntityKind.agents]);
      modelLabels = ModelLabelCatalogStore.of(w)..addListener(_changed);
      procJobs.dispose();
      procJobs = ComputerProcJobs(w)..addListener(_changed);
      handover.dispose();
      handover = ComputerHandover(w)..addListener(_changed);
    }
    _watchProcJobs();
    _watchHandover();
    if (pageIdentity(w) != bulkScope || !identical(old.controller, w)) {
      bulkScope = pageIdentity(w);
    }
    _scheduleReceipt();
    if (old.machine['id'] != id ||
        old.machine['computerVersion'] != m['computerVersion']) {
      upgradeRefusal = null;
    }
  }

  @override
  void dispose() {
    cover?.removeStatusListener(_covered);
    w.services.entityDirectory.removeListener(_changed);
    w.removeListener(_authorityChanged);
    modelLabels.removeListener(_changed);
    procJobs.dispose();
    handover.dispose();
    receiptTimer.cancel();
    graceTimer.cancel();
    super.dispose();
  }

  /// Whichever listener sees a new session, server or role first moves
  /// [bulkScope] and asks again what the page may read and do (Web
  /// re-renders with the new authority); the other then finds it current.
  void _changed() {
    if (!mounted) return;
    final identity = pageIdentity(w);
    if (bulkScope != identity) {
      bulkScope = identity;
      _watchProcJobs();
      _watchHandover();
    }
    _scheduleReceipt();
    setState(() {});
  }

  void _authorityChanged() {
    if (!mounted || bulkScope == pageIdentity(w)) return;
    _changed();
  }

  void _scheduleReceipt() {
    receiptTimer.cancel();
    final value = receipt;
    if (value == null) return;
    final now = _now();
    final deadlines = [
      if (value.highlightUntil.isAfter(now)) value.highlightUntil,
      if (value.success && value.bannerUntil.isAfter(now)) value.bannerUntil,
    ]..sort();
    if (deadlines.isNotEmpty) {
      receiptTimer.start(deadlines.first.difference(now), () {
        if (mounted) {
          setState(() {});
          _scheduleReceipt();
        }
      });
    }
  }

  Future<bool> _changeModels(
    List<String> selected, {
    BulkModelReceipt? retry,
  }) async {
    final controller = w, machineId = id, identity = pageIdentity(w);
    bool authorized() =>
        mounted &&
        identical(w, controller) &&
        id == machineId &&
        identity == pageIdentity(w) &&
        canManage;
    if (!authorized()) return false;
    final selectedIds = selected.toSet();
    final targets = [
      for (final agent in agents)
        if (selectedIds.contains(agent['id'])) agent['id'] as String,
    ];
    if (targets.isEmpty) return false;
    final result = await showBulkAgentModelDialog(
      context,
      controller: w,
      machine: m,
      agentIds: targets,
      authorized: authorized,
      onOpenAgent: widget.onOpenAgent,
      retry: retry,
      now: _now,
    );
    if (!authorized() || result == null) return false;
    writePageSnapshot(w, receiptKey, identity, {'receipt': result});
    _changed();
    return true;
  }

  Widget? _modelNotice() {
    final value = receipt;
    if (value == null || !value.visibleAt(_now())) {
      return null;
    }
    final count = value.changed.length;
    final description = value.success
        ? '${raftFormat(context, count == 1 ? '{count} agent now uses {target}.' : '{count} agents now use {target}.', {'count': count, 'target': bulkModelLabel(value.target.runtime, value.target.model, withRuntime: true)})}${value.skipped.isEmpty ? '' : ' ${raftFormat(context, '{count} skipped.', {'count': value.skipped.length})}'}'
        : raftFormat(context, "{failed} of {total} changes didn't finish.", {
            'failed': value.unfinished.length,
            'total': value.total,
          });
    return RaftBanner(
      key: ValueKey(
        value.success
            ? 'bulk-model-success-banner'
            : 'bulk-model-partial-banner',
      ),
      status: value.success
          ? RaftBannerRecipeStatus.success
          : RaftBannerRecipeStatus.warning,
      size: RaftBannerRecipeSize.sm,
      description: description,
      descriptionWeight: FontWeight.w700,
      action: Wrap(
        spacing: RaftSpace.x1_5,
        children: [
          if (!value.success && canManage)
            RaftAgentDialogButton(
              key: const ValueKey('bulk-model-try-again'),
              label: raftTextZh(context, 'Try again', '重试'),
              size: RaftButtonRecipeSize.sm,
              onPressed: () =>
                  _changeModels(value.unfinished.keys.toList(), retry: value),
            ),
          RaftAgentDialogButton(
            key: const ValueKey('bulk-model-dismiss'),
            label: raftText(context, 'Dismiss'),
            size: RaftButtonRecipeSize.sm,
            onPressed: () {
              w.resourceSnapshots.remove('page:$receiptKey');
              _changed();
            },
          ),
        ],
      ),
    );
  }

  bool get canManage {
    final me = w.client.user?.id;
    final creator = m['creator'];
    return m['computerAttachedByCurrentUser'] == true ||
        (me != null && creator is Map && creator['id'] == me) ||
        [
          'editMachines',
          'controlComputers',
          'removeMachines',
          'rotateMachineKeys',
          'createAgents',
          'migrateAgents',
        ].any(w.can);
  }

  List<Map<String, dynamic>> get agents => [
    for (final a in w.services.entityDirectory.rows(WorkspaceEntityKind.agents))
      if (a['deletedAt'] == null && a['machineId'] == id) a,
  ];

  bool get windows => '${m['os'] ?? ''}'.toLowerCase().startsWith('win');

  RaftComputerCommandSet? get commands {
    final c = ComputerCommands.build(
      slug: w.server?.string('slug') ?? '',
      serverUrl: w.client.origin,
      deployment: widget.deployment,
      windows: windows,
      machineId: isComputer ? null : id,
    );
    return c == null
        ? null
        : RaftComputerCommandSet(
            install: c.install,
            setup: c.setup,
            status: c.status,
            doctor: c.doctor,
            restart: c.restart,
            restartService: c.restartService,
          );
  }

  /// MachineDetailPanel CardState: one status sentence + next step.
  RaftComputerService service(
    ComputerVersionFact fact,
    ComputerUpgradeReconnect reconnect,
  ) {
    final policy = m['computerBroadcastPolicy'];
    final target = policy is Map ? policy['targetVersion'] as String? : null;
    final gated =
        policy is Map &&
        (policy['reasonCode'] == 'broadcast_disabled' ||
            policy['reasonCode'] == 'broadcast_gate_unavailable');
    // Web 1.24 useComputerUpgradeCard.ts:179-182: `webUpgradeOn = !broadcastGated`
    // (`remote_computer_upgrade_v2` is retired; the server's policy decides).
    final webUpgradeOn = !gated;
    final oneClickTarget =
        m['computerUpgradeAvailable'] == true &&
            policy is Map &&
            policy['eligibility'] == 'eligible' &&
            target != null
        ? target
        : null;
    // The server's pending row, else the request this client saw accepted
    // (Web computerUpgradeInFlight), else a click whose POST has not settled.
    final inFlight = reconnect.inFlight;
    final submitting = w.services.entityDirectory.upgradeSubmitting(id);
    final supported =
        (m['remoteUpgradeSupported'] ??
            isComputerSemver('${m['computerVersion'] ?? ''}')) ==
        true;
    RaftComputerService card(
      RaftComputerServiceKind kind,
      String sentence, [
      String? version,
    ]) => RaftComputerService(
      kind: kind,
      installLines:
          kind == RaftComputerServiceKind.manualUpgrade ||
              kind == RaftComputerServiceKind.oneClick
          ? _installLines()
          : const [],
      failureHint: kind == RaftComputerServiceKind.oneClick
          ? computerUpgradeFailureHint(m)
          : null,
      recommendRepair:
          kind == RaftComputerServiceKind.oneClick &&
          computerRecommendRepair(m),
      sentence: sentence,
      version: version,
      webUpgradeOn: webUpgradeOn,
      // A refused click wins; else the server's settled verdict on the last
      // request while it is still true (not while upgrading or up to date).
      outcome:
          kind == RaftComputerServiceKind.oneClick &&
              upgradeRefusal == 'unknown'
          ? RaftComputerUpgradeOutcome.refusedUnknown
          : kind == RaftComputerServiceKind.upgrading ||
                kind == RaftComputerServiceKind.upToDate
          ? RaftComputerUpgradeOutcome.none
          : computerUpgradeRequestOutcome(m),
    );
    // Too old for the web to upgrade: the notice at the top carries the command.
    if (_resolvedTier().kind == ComputerTierKind.reinstall) {
      return card(
        RaftComputerServiceKind.reinstall,
        raftText(
          context,
          "This version can't be upgraded from the web. Reinstall it with the command at the top of this page.",
        ),
      );
    }
    final managed =
        policy is Map && policy['reasonCode'] == 'managed_by_desktop';
    return switch (fact) {
      ComputerVersionUnknown() => card(
        RaftComputerServiceKind.reading,
        'Reading the version; check back shortly.',
      ),
      ComputerVersionCannotCheck() => card(
        RaftComputerServiceKind.cannotCheck,
        "Can't check for a new version right now. Try again later.",
      ),
      ComputerVersionCurrent() => card(
        RaftComputerServiceKind.upToDate,
        'Up to date.',
      ),
      ComputerVersionOutdated(:final available) when inFlight != null => card(
        RaftComputerServiceKind.upgrading,
        _upgradingSentence(
          inFlight,
          '${inFlight['targetVersion'] ?? available}',
        ),
        '${inFlight['targetVersion'] ?? available}',
      ),
      ComputerVersionOutdated() when submitting != null => card(
        RaftComputerServiceKind.upgrading,
        'Upgrading to v$submitting. The Computer will disconnect briefly.',
        submitting,
      ),
      ComputerVersionOutdated()
          when managed || upgradeRefusal == 'managed_by_desktop' =>
        card(
          RaftComputerServiceKind.managedByDesktop,
          raftText(context, 'Raft Desktop keeps this Computer up to date.'),
        ),
      ComputerVersionOutdated(:final available)
          when upgradeRefusal == 'not_allowed' =>
        card(
          RaftComputerServiceKind.commands,
          "This Computer can't be upgraded from the web right now.",
          available,
        ),
      ComputerVersionOutdated()
          when upgradeRefusal != 'web_upgrade_off' &&
              upgradeRefusal != 'too_old' &&
              webUpgradeOn &&
              supported &&
              oneClickTarget != null =>
        card(
          RaftComputerServiceKind.oneClick,
          'v$oneClickTarget is available.',
          oneClickTarget,
        ),
      ComputerVersionOutdated(:final available)
          when upgradeRefusal != 'web_upgrade_off' &&
              upgradeRefusal != 'too_old' &&
              !supported =>
        card(
          RaftComputerServiceKind.manualUpgrade,
          raftFormat(
            context,
            "v{version} is available. This computer can't be upgraded from the web; run this on that machine instead:",
            {'version': available},
          ),
          available,
        ),
      ComputerVersionOutdated(:final available) => card(
        RaftComputerServiceKind.commands,
        'v$available is available. Run these two commands on that computer to upgrade:',
        available,
      ),
    };
  }

  /// "Waiting for N agents ... then upgrading" while the Computer drains,
  /// else the plain "Upgrading to v..." (Web upgradeStatus.draining / inProgress).
  String _upgradingSentence(Map inFlight, String version) {
    final waiting = inFlight['phase'] == 'draining'
        ? (inFlight['drainingAgentIds'] is List
              ? (inFlight['drainingAgentIds'] as List).length
              : 0)
        : 0;
    if (waiting > 0) {
      return raftFormat(
        context,
        waiting == 1
            ? 'Waiting for {count} agent on this server to finish its work, then upgrading to v{version} (up to 10 min).'
            : 'Waiting for {count} agents on this server to finish their work, then upgrading to v{version} (up to 10 min).',
        {'count': waiting, 'version': version},
      );
    }
    return raftFormat(
      context,
      'Upgrading to v{version}. The Computer will disconnect briefly.',
      {'version': version},
    );
  }

  RaftComputerDetailData data() {
    final reconnect = w.services.entityDirectory.upgradeReconnect(m);
    final fact = computerVersionFact(
      m,
      w.services.entityDirectory.latestComputerVersion,
    );
    final created = DateTime.tryParse('${m['createdAt'] ?? ''}');
    final creator = m['creator'];
    final disk = computerDiskLow(m);
    final version = m['computerVersion'];
    final detection = computerRuntimeDetection(
      m,
      // MachineInfoSection.tsx:159: the server's answer.
      (rid) =>
          runtimeLabelWithStatus(context, rid, deprecated: deprecatedHere(rid)),
    );
    final service = isComputer && online ? this.service(fact, reconnect) : null;
    final revocation = isComputer ? null : ComputerRevocation.of(m);
    final commands = this.commands;
    return RaftComputerDetailData(
      revoked: revocation == null
          ? null
          : computerRevokedData(
              context,
              revocation,
              agentCount: agents.length,
              setupCommand: commands?.setup,
            ),
      versionNotice: _versionNotice(service),
      deviceGlyph: rackDeviceGlyph(m),
      restartShared: true,
      restartProgress: switch (w
          .services
          .entityDirectory
          .computerRestartProgress
          .progress(id)) {
        final p? => (done: p.done, error: p.error),
        null => null,
      },
      runtimeDetection: detection,
      canRescanRuntimes: canRescanComputerRuntimes(w, m),
      releaseNotes: _releaseNotes(fact),
      id: id,
      name: '${m['name'] ?? ''}',
      description: m['description'] as String?,
      hostname: m['hostname'] as String?,
      os: _computerPlatformName(m['os'] as String?),
      platformLine: [
        rackOsName(m),
        hostProviderLabels[m['hostProvider']],
      ].nonNulls.join(' · '),
      online: online,
      isComputer: isComputer,
      windows: windows,
      slug: w.server?.string('slug') ?? '',
      computerVersion: version is String && version.isNotEmpty ? version : null,
      versionKind: switch (fact) {
        ComputerVersionUnknown() => RaftComputerVersionKind.unknown,
        ComputerVersionCannotCheck() => RaftComputerVersionKind.cannotCheck,
        ComputerVersionCurrent() => RaftComputerVersionKind.current,
        ComputerVersionOutdated() => RaftComputerVersionKind.outdated,
      },
      availableVersion: fact is ComputerVersionOutdated ? fact.available : null,
      runtimes: const [],
      createdLabel: created == null
          ? ''
          : DateFormat.yMMMd('en').format(created.toUtc()),
      creator: creator is Map
          ? RaftComputerCreator(
              name: nonEmptyOr(creator['displayName'], creator['name']),
              handle: '${creator['name']}',
              avatarUrl: creator['avatarUrl'] as String?,
            )
          : null,
      owner: computerOwnerOf(m),
      diskLowTitle: disk == null
          ? null
          : raftFormat(context, 'Low disk space: {free} free of {total}', {
              'free': disk.$1,
              'total': disk.$2,
            }),
      agents: [
        for (final a in agents)
          RaftComputerAgent(
            id: a['id'] as String,
            name: agentRowName(a),
            avatarUrl: a['avatarUrl'] as String?,
            subtitle: _agentSubtitle(context, a),
            activity: computerAgentDotActivity(a),
            activityText: computerAgentActivityText(a),
          ),
      ],
      canManage: canManage,
      commands: commands,
      service: service,
      upgradeLink: reconnect.reconnecting
          ? RaftComputerUpgradeLink.reconnecting
          : reconnect.overdue
          ? RaftComputerUpgradeLink.overdue
          : RaftComputerUpgradeLink.none,
      upgradeVersion: reconnect.targetVersion,
      requestOutcome: computerUpgradeRequestOutcome(m),
      highlightedAgentIds: receipt?.highlightsAt(_now()) ?? const {},
    );
  }

  /// The version-floor notice (ComputerVersionNotice), once an online
  /// Computer that reports no version has stayed silent past the grace.
  ComputerVersionTier _resolvedTier() {
    var tier = computerVersionTier(m);
    if (tier.kind == ComputerTierKind.unreported) {
      // Not state: the timer's callback only marks the wait finished.
      if (graceWaitingFor != id) {
        graceWaitingFor = id;
        graceElapsedFor = null;
        graceTimer.start(unreportedVersionGrace, () {
          if (!mounted) return;
          setState(() => graceElapsedFor = graceWaitingFor);
        });
      }
      tier = graceElapsedFor == id
          ? tier.as(ComputerTierKind.reinstall)
          : ComputerVersionTier.none;
    } else if (graceWaitingFor != null) {
      graceTimer.cancel();
      graceWaitingFor = graceElapsedFor = null;
    }
    return tier;
  }

  List<RaftComputerInstallLine> _installLines() => computerInstallLines(
    slug: w.server?.string('slug') ?? '',
    serverUrl: w.client.origin,
    deployment: widget.deployment,
    windows: windows,
  );

  RaftComputerVersionNoticeData? _versionNotice(RaftComputerService? service) {
    final tier = _resolvedTier();
    if (tier.kind != ComputerTierKind.upgrade &&
        tier.kind != ComputerTierKind.reinstall) {
      return null;
    }
    final lines = _installLines();
    final at = tier.enforcedAt;
    return RaftComputerVersionNoticeData(
      kind: tier.kind == ComputerTierKind.upgrade
          ? RaftComputerVersionNoticeKind.upgrade
          : RaftComputerVersionNoticeKind.reinstall,
      unknown: tier.unknown,
      enforced: tier.enforced,
      minVersion: tier.minVersion,
      canManage: canManage,
      computerVersion: '${m['computerVersion'] ?? ''}'.trim().isEmpty
          ? null
          : '${m['computerVersion']}'.trim(),
      dateLabel: at == null ? null : DateFormat.yMMMd('en').format(at.toUtc()),
      upgradeTargetVersion: service?.kind == RaftComputerServiceKind.oneClick
          ? service?.version
          : null,
      manualInstall: service?.kind == RaftComputerServiceKind.commands,
      installLines: lines,
    );
  }

  /// The notes of the version this Computer can upgrade to, in the UI
  /// language; only when the server sent them for exactly that version (Web
  /// releaseNotesForUpdate).
  RaftComputerReleaseNotes? _releaseNotes(ComputerVersionFact fact) {
    final notes = w.services.entityDirectory.latestComputerReleaseNotes;
    if (notes == null ||
        fact is! ComputerVersionOutdated ||
        notes.version != fact.available) {
      return null;
    }
    final text = notes.text(
      chinese: Localizations.maybeLocaleOf(context)?.languageCode == 'zh',
    );
    return text == null
        ? null
        : RaftComputerReleaseNotes(version: notes.version, text: text);
  }

  String _agentSubtitle(BuildContext context, Map a) {
    final runtime = '${a['runtime'] ?? ''}';
    final model = '${a['model'] ?? ''}';
    return [
      // MachineAgentRow.tsx:49: the server's answer.
      runtimeLabelWithStatus(
        context,
        runtime,
        deprecated: deprecatedHere(runtime),
      ),
      if (model.isNotEmpty)
        modelDisplayLabel(
          w,
          machineId: a['machineId'] as String?,
          runtime: runtime,
          model: model,
        ),
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  /// The daemon answers a rescan by re-emitting its capabilities (a
  /// `machine:capabilities` push); the catalog is read again after a live
  /// detect (Web modelLabelCatalogStore).
  Future<void> _rescanRuntimes() async {
    await rescanComputerRuntimes(w, id);
    modelLabels.load(force: true);
  }

  Future<void> _refreshComputers() => w.services.entityDirectory.refresh(
    WorkspaceEntityKind.computers,
    force: true,
  );

  Future<void> _patch(Map<String, dynamic> body) async {
    await w.command('PATCH', '/servers/$serverId/machines/$id', data: body);
    await _refreshComputers();
  }

  Future<List<RaftComputerWorkspace>> _scan() async {
    final r = await w.query(
      '/servers/$serverId/machines/$id/workspaces',
      query: {'refresh': '1'},
    );
    return [
      if (r is List)
        for (final e in r.whereType<Map>())
          RaftComputerWorkspace(
            directoryName: '${e['directoryName']}',
            label: '${e['agentName'] ?? e['directoryName']}',
            status: '${e['status']}',
            sizeLabel: computerFileSize(e['totalSizeBytes'] as num? ?? 0),
            filesLabel:
                '${e['fileCount'] ?? 0} ${e['fileCount'] == 1 ? 'file' : 'files'}',
            displayPath: e['displayPath'] as String?,
            modifiedLabel: switch (DateTime.tryParse(
              '${e['lastModified'] ?? ''}',
            )) {
              final at? =>
                'Modified ${DateFormat.MMMd('en').format(at.toUtc())}',
              null => null,
            },
          ),
    ];
  }

  Future<void> _restart() => requestComputerRestart(w, id);

  Future<void> _upgrade(String target) async {
    final directory = w.services.entityDirectory;
    final controller = w, machineId = id;
    if (directory.upgradeSubmitting(machineId) != null) return;
    // Click, POST, refreshed row: the card says "upgrading" the whole time
    // (Web computerUpgradeSubmitting), also after this page is closed.
    directory.setUpgradeSubmitting(machineId, target);
    setState(() => upgradeRefusal = null);
    try {
      final data = await w.command(
        'POST',
        '/servers/$serverId/machines/$id/computer/upgrade',
        data: {'targetVersion': target},
      );
      // Keep the accepted request: the page says "upgrading" from this
      // answer, not from whichever later refresh carries the pending row.
      final request = data is Map ? data['upgradeRequest'] : null;
      if (request is Map && identical(controller, w)) {
        directory.acceptComputerUpgrade(
          machineId,
          Map<String, dynamic>.from(request),
        );
      }
      try {
        await _refreshComputers();
      } catch (_) {
        // The accepted request already answers; a later refresh settles it.
      }
    } catch (e) {
      // Web upgradeRefusalFromCode: the server's `code`, never its text.
      final code = e is RaftApiException ? e.details['code'] : null;
      logUserError(e, where: 'computer upgrade');
      if (mounted) {
        setState(
          () => upgradeRefusal = switch (code) {
            'remote_upgrade_disabled' => 'web_upgrade_off',
            'computer_remote_upgrade_unsupported' => 'too_old',
            'computer_broadcast_not_eligible' => 'not_allowed',
            'computer_managed_by_desktop' => 'managed_by_desktop',
            _ => 'unknown',
          },
        );
      }
      unawaited(_refreshComputers());
    } finally {
      directory.setUpgradeSubmitting(machineId, null);
    }
  }

  Future<void> Function() _deleteAction() {
    final controller = w, authority = pageIdentity(w);
    final machineId = id, server = serverId;
    bool current() =>
        mounted &&
        identical(w, controller) &&
        pageIdentity(controller) == authority &&
        id == machineId;
    return () async {
      if (!current()) throw const RaftApiException('Fleet access changed.');
      await controller.command(
        'DELETE',
        '/servers/$server/machines/$machineId',
      );
      if (!current()) return;
      await _refreshComputers();
      if (current()) widget.onClose?.call();
    };
  }

  Future<void> _confirmDelete() async {
    final controller = w, authority = pageIdentity(w), machineId = id;
    bool current() =>
        mounted &&
        identical(w, controller) &&
        pageIdentity(controller) == authority &&
        id == machineId;
    final deleted = await showDeleteComputerDialog(
      context,
      w,
      machine: m,
      agents: agents,
      authorized: current,
      changes: w.services.entityDirectory,
    );
    if (!deleted || !current()) return;
    await _refreshComputers();
    if (current()) widget.onClose?.call();
  }

  Future<int> _bulk(RaftComputerBulk mode, List<String> ids) async {
    var failed = 0;
    final lifecycle =
        mode == RaftComputerBulk.start || mode == RaftComputerBulk.stop;
    await Future.wait([
      for (final agent in ids)
        (() async {
          try {
            await w.command(
              'POST',
              lifecycle
                  ? '/agents/$agent/${mode.name}'
                  : '/agents/$agent/reset',
              data: lifecycle ? {} : {'mode': mode.name},
            );
          } catch (_) {
            failed++;
          }
        })(),
    ]);
    return failed;
  }

  @override
  Widget build(BuildContext context) => RaftComputerDetailView(
    agentNotice: _modelNotice(),
    creatorAction: computerHandoverButton(context, w, m, handover),
    infoNotice:
        m['isComputer'] == true && computerHandoverHasNotice(handover.state)
        ? ComputerHandoverNotice(controller: w, handover: handover)
        : null,
    afterInfo: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ComputerWorkerRuntimesSection(controller: w, machine: m),
        ComputerPrivateNetworkSection(controller: w, machine: m),
      ],
    ),
    agentFooter: (agentId) => procJobsRow(
      jobs: procJobs,
      agentId: agentId,
      agentName:
          [
            for (final a in agents)
              if (a['id'] == agentId) agentRowName(a),
          ].firstOrNull ??
          '',
      canStop: online && canControlComputer(w, m),
    ),
    headerKey:
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint
        ? const Key('computer-mobile-header')
        : null,
    backKey: const Key('computer-mobile-back'),
    onBack:
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint
        ? widget.onClose ?? () => Navigator.of(context).maybePop()
        : null,
    // Web MachinePanelHeader: the docked panel's Close, from desktop width.
    onClose:
        MediaQuery.sizeOf(context).width >= RaftLayoutMetrics.desktopBreakpoint
        ? widget.onClose
        : null,
    data: data(),
    actions: RaftComputerDetailActions(
      rename: (name) => _patch({'name': name}),
      describe: (description) => _patch({'description': description}),
      scanWorkspaces: _scan,
      deleteWorkspace: (dir) => w.command(
        'DELETE',
        '/servers/$serverId/machines/$id/workspaces/$dir',
      ),
      restart: _restart,
      upgrade: _upgrade,
      deleteComputer: _deleteAction(),
      confirmDelete: _confirmDelete,
      confirmRestart: () =>
          askComputerRestart(context, m, agentCount: agents.length),
      confirmUpgrade: (version) => askComputerUpgrade(
        context,
        m,
        version: version,
        agentCount: agents.length,
      ),
      openInstallGuide: () => unawaited(
        launchUrl(
          Uri.parse(computerInstallDocsUrl),
          mode: LaunchMode.externalApplication,
        ),
      ),
      bulk: _bulk,
      openAgent: widget.onOpenAgent,
      createAgent: widget.onCreateAgent,
      runtimeChips: _runtimeChips,
      changeModel: canManage ? _changeModels : null,
      rescanRuntimes: _rescanRuntimes,
      openOwner: computerOwnerActions(context, w, m).openOwner,
      transferOwner: computerOwnerActions(context, w, m).transferOwner,
      makeMine: computerOwnerActions(context, w, m).makeMine,
      openCreator: switch (m['creator']) {
        {'id': final String creator} => () => w.openProfile(
          RaftProfileKind.human,
          creator,
        ),
        _ => null,
      },
    ),
  );

  /// MachineRuntimeChips: the detected runtimes (each with its usage or
  /// sign-in card for viewers allowed to inspect it), the in-process runtimes
  /// this Computer predates, and the rest behind "Show all supported".
  Widget _runtimeChips() {
    final groups = computerRuntimeChipGroups([
      for (final r in (m['runtimes'] as List? ?? const [])) '$r',
    ]);
    final suffix = raftText(context, ' (update required)');
    final notInstalled = raftText(context, ' (not installed)');
    return ComputerRuntimeChips(
      controller: w,
      serverId: serverId,
      machineId: id,
      canView: canViewRuntimeUsage(w, m),
      detected: [for (final r in groups.detected) _detectedChip(r)],
      updateComputer: [
        for (final r in groups.updateComputer)
          RaftRuntimeUpdateComputerChip(
            key: ValueKey('machine-runtime-chip-${r.id}'),
            label: '${r.name}$suffix',
            runtimeName: r.name,
            description: raftFormat(
              context,
              'Update Raft Computer to use {runtime}.',
              {'runtime': r.name},
            ),
            upgradeKey: ValueKey('machine-runtime-upgrade-${r.id}'),
            upgradeLabel: _runtimeUpgradeLabel(),
            onUpgrade: _runtimeUpgrade(),
          ),
      ],
      notInstalled: groups.notInstalled,
      notInstalledLabel: (r) => '${r.name}$notInstalled',
    );
  }

  /// MachineDetailPanel runtimeChipsUpgradeAction: the page's own one-click
  /// Upgrade, offered as the Actions card offers it.
  String? _runtimeUpgradeLabel() {
    final version = _oneClickUpgradeVersion();
    return version == null
        ? null
        : raftFormat(context, 'Upgrade to v{version}', {'version': version});
  }

  VoidCallback? _runtimeUpgrade() {
    final version = _oneClickUpgradeVersion();
    if (version == null) return null;
    return () async {
      final ok = await askComputerUpgrade(
        context,
        m,
        version: version,
        agentCount: agents.length,
      );
      if (ok && mounted) await _upgrade(version);
    };
  }

  String? _oneClickUpgradeVersion() {
    if (!canManage || !isComputer || !online) return null;
    final reconnect = w.services.entityDirectory.upgradeReconnect(m);
    final fact = computerVersionFact(
      m,
      w.services.entityDirectory.latestComputerVersion,
    );
    final card = service(fact, reconnect);
    return card.kind == RaftComputerServiceKind.oneClick ? card.version : null;
  }

  Widget _detectedChip(ComputerRuntimeOption option) {
    final rid = option.id;
    final label = option.name;
    final provider = runtimeUsageProvider(rid);
    final versions = m['runtimeVersions'];
    return runtimeUsageGateChip(
      controller: w,
      enabled: canViewRuntimeUsage(w, m),
      runtimeId: rid,
      machineId: id,
      // Web aria-label: the chip's children (label + availability suffix)
      // are not one string here, so it reads the provider name.
      label: provider == null ? label : runtimeUsageProviderName(provider),
      runtimeVersion: versions is Map ? versions[rid] as String? : null,
      chip: (status) =>
          RaftRuntimeChip(label: label, detected: true, trailing: status),
    );
  }
}
