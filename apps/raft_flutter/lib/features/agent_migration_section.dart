// Web components/agentMigration/AgentMigrationSection.tsx: the "Agent
// migration" section of the agent detail panel: the action, the live progress
// of the agent's migration, and the dialogs the action leads to (start,
// upgrade to Pro, cancel).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/agent_migration_status.dart';
import '../platform/content_links.dart';
import '../data/migration_error.dart';
import '../data/raft_location.dart';
import '../data/user_error.dart' show logUserError;
import '../data/workspace_controller.dart';
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'agent_hosted_provider.dart';
import 'agent_last_migration.dart';
import 'agent_migration_hosted.dart';
import 'agent_migration_hosted_review.dart';
import 'agent_migration_panel.dart';
import 'agent_migration_presentation.dart';
import 'agent_migration_retry.dart';
import 'agent_migration_start_dialog.dart';
import 'billing_view.dart' show RaftBillingPlans;
import 'management_support.dart';

/// The move and its progress for a managed agent, or the cloud arrival notice.
class AgentMigrationSection extends StatefulWidget {
  const AgentMigrationSection({
    super.key,
    required this.controller,
    required this.agent,
    required this.machines,
    this.now,
    this.openExternal,
    this.arrivalOnly = false,
  });
  final WorkspaceController controller;

  /// A cloud agent: the section only shows the end of the move that brought
  /// the agent to the cloud (while it switches, and for a day after).
  final bool arrivalOnly;
  final Map<String, dynamic> agent;

  /// Every computer of the server (empty while the list is in flight).
  final List<Map<String, dynamic>> machines;

  /// Clock for the free-trial Pro gate and the notice (tests freeze it).
  final DateTime Function()? now;

  /// Opens a Web page in the browser; the platform launcher when null.
  final Future<bool> Function(Uri uri)? openExternal;
  @override
  State<AgentMigrationSection> createState() => _AgentMigrationSectionState();
}

class _AgentMigrationSectionState
    extends ManagementState<AgentMigrationSection> {
  @override
  WorkspaceController get w => widget.controller;

  String get _agentId => '${widget.agent['id']}';

  /// The agent's migration: read, pushed, and polled while it runs.
  late AgentMigrationStatus _status;

  /// Web `useServerStore().billing`: GET /billing/subscription. Null until a
  /// read lands; a failed read leaves it as it was.
  Map<String, dynamic>? billing;
  bool loadingBilling = false;

  /// Web `billingChecking`: Migrate waits for the first billing answer.
  bool get billingChecking => billing == null && loadingBilling;
  bool get _placesWithoutSource =>
      agentPlacesWithoutSource(widget.agent, arrivalOnly: widget.arrivalOnly);
  bool get requiresUpgrade =>
      !_placesWithoutSource &&
      agentMigrationRequiresUpgrade(
        billing?['plan'],
        trialActive: RaftBillingPlans.trialActive(
          (widget.now ?? DateTime.now)().toUtc(),
        ),
      );

  /// The migration the cancel dialog shows and whether it can still be
  /// cancelled: they follow every read while the dialog is open.
  final _live = ValueNotifier<Map<String, dynamic>>({});
  final _cancellable = ValueNotifier<bool>(true);
  int _planRevision = 0;

  /// Web `watchedActiveRef`: the run this section saw active.
  String? _watchedRef;

  /// Web `watchedHostedSwitchRef`: the move to the cloud whose switch was seen.
  String? _watchedHostedSwitch;

  /// Whether the cloud is offered as a target (flag + provider probe).
  late final HostedRuntimeAvailability _hosted = HostedRuntimeAvailability(
    w,
    migration: true,
  );
  bool get _canCheckHosted => !widget.arrivalOnly && !_placesWithoutSource;
  bool get _offersHosted => _canCheckHosted && _hosted.migrationAvailable;

  @override
  void initState() {
    super.initState();
    _bindStatus();
    _planRevision = w.planRevision;
    w.addListener(_planChanged);
    startManagement();
    _hosted.addListener(_statusChanged);
    if (_canCheckHosted) unawaited(_hosted.load());
  }

  void _bindStatus() {
    _status = AgentMigrationStatus(w, _agentId)..addListener(_statusChanged);
    _observe();
  }

  @override
  void didUpdateWidget(AgentMigrationSection old) {
    super.didUpdateWidget(old);
    if (old.agent['id'] != widget.agent['id']) {
      _status
        ..removeListener(_statusChanged)
        ..dispose();
      _watchedRef = null;
      _bindStatus();
    }
    if (_canCheckHosted &&
        (old.arrivalOnly || agentPlacesWithoutSource(old.agent))) {
      unawaited(_hosted.load());
    }
  }

  @override
  void dispose() {
    w.removeListener(_planChanged);
    _hosted.dispose();
    _status
      ..removeListener(_statusChanged)
      ..dispose();
    _live.dispose();
    _cancellable.dispose();
    super.dispose();
  }

  void _statusChanged() {
    _observe();
    if (mounted) setState(() {});
  }

  /// Web `watchedActiveRef`: completion broadcasts no agent update, so when
  /// this section watched a run finish it re-reads the agent directory (the
  /// Computer row, the computer's agent list and the fleet grouping follow).
  /// A canceled or failed end is covered too: a post-flip cancel leaves the
  /// agent on the target computer.
  void _observe() {
    final migration = _status.migration;
    _live.value = migration;
    _cancellable.value = canCancelMigration(migration);
    final phase = migrationPhase(migration['state'] as String?);
    final ref = migration['migrationRef'];
    // The agent turns into a cloud agent at the switch (before completion), so
    // the directory is re-read once when that is seen.
    if (isHostedMigration(migration) &&
        _has(migration['flippedAt']) &&
        !widget.arrivalOnly &&
        ref is String &&
        ref == _watchedRef &&
        _watchedHostedSwitch != ref) {
      _watchedHostedSwitch = ref;
      w.services.entityDirectory.reloadAgents();
    }
    if (phase == 'active') {
      _watchedRef = ref is String ? ref : null;
    } else if (ref is String && ref == _watchedRef && phase != null) {
      _watchedRef = null;
      w.services.entityDirectory.reloadAgents();
    }
  }

  /// Web `server:plan-updated` reloads billing.
  void _planChanged() {
    if (_planRevision == w.planRevision) return;
    _planRevision = w.planRevision;
    unawaited(loadBilling());
  }

  static bool _has(Object? value) => value is String && value.isNotEmpty;

  /// Web `loadBilling`: a failed read just leaves the gate undecided.
  Future<void> loadBilling() async {
    if (w.server == null || widget.arrivalOnly) return;
    final generation = w.client.generation;
    loadingBilling = true;
    try {
      final value = await w.query('/billing/subscription');
      if (accepts(generation) && value is Map) {
        setState(() => billing = Map<String, dynamic>.from(value));
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => loadingBilling = false);
    }
  }

  @override
  Future<void> loadData(int request, int generation) => loadBilling();

  @override
  void clearData() {
    billing = null;
  }

  bool get active => _status.active;

  void _openLastMigrationEntity(RaftRoute route, String id) {
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: route,
        entityId: id,
      ),
    );
  }

  MigrationComputers _computers(Object? targetId) {
    String? name(Object? id) =>
        widget.machines.where((m) => m['id'] == id).firstOrNull?['name']
            as String?;
    return MigrationComputers(
      sourceName: name(widget.agent['machineId']),
      targetName: name(targetId),
      sourceId: widget.agent['machineId'] as String?,
      targetId: targetId as String?,
    );
  }

  /// Web AgentMigrationDialog "Open Computer Settings" / "Open Computers":
  /// recovery happens on the Computers page, opened in the browser so the
  /// dialog (and the chosen target) stays put for the retry.
  Future<void> _openComputers(String? computerId) async {
    final slug = w.server?.string('slug') ?? '';
    if (slug.isEmpty) return;
    final uri = ContentLinks.originFor(w.client.origin).replace(
      path:
          '/s/$slug/${computerId == null ? 'computers' : 'computer/$computerId'}',
    );
    await (widget.openExternal?.call(uri) ??
        launchUrl(uri, mode: LaunchMode.externalApplication));
  }

  /// Web AgentMigrationUpgradeDialog: "Upgrade" opens Plan & Billing.
  Future<void> _showUpgrade() async {
    final viewPlans = await scopedDialog<bool>(
      (_) => RaftConfirmDialog(
        title: 'Upgrade to Pro to migrate agents',
        message: 'After upgrading, you can migrate an agent and its workspace to another computer.',
        confirmLabel: 'Upgrade to Pro',
        confirmVariant: RaftButtonRecipeVariant.accent,
        maxWidth: 448,
      ),
    );
    if (viewPlans != true || !mounted) return;
    w.setSection('billing');
  }

  /// Web `openMigration`: a known non-Pro plan gets the upgrade prompt.
  Future<void> migrate() async {
    if (requiresUpgrade) {
      await _showUpgrade();
      return;
    }
    final placesWithoutSource = _placesWithoutSource;
    final targets = widget.machines
        .where(
          (m) =>
              m['isComputer'] == true && m['id'] != widget.agent['machineId'],
        )
        .toList();
    var proRequired = false;
    var placed = false;
    final generation = w.client.generation, sourceAuthority = authority;
    // One start for both targets: a computer, or the cloud.
    Future<void> begin(
      BuildContext dialogContext,
      Map<String, dynamic> data,
      String? computer,
    ) async {
      if (!accepts(generation) || sourceAuthority != authority) {
        throw StateError('The active server changed. Reopen this form.');
      }
      try {
        final response = await w.command(
          'POST',
          '/agents/$_agentId/migrate',
          data: data,
        );
        placed =
            response is Map && response['outcome'] == 'placed_without_source';
      } catch (e) {
        if (accepts(generation) &&
            sourceAuthority == authority &&
            invalidateDeniedMutation(e) &&
            dialogContext.mounted) {
          Navigator.of(dialogContext).pop(false);
        }
        // Web handleProRequired: the server is the authority on the
        // plan. Closing the form without an error hands over to the
        // upgrade prompt below.
        if (isMigrationProPlanRequiredError(e)) {
          proRequired = true;
          return;
        }
        if (e is RaftApiException && const [401, 403].contains(e.status)) {
          rethrow;
        }
        logUserError(e, where: 'agent migration start');
        throw AgentMigrationStartFailure(
          migrationStartErrorPresentation(e, _computers(computer)),
        );
      }
    }

    final submitted = await scopedDialog<bool>(
      form: true,
      (dialogContext) => AgentMigrationStartDialog(
        targets: targets,
        openComputers: (id) => unawaited(_openComputers(id)),
        controller: w,
        hostedAvailable: _offersHosted,
        sourceMachineId: widget.agent['machineId'] as String?,
        placesWithoutSource: placesWithoutSource,
        sourceName: _computers(null).sourceName,
        start: (target) =>
            begin(dialogContext, {'targetComputer': target}, target),
        startHosted: (model) => begin(dialogContext, {
          'target': {'kind': 'hosted', 'hostedModel': ?model},
        }, null),
      ),
    );
    if (proRequired) {
      unawaited(loadBilling());
      await _showUpgrade();
      return;
    }
    if (placesWithoutSource && submitted != true) return;
    if (placed && accepts(generation) && sourceAuthority == authority) {
      w.services.entityDirectory.reloadAgents();
    }
    await _status.reload();
  }

  /// Web AgentMigrationCancelDialog `MAX_CANCEL_ATTEMPTS`: a running migration
  /// bumps its revision at every step, so the revision the dialog opened with
  /// is often stale by the time it is confirmed.
  static const maxCancelAttempts = 3;

  /// Submits the cancellation for the migration shown in the dialog. A stale
  /// rejection re-reads the status and retries for the same migration while it
  /// is still cancellable; anything else refreshes and is surfaced.
  Future<void> _submitCancel(int generation, String sourceAuthority) async {
    if (!accepts(generation) || sourceAuthority != authority) {
      throw StateError('The active server changed. Reopen this form.');
    }
    final opened = _live.value;
    if (!canCancelMigration(opened)) return;
    final ref = opened['migrationRef'];
    var revision = opened['revision'];
    for (var attempt = 1; ; attempt++) {
      try {
        await w.command(
          'POST',
          '/agents/$_agentId/migration/cancel',
          data: {'migrationRef': ref, 'expectedRevision': revision},
        );
        await _status.reload();
        return;
      } catch (e) {
        if (accepts(generation) &&
            sourceAuthority == authority &&
            invalidateDeniedMutation(e)) {
          rethrow;
        }
        final code = e is RaftApiException ? e.details['code'] : null;
        if (code == 'MIGRATION_REVISION_STALE' && attempt < maxCancelAttempts) {
          Map<String, dynamic>? latest;
          try {
            latest = managementMap(
              managementMap(
                await w.query('/agents/$_agentId/migration'),
              )['migration'],
            );
          } catch (_) {}
          if (latest != null &&
              latest['migrationRef'] == ref &&
              canCancelMigration(latest)) {
            revision = latest['revision'];
            continue;
          }
        }
        await _status.reload();
        throw migrationCancelUserError(e);
      }
    }
  }

  /// Web `LastMigration` dismiss: closes a failed move, so the section reads
  /// as if there were no last migration. The ref and revision the card shows
  /// go with the request, so a stale click cannot close a newer migration, and
  /// what is current is re-read either way.
  Future<void> _dismissLastMigration(Map<String, dynamic> migration) async {
    try {
      await w.command(
        'POST',
        '/agents/$_agentId/migration/dismiss',
        data: {
          'migrationRef': migration['migrationRef'],
          'expectedRevision': migration['revision'],
        },
      );
    } finally {
      await _status.reload();
    }
  }

  Future<void> cancel() async {
    if (!canCancelMigration(_status.migration)) return;
    final generation = w.client.generation, sourceAuthority = authority;
    _live.value = _status.migration;
    _cancellable.value = true;
    await scopedDialog<bool>(
      (_) => ValueListenableBuilder<Map<String, dynamic>>(
        valueListenable: _live,
        builder: (context, current, _) {
          final source = MigrationText('{name}', {
            'name': migrationComputerLabel(
              widget.machines,
              current['sourceMachineId'],
            ),
          }).text(context);
          final target = MigrationText('{name}', {
            'name': migrationComputerLabel(
              widget.machines,
              current['targetMachineId'],
            ),
          }).text(context);
          // A move to the cloud is canceled only before the switch, and only
          // the source computer has to confirm.
          final hosted = isHostedMigration(current);
          return RaftConfirmDialog(
            title: 'Cancel migration?',
            surfaceKey: const ValueKey('migration-cancel-parity-surface'),
            confirmLabel: 'Cancel migration',
            cancelLabel: 'Keep migrating',
            loadingLabel: 'Canceling…',
            confirmVariant: RaftButtonRecipeVariant.warning,
            confirmKey: const ValueKey('agent-migration-cancel-confirm'),
            confirmEnabled: _cancellable,
            maxWidth: 448,
            onConfirm: () => _submitCancel(generation, sourceAuthority),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RaftSpace.x3,
              children: [
                Text(
                  raftFormat(
                    context,
                    hosted
                        ? 'Raft will stop moving the agent to the cloud. The agent and its workspace stay on {source}, and it goes back to work there.'
                        : 'Your agent stays where it is now, and Raft cleans up on both computers. Keep {source} and {target} online until it finishes.',
                    {'source': source, 'target': target},
                  ),
                ),
                if (hosted)
                  Text(
                    raftFormat(
                      context,
                      'Canceling finishes once {source} confirms. Keep it online until then.',
                      {'source': source},
                    ),
                  ),
                MigrationReference(migrationRef: '${current['migrationRef']}'),
              ],
            ),
          );
        },
      ),
    );
    await _status.reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final migration = migrationNotice(_status.migration);
    final phase = migrationPhase(migration['state'] as String?);
    final shown = migration.isNotEmpty;
    final canRetry = migrationPhase(migration['state'] as String?) == 'failed';
    final statusError = _status.error;
    final arrival = widget.arrivalOnly;
    // A cloud agent keeps the section only to show the end of its move.
    if (arrival &&
        !hostedShowsArrival(migration, (widget.now ?? DateTime.now)())) {
      return const SizedBox.shrink();
    }
    final summary = hostedReviewSummary(migration);
    final ended = !arrival && endedComputerMigration(migration) != null;
    final agentName =
        (widget.agent['displayName'] as String?)?.trim().isNotEmpty == true
        ? widget.agent['displayName'] as String
        : '${widget.agent['name'] ?? ''}';
    final formatTimestamp = agentTimeFormatter(context, w).shortDateTime;
    Widget progress() => MigrationProgressPanel(
      migration: migration,
      machines: widget.machines,
      agentName: agentName,
      currentUserId: w.client.user?.id,
      now: (widget.now ?? DateTime.now)().toUtc(),
      formatTimestamp: formatTimestamp,
      onCancel: () => run(cancel, refresh: false),
      review: summary == null
          ? null
          : AgentMigrationHostedReview(
              key: ValueKey('hosted-review-${migration['migrationRef']}'),
              controller: w,
              migration: migration,
              summary: summary,
              source: MigrationText('{name}', {
                'name': migrationComputerLabel(
                  widget.machines,
                  migration['sourceMachineId'],
                ),
              }).text(context),
              deadline: migration['transferDeadlineAt'] is String
                  ? formatTimestamp(migration['transferDeadlineAt'])
                  : null,
              onShowCancel: () => run(cancel, refresh: false),
              onRefresh: _status.reload,
            ),
    );
    return RaftPanelSection(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Row(
                children: [
                  RaftSectionEyebrow(raftText(context, 'Agent migration')),
                  if (!_placesWithoutSource) ...[
                    const SizedBox(width: RaftSpace.x2),
                    RaftRecipeBadge(
                      raftText(context, 'Pro'),
                      key: const ValueKey('agent-migration-pro-badge'),
                      variant: RaftBadgeRecipeVariant.accent,
                    ),
                  ],
                ],
              ),
            ),
            // What migration does matters before one exists; once a
            // migration is shown, its block says it.
            if (!arrival &&
                (!shown || phase == 'completed' || phase == 'canceled')) ...[
              const SizedBox(height: RaftSpace.x1),
              Text(
                raftText(
                  context,
                  'Move this agent and its workspace to another computer.',
                ),
                style: RaftTypography.body(
                  t,
                  size: 12,
                  line: 16,
                  color: t.muted,
                ),
              ),
            ],
          ],
        ),
        if (ended && phase != 'canceled')
          AgentLastMigration(
            key: ValueKey('agent-last-migration-${migration['migrationRef']}'),
            migration: migration,
            machines: widget.machines,
            retry: isAgentMigrationRetry(migration)
                ? MigrationRetryDetails(migration, agentName, w.client.user?.id)
                : null,
            formatTimestamp: formatTimestamp,
            failurePanel: phase == 'failed' ? progress() : null,
            onDismiss: canDismissMigration(migration)
                ? () => _dismissLastMigration(migration)
                : null,
            openComputer: (id) =>
                _openLastMigrationEntity(RaftRoute.computer, id),
            openMember: (id) => _openLastMigrationEntity(RaftRoute.human, id),
          )
        else if (shown && !ended)
          progress(),
        if (statusError != null && !arrival)
          RaftBanner(
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            title: raftText(context, "Can't load migration status"),
            descriptionBuilder: (style) => MigrationErrorContent(
              presentation: migrationStatusErrorPresentation(statusError),
              style: style,
            ),
          ),
        if (error != null) RaftErrorBanner(error!, small: true),
        // While a migration runs, the progress block owns the only action
        // (Cancel).
        if (!active && !arrival)
          Align(
            alignment: Alignment.centerRight,
            child: RaftButton(
              label: raftText(
                context,
                canRetry
                    ? 'Try Migration Again'
                    : _offersHosted
                    ? 'Move Agent'
                    : _placesWithoutSource
                    ? 'Move to another computer'
                    : 'Move to Another Computer',
              ),
              tone: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.sm,
              onPressed: busy || billingChecking
                  ? null
                  : () => run(migrate, refresh: false),
            ),
          ),
      ],
    );
  }
}
