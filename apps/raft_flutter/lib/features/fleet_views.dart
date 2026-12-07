import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/agent_archive.dart';
import '../data/agent_migration_status.dart' show agentPlacesWithoutSource;
import '../data/raft_location.dart';
import '../data/raft_permalink.dart';
import '../platform/content_links.dart';
import 'agent_archive_requests.dart';
import 'agent_hosted_actions.dart';
import '../data/user_error.dart';
import '../data/web_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import '../platform/system_bars.dart';
import 'create_external_agent_dialog.dart';
import 'managed_agent_launcher.dart';
import 'agent_detail_view.dart';
import 'agent_profile_rules.dart';
import 'quoted_message_preview.dart' show openRaftPermalink;
import 'agent_metadata_projection.dart';
import 'report_issue.dart';
import 'agent_runtime_editor.dart';
import 'agent_avatar_dialog.dart';
import 'computer_detail_view.dart';
import 'computers_rack/computers_rack_view.dart';
import 'second_factor_step_up.dart';
import 'add_computer_dialog.dart';
import 'management_support.dart'
    show pageIdentity, readPageSnapshot, writePageSnapshot;
import '../data/resource_snapshot_cache.dart' show stableValue;

export 'agent_detail_view.dart' show AgentDetailTab;

/// A client generation does not change for every membership/account projection.
/// Capture both identity and authority so late HTTP and modal closures stay private.
class _FleetScope {
  _FleetScope(WorkspaceController w)
    : controller = w,
      origin = w.client.origin,
      principal = w.client.user?.id,
      server = w.client.serverId,
      projectedServer = w.server?.id,
      role = w.server?.string('role'),
      generation = w.client.generation;
  final WorkspaceController controller;
  final String origin;
  final String? principal, server, projectedServer, role;
  final int generation;
  bool revoked = false;
  bool current(WorkspaceController w) =>
      !revoked &&
      identical(controller, w) &&
      origin == w.client.origin &&
      principal == w.client.user?.id &&
      server == w.client.serverId &&
      projectedServer == w.server?.id &&
      role == w.server?.string('role') &&
      generation == w.client.generation;
}

Future<T?> _fleetDialog<T>(
  BuildContext context,
  WorkspaceController w,
  bool Function() authorized,
  WidgetBuilder builder, {
  bool dismissible = false,
  bool form = false,
  bool guardUnsaved = true,
}) async {
  if (!context.mounted || !authorized()) return null;
  // Web `Dialog` layer: the recipe overlay.
  final navigator = Navigator.of(context, rootNavigator: true);
  final Route<T> route = form
      // A form with inputs: a bottom sheet on a phone, a dialog from 768.
      ? raftFormRoute<T>(context, builder: builder, guardUnsaved: guardUnsaved)
      : RaftDialogRoute<T>(
          builder: builder,
          // Web `DialogCard` / `ConfirmDialog`: no scrim close, Escape closes.
          dismissible: dismissible,
          capturedThemes: InheritedTheme.capture(
            from: context,
            to: navigator.context,
          ),
        );
  void changed() {
    if (!authorized() && route.isActive) route.navigator?.removeRoute(route);
  }

  w.addListener(changed);
  try {
    return await Navigator.of(context, rootNavigator: true).push(route);
  } finally {
    w.removeListener(changed);
  }
}

void _closeFleetDialog(BuildContext context) {
  if (!context.mounted) return;
  final route = ModalRoute.of(context);
  if (route?.isActive == true && route?.isCurrent == true) {
    Navigator.of(context).pop();
  }
}

const double _credentialDialogWidth = 480;
const double _fileDialogWidth = 600;

Future<void> showCredential(
  BuildContext context,
  String value, {
  String? detail,
  WorkspaceController? controller,
  bool Function()? authorized,
}) async {
  if (!context.mounted) return;
  bool valid() => context.mounted && (authorized?.call() ?? true);
  if (!valid()) return;
  Widget builder(BuildContext dialog) => RaftAlertDialog(
    title: Text(raftText(context, 'Save this credential')),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _credentialDialogWidth),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail ?? 'This credential is shown once. Store it securely before closing.',
            ),
            const SizedBox(height: RaftSpace.x4),
            RaftSecretView(
              value: value,
              onCopy: (v) async {
                if (valid()) await Clipboard.setData(ClipboardData(text: v));
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      RaftButton.text(
        onPressed: () => _closeFleetDialog(dialog),
        child: Text(raftText(context, 'Close')),
      ),
    ],
  );
  if (controller != null) {
    await _fleetDialog<void>(context, controller, valid, builder);
  } else {
    await showRaftDialog<void>(context: context, builder: builder);
  }
}

/// Account/workspace-guarded Computer registration used by both native
/// directories; the one-time computer credential stays inside the private
/// dialog. External agents are created by [showCreateExternalAgentDialog].
Future<void> showFleetRegistration(
  BuildContext context,
  WorkspaceController w, {
  Future<void> Function()? onCreated,
  bool Function()? authorized,
}) async {
  final captured = _FleetScope(w);
  bool valid() =>
      context.mounted &&
      captured.current(w) &&
      w.can('registerMachines') &&
      (authorized?.call() ?? true);
  if (!valid()) return;
  String? credential;
  await _fleetDialog<void>(
    context,
    w,
    valid,
    form: true,
    (_) => RaftFormDialog(
      title: 'Register Computer',
      submitLabel: 'Register Computer',
      description: 'Register a computer, then use its one-time key to connect Raft Computer.',
      fields: const [RaftFormField('name', 'Name', required: true)],
      onSubmit: (values) async {
        if (!valid()) throw const RaftApiException('Fleet access changed.');
        // Web machineStore.registerMachine: behind two-step verification's
        // "Verify it's you"; closing it registers nothing.
        final dynamic result;
        try {
          result = await withSecondFactorStepUp(
            context,
            w.client,
            () => w.command(
              'POST',
              '/servers/${w.server!.id}/machines',
              data: values,
            ),
          );
        } on SecondFactorStepUpCancelled {
          return;
        }
        if (!valid()) return;
        credential = result['apiKey'];
        await onCreated?.call();
      },
    ),
  );
  if (credential != null && context.mounted && valid()) {
    await showCredential(
      context,
      credential!,
      controller: w,
      authorized: valid,
    );
  }
}

class FleetView extends StatefulWidget {
  const FleetView({
    super.key,
    required this.controller,
    required this.computers,
    this.attentionOnly = false,
    this.onOpenDetail,
  });
  final WorkspaceController controller;
  final bool computers;
  final bool attentionOnly;

  /// The workspace supplies URI-owned navigation; standalone surfaces retain
  /// their existing Navigator route.
  final ValueChanged<Map<String, dynamic>>? onOpenDetail;
  @override
  State<FleetView> createState() => _FleetViewState();
}

class _FleetViewState extends State<FleetView> {
  WorkspaceController get w => widget.controller;
  late _FleetScope scope;
  WorkspaceController? _listened;
  WorkspaceEntityDirectory? _directory;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared on scope change and controller change; only set by a defensive catch around showManagedAgentForm, which does not throw.
  String? actionError;
  bool current(_FleetScope captured) => mounted && captured.current(w);
  WorkspaceEntityKind get kind => widget.computers
      ? WorkspaceEntityKind.computers
      : WorkspaceEntityKind.agents;

  /// Rows come from the server-scoped entity directory, which fences and
  /// clears itself on identity change and patches realtime events in place.
  List<Map<String, dynamic>> get rows => [
    if (w.server != null && w.client.user != null)
      for (final row in w.services.entityDirectory.rows(kind))
        if (!widget.attentionOnly ||
            widget.computers &&
                row['isComputer'] == true &&
                (row['computerUpgradeAvailable'] == true ||
                    row['status'] == 'offline'))
          row,
  ];

  void authorityChanged() {
    if (!mounted || scope.current(w)) return;
    scope.revoked = true;
    scope = _FleetScope(w);
    if (w.server != null && w.client.user != null) {
      w.services.entityDirectory.ensure([kind]);
    }
    setState(() => actionError = null);
  }

  void directoryChanged() {
    if (mounted) setState(() {});
  }

  void bind() {
    _listened?.removeListener(authorityChanged);
    _directory?.removeListener(directoryChanged);
    _listened = w..addListener(authorityChanged);
    _directory = w.services.entityDirectory..addListener(directoryChanged);
  }

  @override
  void initState() {
    super.initState();
    scope = _FleetScope(w);
    bind();
    if (w.server != null && w.client.user != null) {
      w.services.entityDirectory.ensure([kind], retryFailed: true);
    }
  }

  @override
  void didUpdateWidget(FleetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, w)) {
      bind();
      scope.revoked = true;
      scope = _FleetScope(w);
      actionError = null;
      w.services.entityDirectory.ensure([kind]);
    }
  }

  @override
  void dispose() {
    scope.revoked = true;
    _listened?.removeListener(authorityChanged);
    _directory?.removeListener(directoryChanged);
    super.dispose();
  }

  /// Explicit refresh and the user's own mutations re-read the list in place.
  Future<void> load() async {
    if (!current(scope) || w.server == null || w.client.user == null) return;
    await w.services.entityDirectory.refresh(kind, force: true);
  }

  Future<void> create() async {
    final captured = scope;
    if (!widget.computers) {
      await showCreateExternalAgentDialog(
        context,
        w,
        onCreated: load,
        authorized: () => current(captured),
      );
      return;
    }
    await showFleetRegistration(
      context,
      w,
      onCreated: load,
      authorized: () => current(captured),
    );
  }

  Future<void> managed() async {
    final captured = scope;
    if (!current(captured) || !w.can('createAgents')) return;
    try {
      await showManagedAgentForm(context, w);
      if (current(captured)) await load();
    } catch (e) {
      if (current(captured)) {
        setState(
          () => actionError = userErrorText(
            e,
            fallback: 'Failed to create agent',
            where: 'managed agent form',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = this.rows;
    final state = w.services.entityDirectory.state(kind);
    final loading = !w.services.entityDirectory.settled(kind);
    final error =
        actionError ??
        (state.error == null
            ? null
            : userErrorText(
                state.error,
                fallback: widget.computers
                    ? "Couldn't load computers"
                    : raftGenericErrorText,
                where: 'fleet directory',
              ));
    if (widget.computers &&
        !widget.attentionOnly &&
        MediaQuery.sizeOf(context).width <
            RaftLayoutMetrics.desktopBreakpoint) {
      // Web MobileComputersPanel: the rack's toolbar and list, narrow; only
      // the `?filter=attention` list keeps the plain rows below.
      return ComputersRackView(
        key: const PageStorageKey('fleet-computers'),
        controller: w,
        phone: true,
        onOpenComputer: openComputer,
      );
    }
    if (widget.computers &&
        MediaQuery.sizeOf(context).width <
            RaftLayoutMetrics.desktopBreakpoint) {
      final captured = scope;
      return RaftMobileComputerList(
        key: const PageStorageKey('fleet-computers'),
        loading: loading,
        // Web MobileComputersPanel: a failed first load is the load-error
        // state; a failed refresh that kept the saved list is a banner.
        error: error == null || rows.isNotEmpty
            ? null
            : raftText(context, 'Directory could not be loaded.'),
        errorTitle: raftText(context, "Couldn't load computers"),
        errorDetail: raftText(context, 'Check your connection and try again.'),
        refreshError: error != null && rows.isNotEmpty
            ? raftText(
                context,
                "Couldn't refresh computers. Showing saved results.",
              )
            : null,
        emptyTitle: raftText(
          context,
          widget.attentionOnly
              ? 'No computers need attention'
              : 'No computers yet',
        ),
        emptyDetail: raftText(
          context,
          widget.attentionOnly
              ? 'All computers are up to date and online.'
              : 'Add a computer to run agents in this server.',
        ),
        addLabel: raftText(context, 'Add computer'),
        retryLabel: raftText(context, 'Retry'),
        onRetry: load,
        onAdd: state.loaded && w.can('registerMachines')
            ? () {
                // Web AddMachineDialog's Done opens the new computer here too.
                if (current(captured)) {
                  showAddComputerDialog(context, w, onOpenComputer: openAdded);
                }
              }
            : null,
        rows: [
          for (final row in rows)
            RaftComputerRow(
              key: ValueKey('fleet-${row['id']}'),
              mobile: true,
              name: '${row['name'] ?? ''}',
              description: '${row['description'] ?? ''}',
              runLabel: raftText(context, _status(row).label),
              offline: _status(row).offline,
              availableVersion: computerAvailableVersion(
                row,
                w.services.entityDirectory.latestComputerVersion,
              ),
              diskLow: computerDiskLow(row) != null,
              dot: _status(row).dot,
              onTap: () => openComputer(row),
            ),
        ],
      );
    }
    return KeyedSubtree(
      key: PageStorageKey('fleet-${widget.computers ? 'computers' : 'agents'}'),
      child: fleetList(context, rows, loading, error),
    );
  }

  void openAdded(String id) => openComputer(
    w.services.entityDirectory.computer(id) ?? <String, dynamic>{'id': id},
  );

  /// A computer row opens its page: the workspace's URI-owned detail, or a
  /// standalone route.
  void openComputer(Map<String, dynamic> row) {
    final captured = scope;
    if (!current(captured)) return;
    if (widget.onOpenDetail != null) {
      widget.onOpenDetail!(Map.of(row));
    } else {
      Navigator.of(context, rootNavigator: true).push(
        // ignore: raft_lints/avoid_window_cover_route -- web-page: components/layout/MainLayout.tsx:2594 (a host with no workspace detail: the Computer's own page)
        MaterialPageRoute<void>(
          // ds-allow: Standalone native route supplies the Material host and system insets; workspace routes already own them.
          builder: (context) => Scaffold(
            body: RaftSystemBarSurface(
              statusBarFallback: RaftTokens.of(context).panel,
              child: SafeArea(
                bottom: false,
                child: FleetDetail(
                  controller: w,
                  computers: true,
                  initial: row,
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  ({String label, bool offline, RaftComputerDot dot}) _status(
    Map<String, dynamic> row,
  ) => computerRowStatus(
    row,
    computerAvailableVersion(
      row,
      w.services.entityDirectory.latestComputerVersion,
    ),
    w.services.entityDirectory.upgradeReconnect(row),
  );

  Widget fleetList(
    BuildContext context,
    List<Map<String, dynamic>> rows,
    bool loading,
    String? error,
  ) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                raftText(context, widget.computers ? 'Computers' : 'Agents'),
                style: RaftTokens.of(context).scale(RaftTypeScale.title),
              ),
            ),
            RaftTooltip(
              message: raftText(context, 'Refresh'),
              child: RaftButton.iconAction(
                onPressed: load,
                icon: const RaftIcon(
                  RaftGlyph.refreshCw,
                  size: RaftSpace.x3 + RaftSpace.half,
                ),
              ),
            ),
            if (w.can(widget.computers ? 'registerMachines' : 'createAgents'))
              RaftButton(
                label: raftText(
                  context,
                  widget.computers ? 'Register Computer' : 'Create Agent',
                ),
                onPressed: create,
              ),
          ],
        ),
      ),
      if (!widget.computers && w.can('createAgents'))
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x4),
          child: Align(
            alignment: Alignment.centerRight,
            child: RaftButton.text(
              onPressed: managed,
              icon: const RaftIcon(RaftGlyph.bot, size: 14),
              label: Text(raftText(context, 'Create Managed Agent')),
            ),
          ),
        ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.all(RaftSpace.x4),
          child: RaftErrorBanner(error),
        ),
      Expanded(
        child: loading && rows.isEmpty
            ? const Center(child: RaftSpinner())
            : rows.isEmpty
            ? RaftEmptyState(
                title: raftText(
                  context,
                  widget.computers ? 'No computers' : 'No agents',
                ),
                detail: 'Add one to this server.',
              )
            : ListView.builder(
                key: const Key('fleet-directory'),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final captured = scope;
                  final row = rows[index],
                      name = nonEmptyOr(
                        rows[index]['displayName'],
                        rows[index]['name'],
                      );
                  return RaftListRow(
                    key: ValueKey('fleet-${row['id']}'),
                    onPressed: () async {
                      if (!current(captured)) return;
                      if (widget.onOpenDetail != null) {
                        widget.onOpenDetail!(Map.of(row));
                        return;
                      }
                      // The detail edits the shared directory, so the list is
                      // already current when the route pops.
                      await Navigator.of(context, rootNavigator: true).push(
                        // ignore: raft_lints/avoid_window_cover_route -- web-page: components/layout/MainLayout.tsx:2594 (a host with no workspace detail: the row's own page)
                        MaterialPageRoute(
                          builder: (_) => FleetDetail(
                            controller: w,
                            computers: widget.computers,
                            initial: row,
                          ),
                        ),
                      );
                    },
                    children: [
                      widget.computers
                          ? const RaftListRowIcon(RaftGlyph.monitor)
                          : RaftAvatar(name: name),
                      RaftListRowBody(
                        children: [
                          RaftListRowTitle(name),
                          RaftListRowDescription(
                            widget.computers
                                ? '${row['status'] ?? 'Offline'} · ${row['hostname'] ?? row['os'] ?? ''}'
                                : '${row['external'] == true ? 'External' : row['runtime'] ?? ''} · ${raftText(context, agentDisplayText(agentRowAmbientDisplay(row)))}',
                          ),
                        ],
                      ),
                      const RaftListRowChevron(),
                    ],
                  );
                },
              ),
      ),
    ],
  );
}

class FleetDetail extends StatefulWidget {
  const FleetDetail({
    super.key,
    required this.controller,
    required this.computers,
    required this.initial,
    this.onClose,
    this.closeAction = false,
    this.onLeaveForMessage,
    this.backAlways = false,
    this.initialTab = AgentDetailTab.profile,
    this.clock,
    this.initialTrajectoryLog = const [],
    this.onOpenAgent,
    this.onOpenCreator,
    this.feedbackExportUrl,
    this.onAgentTabChanged,
  });
  final List<Map<String, dynamic>> initialTrajectoryLog;

  /// The agent's tab changed ([AgentDetailPanel.onTabChanged]).
  final ValueChanged<String?>? onAgentTabChanged;

  /// Feedback export worker of Report Issue; null = the build's
  /// `RAFT_FEEDBACK_EXPORT_URL` (Web `VITE_FEEDBACK_EXPORT_URL`).
  final String? feedbackExportUrl;

  /// Computers: open an agent row of "Agents on this computer".
  final ValueChanged<String>? onOpenAgent;
  final void Function(RaftProfileKind kind, String id)? onOpenCreator;
  final WorkspaceController controller;
  final bool computers;
  final Map<String, dynamic> initial;
  final VoidCallback? onClose;

  /// The agent header carries a close action at md+ (Web profile overlay
  /// `onClose`); the Agents route detail column has none.
  final bool closeAction;

  /// A host that owns the page this detail lives on (the profile slot): called
  /// just before the DM is opened, in place of [onClose] afterwards. [onClose]
  /// is the host's *Back* (on a phone it pops the topmost mobile page), and
  /// once the DM is the topmost page, running it would pop the DM the user
  /// just opened.
  final VoidCallback? onLeaveForMessage;

  /// The agent header keeps its Back at md+ too (a Search / Activity content
  /// slot: Web `backButtonVisibility="always"`).
  final bool backAlways;

  /// Web `?agentTab=` deep link (agents only).
  final AgentDetailTab initialTab;

  /// Injected clock for relative labels (reminders); null = wall clock.
  final DateTime Function()? clock;
  @override
  State<FleetDetail> createState() => _FleetDetailState();
}

class _FleetDetailState extends State<FleetDetail> {
  WorkspaceController get w => widget.controller;
  late Map<String, dynamic> row = Map.of(widget.initial);
  late final String serverId;
  late final _FleetScope scope;
  late final String id;
  int request = 0;
  bool get current => mounted && !closingForAuthority && scope.current(w);

  /// The agent left the shared list: its detail was re-read once to learn
  /// whether it is archived (read-only profile) or gone.
  bool _removedRead = false;
  String get base =>
      widget.computers ? '/servers/$serverId/machines/$id' : '/agents/$id';
  bool get external => row['external'] == true || row['runtime'] == 'external';
  bool get boundedInitial => isBoundedPublicAgent(widget.initial, serverId);
  bool get owned => widget.computers
      ? row['userId'] == w.client.user?.id
      : row['creatorType'] == 'user' && row['creatorId'] == w.client.user?.id;
  bool allowed(String cap) => current && (owned || w.can(cap));
  void require(String cap) {
    if (!allowed(cap)) throw const RaftApiException('Fleet access changed.');
  }

  bool busy = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when an action starts, a detail read succeeds, the user dismisses it, or the profile closes for an authority change.
  String? error;

  StreamSubscription<RaftEvent>? subscription;
  Timer? timer;
  Route<dynamic>? profileRoute;
  bool closingForAuthority = false;

  /// GET /servers/:id/machines for the agent's Computer rows; null while
  /// in flight.
  List<Map<String, dynamic>>? machines;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    profileRoute ??= ModalRoute.of(context);
  }

  void closeProfile() {
    if (!mounted || closingForAuthority) return;
    closingForAuthority = true;
    scope.revoked = true;
    ++request;
    setState(() {
      row = {};
      error = null;
    });
    if (widget.onClose != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onClose!();
      });
      return;
    }
    final route = profileRoute;
    // An HTTP/socket completion can arrive while this route has already popped
    // but its State is still mounted for the transition. Remove only our route.
    if (route?.isActive != true || route!.isFirst) return;
    route.navigator?.removeRoute(route);
  }

  WorkspaceEntityKind get kind => widget.computers
      ? WorkspaceEntityKind.computers
      : WorkspaceEntityKind.agents;

  /// Agent detail-only fields (GET /agents/:id: runtime profile, workspace
  /// role) cached for this route. Fields the shared directory carries win, so
  /// realtime patches show here exactly as in the list.
  Map<String, dynamic>? detail;

  /// The last accepted detail read of this agent, kept for the session so a
  /// revisit shows the detail-only rows at the first frame.
  String get detailCacheKey => 'agent-detail/$id';

  /// Whether the shared directory has listed this entity in this scope; only
  /// then does its absence from an accepted list mean it was deleted.
  bool listed = false;

  Map<String, dynamic>? get directoryRow => widget.computers
      ? w.services.entityDirectory.computer(id)
      : w.services.entityDirectory.agent(id);

  /// The visible row never blanks: without any accepted source it keeps the
  /// row it already shows.
  Map<String, dynamic> compose() {
    final accepted = directoryRow;
    if (accepted != null) listed = true;
    if (accepted == null && detail == null) return row;
    return {...?detail, ...?accepted};
  }

  void directoryChanged() {
    if (!current) return;
    final directory = w.services.entityDirectory;
    final failure = directory.state(kind).error;
    if (failure is RaftApiException && [401, 403].contains(failure.status)) {
      closeProfile();
      return;
    }
    final missing =
        !widget.computers && directory.agentDeleted(id) ||
        listed && directory.state(kind).loaded && directoryRow == null;
    if (!widget.computers && missing) {
      // Web `AgentById`: an archived agent keeps a read-only profile. Read it
      // once; a profile that is really gone closes (loadDetail).
      if (!_removedRead) {
        _removedRead = true;
        unawaited(loadDetail());
      }
    } else if (missing) {
      closeProfile();
      return;
    } else {
      _removedRead = false;
    }
    final next = compose();
    final nextMachines =
        !widget.computers &&
            directory.state(WorkspaceEntityKind.computers).loaded
        ? directory.rows(WorkspaceEntityKind.computers)
        : machines;
    setState(() {
      row = next;
      machines = nextMachines;
    });
  }

  void authorityChanged() {
    if (!scope.current(w)) closeProfile();
  }

  @override
  void initState() {
    super.initState();
    serverId = w.server!.id;
    scope = _FleetScope(w);
    id = widget.initial['id'] as String;
    if (!widget.computers) {
      final cached = w.agentTabCache.peek(detailCacheKey);
      if (cached is Map<String, dynamic>) detail = cached;
    }
    row = compose();
    if (w.services.entityDirectory
        .state(WorkspaceEntityKind.computers)
        .loaded) {
      machines = w.services.entityDirectory.rows(WorkspaceEntityKind.computers);
    }
    w.services.entityDirectory.addListener(directoryChanged);
    w.addListener(authorityChanged);
    // The shared directory is read only when this scope has not settled it;
    // a revisit renders the accepted rows with no list request.
    w.services.entityDirectory.ensure([
      kind,
      if (!widget.computers) WorkspaceEntityKind.computers,
    ], retryFailed: true);
    if (!widget.computers) unawaited(loadDetail());
    subscription = w.client.events.listen((e) {
      if (!scope.current(w)) {
        closeProfile();
        return;
      }
      if (widget.computers || e.payload is! Map) return;
      final p = e.payload as Map;
      if (e.name == 'agent:updated' && (p['agentId'] ?? p['id']) == id) {
        // Only this agent's stored profile changed; the list itself is
        // re-read by the shared directory.
        timer?.cancel();
        timer = Timer(WorkspaceEntityDirectory.reloadDelay, loadDetail);
      }
    });
  }

  @override
  void dispose() {
    scope.revoked = true;
    ++request;
    w.removeListener(authorityChanged);
    w.services.entityDirectory.removeListener(directoryChanged);
    timer?.cancel();
    subscription?.cancel();
    super.dispose();
  }

  /// GET /agents/:id for detail-only fields. Computers have no detail read:
  /// the machine list row is the whole record.
  Future<void> loadDetail() async {
    if (!current || widget.computers || boundedInitial) return;
    final ticket = ++request;
    try {
      final result = await w.query(base);
      if (!current || ticket != request) return;
      if (result is! Map || result['id'] != id) {
        // Web `AgentById`: an id the server does not hold renders the
        // "Agent unavailable" panel (it does not navigate away).
        setState(() => gone = true);
        return;
      }
      detail = Map<String, dynamic>.from(result);
      w.agentTabCache.put(detailCacheKey, detail!);
      setState(() {
        gone = false;
        row = compose();
        error = null;
      });
    } on RaftApiException catch (e) {
      if (!current || ticket != request) return;
      if (e.status == 404 || e.status == 403) {
        // An agent that left the list and cannot be read is gone: close.
        if (_removedRead) {
          closeProfile();
          return;
        }
        setState(() => gone = true);
        return;
      }
      _readFailed(e, 'agent detail');
    } catch (e) {
      if (current && ticket == request) _readFailed(e, 'agent detail');
    }
  }

  bool get _renderable => widget.computers
      ? canRenderWorkspaceComputer(row)
      : canRenderWorkspaceAgent(row, serverId);

  /// A secondary read (GET /agents/:id detail-only fields, the shared list
  /// refresh) failed. Web falls back silently once the profile is on screen,
  /// so the page-level error slot is only for a profile that cannot render
  /// yet (it carries the Retry); mutation failures use `action` instead.
  void _readFailed(Object failure, String where) {
    if (_renderable) return;
    setState(
      () => error = userErrorText(
        failure,
        fallback: raftGenericErrorText,
        where: where,
      ),
    );
  }

  /// After the user's own mutation (or an explicit retry): re-read the shared
  /// list in place and, for agents, the detail fields.
  Future<void> load() async {
    if (!current) return;
    final list = w.services.entityDirectory.refresh(kind, force: true);
    await Future.wait([list, if (!widget.computers) loadDetail()]);
    if (!current) return;
    final failure = w.services.entityDirectory.state(kind).error;
    if (widget.computers &&
        failure == null &&
        w.services.entityDirectory.state(kind).loaded &&
        directoryRow == null) {
      closeProfile();
      return;
    }
    setState(() {
      row = compose();
      if (failure != null && !_renderable) {
        error = userErrorText(
          failure,
          fallback: raftGenericErrorText,
          where: 'fleet detail refresh',
        );
      }
    });
  }

  /// Web AgentDetailHeader onMessage: open (or create) the DM and jump to it.
  Future<void> message() async {
    // The DM with this agent is usually already in the sidebar: go there at
    // once; only a first conversation asks the server to create it.
    final existing = w.dms
        .where((c) => c.json['peerId'] == id && c.json['peerType'] == 'agent')
        .firstOrNull;
    final value = existing != null
        ? {'id': existing.id}
        : await w.client.post('/channels/dm', data: {'agentId': id});
    if (!current || value is! Map || value['id'] is! String) return;
    await _leaveFor(() => w.jumpToMessage(value['id'], null));
  }

  /// Leaves the profile for a conversation: a profile slot closes itself
  /// first (its Back would pop the page just opened), a route page pops.
  Future<void> _leaveFor(Future<void> Function() open) async {
    final leave = widget.onLeaveForMessage;
    if (leave != null) {
      leave();
      await open();
      return;
    }
    await open();
    if (mounted && widget.onClose == null) Navigator.of(context).maybePop();
    widget.onClose?.call();
  }

  /// Chat tab channel row (Web `nav.toChannel`).
  Future<void> openChannel(String channelId) async {
    if (!current) return;
    await _leaveFor(() => w.jumpToMessage(channelId, null));
  }

  /// Reminder chip (Web `handleOpenReminderMsgRef`): the message the reminder
  /// was set from, in its thread, DM or channel. A link outside the app opens
  /// in the browser.
  Future<void> openReminderMessage(String permalink) async {
    if (!current) return;
    final link = parseRaftPermalink(
      permalink,
      hostnames: [ContentLinks.originFor(w.client.origin).host],
    );
    if (link == null) {
      final uri = Uri.tryParse(permalink);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }
    await _leaveFor(() => openRaftPermalink(w, link));
  }

  /// Info > Computer (Web `nav.toMachine`): the profile closes and the
  /// Computer opens in the workspace.
  void openComputer(String machineId) {
    if (!current || !w.can('viewMachines')) return;
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: RaftRoute.computer,
        entityId: machineId,
      ),
    );
    w.closeThread(navigate: false);
    w.notifyListeners();
  }

  /// Info > Creator: their profile replaces this one.
  void openCreator(String type, String creatorId) {
    if (!current) return;
    (widget.onOpenCreator ?? w.openProfile)(
      type == 'human' ? RaftProfileKind.human : RaftProfileKind.agent,
      creatorId,
    );
  }

  /// ResetAgentDialog: one entry point, the mode is chosen in the dialog and
  /// the confirm button runs it (no second confirmation, like Web).
  Future<void> restartReset() async {
    if (!allowed('controlAgentRuntime') || external) return;
    await _fleetDialog<bool>(
      context,
      w,
      () => allowed('controlAgentRuntime'),
      (_) => RaftResetAgentDialog(
        agentName: nonEmptyOr(row['displayName'], row['name']),
        canFullReset: allowed('resetAgentWorkspace'),
        // Web: a plain member may only restart / reset the model.
        memberRuntimeOnly: w.server?.string('role') == 'member',
        onConfirm: resetRuntime,
      ),
    );
  }

  Future<void> action(
    Future<void> Function() operation, {
    String fallback = raftGenericErrorText,
  }) async {
    if (busy || !current) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await operation();
    } catch (e) {
      if (current) {
        setState(
          () => error = userErrorText(
            e,
            fallback: fallback,
            where: 'agent action',
          ),
        );
      }
    } finally {
      if (current) setState(() => busy = false);
    }
  }

  bool _readingAgentForEdit = false;

  Future<Map<String, dynamic>?> _readAgentForEdit() async {
    if (_readingAgentForEdit || !allowed('editAgents')) return null;
    _readingAgentForEdit = true;
    try {
      final result = await RaftClient.runFresh(() => w.query(base));
      if (!allowed('editAgents')) return null;
      if (result is! Map || result['id'] != id || result['deletedAt'] != null) {
        throw const RaftApiException('Agent unavailable');
      }
      return Map<String, dynamic>.from(result);
    } catch (failure) {
      if (mounted && current) {
        showRaftToast(
          context,
          userErrorText(
            failure,
            fallback: raftGenericErrorText,
            where: 'agent editor',
          ),
        );
      }
      return null;
    } finally {
      _readingAgentForEdit = false;
    }
  }

  /// AgentProfileEditDialog: one field per pencil (display name, description,
  /// role); the change is PATCHed to the agent.
  Future<void> editField(String field) async {
    final agent = await _readAgentForEdit();
    if (!mounted || agent == null || !allowed('editAgents')) return;
    // Role options the viewer may assign (`canChangeAgentRole`): owners and
    // admins choose between Admin and Member.
    final role = '${agent['serverRole'] ?? ''}';
    await _fleetDialog<bool>(
      context,
      w,
      () => allowed('editAgents'),
      (_) => RaftAgentProfileEditDialog(
        field: field,
        displayName: '${agent['displayName'] ?? ''}',
        description: '${agent['description'] ?? ''}',
        namePlaceholder: '${agent['name'] ?? ''}',
        role: role.isEmpty ? null : role,
        roleOptions: const [('admin', 'Admin'), ('member', 'Member')],
        onSave: (fields) async {
          require('editAgents');
          await w.command('PATCH', base, data: fields);
          await load();
        },
      ),
      // Web `Dialog`: an outside press runs `requestClose`.
      dismissible: true,
      form: true,
      // The dialog asks about its own dirty draft (requestClose).
      guardUnsaved: false,
    );
  }

  Future<void> edit() async {
    final cap = widget.computers ? 'editMachines' : 'editAgents';
    require(cap);
    await _fleetDialog<void>(
      context,
      w,
      () => allowed(cap),
      form: true,
      (_) => RaftFormDialog(
        title: widget.computers ? 'Edit Computer' : 'Edit Agent',
        fields: [
          RaftFormField(
            widget.computers ? 'name' : 'displayName',
            'Display name',
            initial: nonEmptyOr(row['displayName'], row['name']),
            required: true,
          ),
          RaftFormField(
            'description',
            'Description',
            initial: '${row['description'] ?? ''}',
            multiline: true,
          ),
        ],
        onSubmit: (values) async {
          require(cap);
          await w.command('PATCH', base, data: values);
          await load();
        },
      ),
    );
  }

  Future<void> confirm(
    String title,
    String detail,
    Future<void> Function() operation, {
    required String submit,
    String cancel = 'Cancel',
    bool destructive = false,
  }) async {
    if (!current) return;
    await _fleetDialog<void>(
      context,
      w,
      () => current,
      (_) => RaftFormDialog(
        title: title,
        description: detail,
        fields: [],
        submitLabel: submit,
        cancelLabel: cancel,
        destructive: destructive,
        onSubmit: (_) async {
          if (!current) throw const RaftApiException('Fleet access changed.');
          await operation();
        },
      ),
    );
  }

  /// Web `ConfirmDialog` (raft-ui `Dialog`, `max-w-sm`): title, one plain
  /// message, Cancel and the coloured confirm action.
  Future<void> webConfirm({
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    required String loadingLabel,
    required RaftButtonRecipeVariant variant,
    required Future<void> Function() operation,
  }) async {
    if (!current) return;
    await _fleetDialog<bool>(
      context,
      w,
      () => current,
      (_) => RaftConfirmDialog(
        surfaceKey: const ValueKey('agent-dialog'),
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        loadingLabel: loadingLabel,
        confirmVariant: variant,
        onConfirm: () async {
          if (!current) throw const RaftApiException('Fleet access changed.');
          await operation();
        },
      ),
    );
  }

  /// AgentArchiveDialog: archiving is the former delete. Agents with a
  /// workspace on a Computer choose whether it stays there or is deleted; the
  /// profile stays open as the read-only archived profile.
  Future<void> archive() async {
    if (!current) return;
    final machineId = row['machineId'];
    // The Computer list may still be in flight when the dialog opens: the
    // option copy names the Computer as soon as it lands.
    String computerName() {
      final rows =
          machines ??
          w.services.entityDirectory.rows(WorkspaceEntityKind.computers);
      return '${rows.where((m) => m['id'] == machineId).firstOrNull?['name'] ?? ''}';
    }

    var archived = false;
    await _fleetDialog<bool>(
      context,
      w,
      () => allowed('deleteAgents'),
      (_) => ListenableBuilder(
        listenable: w.services.entityDirectory,
        builder: (_, _) => RaftAgentArchiveDialog(
          agentName: nonEmptyOr(row['displayName'], row['name']),
          computer: computerName(),
          hasComputerWorkspace: machineId is String && !external,
          onConfirm: (deleteWorkspace) async {
            require('deleteAgents');
            await archiveAgent(
              w,
              id,
              deleteWorkspace
                  ? AgentArchiveWorkspaceChoice.delete
                  : AgentArchiveWorkspaceChoice.keep,
            );
            archived = true;
          },
        ),
      ),
    );
    if (archived) await load();
  }

  /// Computers only: agents are archived ([archive]).
  Future<void> remove() async {
    if (!widget.computers) {
      await archive();
      return;
    }
    var removed = false;
    await confirm(
      'Delete computer',
      'Disconnect this computer from the server. Its agents can no longer use this connection.',
      () async {
        require('removeMachines');
        await w.command('DELETE', base);
        removed = true;
      },
      submit: 'Delete computer',
      cancel: 'Keep Computer',
      destructive: true,
    );
    if (removed) closeProfile();
  }

  Future<void> resetRuntime(String mode) async {
    final capability = mode == 'full'
        ? 'resetAgentWorkspace'
        : 'controlAgentRuntime';
    if (!allowed(capability) || external) {
      throw const RaftApiException('This action is not available.');
    }
    require(capability);
    // Web ResetAgentDialog: `data.error || agent.reset.failed`.
    await withWebError(
      'Failed to reset agent',
      () => w.command('POST', '$base/reset', data: {'mode': mode}),
      where: 'agent reset',
    );
    await load();
  }

  Future<void> runtimeCommand(String command) async {
    require(widget.computers ? 'controlComputers' : 'controlAgentRuntime');
    // The confirmation opens from the row on screen (the shared directory
    // keeps it current); the fresh read happens when the user confirms.
    String? upgradeTarget() {
      final policy = row['computerBroadcastPolicy'];
      final target = policy is Map ? policy['targetVersion'] : null;
      return target is String && row['computerUpgradeAvailable'] == true
          ? target
          : null;
    }

    final upgrading = widget.computers && command == 'upgrade';
    if (upgrading && upgradeTarget() == null) {
      throw const RaftApiException(
        'An upgrade is no longer available. Refresh this computer.',
      );
    }
    final target = upgradeTarget();
    if (!mounted) return;
    if (!widget.computers && command == 'start') {
      try {
        await w.command('POST', '$base/start', data: {});
      } on RaftApiException catch (e) {
        // Web `noteMachineOfflineRefusal`: the Computer is offline, so the
        // profile's offline card takes Start's place; no error strip.
        final machineId = row['machineId'];
        if (e.details['code'] == 'machine_offline' && machineId is String) {
          w.services.entityDirectory.markComputerOfflineFromRefusal(machineId);
          return;
        }
        rethrow;
      }
      if (current) await load();
      return;
    }
    if (!widget.computers && command == 'stop') {
      // AgentDetailPanel `ConfirmDialog` "Stop agent" (confirm colour orange).
      await webConfirm(
        title: raftText(context, 'Stop agent'),
        message: raftFormat(
          context,
          'Stop "{name}"? The agent will stop processing messages.',
          {'name': nonEmptyOr(row['displayName'], row['name'])},
        ),
        confirmLabel: raftText(context, 'Stop agent'),
        cancelLabel: raftText(context, 'Keep Working'),
        loadingLabel: raftText(context, 'Stopping…'),
        variant: RaftButtonRecipeVariant.warning,
        operation: () async {
          require('controlAgentRuntime');
          require('stopAgents');
          await withWebError(
            'Failed to stop agent',
            () => w.command('POST', '$base/stop', data: {}),
            where: 'agent stop',
          );
          await load();
        },
      );
      return;
    }
    final commandLabel =
        '${command[0].toUpperCase()}${command.substring(1)} ${widget.computers ? 'Computer' : 'Agent'}';
    await confirm(
      commandLabel,
      upgrading
          ? 'Upgrade this computer to $target. Active agent sessions may be interrupted.'
          : 'This action affects the selected runtime.',
      () async {
        require(widget.computers ? 'controlComputers' : 'controlAgentRuntime');
        // Action time: re-read, then act only on what is still true.
        await load();
        if (!current) return;
        final fresh = upgrading ? upgradeTarget() : null;
        if (upgrading && fresh == null) {
          throw const RaftApiException(
            'An upgrade is no longer available. Refresh this computer.',
          );
        }
        final result = await w.command(
          'POST',
          widget.computers ? '$base/computer/$command' : '$base/$command',
          data: upgrading ? {'targetVersion': fresh} : {},
        );
        await load();
        if (mounted && current) {
          showRaftToast(
            context,
            result is Map && result['appliesOnReconnect'] == true
                ? 'Requested. Applies when the computer reconnects.'
                : 'Request accepted. Check runtime status for completion.',
            tone: RaftToastRecipeTone.success,
          );
        }
      },
      submit: commandLabel,
    );
  }

  /// The "Edit runtime config" modal, then the confirmation it asks for
  /// (Web `requestConfirm` closes the modal before the ConfirmDialog opens).
  Future<void> editRuntime() async {
    final agent = await _readAgentForEdit();
    if (!mounted || agent == null || !allowed('editAgents')) return;
    final machineId = agent['machineId'];
    final confirm = await showAgentRuntimeEditor(
      context,
      controller: w,
      agent: agent,
      machine: machineId is String
          ? machines?.where((m) => m['id'] == machineId).firstOrNull
          : null,
      authorized: () => allowed('editAgents'),
      onSaved: load,
    );
    if (confirm == null || !mounted) return;
    await webConfirm(
      title: confirm.title,
      message: confirm.message,
      confirmLabel: confirm.confirmLabel,
      cancelLabel: confirm.cancelLabel,
      loadingLabel: confirm.loadingLabel,
      variant: confirm.variant,
      operation: () async {
        require('editAgents');
        await confirm.operation();
        await load();
      },
    );
  }

  /// Web `ReportIssueDialog` (`canManageAgent && showReportDialog`).
  Future<void> reportIssue() async {
    final captured = scope;
    bool valid() =>
        current &&
        identical(scope, captured) &&
        row['deletedAt'] == null &&
        allowed('editAgents');
    if (!valid()) return;
    final machineId = row['machineId'];
    await showReportIssueDialog(
      context,
      controller: w,
      agent: row,
      machine: machineId is String
          ? machines?.where((m) => m['id'] == machineId).firstOrNull
          : null,
      activityLog: agentCachedActivityEntries(w, id),
      authorized: valid,
      exportUrl: widget.feedbackExportUrl,
    );
  }

  Future<void> editAvatar() async {
    final captured = scope;
    bool valid() =>
        current &&
        identical(scope, captured) &&
        row['deletedAt'] == null &&
        allowed('editAgents');
    if (!valid() || busy) return;
    final agent = await _readAgentForEdit();
    if (!mounted || agent == null || !valid()) return;
    // Web NarrowDialogContent `narrow="sheet"` for the avatar field: a bottom
    // sheet on a narrow window, the centred card otherwise. The dialog guards
    // its own staged change, so the route does not.
    final route = raftFormRoute<void>(
      context,
      guardUnsaved: false,
      builder: (_) => AgentAvatarDialog(
        controller: w,
        agent: agent,
        authorized: valid,
        onSaved: (next) {
          if (!valid()) return;
          setState(() => row = next);
          unawaited(
            w.services.entityDirectory.refresh(
              WorkspaceEntityKind.agents,
              force: true,
            ),
          );
        },
      ),
    );
    void changed() {
      if (!valid() && route.isActive) route.navigator?.removeRoute(route);
    }

    w.addListener(changed);
    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      w.removeListener(changed);
    }
  }

  Widget agentPanel(BuildContext context) {
    final access = agentProfileAccess(
      agent: row,
      currentServerId: serverId,
      currentUserId: w.client.user?.id,
      editAgents: allowed('editAgents'),
      controlAgentRuntime: allowed('controlAgentRuntime'),
      stopAgents: allowed('stopAgents'),
      external: external,
    );
    final managed = access.canManage && !busy;
    return AgentDetailPanel(
      controller: w,
      agent: row,
      machines: machines,
      initialTab: widget.initialTab,
      onTabChanged: widget.onAgentTabChanged,
      clock: widget.clock,
      initialTrajectoryLog: widget.initialTrajectoryLog,
      busy: busy,
      error: error,
      onDismissError: () => setState(() => error = null),
      canManage: access.canManage,
      canViewPrivate: access.canViewPrivate,
      canControlRuntime: access.canControlRuntime,
      canStopAgent: access.canStopAgent,
      actions: AgentDetailActions(
        onEditAvatar: managed ? editAvatar : null,
        onBack: widget.onClose ?? () => Navigator.of(context).maybePop(),
        onClose: widget.closeAction ? widget.onClose : null,
        backAlways: widget.backAlways,
        onEditName: managed ? () => editField('displayName') : null,
        onEditDescription: managed ? () => editField('description') : null,
        onEditRole: managed ? () => editField('role') : null,
        onEditRuntime: managed && !external && row['machineId'] is String
            ? editRuntime
            : null,
        onStartStop: () {
          // Web `agentRuntimeControls`: Stop also for an agent waiting on its
          // offline Computer; Start otherwise.
          final starting = !agentRuntimeControls(
            canControl: true,
            canStop: true,
            isOnline: agentRowAmbientDisplay(row).activity != 'offline',
            computerOffline: isAgentComputerOffline(row, machines),
            stoppedByPerson: row['status'] == 'stopped',
          ).stop;
          unawaited(
            action(
              () => runtimeCommand(starting ? 'start' : 'stop'),
              // Web handleStop: `agent.detail.stopAgentFailed`; a refused
              // Start without words: `agent.detail.startAgentFailed`.
              fallback: starting
                  ? "Couldn't start the agent. Try again."
                  : 'Failed to stop agent',
            ),
          );
        },
        onRestartReset: () => action(restartReset),
        onStopHostedTurn: access.canStopHostedTurn && !busy
            ? () => unawaited(stopAgentTurnWithFeedback(context, w, id))
            : null,
        onDelete: access.canManage && allowed('deleteAgents') ? remove : null,
        canArchive: !access.boundedPublic && allowed('deleteAgents'),
        onOpenChannel: (id) => unawaited(openChannel(id)),
        onOpenMessage: (link) => unawaited(openReminderMessage(link)),
        leaveFor: _leaveFor,
        onOpenComputer: openComputer,
        onOpenCreator: openCreator,
        onMessage: !access.boundedPublic && row['deletedAt'] == null
            ? () => action(message)
            : null,
        canMigrate:
            access.canManage &&
            allowed('migrateAgents') &&
            (row['machineId'] is String || agentPlacesWithoutSource(row)),
        canShowCloudArrival:
            access.canManage &&
            allowed('migrateAgents') &&
            external &&
            row['hostedRuntime'] is Map,
        onReportIssue:
            access.canManage &&
                reportIssueEnabled(
                  widget.feedbackExportUrl ?? reportIssueBuildUrl,
                ) &&
                row['deletedAt'] == null
            ? reportIssue
            : null,
      ),
    );
  }

  /// Web `AgentById`: the id is not an agent this server holds (deleted,
  /// terminated or no access) once its list has loaded.
  bool gone = false;
  bool get _unavailable =>
      !widget.computers &&
      (gone ||
          row['deletedAt'] != null ||
          (!boundedInitial &&
              w.services.entityDirectory.state(kind).loaded &&
              directoryRow == null));

  /// Web ProfilePanel `computerNotFound`: the id is no computer this server
  /// holds once its list has loaded (a stale link, a computer deleted
  /// elsewhere).
  bool get _computerGone =>
      widget.computers &&
      !_renderable &&
      w.services.entityDirectory.state(kind).loaded &&
      directoryRow == null;

  @override
  Widget build(BuildContext context) => !current
      ? const SizedBox.shrink()
      : _computerGone
      ? RaftComputerNotFoundPanel(
          onBack: widget.onClose ?? () => Navigator.of(context).maybePop(),
          onClose:
              MediaQuery.sizeOf(context).width >=
                  RaftLayoutMetrics.desktopBreakpoint
              ? widget.onClose
              : null,
        )
      : !_renderable && _unavailable
      ? RaftAgentUnavailablePanel(
          onBack: widget.onClose ?? () => Navigator.of(context).maybePop(),
          onClose: widget.onClose,
        )
      : !_renderable
      ? SourceProfileLoadingPanel(
          onBack: widget.onClose ?? () => Navigator.of(context).maybePop(),
          error: error,
          onRetry: load,
        )
      : !widget.computers
      ? agentPanel(context)
      // Web MachineDetailPanel (computer_detail_view.dart); the desktop
      // detail column has no close action, like the Web route.
      : ComputerDetailPanel(
          controller: w,
          machine: row,
          // A directory removal and the DELETE completion can both close the
          // detail. They must share the same once-only lifecycle owner.
          onClose: closeProfile,
          onOpenAgent: widget.onOpenAgent,
          onCreateAgent: () async {
            if (!allowed('createAgents')) return;
            await showManagedAgentForm(context, w, suggestedComputer: id);
          },
        );
}

class _PendingFile {
  const _PendingFile();
}

const _pendingFile = _PendingFile();

class _FileReadFailed {
  const _FileReadFailed(this.message);
  final String message;
}

class FleetInspection extends StatefulWidget {
  const FleetInspection({
    super.key,
    required this.controller,
    required this.base,
    required this.kind,
    required this.computers,
  });
  final WorkspaceController controller;
  final String base, kind;
  final bool computers;
  @override
  State<FleetInspection> createState() => _FleetInspectionState();
}

class _FleetInspectionState extends State<FleetInspection> {
  WorkspaceController get w => widget.controller;
  late final _FleetScope scope;
  bool get current => mounted && scope.current(w);
  int request = 0, fileRequest = 0;
  Route<dynamic>? inspectionRoute;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    inspectionRoute ??= ModalRoute.of(context);
  }

  void authorityChanged() {
    if (!mounted || scope.current(w)) return;
    scope.revoked = true;
    ++request;
    ++fileRequest;
    setState(() {
      rows = [];
      shownDir = null;
      error = null;
    });
    final route = inspectionRoute;
    if (route?.isActive == true && !route!.isFirst) {
      final navigator = route.navigator;
      navigator?.popUntil((r) => identical(r, route) || r.isFirst);
      if (route.isActive) navigator?.removeRoute(route);
    }
  }

  @override
  void dispose() {
    scope.revoked = true;
    ++request;
    ++fileRequest;
    w.removeListener(authorityChanged);
    super.dispose();
  }

  List<Map<String, dynamic>> rows = [];
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when an action starts, a detail read succeeds, the user dismisses it, or the profile closes for an authority change.
  String? error;
  bool loading = true;
  String dir = '';

  /// The folder [rows] were accepted for; null before the first result.
  String? shownDir;
  String get snapshotKey => 'fleet:${widget.base}/${widget.kind}';
  @override
  void initState() {
    super.initState();
    scope = _FleetScope(w);
    w.addListener(authorityChanged);
    // Revisit: the accepted listing renders at once and revalidates quietly.
    final snapshot = readPageSnapshot(w, snapshotKey);
    if (snapshot != null) {
      rows = snapshot['rows'] as List<Map<String, dynamic>>;
      dir = shownDir = snapshot['dir'] as String;
      loading = false;
    }
    load();
  }

  Future<void> load() async {
    if (!current) return;
    final ticket = ++request, identity = pageIdentity(w), target = dir;
    ++fileRequest;
    // Only a folder without accepted rows shows the loading state.
    if (shownDir != target) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final result = await widget.controller.query(
        '${widget.base}/${widget.kind}',
        query: widget.kind == 'workspace-files' ? {'dirPath': target} : null,
      );
      if (!current || ticket != request) return;
      final next = <Map<String, dynamic>>[
        for (final r in (result is List ? result : result['files']) as List)
          Map<String, dynamic>.from(r),
      ];
      setState(() {
        rows = shownDir == target
            ? stableValue(rows, next) as List<Map<String, dynamic>>
            : next;
        shownDir = target;
        error = null;
      });
      writePageSnapshot(w, snapshotKey, identity, {
        'rows': rows,
        'dir': target,
      });
    } catch (e) {
      if (current && ticket == request) {
        setState(
          () => error = userErrorText(
            e,
            fallback: switch (widget.kind) {
              'workspace-files' => 'Failed to load files',
              'skills' => 'Failed to load skills',
              _ => raftGenericErrorText,
            },
            where: 'fleet inspection',
          ),
        );
      }
    } finally {
      if (current && ticket == request) setState(() => loading = false);
    }
  }

  Future<void> openFile(Map<String, dynamic> row) async {
    if (!current) return;
    final ticket = ++fileRequest;
    final path = '${row['path'] ?? row['name']}';
    if (row['type'] == 'directory' || row['isDirectory'] == true) {
      dir = path;
      await load();
      return;
    }
    // The dialog opens at once with the file name; the content (never held
    // locally) fills in when the read lands.
    final content = ValueNotifier<Object?>(_pendingFile);
    unawaited(
      widget.controller
          .query('${widget.base}/workspace-files/read', query: {'path': path})
          .then<void>(
            (data) {
              if (current && ticket == fileRequest) content.value = data;
            },
            onError: (Object e) {
              if (current && ticket == fileRequest) {
                content.value = _FileReadFailed(
                  userErrorText(
                    e,
                    fallback: 'Failed to load file',
                    where: 'workspace file read',
                  ),
                );
              }
            },
          ),
    );
    await _fleetDialog<void>(
      context,
      w,
      () => current && ticket == fileRequest,
      (dialog) => RaftAlertDialog(
        title: Text('${row['name']}'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _fileDialogWidth),
          child: SingleChildScrollView(
            child: ValueListenableBuilder<Object?>(
              valueListenable: content,
              builder: (_, data, _) => RaftSelectionArea(
                child: Text(switch (data) {
                  _PendingFile() => raftText(context, 'Loading file…'),
                  _FileReadFailed(:final message) => raftText(context, message),
                  Map() when data['binary'] == true =>
                    'Binary file · ${data['mimeType'] ?? ''} · ${data['size']} bytes',
                  Map() => '${data['content'] ?? ''}',
                  _ => '',
                }),
              ),
            ),
          ),
        ),
        actions: [
          RaftButton.text(
            onPressed: () => _closeFleetDialog(dialog),
            child: Text(raftText(context, 'Close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (widget.kind) {
      'activity-log' => 'Activity log',
      'channels' => 'Agent channels',
      'agent-dms' => 'Agent conversations',
      'workspace-files' => 'Workspace files',
      'skills' => 'Skills',
      _ => 'Workspaces',
    };
    final navigator = Navigator.of(context);
    return RaftSystemBarSurface(
      statusBarFallback: RaftTokens.of(context).sidebar,
      child: SafeArea(
        bottom: false,
        child: RaftSettingsPanelFrame(
          attached: false,
          header: RaftPanelHeaderBar(
            title: raftText(context, title),
            bottomRule: true,
            onBack: navigator.canPop() ? () => navigator.maybePop() : null,
            actions: [
              RaftTooltip(
                message: raftText(context, 'Refresh'),
                child: RaftButton.iconAction(
                  onPressed: load,
                  icon: const RaftIcon(RaftGlyph.refreshCw, size: 12),
                ),
              ),
            ],
          ),
          child: loading
              ? const Center(child: RaftSpinner())
              : error != null && shownDir != dir
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(RaftSpace.x6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RaftLoadError(error!, onRetry: load, expand: false),
                      ],
                    ),
                  ),
                )
              : rows.isEmpty && error == null
              ? RaftEmptyState(
                  title: 'No entries',
                  detail: 'There are no entries to show.',
                )
              : ListView(
                  children: [
                    // A failed revalidation keeps the accepted rows.
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.all(RaftSpace.x4),
                        child: RaftErrorBanner(error!),
                      ),
                    if (dir.isNotEmpty)
                      RaftListRow(
                        onPressed: () {
                          dir = '';
                          load();
                        },
                        children: [
                          const RaftListRowIcon(RaftGlyph.arrowUp),
                          RaftListRowBody(
                            children: [RaftListRowTitle('Root folder')],
                          ),
                        ],
                      ),
                    for (final row in rows)
                      RaftListRow(
                        interactive: widget.kind == 'workspace-files',
                        onPressed: widget.kind == 'workspace-files'
                            ? () => openFile(row)
                            : null,
                        children: [
                          if (widget.kind == 'workspace-files')
                            RaftListRowIcon(
                              row['type'] == 'directory' ||
                                      row['isDirectory'] == true
                                  ? RaftGlyph.folderClosed
                                  : RaftGlyph.fileText,
                            ),
                          RaftListRowBody(
                            children: [
                              RaftListRowTitle(
                                '${row['name'] ?? row['agentName'] ?? row['directoryName'] ?? row['activity'] ?? row['eventType'] ?? 'Entry'}',
                              ),
                              RaftListRowDescription(
                                '${row['detail'] ?? row['message'] ?? row['description'] ?? row['createdAt'] ?? row['status'] ?? ''}',
                                wrap: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// What a Members row of a managed agent can do without opening its profile
/// (Web Sidebar `member-agent` context menu).
enum MemberAgentCommand { start, stop, restartReset }

/// Whether the Members row menu offers Start, Stop and Restart / Reset for
/// [agent]: an external agent has no managed runtime, and the viewer needs
/// `controlAgentRuntime` (Sidebar.tsx `capabilities.controlAgentRuntime &&
/// !isExternalAgent`).
bool memberAgentRuntimeControllable(
  WorkspaceController w,
  Map<String, dynamic> agent,
) =>
    agent['external'] != true &&
    agent['runtime'] != 'external' &&
    (agent['creatorType'] == 'user' &&
            agent['creatorId'] == w.client.user?.id ||
        w.can('controlAgentRuntime'));

/// Web Sidebar `toggleContextAgentRuntime` / `resetContextAgent`: Start posts
/// at once, Stop asks for a confirmation, Restart / Reset opens the reset
/// dialog. Each runs under the account and workspace it was opened in.
Future<void> runMemberAgentCommand(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> agent,
  MemberAgentCommand command,
) async {
  final id = agent['id'];
  if (id is! String || !context.mounted) return;
  final captured = _FleetScope(w);
  final owned =
      agent['creatorType'] == 'user' && agent['creatorId'] == w.client.user?.id;
  bool allowed(String capability) =>
      context.mounted &&
      captured.current(w) &&
      (owned || w.can(capability)) &&
      agent['external'] != true &&
      agent['runtime'] != 'external';
  if (!allowed('controlAgentRuntime')) return;
  final name = nonEmptyOr(agent['displayName'], agent['name']);
  final base = '/agents/$id';
  void refresh() => unawaited(
    w.services.entityDirectory.refresh(WorkspaceEntityKind.agents, force: true),
  );
  switch (command) {
    case MemberAgentCommand.start:
      try {
        await w.command('POST', '$base/start', data: {});
      } catch (_) {
        // Web `void startAgent(id)`: a failed start shows nothing.
      }
      if (captured.current(w)) refresh();
    case MemberAgentCommand.stop:
      await _fleetDialog<bool>(
        context,
        w,
        () => allowed('controlAgentRuntime'),
        (_) => RaftConfirmDialog(
          surfaceKey: const ValueKey('agent-dialog'),
          title: raftText(context, 'Stop agent'),
          message: raftFormat(
            context,
            'Are you sure you want to stop "{name}"? The agent will stop processing messages.',
            {'name': name},
          ),
          confirmLabel: raftText(context, 'Stop agent'),
          loadingLabel: raftText(context, 'Stopping…'),
          confirmVariant: RaftButtonRecipeVariant.warning,
          onConfirm: () async {
            if (!allowed('controlAgentRuntime')) {
              throw const RaftApiException('Fleet access changed.');
            }
            await withWebError(
              'Failed to stop agent',
              () => w.command('POST', '$base/stop', data: {}),
              where: 'agent stop',
            );
            if (captured.current(w)) refresh();
          },
        ),
      );
    case MemberAgentCommand.restartReset:
      await _fleetDialog<bool>(
        context,
        w,
        () => allowed('controlAgentRuntime'),
        (_) => RaftResetAgentDialog(
          agentName: name,
          canFullReset: allowed('resetAgentWorkspace'),
          // Web: a plain member may only restart / reset the model.
          memberRuntimeOnly: w.server?.string('role') == 'member',
          onConfirm: (mode) async {
            final capability = mode == 'full'
                ? 'resetAgentWorkspace'
                : 'controlAgentRuntime';
            if (!allowed(capability)) {
              throw const RaftApiException('This action is not available.');
            }
            await withWebError(
              'Failed to reset agent',
              () => w.command('POST', '$base/reset', data: {'mode': mode}),
              where: 'agent reset',
            );
            if (captured.current(w)) refresh();
          },
        ),
      );
  }
}
