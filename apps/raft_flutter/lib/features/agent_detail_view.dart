import 'dart:async';
import 'dart:convert' show base64Decode;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_hosted_runtime.dart';
import '../data/runtime_config.dart';
import '../data/runtime_error.dart';
import '../data/source_time_formatter.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'agent_activity_pane.dart';
import 'agent_apps_view.dart';
import 'agent_archive_requests.dart';
import 'agent_archive_section.dart';
import 'agent_avatar_dialog.dart' show agentProfileAvatarUrl;
import 'agent_chat_peer.dart';
import 'agent_computer_offline_card.dart';
import 'agent_connections_section.dart';
import 'agent_diagnostic_info.dart';
import 'agent_hosted_model.dart';
import 'agent_hosted_usage.dart';
import 'agent_identity_adoption.dart';
import 'agent_lounge_button.dart';
import 'agent_metadata_projection.dart';
import 'agent_migration_section.dart';
import 'agent_model_limits_warning.dart';
import 'agent_profile_rules.dart';
import 'agent_raw_log.dart' show agentCachedActivityEntries;
import 'agent_recent_activity.dart';
import 'agent_runtime_catalog.dart' show reasoningEfforts, runtimeInfos;
import 'agent_runtime_error_banner_view.dart';
import 'agent_runtime_error_state.dart';
import 'agent_runtime_labels.dart'
    show RuntimeDeprecatedHereState, runtimeLabelWithStatus;
import 'agent_runtime_models.dart' show runtimeModelLabel;
import 'agent_skills_section.dart';
import 'agent_status_chip_view.dart';
import 'agent_status_state.dart';
import 'agent_task_open.dart';
import 'agent_tool_stuck_notice.dart';
import 'channel_form_fields.dart' show ChannelCandidateAvatar;
import 'create_channel_dialog.dart' show ChannelMemberCandidate;
import 'external_agent_setup.dart';
import 'feedback_attachment_preview.dart' show showFeedbackImage;
import 'mcp_views.dart';
import 'model_label_catalog.dart';
import 'model_label_listener.dart';
import 'panel_width_store.dart';
import 'resource_cards.dart' show resourceRelativeTime;
import 'runtime_usage_chip.dart';

export 'agent_raw_log.dart' show AgentActivityTab, agentCachedActivityEntries;
export 'agent_skills_section.dart' show AgentSkillsSection;

List<Map<String, dynamic>> _mapRows(Object? raw, [String? key]) {
  final list = raw is Map && key != null
      ? raw[key]
      : raw is List
      ? raw
      : null;
  return [
    if (list is List)
      for (final r in list)
        if (r is Map) Map<String, dynamic>.from(r),
  ];
}

class SourceProfileLoadingPanel extends StatelessWidget {
  const SourceProfileLoadingPanel({
    super.key,
    this.onBack,
    this.onClose,
    this.error,
    this.onRetry,
  });
  final VoidCallback? onBack, onClose, onRetry;
  final String? error;

  @override
  Widget build(BuildContext context) => RaftPanelTextScope(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftPanelHeaderBar(
          title: '',
          onBack: onBack,
          backTooltip: raftText(context, 'Back'),
          actions: [
            if (onClose != null)
              RaftPanelIconButton(
                glyph: RaftGlyph.x,
                tooltip: raftText(context, 'Close Profile'),
                onPressed: onClose,
              ),
          ],
        ),
        Expanded(
          child: error == null
              ? RaftPanelMessage(raftText(context, 'Loading profile…'))
              : RaftLoadError('Profile could not be loaded.', onRetry: onRetry),
        ),
      ],
    ),
  );
}

String workspaceFileSize(int bytes) => bytes < 1024
    ? '$bytes B'
    : bytes < 1024 * 1024
    ? '${(bytes / 1024).toStringAsFixed(1)} KB'
    : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

enum AgentDetailTab { profile, activity, chat, reminders, workspace, apps, mcp }

class AgentDetailActions {
  const AgentDetailActions({
    this.onBack,
    this.onClose,
    this.backAlways = false,
    this.onEditName,
    this.onEditDescription,
    this.onEditRole,
    this.onEditAvatar,
    this.onEditRuntime,
    this.onStartStop,
    this.onRestartReset,
    this.onStopHostedTurn,
    this.onDelete,
    this.canArchive = false,
    this.onOpenComputer,
    this.onOpenCreator,
    this.onOpenChannel,
    this.onOpenMessage,
    this.onMessage,
    this.canMigrate = false,
    this.canShowCloudArrival = false,
    this.onPermissions,
    this.onReportIssue,
  });

  final bool backAlways, canArchive, canMigrate, canShowCloudArrival;
  final ValueChanged<String>? onOpenComputer, onOpenChannel, onOpenMessage;
  final void Function(String type, String id)? onOpenCreator;
  final VoidCallback? onBack,
      onClose,
      onEditName,
      onEditDescription,
      onEditRole,
      onEditAvatar,
      onEditRuntime,
      onStartStop,
      onRestartReset,
      onStopHostedTurn,
      onDelete,
      onMessage,
      onPermissions,
      /// Report Issue (offered only when the build names a feedback export
      onReportIssue;
}

const sourceRuntimeDisplayNames = <String, String>{
  'claude': 'Claude Code',
  'codex': 'Codex CLI',
  'grok': 'Grok Build',
  'builtin': 'Built-in Pi',
  'antigravity': 'Antigravity CLI',
  'kimi-sdk': 'Kimi Code',
  'kimi': 'Kimi CLI',
  'copilot': 'Copilot CLI',
  'cursor': 'Cursor CLI',
  'gemini': 'Gemini CLI',
  'opencode': 'OpenCode',
  'pi': 'Pi',
};

String _reasoningEffortLabel(String? effort) =>
    reasoningEfforts.where((e) => e.$1 == effort).firstOrNull?.$2 ?? 'Default';

class AgentDetailPanel extends StatefulWidget {
  const AgentDetailPanel({
    super.key,
    required this.controller,
    required this.agent,
    required this.machines,
    required this.actions,
    this.liveActivity,
    this.initialTrajectoryLog = const [],
    this.initialTab = AgentDetailTab.profile,
    this.canManage = false,
    this.canViewPrivate = false,
    this.canControlRuntime = false,
    this.canStopAgent,
    this.busy = false,
    this.error,
    this.onDismissError,
    this.clock,
  });
  final WorkspaceController controller;
  final Map<String, dynamic> agent;
  final List<Map<String, dynamic>>? machines;
  final AgentDetailActions actions;
  final Map<String, dynamic>? liveActivity;
  final List<Map<String, dynamic>> initialTrajectoryLog;
  final AgentDetailTab initialTab;
  final bool canManage, canViewPrivate, canControlRuntime, busy;
  final bool? canStopAgent;
  final String? error;
  final VoidCallback? onDismissError;
  final DateTime Function()? clock;

  @override
  State<AgentDetailPanel> createState() => _AgentDetailPanelState();
}

SourceTimeFormatter agentTimeFormatter(
  BuildContext context,
  WorkspaceController w,
) => SourceTimeFormatter(
  locale: Localizations.localeOf(context).toLanguageTag(),
  preferredTimezone:
      w.client.user?.string('preferredTimezone') ??
      w.client.user?.string('timezone'),
  preferredTimeFormat: sourceTimeFormatPreference(
    w.client.user?.string('preferredTimeFormat') ??
        w.client.user?.string('timeFormat'),
  ),
  systemTimeFormat: MediaQuery.alwaysUse24HourFormatOf(context)
      ? SourceTimeFormat.twentyFourHour
      : null,
);

class _AgentDetailPanelState extends State<AgentDetailPanel>
    with
        ModelLabelCatalogListener<AgentDetailPanel>,
        RuntimeDeprecatedHereState<AgentDetailPanel>,
        AgentLoungeListener<AgentDetailPanel> {
  static const _externalOnlineWindow = Duration(milliseconds: 120000);

  @override
  WorkspaceController get runtimeCatalogWorkspace => widget.controller;
  @override
  WorkspaceController get loungeWorkspace => widget.controller;
  @override
  WorkspaceController? get modelLabelWorkspace =>
      _bounded ? null : widget.controller;

  late AgentDetailTab tab = widget.initialTab;
  bool diagnosticCopied = false, _errorCopied = false;
  Timer? diagnosticTimer, _errorCopiedTimer;
  String? archivedMachine, archivedMachineFor;

  /// GET /agents/:id/external-status (external agents): the setup state the
  Map<String, dynamic>? externalStatus, externalDiagnostics;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when a status read succeeds and on an agent change (didUpdateWidget); stale reads are fenced by externalStatusFor.
  String? externalStatusError, externalStatusFor, externalDiagnosticsFor;

  WorkspaceController get w => widget.controller;
  Map<String, dynamic> get a => widget.agent;
  String get displayName => agentRowName(a);
  bool get external => a['external'] == true || a['runtime'] == 'external';
  Map? get _hostedRuntime =>
      (externalStatus?['hostedRuntime'] ?? a['hostedRuntime']) as Map?;
  AgentAmbientDisplay get _display => agentRowAmbientDisplay(
    a,
    live: widget.liveActivity,
    now: (widget.clock ?? DateTime.now)(),
  );
  String get activity => _display.activity;
  bool get online => activity != 'offline';
  bool get _bounded => isBoundedPublicAgent(a, w.server?.id);
  bool get _canManage => widget.canManage && !_bounded;
  bool get _canViewPrivate => widget.canViewPrivate && !_bounded;
  bool get _canControlRuntime => widget.canControlRuntime && !_bounded;
  bool get _canMessage => !_bounded && widget.actions.onMessage != null;
  String tr(String s) => raftText(context, s);
  String _runtimeName(String id) =>
      runtimeInfos.where((r) => r.id == id).firstOrNull?.name ?? id;
  String? _activityErrorCode(String activity) =>
      agentActivityErrorCode(a, live: widget.liveActivity, activity: activity);

  ({bool start, bool stop, bool restartReset}) get _controls =>
      agentRuntimeControls(
        canControl: _canControlRuntime && !external,
        canStop: widget.canStopAgent ?? widget.canControlRuntime,
        isOnline: online,
        computerOffline: isAgentComputerOffline(a, widget.machines),
        stoppedByPerson: a['status'] == 'stopped',
      );

  /// `reconcileTabOrder`: the server's `agentPanelTabOrder` first (`channels` /
  List<AgentDetailTab> get tabs {
    final visible = a['deletedAt'] != null
        ? [
            AgentDetailTab.profile,
            if (_canViewPrivate) AgentDetailTab.workspace,
          ]
        : [
            AgentDetailTab.profile,
            if (_canViewPrivate) ...[
              AgentDetailTab.activity,
              AgentDetailTab.chat,
              AgentDetailTab.reminders,
              AgentDetailTab.workspace,
              AgentDetailTab.apps,
            ],
            if (_canManage) AgentDetailTab.mcp,
          ];
    final stored = w.sidebarOrder['agentPanelTabOrder'];
    final ordered = <AgentDetailTab>[];
    for (final raw in stored is List ? stored : const []) {
      final id = switch (raw) {
        'channels' || 'dms' => AgentDetailTab.chat,
        'integrations' => AgentDetailTab.apps,
        _ => AgentDetailTab.values.where((t) => t.name == raw).firstOrNull,
      };
      if (id != null && visible.contains(id) && !ordered.contains(id)) {
        ordered.add(id);
      }
    }
    return [...ordered, ...visible.where((id) => !ordered.contains(id))];
  }

  @override
  void initState() {
    super.initState();
    _adoptCachedExternalStatus();
    unawaited(loadExternalStatus());
    unawaited(loadArchivedMachine());
    unawaited(loadExternalDiagnostics());
  }

  void _adoptCachedExternalStatus() {
    if (!external) return;
    final cached = w.agentTabCache.peek('external-status/${a['id']}');
    if (cached is Map<String, dynamic>) externalStatus = cached;
  }

  @override
  void didUpdateWidget(AgentDetailPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agent['id'] != a['id']) {
      externalStatus = externalStatusError = externalStatusFor = null;
      archivedMachine = archivedMachineFor = null;
      externalDiagnostics = externalDiagnosticsFor = null;
      _adoptCachedExternalStatus();
      unawaited(loadExternalStatus());
    } else if (oldWidget.agent['runtime'] != a['runtime'] ||
        oldWidget.agent['external'] != a['external']) {
      unawaited(loadExternalStatus());
    }
    unawaited(loadArchivedMachine());
    unawaited(loadExternalDiagnostics());
  }

  @override
  void dispose() {
    diagnosticTimer?.cancel();
    _errorCopiedTimer?.cancel();
    super.dispose();
  }

  Future<void> loadArchivedMachine() async {
    final id = '${a['id']}';
    if (a['deletedAt'] == null || _bounded || archivedMachineFor == id) return;
    archivedMachineFor = id;
    try {
      final archive = await fetchAgentArchive(w, id);
      if (mounted && archivedMachineFor == id) {
        setState(() => archivedMachine = archive?.machineName);
      }
    } catch (_) {}
  }

  void adoptExternalStatus(Map<String, dynamic> status) {
    w.agentTabCache.put('external-status/${a['id']}', status);
    setState(() {
      externalStatus = status;
      externalStatusError = null;
    });
  }

  Future<void> loadExternalStatus() async {
    final id = '${a['id']}';
    if (!external || _bounded || externalStatusFor == id) return;
    externalStatusFor = id;
    try {
      final status = await w.client.get('/agents/$id/external-status');
      if (mounted && externalStatusFor == id && status is Map) {
        adoptExternalStatus(Map<String, dynamic>.from(status));
      }
    } catch (e) {
      if (mounted && externalStatusFor == id) {
        setState(
          () => externalStatusError = userErrorText(
            e,
            fallback: 'Failed to load external setup status',
            where: 'agent external status',
          ),
        );
      }
    }
  }

  /// External agents: `GET /agents/:id/external-diagnostics`, keyed by agent
  Future<void> loadExternalDiagnostics() async {
    final id = '${a['id']}';
    if (!external ||
        _bounded ||
        !_canViewPrivate ||
        a['deletedAt'] != null ||
        externalDiagnosticsFor == id) {
      return;
    }
    externalDiagnosticsFor = id;
    try {
      final view = admittedExternalDiagnostics(
        await w.query('/agents/$id/external-diagnostics'),
      );
      if (mounted && externalDiagnosticsFor == id) {
        setState(() => externalDiagnostics = view);
      }
    } catch (_) {}
  }

  String get diagnosticInfo {
    final log = agentCachedActivityEntries(w, '${a['id']}');
    final stamp = log.isEmpty ? null : log.last['timestamp'];
    final display = _display;
    return buildAgentDiagnosticInfo(
      agent: a,
      title: tr('Raft diagnostic info'),
      serverId: w.server?.id,
      machine: machine,
      activity: display.activity,
      detailKind: display.detailKind,
      activityDetail: display.detail,
      lastActivityAtMs: stamp is num ? stamp.toInt() : null,
      errorMessage: _canViewPrivate ? runtimeErrorDiagnostic : null,
      externalDiagnostics: externalDiagnostics,
    );
  }

  String? get runtimeErrorDiagnostic {
    final display = _display;
    if (display.activity != 'error' && a['lastRuntimeError'] == null) {
      return null;
    }
    final raw = display.activity == 'error'
        ? display.detail
        : '${(a['lastRuntimeError'] as Map?)?['message'] ?? ''}';
    final typed = a['lastRuntimeError'];
    if (typed is Map &&
        typed['errorClass'] != null &&
        typed['errorReason'] != null) {
      return [
        raw,
        'class=${typed['errorClass']} reason=${typed['errorReason']} fingerprint=${typed['fingerprint']}',
      ].where((line) => line.isNotEmpty).join('\n');
    }
    return raw;
  }

  Future<void> _copyDiagnosticWithReset(
    Duration duration,
    ValueSetter<bool> setCopied,
    Timer? Function() getTimer,
    ValueSetter<Timer?> setTimer,
  ) async {
    await Clipboard.setData(ClipboardData(text: diagnosticInfo));
    if (!mounted) return;
    setState(() => setCopied(true));
    getTimer()?.cancel();
    setTimer(
      Timer(duration, () {
        if (mounted) setState(() => setCopied(false));
      }),
    );
  }

  Future<void> copyDiagnosticInfo() => _copyDiagnosticWithReset(
    const Duration(milliseconds: 1500),
    (v) => diagnosticCopied = v,
    () => diagnosticTimer,
    (t) => diagnosticTimer = t,
  );

  Future<void> _copyErrorInfo() => _copyDiagnosticWithReset(
    const Duration(milliseconds: 2000),
    (v) => _errorCopied = v,
    () => _errorCopiedTimer,
    (t) => _errorCopiedTimer = t,
  );

  @override
  Widget build(BuildContext context) {
    if (!canRenderWorkspaceAgent(a, w.server?.id)) {
      return SourceProfileLoadingPanel(
        onBack: widget.actions.onBack,
        error: widget.error,
      );
    }
    final visible = tabs;
    final current = visible.contains(tab) ? tab : AgentDetailTab.profile;
    final controls = _controls;
    final menu = <RaftMenuEntry>[
      ?(_bounded ? null : agentLoungeMenuEntry(context, w, a)),
      if (controls.start || controls.stop)
        RaftMenuEntry(
          label: tr(controls.stop ? 'Stop agent' : 'Start agent'),
          glyph: controls.stop ? RaftGlyph.square : RaftGlyph.play,
          onPressed: widget.actions.onStartStop,
        ),
      if (controls.restartReset)
        RaftMenuEntry(
          label: tr('Restart / reset'),
          glyph: RaftGlyph.rotateCcw,
          onPressed: widget.actions.onRestartReset,
        ),
    ];
    return LayoutBuilder(
      builder: (context, box) =>
          _panel(context, current, visible, menu, box.maxWidth),
    );
  }

  Widget _panel(
    BuildContext context,
    AgentDetailTab current,
    List<AgentDetailTab> visible,
    List<RaftMenuEntry> menu,
    double panelWidth,
  ) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    return RaftPanelTextScope(
      sans: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftPanelHeaderBar(
            title: displayName,
            subtitle: '@${a['name'] ?? ''}',
            profileHandle: true,
            profileBody: true,
            iconAlwaysVisible: true,
            onBack: wide && !widget.actions.backAlways
                ? null
                : widget.actions.onBack,
            backTooltip: tr('Back'),
            iconSlot: RaftAvatarSlot(
              name: displayName,
              avatarUrl: agentProfileAvatarUrl(
                w.client.origin,
                a['avatarUrl'] as String?,
              ),
              slot: RaftAvatarSlotContext.panelHeader,
            ),
            actions: [
              if (a['deletedAt'] == null && _canMessage)
                RaftPanelIconButton(
                  key: const Key('agent-profile-message'),
                  icon: (size, color) =>
                      RaftDirectMessageIcon(size: size, color: color),
                  tooltip: tr('Direct message'),
                  onPressed: widget.actions.onMessage,
                ),
              if (a['deletedAt'] == null && menu.isNotEmpty)
                if (panelWidth > 480)
                  ..._inlineActions(context)
                else
                  RaftOverflowMenuButton(
                    key: const Key('agent-profile-overflow-trigger'),
                    entries: menu,
                    tooltip: tr('More Actions'),
                  ),
              if (widget.actions.onClose != null && wide)
                RaftPanelIconButton(
                  glyph: RaftGlyph.x,
                  tooltip: tr('Close Profile'),
                  onPressed: widget.actions.onClose,
                ),
            ],
          ),
          if (widget.error != null)
            RaftPanelErrorStrip(
              widget.error!,
              onDismiss: widget.onDismissError,
            ),
          ?_runtimeErrorBanner(context, current),
          RaftPanelTabBar<AgentDetailTab>(
            tabs: [for (final id in visible) _tabSpec(context, id)],
            value: current,
            onChanged: (v) => setState(() => tab = v),
            onReorder: (order) {
              unawaited(
                w.updateSidebarOrder({
                  'agentPanelTabOrder': [
                    for (final id in order)
                      id == AgentDetailTab.apps ? 'integrations' : id.name,
                  ],
                }),
              );
              setState(() {});
            },
          ),
          Expanded(
            child: RaftSectionPager<AgentDetailTab>(
              key: ValueKey((
                w.client.origin,
                w.client.generation,
                w.client.user?.id,
                w.server?.id,
                w.server?.string('role'),
                a['id'],
              )),
              sections: visible,
              value: current,
              onChanged: (value) => setState(() => tab = value),
              swipeEnabled: RaftInteraction.of(context).touch,
              builder: _content,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _inlineActions(BuildContext context) => [
    ?(_bounded ? null : agentLoungeInlineAction(context, w, a)),
    if (_controls.start || _controls.stop)
      RaftPanelIconButton(
        key: const Key('agent-profile-inline-start-stop'),
        glyph: _controls.stop ? RaftGlyph.square : RaftGlyph.play,
        tooltip: tr(_controls.stop ? 'Stop agent' : 'Start agent'),
        onPressed: widget.actions.onStartStop,
      ),
    if (_controls.restartReset)
      RaftPanelIconButton(
        key: const Key('agent-profile-inline-restart-reset'),
        glyph: RaftGlyph.rotateCcw,
        tooltip: tr('Restart / reset'),
        onPressed: widget.actions.onRestartReset,
      ),
  ];

  RaftPanelTab<AgentDetailTab> _tabSpec(
    BuildContext context,
    AgentDetailTab id,
  ) {
    if (id == AgentDetailTab.chat) {
      return RaftPanelTab.custom(
        id,
        tr('Chat'),
        iconBuilder: (size, color, strokeWidth) =>
            RaftChatIcon(size: size, color: color, strokeWidth: strokeWidth),
      );
    }
    final (label, glyph) = switch (id) {
      AgentDetailTab.profile => ('Profile', RaftGlyph.bot),
      AgentDetailTab.activity => ('Activity', RaftGlyph.activity),
      AgentDetailTab.reminders => ('Reminders', RaftGlyph.bellRing),
      AgentDetailTab.workspace => ('Workspace', RaftGlyph.folderOpen),
      AgentDetailTab.apps => ('Apps', RaftGlyph.link2),
      AgentDetailTab.mcp => ('MCP', RaftGlyph.blocks),
      AgentDetailTab.chat => ('Chat', RaftGlyph.bot),
    };
    return RaftPanelTab(id, tr(label), glyph);
  }

  Widget _content(BuildContext context, AgentDetailTab id) {
    final agentId = a['id'] as String;
    return switch (id) {
      AgentDetailTab.profile => _profile(context),
      AgentDetailTab.activity => AgentActivityPane(
        key: ValueKey('agent-activity-pane-$agentId'),
        controller: w,
        agentId: agentId,
        machineId: a['machineId'] as String?,
        activity: _display.activity,
        activityText: _statusText(context),
        initialEntries: widget.initialTrajectoryLog,
        onOpenComputer: widget.actions.onOpenComputer,
        onOpenTask: (channelId, number) =>
            openAgentActivityTask(context, w, channelId, number),
        canStopSubagents: canStopSubagentsOf(
          agent: a,
          controlAgentRuntime: _canControlRuntime,
        ),
      ),
      AgentDetailTab.chat => AgentChatTab(
        key: ValueKey('agent-chat-$agentId'),
        controller: w,
        agentId: agentId,
        clock: widget.clock,
        onOpenChannel: widget.actions.onOpenChannel,
      ),
      AgentDetailTab.reminders => AgentRemindersTab(
        key: ValueKey('agent-reminders-$agentId'),
        controller: w,
        agentId: agentId,
        clock: widget.clock,
        onOpenMessage: widget.actions.onOpenMessage,
      ),
      AgentDetailTab.workspace => AgentWorkspaceTab(
        key: ValueKey('agent-workspace-$agentId'),
        controller: w,
        agentId: agentId,
        hosted: external,
      ),
      AgentDetailTab.apps => AgentAppAccessView(
        controller: w,
        agentId: agentId,
      ),
      AgentDetailTab.mcp => AgentMcpView(controller: w, agentId: agentId),
    };
  }

  Map<String, dynamic>? get machine {
    final id = a['machineId'];
    return id is String
        ? widget.machines?.where((m) => m['id'] == id).firstOrNull
        : null;
  }

  String runLabel(Map<String, dynamic> m, BuildContext context) {
    final v = m['status'] != 'online'
        ? null
        : m['isComputer'] == true
        ? m['computerVersion']
        : m['daemonVersion'];
    return v == null ? '—' : 'v$v';
  }

  Widget _roleValue(BuildContext context, ({String label, bool known}) chip) =>
      RaftCssText(
        chip.known
            ? tr(chip.label == 'admin' ? 'Admin' : 'Member')
            : chip.label,
      );

  String createdDate(BuildContext context) {
    final raw = a['createdAt'];
    final date = raw is String ? DateTime.tryParse(raw) : null;
    if (date == null) return '';
    return DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .format(agentTimeFormatter(context, w).wallTime(date));
  }

  ({DateTime now, DateTime? seen, bool seenOnline, bool hasState, bool online})
  _externalPresence() {
    final seen = a['lastSeenAt'] is String
        ? DateTime.tryParse(a['lastSeenAt'] as String)
        : null;
    final now = (widget.clock ?? DateTime.now)();
    final seenOnline =
        seen != null && now.difference(seen) < _externalOnlineWindow;
    final hasState = agentHasActivityState(a, live: widget.liveActivity);
    return (
      now: now,
      seen: seen,
      seenOnline: seenOnline,
      hasState: hasState,
      online: seenOnline && !(hasState && _display.activity == 'offline'),
    );
  }

  AgentStatusChip _statusChip(BuildContext context) {
    final display = _display;
    final presence = _externalPresence();
    if (external &&
        !(presence.seenOnline &&
            presence.hasState &&
            display.activity != 'online' &&
            display.activity != 'offline')) {
      return resolveExternalStatusChip(
        online: presence.online,
        showDetail: _canViewPrivate,
        setupState: externalStatus?['setupState'] as String?,
        hasStatus: externalStatus != null,
        lastSeenRelative: !presence.online && presence.seen != null
            ? resourceRelativeTime(
                a['lastSeenAt'] as String,
                now: presence.now,
                chinese: Localizations.localeOf(context).languageCode == 'zh',
              )
            : null,
        name: displayName,
      );
    }
    final deleted = a['deletedAt'] != null;
    final machineOffline = machine?['status'] == 'offline';
    final runtime = '${a['runtime'] ?? ''}';
    return resolveAgentStatusChip(
      AgentStatusInput(
        row: a,
        activity: display.activity,
        detailKind: display.detailKind,
        detail: display.detail,
        hasActivityState: presence.hasState,
        machineOffline: machineOffline,
        showDetail: _canViewPrivate,
        canRestart:
            restartResetOffered(_canControlRuntime, machineOffline) && !deleted,
        canOpenModelSettings:
            _canManage &&
            !deleted &&
            !external &&
            widget.actions.onEditRuntime != null,
        runtimeName: sourceRuntimeDisplayNames[runtime] ?? runtime,
        modelLabel: (model) => runtimeModelLabel(runtime, model),
        errorCode: _activityErrorCode(display.activity),
        spawnFailure:
            _canViewPrivate && display.detailKind == 'runtime_unavailable'
            ? agentRowSpawnFailure(a)
            : null,
        spawnFailureText: _spawnFailureText(context),
        readiness: a['readiness'] is Map ? a['readiness'] as Map : null,
      ),
    );
  }

  String? _spawnFailureText(BuildContext context) {
    final display = _display;
    if (!_canViewPrivate || display.detailKind != 'runtime_unavailable') {
      return null;
    }
    final formatter = agentTimeFormatter(context, w);
    final now = (widget.clock ?? DateTime.now)();
    return spawnFailureDetailText(
      agentRowSpawnFailure(a),
      display.detail,
      (source, values) => raftFormat(context, source, values),
      retryTime: (atMs) => agentPauseRetryTime(formatter, atMs, now),
    );
  }

  Future<void> _retryStart() =>
      w.command('POST', '/agents/${a['id']}/reset', data: {'mode': 'restart'});

  Widget _profileLink({
    required Key key,
    required VoidCallback? onPressed,
    required String tooltip,
    required Widget child,
  }) => onPressed == null
      ? child
      : RaftTooltip(
          message: tooltip,
          child: RaftProfileLink(key: key, onPressed: onPressed, child: child),
        );

  Future<void> viewAvatar() async {
    final url = agentProfileAvatarUrl(
      w.client.origin,
      a['avatarUrl'] as String?,
    );
    if (url == null) return;
    try {
      final bytes = await RaftImageBytes.instance.load(url);
      if (!mounted) return;
      await showFeedbackImage(
        context,
        filename: displayName,
        contentType: 'image/png',
        bytes: bytes,
      );
    } catch (_) {
      if (mounted) showRaftToast(context, 'Failed to load file');
    }
  }

  Widget? _runtimeErrorBanner(BuildContext context, AgentDetailTab current) {
    final display = _display;
    final runtime = '${a['runtime'] ?? ''}';
    final spec = resolveRuntimeErrorBanner(
      activity: display.activity,
      activityDetail: display.detail,
      errorCode: _activityErrorCode(display.activity),
      lastRuntimeError: a['lastRuntimeError'],
      canViewDetails: _canViewPrivate,
      canOpenModelSettings:
          _canManage &&
          a['deletedAt'] == null &&
          !external &&
          widget.actions.onEditRuntime != null,
      agentTitle: displayName,
      runtimeName: _runtimeName(runtime),
      spawnLookupReason: agentRowSpawnLookupReason(a),
    );
    if (spec == null) return null;
    return agentRuntimeErrorBanner(
      context,
      spec,
      copied: _errorCopied,
      onCopy: _copyErrorInfo,
      onViewLogs: current == AgentDetailTab.activity
          ? null
          : () => setState(() => tab = AgentDetailTab.activity),
      onOpenModelSettings: widget.actions.onEditRuntime,
    );
  }

  String _statusText(BuildContext context) {
    final display = _display;
    return agentActivityText(
      display.activity,
      _canViewPrivate ? _spawnFailureText(context) ?? display.detail : '',
      _canViewPrivate ? display.detailKind : null,
      errorCode: _activityErrorCode(display.activity),
      translate: (source, values) => raftFormat(context, source, values),
    );
  }

  Widget _modelValue(
    BuildContext context,
    Map<String, dynamic> a,
    RuntimeConfig config,
    String model,
    String runtime,
  ) {
    final label = model.isEmpty
        ? tr('Default')
        : modelDisplayLabel(
            w,
            machineId: a['machineId'] as String?,
            runtime: runtime,
            model: model,
          );
    final badge = RaftCssText(label, style: RaftInfoRow.monoStyleOf(context));
    final hint = _runningSwitchesHint(context, a, config);
    if (hint == null) return badge;
    return RaftGapColumn(
      gap: 4,
      children: [
        Align(alignment: Alignment.centerLeft, child: badge),
        RaftCssText(
          hint,
          key: const ValueKey('agent-runtime-config-running'),
          style: RaftPanelText.caption(RaftTokens.of(context)),
        ),
      ],
    );
  }

  String? _runningSwitchesHint(
    BuildContext context,
    Map<String, dynamic> a,
    RuntimeConfig config,
  ) {
    if (!(online || a['status'] == 'active')) return null;
    final running = a['runtimeProfile'] is Map
        ? (a['runtimeProfile'] as Map)['current']
        : null;
    if (running is! Map) return null;
    String say(String runningText, String savedText) => raftFormat(
      context,
      'Running {running} · switches to {saved} when idle',
      {'running': runningText, 'saved': savedText},
    );
    if (running['runtime'] case final String rt
        when rt.isNotEmpty && rt != config.runtime) {
      return say(_runtimeName(rt), _runtimeName(config.runtime));
    }
    if (running['model'] case final String m
        when m.isNotEmpty && config.model.isNotEmpty && m != config.model) {
      return say(
        runtimeModelLabel(config.runtime, m),
        runtimeModelLabel(config.runtime, config.model),
      );
    }
    return null;
  }

  Widget _actionButton({
    Key? key,
    required String label,
    required RaftGlyph glyph,
    RaftButtonRecipeVariant tone = RaftButtonRecipeVariant.outline,
    required VoidCallback? onPressed,
  }) => RaftButton(
    key: key,
    label: tr(label),
    glyph: glyph,
    tone: tone,
    size: RaftButtonRecipeSize.md,
    expand: true,
    onPressed: onPressed,
  );

  Widget _profile(BuildContext context) {
    final t = RaftTokens.of(context);
    final canEdit = _canManage && a['deletedAt'] == null;
    final agentId = '${a['id']}';
    final statusChip = _statusChip(context);
    final live = widget.liveActivity;
    final toolStuck = visibleToolStuck(
      live != null && live.containsKey('toolStuck')
          ? AgentToolStuck.parse(live['toolStuck'])
          : agentRowToolStuck(a),
      isOnline: online,
      blocked: agentBlockedStateOf(a['blockedReason']),
    );
    final role = a['serverRole'];
    final roleChip = agentServerRoleChip(role, deletedAt: a['deletedAt']);
    final pending =
        a['machineId'] is String && widget.machines == null && !external;
    final m = machine;
    final creator = a['creator'];
    final config = RuntimeConfig.fromAgent(a);
    final runtime = config.runtime;
    final env = {
      if (a['envVars'] is Map)
        for (final e in (a['envVars'] as Map).entries) '${e.key}': '${e.value}',
    };
    final statusRow = a['deletedAt'] == null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AgentStatusChipView(
                key: ValueKey('agent-status-$agentId'),
                chip: statusChip,
                runtimeId: a['runtime'] is String
                    ? a['runtime'] as String
                    : null,
                tooltip: statusChip.tooltip,
                onRetry: _canControlRuntime ? _retryStart : null,
                onChangeModel: widget.actions.onEditRuntime,
                onOpenComputer: widget.actions.onOpenComputer == null
                    ? null
                    : () {
                        if (a['machineId'] case final String id) {
                          widget.actions.onOpenComputer!(id);
                        }
                      },
              ),
              if (toolStuck != null)
                AgentToolStuckNotice(
                  key: ValueKey('agent-tool-stuck-$agentId'),
                  toolStuck: toolStuck,
                  onStop: widget.actions.onStopHostedTurn,
                ),
            ],
          )
        : null;
    final showRecentActivity =
        tabs.contains(AgentDetailTab.activity) && a['deletedAt'] == null;
    final controls = _controls;
    final buttons = <Widget>[
      if (controls.start || controls.stop)
        _actionButton(
          label: controls.stop ? 'Stop agent' : 'Start agent',
          glyph: controls.stop ? RaftGlyph.square : RaftGlyph.play,
          onPressed: widget.busy ? null : widget.actions.onStartStop,
        ),
      if (controls.restartReset)
        _actionButton(
          label: 'Restart / reset',
          glyph: RaftGlyph.rotateCcw,
          onPressed: widget.busy ? null : widget.actions.onRestartReset,
        ),
      _actionButton(
        key: const ValueKey('agent-copy-diagnostic'),
        label: diagnosticCopied
            ? 'Diagnostic info copied'
            : 'Copy diagnostic info',
        glyph: diagnosticCopied ? RaftGlyph.check : RaftGlyph.clipboard,
        onPressed: copyDiagnosticInfo,
      ),
      if (widget.actions.onReportIssue != null)
        _actionButton(
          key: const ValueKey('agent-report-issue'),
          label: 'Report issue',
          glyph: RaftGlyph.bug,
          tone: RaftButtonRecipeVariant.warning,
          onPressed: widget.busy ? null : widget.actions.onReportIssue,
        ),
      if (widget.actions.onDelete != null)
        _actionButton(
          key: const ValueKey('agent-archive-button'),
          label: 'Archive agent',
          glyph: RaftGlyph.archive,
          tone: RaftButtonRecipeVariant.danger,
          onPressed: widget.busy ? null : widget.actions.onDelete,
        ),
    ];
    String runtimeLabel() => runtimeLabelWithStatus(
      context,
      runtime,
      deprecated: deprecatedHere(runtime),
    );
    return ListView(
      key: const Key('fleet-detail'),
      padding: raftScrollPadding(context),
      children: [
        if (agentSourceServerLabel(a, w.server?.id) case final source?)
          RaftPanelSection(
            topBorder: false,
            vertical: 12,
            gap: 4,
            children: [
              RaftSectionEyebrow(raftTextZh(context, 'From', '来自')),
              RaftCssText(
                source,
                style: raftCssText.merge(
                  RaftTypography.heading(
                    t,
                    size: 14,
                    line: 20,
                  ).copyWith(color: t.colors['foreground-strong']),
                ),
              ),
            ],
          ),
        RaftProfileIdentity(
          name: displayName,
          handle: '${a['name'] ?? ''}',
          avatarUrl: agentProfileAvatarUrl(
            w.client.origin,
            a['avatarUrl'] as String?,
          ),
          avatarButton: canEdit,
          onAvatar: canEdit
              ? widget.actions.onEditAvatar
              : a['deletedAt'] == null &&
                    isCustomAgentAvatar(a['avatarUrl'] as String?)
              ? viewAvatar
              : null,
          avatarLabel: canEdit ? null : tr('View avatar'),
          onEditName: canEdit ? widget.actions.onEditName : null,
          statusRow: statusRow == null || showRecentActivity ? null : statusRow,
          minHeight: 66,
        ),
        if (a['deletedAt'] == null && !external && !_bounded)
          AgentComputerOfflineCard(
            controller: w,
            machine: m,
            formatter: agentTimeFormatter(context, w),
            onOpenComputer: widget.actions.onOpenComputer == null
                ? null
                : () => widget.actions.onOpenComputer!('${a['machineId']}'),
          ),
        if (showRecentActivity && statusRow != null)
          AgentRecentActivity(
            key: ValueKey('agent-recent-activity-$agentId'),
            controller: w,
            agentId: agentId,
            activity: _display.activity,
            activityText: _statusText(context),
            status: statusRow,
            onOpenActivity: () => setState(() => tab = AgentDetailTab.activity),
            clock: widget.clock,
          ),
        if (_canManage && w.server?.string('onboardingAgentId') == agentId)
          AgentOnboardingIdentity(
            key: ValueKey('identity-adoption-$agentId'),
            controller: w,
            agentId: agentId,
            identityKey:
                '${a['name']}|${a['displayName']}|${a['description']}|${a['avatarUrl']}',
          ),
        RaftPanelSection(
          topBorder: false,
          vertical: 12,
          children: [
            RaftDescriptionBlock(
              text: '${a['description'] ?? ''}',
              onEdit: canEdit ? widget.actions.onEditDescription : null,
              editKey: const ValueKey('agent-edit-description'),
            ),
          ],
        ),
        if (external && _canManage)
          ExternalAgentSetup(
            key: ValueKey('external-setup-$agentId'),
            controller: w,
            agent: a,
            status: externalStatus,
            statusError: externalStatusError,
            online: _externalPresence().online,
            lastSeenAt: a['lastSeenAt'] as String?,
            clock: widget.clock,
            hostedRuntime: HostedRuntimeSummary.parse(_hostedRuntime),
            onStatus: adoptExternalStatus,
          ),
        if (external && _canManage && _hostedRuntime?['state'] == 'active') ...[
          AgentHostedRuntimeModel(
            key: ValueKey('model-$agentId'),
            controller: w,
            agentId: agentId,
          ),
          if (a['managedByAppInstallId'] == null)
            AgentConnectionsSection(
              key: ValueKey('connections-$agentId'),
              controller: w,
              agentId: agentId,
              agentName: '${a['displayName'] ?? a['name'] ?? ''}',
            ),
          AgentHostedRuntimeUsage(
            key: ValueKey('usage-$agentId'),
            controller: w,
            agentId: agentId,
          ),
        ],
        if (!_bounded)
          RaftPanelSection(
            children: [
              RaftSectionEyebrow(tr('Info')),
              RaftInfoList(
                children: [
                  RaftInfoRow(
                    label: tr('Role'),
                    actions: [
                      RaftInlineIconButton(
                        key: const ValueKey('agent-role-help'),
                        glyph: RaftGlyph.circleHelp,
                        tooltip: tr('Agent Roles'),
                        onPressed: () =>
                            showRaftRolePermissionHelp(context, agent: true),
                      ),
                      if (canEdit && roleChip != null && role != 'owner')
                        RaftInlineIconButton(
                          key: const ValueKey('agent-edit-role'),
                          glyph: RaftGlyph.pencil,
                          tooltip: tr('Edit Role'),
                          onPressed: widget.actions.onEditRole,
                        ),
                    ],
                    child: roleChip == null
                        ? const SizedBox.shrink()
                        : _roleValue(context, roleChip),
                  ),
                  RaftInfoRow(
                    label: tr('Computer'),
                    child: external
                        ? RaftCssText(
                            tr('External runtime'),
                            style: RaftInfoRow.mutedStyleOf(context),
                          )
                        : pending
                        ? const SizedBox.shrink()
                        : m != null
                        ? _profileLink(
                            key: const ValueKey('agent-computer-link'),
                            onPressed: widget.actions.onOpenComputer == null
                                ? null
                                : () => widget.actions.onOpenComputer!(
                                    '${m['id']}',
                                  ),
                            tooltip: '${m['name']}',
                            child: RaftCssText(
                              '${m['name']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: RaftInfoRow.monoStyleOf(context),
                            ),
                          )
                        : archivedMachine != null
                        ? RaftCssText(
                            raftFormat(context, 'Last on {name}', {
                              'name': archivedMachine,
                            }),
                            key: const ValueKey('agent-archived-last-computer'),
                            style: RaftInfoRow.mutedStyleOf(context),
                          )
                        : RaftCssText(
                            tr('No computer assigned'),
                            style: RaftInfoRow.hintStyleOf(context),
                          ),
                  ),
                  if (!external && m != null) ...[
                    RaftInfoRow(
                      label: tr('Computer status'),
                      child: RaftConnectionValue(
                        online: m['status'] == 'online',
                      ),
                    ),
                    RaftInfoRow(
                      label: tr('Computer version'),
                      child: RaftCssText(
                        runLabel(m, context),
                        style: RaftInfoRow.monoStyleOf(context),
                      ),
                    ),
                  ],
                  RaftInfoRow(
                    label: tr('Created'),
                    child: RaftCssText(
                      createdDate(context),
                      style: RaftInfoRow.monoStyleOf(context),
                    ),
                  ),
                  RaftInfoRow(
                    label: tr('Creator'),
                    child: creator is Map
                        ? _profileLink(
                            key: const ValueKey('agent-creator-link'),
                            onPressed:
                                widget.actions.onOpenCreator == null ||
                                    creator['id'] is! String
                                ? null
                                : () => widget.actions.onOpenCreator!(
                                    creator['type'] == 'human'
                                        ? 'human'
                                        : 'agent',
                                    creator['id'] as String,
                                  ),
                            tooltip: nonEmptyOr(
                              creator['displayName'],
                              creator['name'],
                            ),
                            child: RaftCreatorLink(
                              name: nonEmptyOr(
                                creator['displayName'],
                                creator['name'],
                              ),
                              handle: '${creator['name']}',
                              human: creator['type'] == 'human',
                              avatarUrl: creator['avatarUrl'] as String?,
                            ),
                          )
                        : RaftCssText(
                            tr('No creator'),
                            style: RaftInfoRow.hintStyleOf(context),
                          ),
                  ),
                ],
              ),
            ],
          ),
        if (!_bounded && !external)
          RaftPanelSection(
            children: [
              RaftEditableEyebrow(
                tr('Runtime Config'),
                onEdit: canEdit ? widget.actions.onEditRuntime : null,
                editLabel: tr('Edit Runtime Config'),
                editKey: const ValueKey('agent-edit-runtime'),
              ),
              RaftInfoList(
                children: [
                  RaftInfoRow(
                    label: tr('Runtime'),
                    child: runtimeUsageGateChip(
                      controller: w,
                      enabled: canViewRuntimeUsage(w, m),
                      runtimeId: runtime,
                      machineId: '${m?['id'] ?? ''}',
                      label: runtimeLabel(),
                      runtimeVersion: m?['runtimeVersions'] is Map
                          ? (m!['runtimeVersions'] as Map)[runtime] as String?
                          : null,
                      chip: (status) => RaftRecipeBadge(
                        runtimeLabel(),
                        appearance: RaftBadgeRecipeAppearance.soft,
                        variant: RaftBadgeRecipeVariant.information,
                        mono: true,
                        trailing: status,
                      ),
                    ),
                  ),
                  if (deprecatedHere(runtime))
                    RaftBanner(
                      status: RaftBannerRecipeStatus.warning,
                      size: RaftBannerRecipeSize.sm,
                      descriptionWeight: FontWeight.w700,
                      description: tr(
                        'This agent uses a deprecated runtime. It can keep running, but new agents cannot select this runtime.',
                      ),
                    ),
                  RaftInfoRow(
                    label: tr('Model'),
                    child: _modelValue(
                      context,
                      a,
                      config,
                      config.model,
                      runtime,
                    ),
                  ),
                  if (config.supportsReasoning)
                    RaftInfoRow(
                      label: tr('Reasoning'),
                      child: RaftCssText(
                        tr(_reasoningEffortLabel(config.reasoningEffort)),
                      ),
                    ),
                  if (config.supportsFastMode)
                    RaftInfoRow(
                      label: tr('Mode'),
                      child: RaftCssText(
                        tr(config.fastMode ? 'Fast mode' : 'Default'),
                      ),
                    ),
                  if (runtime == 'claude')
                    for (final (label, value) in [
                      ('Provider', config.providerApiUrl),
                      ('Command', config.commandText),
                    ])
                      RaftInfoRow(
                        key: ValueKey('agent-runtime-${label.toLowerCase()}'),
                        label: tr(label),
                        child: RaftCssText(
                          value.isEmpty ? tr('Default') : value,
                          style: value.isEmpty
                              ? RaftInfoRow.hintStyleOf(context)
                              : RaftInfoRow.monoStyleOf(context),
                        ),
                      ),
                ],
              ),
              if (RaftAgentFields(a).modelDefaultsReported == true)
                const AgentModelLimitsWarning(),
              if (env.isNotEmpty) RaftEnvVarsBlock(vars: env),
            ],
          ),
        if (_canViewPrivate && a['deletedAt'] == null)
          AgentSkillsSection(controller: w, agentId: agentId),
        if (widget.actions.canMigrate && canEdit && !external)
          AgentMigrationSection(
            controller: w,
            agent: a,
            machines: widget.machines ?? const [],
            now: widget.clock,
          ),
        if (widget.actions.canShowCloudArrival &&
            canEdit &&
            external &&
            _hostedRuntime != null)
          AgentMigrationSection(
            key: ValueKey('cloud-arrival-$agentId'),
            controller: w,
            agent: a,
            machines: widget.machines ?? const [],
            now: widget.clock,
            arrivalOnly: true,
          ),
        if (a['deletedAt'] != null && _canViewPrivate)
          AgentArchiveSection(
            controller: w,
            agentId: agentId,
            canManage: !_bounded && widget.actions.canArchive,
          ),
        if (canEdit && buttons.isNotEmpty)
          RaftPanelSection(
            children: [
              RaftSectionEyebrow(tr('Actions')),
              RaftGapColumn(children: buttons),
            ],
          ),
      ],
    );
  }
}

abstract class _AgentTabSnapshot {
  bool loaded = false;
}

class _ChatSnapshot extends _AgentTabSnapshot {
  List<Map<String, dynamic>> channels = [], dms = [];
  // ignore: raft_lints/avoid_imperative_notice_state -- Rewritten (null on success) by every reload of the chat tab snapshot, which is keyed by agent and server.
  String? channelsError, dmsError;
}

class _RemindersSnapshot extends _AgentTabSnapshot {
  List<Map<String, dynamic>> reminders = [];
}

class _WorkspaceSnapshot extends _AgentTabSnapshot {
  final children = <String, List<Map<String, dynamic>>>{};
  final expanded = <String>{};
  bool showHidden = false;
  String? openFile, openContent;
  final truncation = <String, ({int shown, int? omitted})>{};

  /// Last read per file (`/workspace-files/read` body), shown at once when the
  final contents = <String, Map<String, dynamic>>{};
  Map<String, dynamic>? openMeta;
}

mixin _AgentTabLoader<T extends StatefulWidget> on State<T> {
  WorkspaceController get w;
  int _ticket = 0;
  late bool loading = !hasContent;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when reload() starts, set only for a current ticket and only when nothing is on screen; the tab is keyed by agent.
  String? loadError;
  bool tabActive = true, reloadWhenActive = false;
  String get loadFailedFallback => raftGenericErrorText;
  bool get hasContent;
  Future<void> fetch();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasActive = tabActive;
    tabActive = TickerMode.valuesOf(context).enabled;
    if (tabActive && (!wasActive || reloadWhenActive)) {
      reloadWhenActive = false;
      unawaited(reload());
    }
  }

  Future<void> reload() async {
    if (!tabActive) {
      reloadWhenActive = true;
      return;
    }
    final ticket = ++_ticket;
    setState(() {
      loading = !hasContent;
      loadError = null;
    });
    try {
      await fetch();
      if (mounted && ticket == _ticket) setState(() => loading = false);
    } catch (e) {
      if (!mounted || ticket != _ticket) return;
      setState(() {
        loading = false;
        loadError = hasContent
            ? null
            : userErrorText(
                e,
                fallback: loadFailedFallback,
                where: 'agent tab load',
              );
      });
    }
  }
}

/// `/agents/:id/agent-dms`).
class AgentChatTab extends StatefulWidget {
  const AgentChatTab({
    super.key,
    required this.controller,
    required this.agentId,
    this.clock,
    this.onOpenChannel,
  });
  final WorkspaceController controller;
  final String agentId;
  final DateTime Function()? clock;
  final ValueChanged<String>? onOpenChannel;

  @override
  State<AgentChatTab> createState() => _AgentChatTabState();
}

class _AgentChatTabState extends State<AgentChatTab> with _AgentTabLoader {
  @override
  WorkspaceController get w => widget.controller;
  late final _ChatSnapshot snapshot = w.agentTabCache.putIfAbsent(
    'chat/${widget.agentId}',
    _ChatSnapshot.new,
  ) as _ChatSnapshot;
  @override
  bool get hasContent => snapshot.loaded;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  Future<void> fetch() async {
    Object? channelsFailure, dmsFailure, channelsResult, dmsResult;
    await Future.wait([
      w
          .query('/agents/${widget.agentId}/channels')
          .then<void>(
            (v) => channelsResult = v,
            onError: (Object e) => channelsFailure = e,
          ),
      w
          .query('/agents/${widget.agentId}/agent-dms')
          .then<void>(
            (v) => dmsResult = v,
            onError: (Object e) => dmsFailure = e,
          ),
    ]);
    snapshot
      ..channels = channelsFailure != null
          ? const []
          : _mapRows(channelsResult, 'channels')
      ..dms = dmsFailure != null ? const [] : _mapRows(dmsResult, 'dms')
      ..channelsError = channelsFailure == null
          ? null
          : userErrorText(
              channelsFailure,
              fallback: 'Failed to load agent channels',
              where: 'agent channels',
            )
      ..dmsError = dmsFailure == null
          ? null
          : userErrorText(
              dmsFailure,
              fallback: 'Failed to load agent DMs',
              where: 'agent dms',
            )
      ..loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    if (!hasContent) {
      return RaftPanelMessage(
        raftText(context, loadError ?? 'Loading profile…'),
        action: loadError == null
            ? null
            : RaftButton(label: raftText(context, 'Retry'), onPressed: reload),
      );
    }
    final origin = w.client.origin;
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    return ListenableBuilder(
      listenable: w.services.entityDirectory,
      builder: (context, _) => _chatView(origin, chinese),
    );
  }

  Widget _chatView(String origin, bool chinese) => RaftAgentChatView(
    channelsError: snapshot.channelsError,
    dmsError: snapshot.dmsError,
    channels: [
      for (final c in snapshot.channels)
        if (c['archivedAt'] == null)
          RaftAgentChannelRow(
            id: '${c['id']}',
            name: '${c['name'] ?? c['id']}',
            description: c['description'] as String?,
            type: '${c['type'] ?? 'channel'}',
            activityMuted: c['activityMuted'] == true,
            muteFromSeq: c['muteFromSeq'],
            onTap: widget.onOpenChannel == null
                ? null
                : () => widget.onOpenChannel!('${c['id']}'),
          ),
    ],
    dms: [
      for (final d in snapshot.dms)
        RaftAgentDmRow(
          id: '${d['id']}',
          name: '${d['peerDisplayName'] ?? d['peerName'] ?? d['id']}',
          handle: '@${d['peerName'] ?? ''}',
          avatar: ChannelCandidateAvatar(
            candidate: ChannelMemberCandidate(
              kind: 'agent',
              id: '${d['peerId'] ?? d['id']}',
              name: '${d['peerName'] ?? ''}',
              displayName: d['peerDisplayName'] as String?,
              avatarUrl: liveAgentDmPeerAvatarUrl(w, d),
            ),
            avatarContext: RaftMountedAvatarContext.previewMini,
            origin: origin,
          ),
          timestamp: resourceRelativeTime(
            '${d['lastMessageAt'] ?? d['createdAt']}',
            now: widget.clock?.call(),
            chinese: chinese,
          ),
          preview: (d['lastMessagePreview'] as String?)?.isNotEmpty == true
              ? d['lastMessagePreview'] as String
              : null,
        ),
    ],
  );
}

class AgentRemindersTab extends StatefulWidget {
  const AgentRemindersTab({
    super.key,
    required this.controller,
    required this.agentId,
    this.clock,
    this.onOpenMessage,
  });
  final WorkspaceController controller;
  final String agentId;
  final DateTime Function()? clock;

  /// Opens the message a reminder was set from, given its `msgPermalink`.
  final ValueChanged<String>? onOpenMessage;

  @override
  State<AgentRemindersTab> createState() => _AgentRemindersTabState();
}

class _AgentRemindersTabState extends State<AgentRemindersTab>
    with _AgentTabLoader {
  @override
  WorkspaceController get w => widget.controller;
  late final _RemindersSnapshot snapshot = w.agentTabCache.putIfAbsent(
    'reminders/${widget.agentId}',
    _RemindersSnapshot.new,
  ) as _RemindersSnapshot;
  @override
  String get loadFailedFallback => 'Failed to load reminders';
  @override
  bool get hasContent => snapshot.loaded;
  StreamSubscription<RaftEvent>? events;

  @override
  void initState() {
    super.initState();
    reload();
    events = w.client.events.listen(_event);
  }

  @override
  void dispose() {
    events?.cancel();
    super.dispose();
  }

  void _event(RaftEvent e) {
    if (e.name == 'connected') {
      reload();
      return;
    }
    final p = e.payload;
    if (p is! Map) return;
    switch (e.name) {
      case 'reminder:fired' || 'reminder:canceled':
        if (p['ownerAgentId'] != widget.agentId) return;
        final next = e.name == 'reminder:fired' ? p['nextFireAt'] : null;
        setState(() {
          snapshot.reminders = next is String
              ? [
                  for (final r in snapshot.reminders)
                    r['reminderId'] == p['reminderId']
                        ? {...r, 'fireAt': next}
                        : r,
                ]
              : snapshot.reminders
                    .where((r) => r['reminderId'] != p['reminderId'])
                    .toList();
        });
      case 'reminder:scheduled' || 'reminder:updated':
        final r = p['reminder'];
        if (r is! Map || r['ownerAgentId'] != widget.agentId) return;
        setState(() {
          snapshot.reminders = [
            ...snapshot.reminders.where(
              (x) => x['reminderId'] != r['reminderId'],
            ),
            if (r['status'] == 'scheduled') Map<String, dynamic>.from(r),
          ]..sort((a, b) => '${a['fireAt']}'.compareTo('${b['fireAt']}'));
        });
    }
  }

  @override
  Future<void> fetch() async {
    final result = await w.query(
      '/reminders',
      query: {'ownerAgentId': widget.agentId, 'status': 'scheduled'},
    );
    snapshot
      ..reminders = _mapRows(result, 'reminders')
      ..loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    final f = agentTimeFormatter(context, w);
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    return RaftReminderListView(
      loading: loading,
      error: loadError,
      onRetry: reload,
      reminders: [
        for (final r in snapshot.reminders)
          RaftReminderItem(
            title: '${r['title'] ?? ''}',
            relative: resourceRelativeTime(
              '${r['fireAt']}',
              now: widget.clock?.call(),
              chinese: chinese,
            ),
            dateTime: f.shortDateTime(r['fireAt']),
            recurrence: r['recurrence'] is Map
                ? '${(r['recurrence'] as Map)['description'] ?? ''}'
                : null,
            msgRef: r['msgRef'] is String ? r['msgRef'] as String : null,
            onOpenMessage:
                widget.onOpenMessage == null ||
                    r['msgPermalink'] is! String ||
                    (r['msgPermalink'] as String).isEmpty
                ? null
                : () => widget.onOpenMessage!(r['msgPermalink'] as String),
          ),
      ],
    );
  }
}

class AgentWorkspaceTab extends StatefulWidget {
  const AgentWorkspaceTab({
    super.key,
    required this.controller,
    required this.agentId,
    this.hosted = false,
  });
  final WorkspaceController controller;
  final String agentId;
  final bool hosted;

  @override
  State<AgentWorkspaceTab> createState() => _AgentWorkspaceTabState();
}

class _AgentWorkspaceTabState extends State<AgentWorkspaceTab>
    with _AgentTabLoader {
  @override
  WorkspaceController get w => widget.controller;
  late final _WorkspaceSnapshot snapshot = w.agentTabCache.putIfAbsent(
    'workspace/${widget.agentId}',
    _WorkspaceSnapshot.new,
  ) as _WorkspaceSnapshot;
  @override
  String get loadFailedFallback => 'Failed to load files';
  @override
  bool get hasContent => snapshot.loaded;

  final loadingDirs = <String>{};
  String? errorCode;
  int openTicket = 0;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next file opens; set only for the current open ticket and file.
  String? openError;
  bool openLoading = false;
  Map<String, dynamic>? _imageFrom;
  Uint8List? _imageBytes;

  bool get errorFinal =>
      errorCode == 'archive_workspace_unavailable' ||
      errorCode == 'computer_access_revoked';

  String get errorText => switch (errorCode) {
    'archive_workspace_unavailable' => 'This workspace was deleted from its Computer, so there is nothing to browse.',
    'machine_offline' || 'daemon_offline' => 'The Computer that holds this workspace is offline. Files can be browsed again when it reconnects.',
    'computer_access_revoked' => 'Computer access revoked: move the agent to another computer (re-attaching adds a new one)',
    _ => 'Failed to load files',
  };

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<List<Map<String, dynamic>>> list(String dir) async {
    final result = await w.query(
      '/agents/${widget.agentId}/workspace-files',
      query: {
        if (dir.isNotEmpty) 'dirPath': dir,
        'includeHidden': '${snapshot.showHidden}',
      },
    );
    final files = result is Map ? result['files'] : result;
    if (result is Map && result['truncated'] == true) {
      snapshot.truncation[dir] = (
        shown: files is List ? files.length : 0,
        omitted: result['omitted'] is num
            ? (result['omitted'] as num).toInt()
            : null,
      );
    } else {
      snapshot.truncation.remove(dir);
    }
    return _mapRows(files);
  }

  @override
  Future<void> fetch() async {
    final List<Map<String, dynamic>> root;
    try {
      root = await list('');
      errorCode = null;
    } on RaftApiException catch (e) {
      errorCode = e.details['code'] is String
          ? e.details['code'] as String
          : null;
      rethrow;
    }
    final open = snapshot.expanded.toList();
    final refreshed = await Future.wait([
      for (final dir in open)
        list(dir).then<List<Map<String, dynamic>>?>(
          (rows) => rows,
          onError: (Object _) => null,
        ),
    ]);
    snapshot.children[''] = root;
    for (var i = 0; i < open.length; i++) {
      if (refreshed[i] case final rows?) snapshot.children[open[i]] = rows;
    }
    snapshot.loaded = true;
  }

  void toggleHidden() {
    setState(() {
      snapshot
        ..showHidden = !snapshot.showHidden
        ..expanded.clear()
        ..children.clear()
        ..loaded = false
        ..truncation.clear()
        ..openFile = null
        ..openContent = null
        ..openMeta = null;
      openError = null;
    });
    reload();
  }

  Future<void> toggle(String path) async {
    if (snapshot.expanded.remove(path)) {
      setState(() {});
      return;
    }
    setState(() {
      snapshot.expanded.add(path);
      if (snapshot.children[path] == null) loadingDirs.add(path);
    });
    try {
      final rows = await list(path);
      if (mounted) setState(() => snapshot.children[path] = rows);
    } catch (_) {
    } finally {
      if (mounted) setState(() => loadingDirs.remove(path));
    }
  }

  Future<void> open(String path) async {
    final ticket = ++openTicket;
    final known = snapshot.contents[path];
    setState(() {
      snapshot
        ..openFile = path
        ..openMeta = known
        ..openContent = known == null ? '' : '${known['content'] ?? ''}';
      openError = null;
      openLoading = known == null;
    });
    final Object? result;
    try {
      result = await w.query(
        '/agents/${widget.agentId}/workspace-files/read',
        query: {'path': path},
      );
    } catch (e) {
      if (mounted && ticket == openTicket && snapshot.openFile == path) {
        setState(() {
          openLoading = false;
          openError = userErrorText(
            e,
            fallback: 'Failed to load file',
            where: 'agent workspace file',
          );
        });
      }
      return;
    }
    if (!mounted) return;
    final file = result is Map
        ? Map<String, dynamic>.from(result)
        : <String, dynamic>{'content': '$result'};
    snapshot.contents[path] = file;
    if (ticket != openTicket || snapshot.openFile != path) return;
    setState(() {
      snapshot
        ..openMeta = file
        ..openContent = '${file['content'] ?? ''}';
      openLoading = false;
    });
  }

  RaftWorkspaceNode? hint(String dir, int depth) {
    final cut = snapshot.truncation[dir];
    if (cut == null) return null;
    return RaftWorkspaceNode.hint(
      cut.omitted != null
          ? raftFormat(
              context,
              'Showing the first {shown} items; {omitted} more not shown',
              {'shown': cut.shown, 'omitted': cut.omitted},
            )
          : raftFormat(
              context,
              'Showing the first {shown} items; more not shown',
              {'shown': cut.shown},
            ),
      depth: dir.isEmpty ? -1 : depth,
    );
  }

  List<RaftWorkspaceNode> nodes(String dir, int depth) => [
    for (final f
        in snapshot.children[dir] ?? const <Map<String, dynamic>>[]) ...[
      RaftWorkspaceNode(
        name: '${f['name']}',
        depth: depth,
        directory: f['isDirectory'] == true,
        open: snapshot.expanded.contains(f['path']),
        bold: f['name'] == 'memory.md',
        hidden: f['isHidden'] == true,
        selected: f['isDirectory'] != true && snapshot.openFile == f['path'],
        symlinkLabel: f['isDirectory'] != true && f['isSymlink'] == true
            ? raftText(context, 'Link — not opened in the workspace viewer')
            : null,
        onTap: () => f['isDirectory'] == true
            ? toggle('${f['path']}')
            : open('${f['path']}'),
      ),
      if (f['isDirectory'] == true && snapshot.expanded.contains(f['path']))
        if (loadingDirs.contains('${f['path']}'))
          RaftWorkspaceNode.loading(depth: depth + 1)
        else if (snapshot.children['${f['path']}'] != null) ...[
          ...nodes('${f['path']}', depth + 1),
          ?hint('${f['path']}', depth + 1),
        ],
    ],
  ];

  Uint8List? get _openImage {
    final meta = snapshot.openMeta;
    if (meta == null) return null;
    if (identical(meta, _imageFrom)) return _imageBytes;
    _imageFrom = meta;
    _imageBytes = null;
    final content = meta['content'];
    if (meta['binary'] == true &&
        meta['encoding'] == 'base64' &&
        content is String &&
        content.isNotEmpty &&
        '${meta['mimeType'] ?? ''}'.startsWith('image/')) {
      try {
        _imageBytes = base64Decode(content);
      } on FormatException {
        _imageBytes = null;
      }
    }
    return _imageBytes;
  }

  @override
  Widget build(BuildContext context) {
    final path = '~/.slock/agents/${widget.agentId}/';
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final meta = snapshot.openMeta;
    return RaftWorkspaceTreeView(
      preview: snapshot.openFile == null
          ? null
          : RaftWorkspaceFilePreview(
              onBack: wide
                  ? null
                  : () => setState(() => snapshot.openFile = null),
              embedded: true,
              path: snapshot.openFile!,
              content: snapshot.openContent ?? '',
              error: openError,
              loading: openLoading,
              imageBytes: _openImage,
              binary: meta?['binary'] == true,
              sizeLabel: meta?['size'] is num
                  ? workspaceFileSize((meta!['size'] as num).toInt())
                  : null,
              modifiedLabel: meta?['modifiedAt'] == null
                  ? null
                  : agentTimeFormatter(
                      context,
                      w,
                    ).shortDateTime(meta!['modifiedAt']),
            ),
      path: path,
      showPath: !widget.hosted,
      nodes: [...nodes('', 0), ?hint('', 0)],
      loading: loading,
      error: loadError == null ? null : errorText,
      errorFinal: loadError != null && errorFinal,
      showHidden: snapshot.showHidden,
      treeWidth: workspaceTreeWidth.value,
      onTreeWidthChanged: workspaceTreeWidth.save,
      treeResizeLabel: raftText(context, 'Resize file tree'),
      onCopyPath: () => Clipboard.setData(ClipboardData(text: path)),
      onToggleHidden: toggleHidden,
      onRefresh: reload,
    );
  }
}
