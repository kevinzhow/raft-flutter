import 'page_layout.dart';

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
import '../data/resource_snapshot_cache.dart' show stableValue;
import '../data/user_error.dart';
import '../data/web_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import '../platform/content_links.dart';
import '../platform/system_bars.dart';
import 'add_computer_dialog.dart';
import 'agent_archive_requests.dart';
import 'agent_avatar_dialog.dart';
import 'agent_detail_view.dart';
import 'agent_hosted_actions.dart';
import 'agent_metadata_projection.dart';
import 'agent_profile_rules.dart';
import 'agent_runtime_editor.dart';
import 'agent_scopes_view.dart';
import 'computer_detail_view.dart';
import 'computers_rack/computers_rack_view.dart';
import 'create_external_agent_dialog.dart';
import 'managed_agent_launcher.dart';
import 'management_support.dart'
    show pageIdentity, readPageSnapshot, writePageSnapshot;
import 'quoted_message_preview.dart' show openRaftPermalink;
import 'report_issue.dart';
import 'second_factor_step_up.dart';

export 'agent_detail_view.dart' show AgentDetailTab;

bool _isExternalAgent(Map<String, dynamic> row) =>
    row['external'] == true || row['runtime'] == 'external';

bool _isOwnedAgent(WorkspaceController w, Map<String, dynamic> row) =>
    row['creatorType'] == 'user' && row['creatorId'] == w.client.user?.id;

String _rowName(Map<String, dynamic> row) =>
    nonEmptyOr(row['displayName'], row['name']);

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
  final navigator = Navigator.of(context, rootNavigator: true);
  final Route<T> route = form
      ? raftFormRoute<T>(context, builder: builder, guardUnsaved: guardUnsaved)
      : RaftDialogRoute<T>(
          builder: builder,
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
    return await navigator.push(route);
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

Future<void> _showResetAgentDialog(
  BuildContext context,
  WorkspaceController w, {
  required bool Function() authorized,
  required String agentName,
  required bool canFullReset,
  required Future<void> Function(String mode) onConfirm,
}) => _fleetDialog<bool>(
  context,
  w,
  authorized,
  (_) => RaftResetAgentDialog(
    agentName: agentName,
    canFullReset: canFullReset,
    memberRuntimeOnly: w.server?.string('role') == 'member',
    onConfirm: onConfirm,
  ),
);

Future<void> _postStopAgent(WorkspaceController w, String base) => withWebError(
  'Failed to stop agent',
  () => w.command('POST', '$base/stop', data: {}),
  where: 'agent stop',
);

Future<void> _postResetAgent(
  WorkspaceController w,
  String base,
  String mode,
  bool Function(String capability) can,
) async {
  final capability = mode == 'full'
      ? 'resetAgentWorkspace'
      : 'controlAgentRuntime';
  if (!can(capability)) {
    throw const RaftApiException('This action is not available.');
  }
  await withWebError(
    'Failed to reset agent',
    () => w.command('POST', '$base/reset', data: {'mode': mode}),
    where: 'agent reset',
  );
}

Future<void> showCredential(
  BuildContext context,
  String value, {
  String? detail,
  WorkspaceController? controller,
  bool Function()? authorized,
}) async {
  bool valid() => context.mounted && (authorized?.call() ?? true);
  if (!valid()) return;
  Widget builder(BuildContext dialog) => RaftAlertDialog(
    title: Text(raftText(context, 'Save this credential')),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail ?? 'This credential is shown once. Store it securely before closing.',
            ),
            const SizedBox(height: 16),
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
  final bool computers, attentionOnly;
  final ValueChanged<Map<String, dynamic>>? onOpenDetail;

  @override
  State<FleetView> createState() => _FleetViewState();
}

class _FleetViewState extends State<FleetView> {
  WorkspaceController get w => widget.controller;
  WorkspaceEntityDirectory get dir => w.services.entityDirectory;
  late _FleetScope scope;
  WorkspaceController? _listened;
  WorkspaceEntityDirectory? _directory;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared on scope change and controller change; only set by a defensive catch around showManagedAgentForm, which does not throw.
  String? actionError;

  bool current(_FleetScope captured) => mounted && captured.current(w);
  bool get _hasSession => w.server != null && w.client.user != null;
  WorkspaceEntityKind get kind => widget.computers
      ? WorkspaceEntityKind.computers
      : WorkspaceEntityKind.agents;
  String tr(String s) => raftText(context, s);

  List<Map<String, dynamic>> get rows => [
    if (_hasSession)
      for (final row in dir.rows(kind))
        if (!widget.attentionOnly ||
            widget.computers &&
                row['isComputer'] == true &&
                (row['computerUpgradeAvailable'] == true ||
                    row['status'] == 'offline'))
          row,
  ];

  void _resetScope({bool notify = false}) {
    scope.revoked = true;
    scope = _FleetScope(w);
    if (_hasSession) dir.ensure([kind]);
    if (notify) {
      setState(() => actionError = null);
    } else {
      actionError = null;
    }
  }

  void authorityChanged() {
    if (mounted && !scope.current(w)) _resetScope(notify: true);
  }

  void directoryChanged() {
    if (mounted) setState(() {});
  }

  void bind() {
    _listened?.removeListener(authorityChanged);
    _directory?.removeListener(directoryChanged);
    _listened = w..addListener(authorityChanged);
    _directory = dir..addListener(directoryChanged);
  }

  @override
  void initState() {
    super.initState();
    scope = _FleetScope(w);
    bind();
    if (_hasSession) dir.ensure([kind], retryFailed: true);
  }

  @override
  void didUpdateWidget(FleetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, w)) {
      bind();
      _resetScope();
    }
  }

  @override
  void dispose() {
    scope.revoked = true;
    _listened?.removeListener(authorityChanged);
    _directory?.removeListener(directoryChanged);
    super.dispose();
  }

  Future<void> load() async {
    if (!current(scope) || !_hasSession) return;
    await dir.refresh(kind, force: true);
  }

  Future<void> create() {
    final captured = scope;
    return widget.computers
        ? showFleetRegistration(
            context,
            w,
            onCreated: load,
            authorized: () => current(captured),
          )
        : showCreateExternalAgentDialog(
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
    final state = dir.state(kind);
    final loading = !dir.settled(kind);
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
    final narrow =
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint;
    if (widget.computers && narrow) {
      if (!widget.attentionOnly) {
        return ComputersRackView(
          key: const PageStorageKey('fleet-computers'),
          controller: w,
          phone: true,
          onOpenComputer: openComputer,
        );
      }
      final captured = scope;
      return RaftMobileComputerList(
        key: const PageStorageKey('fleet-computers'),
        loading: loading,
        error: error == null || rows.isNotEmpty
            ? null
            : tr('Directory could not be loaded.'),
        errorTitle: tr("Couldn't load computers"),
        errorDetail: tr('Check your connection and try again.'),
        refreshError: error != null && rows.isNotEmpty
            ? tr("Couldn't refresh computers. Showing saved results.")
            : null,
        emptyTitle: tr('No computers need attention'),
        emptyDetail: tr('All computers are up to date and online.'),
        addLabel: tr('Add computer'),
        retryLabel: tr('Retry'),
        onRetry: load,
        onAdd: state.loaded && w.can('registerMachines')
            ? () {
                if (current(captured)) {
                  showAddComputerDialog(context, w, onOpenComputer: openAdded);
                }
              }
            : null,
        rows: [
          for (final row in rows)
            Builder(
              builder: (_) {
                final available = computerAvailableVersion(
                  row,
                  dir.latestComputerVersion,
                );
                final status = computerRowStatus(
                  row,
                  available,
                  dir.upgradeReconnect(row),
                );
                return RaftComputerRow(
                  key: ValueKey('fleet-${row['id']}'),
                  mobile: true,
                  name: '${row['name'] ?? ''}',
                  description: '${row['description'] ?? ''}',
                  runLabel: tr(status.label),
                  offline: status.offline,
                  availableVersion: available,
                  diskLow: computerDiskLow(row) != null,
                  dot: status.dot,
                  onTap: () => openComputer(row),
                );
              },
            ),
        ],
      );
    }
    return KeyedSubtree(
      key: PageStorageKey('fleet-${widget.computers ? 'computers' : 'agents'}'),
      child: fleetList(context, rows, loading, error),
    );
  }

  void openAdded(String id) => openComputer(dir.computer(id) ?? {'id': id});

  void openComputer(Map<String, dynamic> row) {
    if (!current(scope)) return;
    if (widget.onOpenDetail case final onOpen?) {
      onOpen(Map.of(row));
      return;
    }
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        // ds-allow: Standalone native route supplies the Material host and system insets; workspace routes already own them.
        builder: (context) => Scaffold(
          body: RaftSystemBarSurface(
            statusBarFallback: RaftTokens.of(context).panel,
            child: SafeArea(
              bottom: false,
              child: FleetDetail(controller: w, computers: true, initial: row),
            ),
          ),
        ),
      ),
    );
  }

  Widget fleetList(
    BuildContext context,
    List<Map<String, dynamic>> rows,
    bool loading,
    String? error,
  ) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                tr(widget.computers ? 'Computers' : 'Agents'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            RaftTooltip(
              message: tr('Refresh'),
              child: RaftButton.iconAction(
                onPressed: load,
                icon: const Icon(Icons.refresh),
              ),
            ),
            if (w.can(widget.computers ? 'registerMachines' : 'createAgents'))
              RaftButton(
                label: tr(
                  widget.computers ? 'Register Computer' : 'Create Agent',
                ),
                onPressed: create,
              ),
          ],
        ),
      ),
      if (!widget.computers && w.can('createAgents'))
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: RaftButton.text(
              onPressed: managed,
              icon: const RaftIcon(RaftGlyph.bot, size: 14),
              label: Text(tr('Create Managed Agent')),
            ),
          ),
        ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.all(16),
          child: RaftErrorBanner(error),
        ),
      Expanded(
        child: loading && rows.isEmpty
            ? const Center(child: RaftSpinner())
            : rows.isEmpty
            ? RaftEmptyState(
                title: tr(widget.computers ? 'No computers' : 'No agents'),
                detail: 'Add one to this server.',
              )
            : ListView.builder(
                key: const Key('fleet-directory'),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final captured = scope;
                  final row = rows[index], name = _rowName(row);
                  return RaftListRow(
                    key: ValueKey('fleet-${row['id']}'),
                    onPressed: () async {
                      if (!current(captured)) return;
                      if (widget.onOpenDetail case final onOpen?) {
                        onOpen(Map.of(row));
                        return;
                      }
                      await Navigator.of(context, rootNavigator: true).push(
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
                                : '${row['external'] == true ? 'External' : row['runtime'] ?? ''} · ${tr(agentDisplayText(agentRowAmbientDisplay(row)))}',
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
  });
  final List<Map<String, dynamic>> initialTrajectoryLog;
  final String? feedbackExportUrl;
  final ValueChanged<String>? onOpenAgent;
  final void Function(RaftProfileKind kind, String id)? onOpenCreator;
  final WorkspaceController controller;
  final bool computers, closeAction, backAlways;
  final Map<String, dynamic> initial;
  final VoidCallback? onClose, onLeaveForMessage;
  final AgentDetailTab initialTab;
  final DateTime Function()? clock;

  @override
  State<FleetDetail> createState() => _FleetDetailState();
}

class _FleetDetailState extends State<FleetDetail> {
  WorkspaceController get w => widget.controller;
  WorkspaceEntityDirectory get dir => w.services.entityDirectory;
  late Map<String, dynamic> row = Map.of(widget.initial);
  late final String serverId = w.server!.id;
  late final _FleetScope scope = _FleetScope(w);
  late final String id = widget.initial['id'] as String;
  int request = 0;
  bool _removedRead = false, busy = false, closingForAuthority = false;
  bool listed = false, gone = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when an action starts, a detail read succeeds, the user dismisses it, or the profile closes for an authority change.
  String? error;
  StreamSubscription<RaftEvent>? subscription;
  Timer? timer;
  Route<dynamic>? profileRoute;
  List<Map<String, dynamic>>? machines;
  Map<String, dynamic>? detail;

  bool get current => mounted && !closingForAuthority && scope.current(w);
  String get base =>
      widget.computers ? '/servers/$serverId/machines/$id' : '/agents/$id';
  bool get external => _isExternalAgent(row);
  bool get owned => widget.computers
      ? row['userId'] == w.client.user?.id
      : _isOwnedAgent(w, row);
  bool allowed(String cap) => current && (owned || w.can(cap));
  void require(String cap) {
    if (!allowed(cap)) throw const RaftApiException('Fleet access changed.');
  }

  WorkspaceEntityKind get kind => widget.computers
      ? WorkspaceEntityKind.computers
      : WorkspaceEntityKind.agents;
  String get detailCacheKey => 'agent-detail/$id';
  Map<String, dynamic>? get directoryRow =>
      widget.computers ? dir.computer(id) : dir.agent(id);
  VoidCallback get _onBack =>
      widget.onClose ?? () => Navigator.of(context).maybePop();
  bool get _canEditLive =>
      current && row['deletedAt'] == null && allowed('editAgents');
  Map<String, dynamic>? _currentMachine({bool fallbackDirectory = false}) {
    final machineId = row['machineId'];
    if (machineId is! String) return null;
    final list = fallbackDirectory
        ? (machines ?? dir.rows(WorkspaceEntityKind.computers))
        : machines;
    return list?.where((m) => m['id'] == machineId).firstOrNull;
  }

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
    if (widget.onClose case final onClose?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onClose();
      });
      return;
    }
    final route = profileRoute;
    if (route?.isActive == true && !route!.isFirst) {
      route.navigator?.removeRoute(route);
    }
  }

  Map<String, dynamic> compose() {
    final accepted = directoryRow;
    if (accepted != null) listed = true;
    if (accepted == null && detail == null) return row;
    return {...?detail, ...?accepted};
  }

  void directoryChanged() {
    if (!current) return;
    final failure = dir.state(kind).error;
    if (failure is RaftApiException && [401, 403].contains(failure.status)) {
      closeProfile();
      return;
    }
    final missing =
        !widget.computers && dir.agentDeleted(id) ||
        listed && dir.state(kind).loaded && directoryRow == null;
    if (!widget.computers && missing) {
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
    setState(() {
      row = compose();
      if (!widget.computers &&
          dir.state(WorkspaceEntityKind.computers).loaded) {
        machines = dir.rows(WorkspaceEntityKind.computers);
      }
    });
  }

  void authorityChanged() {
    if (!scope.current(w)) closeProfile();
  }

  @override
  void initState() {
    super.initState();
    if (!widget.computers) {
      final cached = w.agentTabCache.peek(detailCacheKey);
      if (cached is Map<String, dynamic>) detail = cached;
    }
    row = compose();
    if (dir.state(WorkspaceEntityKind.computers).loaded) {
      machines = dir.rows(WorkspaceEntityKind.computers);
    }
    dir.addListener(directoryChanged);
    w.addListener(authorityChanged);
    dir.ensure([
      kind,
      if (!widget.computers) WorkspaceEntityKind.computers,
    ], retryFailed: true);
    if (!widget.computers) unawaited(loadDetail());
    subscription = w.client.events.listen((e) {
      if (!scope.current(w)) {
        closeProfile();
        return;
      }
      if (!widget.computers &&
          e.name == 'agent:updated' &&
          e.payload is Map &&
          ((e.payload as Map)['agentId'] ?? (e.payload as Map)['id']) == id) {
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
    dir.removeListener(directoryChanged);
    timer?.cancel();
    subscription?.cancel();
    super.dispose();
  }

  /// GET /agents/:id for detail-only fields. Computers have no detail read:
  Future<void> loadDetail() async {
    if (!current || widget.computers) return;
    final ticket = ++request;
    try {
      final result = await w.query(base);
      if (!current || ticket != request) return;
      if (result is! Map || result['id'] != id) {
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
        if (_removedRead) {
          closeProfile();
        } else {
          setState(() => gone = true);
        }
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

  Future<void> load() async {
    if (!current) return;
    await Future.wait([
      dir.refresh(kind, force: true),
      if (!widget.computers) loadDetail(),
    ]);
    if (!current) return;
    final failure = dir.state(kind).error;
    if (widget.computers &&
        failure == null &&
        dir.state(kind).loaded &&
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

  Future<void> message() async {
    final existing = w.dms
        .where((c) => c.json['peerId'] == id && c.json['peerType'] == 'agent')
        .firstOrNull;
    final value = existing != null
        ? {'id': existing.id}
        : await w.client.post('/channels/dm', data: {'agentId': id});
    if (!current || value is! Map || value['id'] is! String) return;
    await _leaveFor(() => w.jumpToMessage(value['id'], null));
  }

  Future<void> _leaveFor(Future<void> Function() open) async {
    if (widget.onLeaveForMessage case final leave?) {
      leave();
      await open();
      return;
    }
    await open();
    if (mounted && widget.onClose == null) Navigator.of(context).maybePop();
    widget.onClose?.call();
  }

  Future<void> openChannel(String channelId) async {
    if (current) await _leaveFor(() => w.jumpToMessage(channelId, null));
  }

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

  void openCreator(String type, String creatorId) {
    if (!current) return;
    (widget.onOpenCreator ?? w.openProfile)(
      type == 'human' ? RaftProfileKind.human : RaftProfileKind.agent,
      creatorId,
    );
  }

  Future<void> restartReset() async {
    if (!allowed('controlAgentRuntime') || external) return;
    await _showResetAgentDialog(
      context,
      w,
      authorized: () => allowed('controlAgentRuntime'),
      agentName: _rowName(row),
      canFullReset: allowed('resetAgentWorkspace'),
      onConfirm: resetRuntime,
    );
  }

  Future<void> action(
    Future<void> Function() operation, {
    String fallback = raftGenericErrorText,
  }) async {
    if (busy || !current) return;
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

  Future<void> editField(String field) async {
    require('editAgents');
    final role = '${row['serverRole'] ?? ''}';
    await _fleetDialog<bool>(
      context,
      w,
      () => allowed('editAgents'),
      (_) => RaftAgentProfileEditDialog(
        field: field,
        displayName: '${row['displayName'] ?? ''}',
        description: '${row['description'] ?? ''}',
        namePlaceholder: '${row['name'] ?? ''}',
        role: role.isEmpty ? null : role,
        roleOptions: const [('admin', 'Admin'), ('member', 'Member')],
        onSave: (fields) async {
          require('editAgents');
          await w.command('PATCH', base, data: fields);
          await load();
        },
      ),
      dismissible: true,
      form: true,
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
            initial: _rowName(row),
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

  Future<void> archive() async {
    if (!current) return;
    var archived = false;
    await _fleetDialog<bool>(
      context,
      w,
      () => allowed('deleteAgents'),
      (_) => ListenableBuilder(
        listenable: dir,
        builder: (_, _) => RaftAgentArchiveDialog(
          agentName: _rowName(row),
          computer:
              '${_currentMachine(fallbackDirectory: true)?['name'] ?? ''}',
          hasComputerWorkspace: row['machineId'] is String && !external,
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

  Future<void> inspect(String kind) async {
    require(widget.computers ? 'editMachines' : 'editAgents');
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => FleetInspection(
          controller: w,
          base: base,
          kind: kind,
          computers: widget.computers,
        ),
      ),
    );
  }

  Future<void> resetRuntime(String mode) async {
    await _postResetAgent(w, base, mode, (cap) => !external && allowed(cap));
    await load();
  }

  String? _upgradeTarget() {
    final policy = row['computerBroadcastPolicy'];
    final target = policy is Map ? policy['targetVersion'] : null;
    return target is String && row['computerUpgradeAvailable'] == true
        ? target
        : null;
  }

  Future<void> runtimeCommand(String command) async {
    final cap = widget.computers ? 'controlComputers' : 'controlAgentRuntime';
    require(cap);
    final upgrading = widget.computers && command == 'upgrade';
    final target = _upgradeTarget();
    if (upgrading && target == null) {
      throw const RaftApiException(
        'An upgrade is no longer available. Refresh this computer.',
      );
    }
    if (!mounted) return;
    if (!widget.computers && command == 'start') {
      try {
        await w.command('POST', '$base/start', data: {});
      } on RaftApiException catch (e) {
        if (e.details['code'] == 'machine_offline' &&
            row['machineId'] is String) {
          dir.markComputerOfflineFromRefusal(row['machineId'] as String);
          return;
        }
        rethrow;
      }
      if (current) await load();
      return;
    }
    if (!widget.computers && command == 'stop') {
      await webConfirm(
        title: raftText(context, 'Stop agent'),
        message: raftFormat(
          context,
          'Stop "{name}"? The agent will stop processing messages.',
          {'name': _rowName(row)},
        ),
        confirmLabel: raftText(context, 'Stop agent'),
        cancelLabel: raftText(context, 'Keep Working'),
        loadingLabel: raftText(context, 'Stopping…'),
        variant: RaftButtonRecipeVariant.warning,
        operation: () async {
          require('controlAgentRuntime');
          require('stopAgents');
          await _postStopAgent(w, base);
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
        require(cap);
        await load();
        if (!current) return;
        final fresh = upgrading ? _upgradeTarget() : null;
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

  Future<void> editRuntime() async {
    if (!allowed('editAgents')) return;
    final pending = await showAgentRuntimeEditor(
      context,
      controller: w,
      agent: row,
      machine: _currentMachine(),
      authorized: () => allowed('editAgents'),
      onSaved: load,
    );
    if (pending == null || !mounted) return;
    await webConfirm(
      title: pending.title,
      message: pending.message,
      confirmLabel: pending.confirmLabel,
      cancelLabel: pending.cancelLabel,
      loadingLabel: pending.loadingLabel,
      variant: pending.variant,
      operation: () async {
        require('editAgents');
        await pending.operation();
        await load();
      },
    );
  }

  Future<void> reportIssue() async {
    if (!_canEditLive) return;
    await showReportIssueDialog(
      context,
      controller: w,
      agent: row,
      machine: _currentMachine(),
      activityLog: agentCachedActivityEntries(w, id),
      authorized: () => _canEditLive,
      exportUrl: widget.feedbackExportUrl,
    );
  }

  Future<void> editAvatar() async {
    if (!_canEditLive || busy) return;
    await _fleetDialog<void>(
      context,
      w,
      () => _canEditLive,
      form: true,
      guardUnsaved: false,
      (_) => AgentAvatarDialog(
        controller: w,
        agent: row,
        authorized: () => _canEditLive,
        onSaved: (next) {
          if (!_canEditLive) return;
          setState(() => row = next);
          unawaited(dir.refresh(WorkspaceEntityKind.agents, force: true));
        },
      ),
    );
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
        onBack: _onBack,
        onClose: widget.closeAction ? widget.onClose : null,
        backAlways: widget.backAlways,
        onEditName: managed ? () => editField('displayName') : null,
        onEditDescription: managed ? () => editField('description') : null,
        onEditRole: managed ? () => editField('role') : null,
        onEditRuntime: managed && !external && row['machineId'] is String
            ? editRuntime
            : null,
        onStartStop: () {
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
        onPermissions: access.canManage
            ? () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (_) => AgentScopesView(controller: w, agentId: id),
                ),
              )
            : null,
      ),
    );
  }

  bool get _unavailable =>
      !widget.computers &&
      (gone ||
          row['deletedAt'] != null ||
          (dir.state(kind).loaded && directoryRow == null));

  bool get _computerGone =>
      widget.computers &&
      !_renderable &&
      dir.state(kind).loaded &&
      directoryRow == null;

  @override
  Widget build(BuildContext context) {
    if (!current) return const SizedBox.shrink();
    if (_computerGone) {
      return RaftComputerNotFoundPanel(
        onBack: _onBack,
        onClose:
            MediaQuery.sizeOf(context).width >=
                RaftLayoutMetrics.desktopBreakpoint
            ? widget.onClose
            : null,
      );
    }
    if (!_renderable) {
      return _unavailable
          ? RaftAgentUnavailablePanel(onBack: _onBack, onClose: widget.onClose)
          : SourceProfileLoadingPanel(
              onBack: _onBack,
              error: error,
              onRetry: load,
            );
    }
    return widget.computers
        ? ComputerDetailPanel(
            controller: w,
            machine: row,
            onClose: closeProfile,
            onOpenAgent: widget.onOpenAgent,
            onCreateAgent: () async {
              if (allowed('createAgents')) {
                await showManagedAgentForm(context, w, suggestedComputer: id);
              }
            },
          )
        : agentPanel(context);
  }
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
  late final _FleetScope scope = _FleetScope(w);
  bool get current => mounted && scope.current(w);
  int request = 0, fileRequest = 0;
  Route<dynamic>? inspectionRoute;
  List<Map<String, dynamic>> rows = [];
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when an action starts, a detail read succeeds, the user dismisses it, or the profile closes for an authority change.
  String? error;
  bool loading = true;
  String dir = '';
  String? shownDir;
  String get snapshotKey => 'fleet:${widget.base}/${widget.kind}';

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
      route.navigator?.popUntil((r) => identical(r, route) || r.isFirst);
      if (route.isActive) route.navigator?.removeRoute(route);
    }
  }

  @override
  void initState() {
    super.initState();
    w.addListener(authorityChanged);
    if (readPageSnapshot(w, snapshotKey) case final snapshot?) {
      rows = snapshot['rows'] as List<Map<String, dynamic>>;
      dir = shownDir = snapshot['dir'] as String;
      loading = false;
    }
    load();
  }

  @override
  void dispose() {
    scope.revoked = true;
    ++request;
    ++fileRequest;
    w.removeListener(authorityChanged);
    super.dispose();
  }

  Future<void> load() async {
    if (!current) return;
    final ticket = ++request, identity = pageIdentity(w), target = dir;
    ++fileRequest;
    if (shownDir != target) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final result = await w.query(
        '${widget.base}/${widget.kind}',
        query: widget.kind == 'workspace-files' ? {'dirPath': target} : null,
      );
      if (!current || ticket != request) return;
      final next = [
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
    final content = ValueNotifier<Object?>(_pendingFile);
    unawaited(
      w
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
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: ValueListenableBuilder<Object?>(
              valueListenable: content,
              builder: (_, data, _) => SelectableText(switch (data) {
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
  Widget build(BuildContext context) => Scaffold(
    appBar: raftPageAppBar(
      context,
      title: switch (widget.kind) {
        'activity-log' => 'Activity log',
        'channels' => 'Agent channels',
        'agent-dms' => 'Agent conversations',
        'workspace-files' => 'Workspace files',
        'skills' => 'Skills',
        _ => 'Workspaces',
      },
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
    body: loading
        ? const Center(child: RaftSpinner())
        : error != null && shownDir != dir
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: RaftLoadError(error!, onRetry: load, expand: false),
            ),
          )
        : rows.isEmpty && error == null
        ? RaftEmptyState(
            title: 'No entries',
            detail: 'There are no entries to show.',
          )
        : ListView(
            children: [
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
                        row['type'] == 'directory' || row['isDirectory'] == true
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
  );
}

enum MemberAgentCommand { start, stop, restartReset }

bool memberAgentRuntimeControllable(
  WorkspaceController w,
  Map<String, dynamic> agent,
) =>
    !_isExternalAgent(agent) &&
    (_isOwnedAgent(w, agent) || w.can('controlAgentRuntime'));

Future<void> runMemberAgentCommand(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> agent,
  MemberAgentCommand command,
) async {
  final id = agent['id'];
  if (id is! String || !context.mounted) return;
  final captured = _FleetScope(w);
  bool allowed(String capability) =>
      context.mounted &&
      captured.current(w) &&
      (_isOwnedAgent(w, agent) || w.can(capability)) &&
      !_isExternalAgent(agent);
  if (!allowed('controlAgentRuntime')) return;
  final name = _rowName(agent);
  final base = '/agents/$id';
  void refresh() {
    if (captured.current(w)) {
      unawaited(
        w.services.entityDirectory.refresh(
          WorkspaceEntityKind.agents,
          force: true,
        ),
      );
    }
  }

  switch (command) {
    case MemberAgentCommand.start:
      try {
        await w.command('POST', '$base/start', data: {});
      } catch (_) {}
      refresh();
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
            await _postStopAgent(w, base);
            refresh();
          },
        ),
      );
    case MemberAgentCommand.restartReset:
      await _showResetAgentDialog(
        context,
        w,
        authorized: () => allowed('controlAgentRuntime'),
        agentName: name,
        canFullReset: allowed('resetAgentWorkspace'),
        onConfirm: (mode) async {
          await _postResetAgent(w, base, mode, allowed);
          refresh();
        },
      );
  }
}
