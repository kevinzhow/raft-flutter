import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;

import '../data/managed_mcp_apps.dart';
import '../data/mcp_account_model.dart';
import '../data/cause_notice.dart';
import '../data/user_error.dart';
import '../data/web_error.dart';
import '../data/workspace_controller.dart';
import 'mcp_model_agent_app_rows.dart';
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'agent_mcp_access.dart';
import 'management_support.dart';
import 'integrations_views.dart';
import 'second_factor_step_up.dart';

class AgentAppAccessView extends StatefulWidget {
  const AgentAppAccessView({
    super.key,
    required this.controller,
    required this.agentId,
  });
  final WorkspaceController controller;
  final String agentId;
  @override
  State<AgentAppAccessView> createState() => _AgentAppsState();
}

class _AgentAppsState extends ManagementState<AgentAppAccessView> {
  @override
  WorkspaceController get w => widget.controller;
  List<Map<String, dynamic>> access = [], apps = [], events = [];
  List<ManagedMcpAgentApp> mcpApps = [];
  late final _mcpNotice = CauseNotice(scope: () => authority);
  String? get mcpError => _mcpNotice.message;
  set mcpError(String? message) => _mcpNotice.raise(message);
  Map<String, dynamic> agent = {};

  /// Filter chips come from the apps seen so far in the unfiltered list.
  Map<String, String> eventApps = {};
  String? nextCursor, filter;
  bool get manager =>
      w.can('manageExternalAuth') ||
      (agent['creatorType'] == 'user' &&
          agent['creatorId'] == w.client.user?.id);
  String get base => '/integrations/agents/${widget.agentId}';
  @override
  void initState() {
    super.initState();
    startManagement();
  }

  @override
  void clearData() {
    access = [];
    apps = [];
    events = [];
    mcpApps = [];
    mcpError = null;
    _openEvents.clear();
    _payloads.clear();
    _payloadFailures.clear();
    eventApps = {};
    agent = {};
    nextCursor = null;
    filter = null;
  }

  @override
  String get snapshotKey => 'agent-apps:${widget.agentId}';
  @override
  Map<String, Object?> captureSnapshot() => {
    'access': access,
    'apps': apps,
    'mcpApps': mcpApps,
    'events': events,
    'eventApps': eventApps,
    'agent': agent,
    'nextCursor': nextCursor,
    'filter': filter,
  };
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    access = fields['access'] as List<Map<String, dynamic>>;
    apps = fields['apps'] as List<Map<String, dynamic>>;
    mcpApps = fields['mcpApps'] as List<ManagedMcpAgentApp>;
    events = fields['events'] as List<Map<String, dynamic>>;
    eventApps = fields['eventApps'] as Map<String, String>;
    agent = fields['agent'] as Map<String, dynamic>;
    nextCursor = fields['nextCursor'] as String?;
    filter = fields['filter'] as String?;
    return true;
  }

  /// Web `errorText(err, fallback)`: the server's `error` text, else this
  /// action's `agent.apps.*` / `agent.detail.*` message.
  Future<void> _web(String fallback, Future<void> Function() action) =>
      withWebError(fallback, action, where: 'agent apps');

  @override
  Future<void> loadData(int request, int generation) =>
      _web('Failed to load connected apps', () async {
        await Future.wait([
          _loadData(request, generation),
          _loadMcp(generation, authority, request: request),
        ]);
      });

  Future<void> _loadMcp(int generation, String source, {int? request}) async {
    final path = '/mcp/agents/${Uri.encodeComponent(widget.agentId)}';
    bool current() => accepts(generation, request) && source == authority;
    try {
      final result = managementMap(await w.client.get(path));
      if (!current()) return;
      setState(() {
        mcpApps = managementRows(result['servers'])
            .map(ManagedMcpAgentApp.new)
            .toList();
        mcpError = null;
      });
    } catch (failure) {
      if (!current()) return;
      setState(() {
        if (failure is RaftApiException &&
            [401, 403, 404].contains(failure.status)) {
          mcpApps = [];
        }
        mcpError = failure is RaftApiException && failure.status == 404
            ? null
            : "Couldn't load MCP Apps.";
      });
    }
  }

  Future<void> _loadData(int request, int generation) async {
    final agentData = managementMap(
      await w.client.get('/agents/${widget.agentId}'),
    );
    if (!accepts(generation, request)) return;
    final manages =
        w.can('manageExternalAuth') ||
        (agentData['creatorType'] == 'user' &&
            agentData['creatorId'] == w.client.user?.id);
    final results = await Future.wait([
      w.client.get(base),
      if (manages) w.client.get('$base/grantable-apps'),
      // The events are readable by every member who can inspect the agent.
      w.client.get(
        '$base/events',
        query: {'limit': '25', if (filter != null) 'clientId': filter},
      ),
    ]);
    if (!accepts(generation, request)) return;
    agent = agentData;
    access = managementRows(results[0]);
    apps = manages ? managementRows(managementMap(results[1])['apps']) : [];
    final page = managementMap(results[manages ? 2 : 1]);
    events = managementRows(page['events']);
    _seeApps(events);
    nextCursor = page['nextCursor'];
  }

  void _seeApps(List<Map<String, dynamic>> page) {
    if (filter != null) return;
    for (final event in page) {
      final app = managementMap(event['app']);
      eventApps['${app['clientId']}'] = '${app['name']}';
    }
  }

  Future<void> moreEvents() async {
    final cursor = nextCursor,
        generation = w.client.generation,
        sourceAuthority = authority;
    if (cursor == null) return;
    late final Map<String, dynamic> page;
    await _web('Failed to load app events', () async {
      page = managementMap(
        await w.client.get(
          '$base/events',
          query: {
            'limit': '25',
            'before': cursor,
            if (filter != null) 'clientId': filter,
          },
        ),
      );
    });
    if (!accepts(generation) || sourceAuthority != authority) return;
    final ids = events.map((e) => e['id']).toSet();
    events = [
      ...events,
      ...managementRows(page['events']).where((e) => ids.add(e['id'])),
    ];
    _seeApps(managementRows(page['events']));
    nextCursor = page['nextCursor'];
    setState(() {});
  }

  Future<void> grant() async {
    final ungranted = [
      for (final app in mcpApps)
        if (!app.granted) app,
    ];
    if (apps.isEmpty && ungranted.isEmpty) {
      throw const RaftUserError('No apps on this server yet');
    }
    Map<String, dynamic>? selected;
    ManagedMcpAgentApp? selectedMcp;
    final picked = await form(
      'Choose app',
      [
        RaftFormField(
          'clientId',
          'App',
          choices: {
            for (final a in apps) '${a['clientId']}': '${a['name']}',
            for (final app in ungranted) 'mcp:${app.id}': app.name,
          },
        ),
      ],
      (v) async {
        selectedMcp = ungranted
            .where((app) => 'mcp:${app.id}' == v['clientId'])
            .firstOrNull;
        selected = apps
            .where((app) => app['clientId'] == v['clientId'])
            .firstOrNull;
      },
      submit: 'Review Permissions',
    );
    if (!picked || !mounted) return;
    if (selectedMcp case final app?) {
      await _configureMcp(app, granting: true);
      return;
    }
    if (selected == null) return;
    final scopes = managementStrings(selected!['scopes']);
    await form(
      'Grant ${selected!['name']} access',
      [
        RaftFormField(
          'scopes',
          'Granted permissions',
          initial: scopes.join(', '),
          help: scopes
              .map((s) => '$s: ${integrationScopeLabels[s] ?? s}')
              .join('\n'),
          required: true,
          validator: (v) =>
              parseIntegrationScopes(v).any((s) => !scopes.contains(s))
              ? 'Select permissions requested by this app.'
              : null,
        ),
      ],
      (v) => _web('Failed to grant access', () async {
        await w.client.post(
          '$base/grants',
          data: {
            'clientId': selected!['clientId'],
            'scopes': parseIntegrationScopes(v['scopes']!),
          },
        );
      }),
      submit: 'Grant Access',
      description: 'Allow this app to send the approved events or notifications to this agent.',
    );
  }

  Future<void> _configureMcp(
    ManagedMcpAgentApp app, {
    bool granting = false,
  }) async {
    final generation = w.client.generation, source = authority;
    final saved = await scopedRaftModal<bool>(
      form: true,
      // McpAgentConnectionDrawer closes on an outside click; the backdrop's
      // scrollbar would swallow that press before it reached the barrier.
      formScrollbar: false,
      (modal) => AgentMcpAccess(
        workspace: w,
        agentId: widget.agentId,
        app: app,
        granting: granting,
        onSaved: () => Navigator.of(modal).pop(true),
        onClose: () => Navigator.of(modal).pop(false),
      ),
    );
    if (saved == true) {
      await _loadMcp(generation, source);
      if (accepts(generation) && source == authority) saveSnapshot();
    }
  }

  Future<void> _setMcpEnabled(ManagedMcpAgentApp app, bool enabled) async {
    final generation = w.client.generation, source = authority;
    final agentId = Uri.encodeComponent(widget.agentId);
    final appId = Uri.encodeComponent(app.id);
    await ManagedMcpAppsApi(w.client).request(
      'PUT',
      '/mcp/agents/$agentId/assignments/$appId',
      data: {'enabled': enabled},
    );
    await _loadMcp(generation, source);
    if (!mounted || !accepts(generation) || source != authority || !manager) {
      return;
    }
    if (enabled) return;
    showRaftToast(
      context,
      raftFormat(context, 'Revoked {app} for this agent', {'app': app.name}),
      tone: RaftToastRecipeTone.success,
      actionLabel: 'Undo',
      onAction: () {
        if (!accepts(generation) || source != authority || !manager) return;
        run(() => _setMcpEnabled(app, true), refresh: false);
      },
    );
  }

  /// Events whose payload is open under the row (Web `AppEventRow`): the
  /// payload once read, or the failure. The row toggles; a read happens once.
  final Set<String> _openEvents = {};
  final Map<String, Object?> _payloads = {};
  final Map<String, String> _payloadFailures = {};

  Future<void> toggleEvent(Map<String, dynamic> event) async {
    final id = '${event['id']}';
    if (!_openEvents.remove(id)) {
      _openEvents.add(id);
    } else {
      setState(() {});
      return;
    }
    setState(() {});
    if (_payloads.containsKey(id)) return;
    final generation = w.client.generation, sourceAuthority = authority;
    try {
      final value = await w.client.get('$base/events/$id');
      if (!accepts(generation) || sourceAuthority != authority) return;
      _payloads[id] = managementMap(value)['payload'];
    } catch (e) {
      if (!accepts(generation) || sourceAuthority != authority) return;
      _payloadFailures[id] = userErrorText(
        e,
        fallback: 'Failed to load the event',
        where: 'agent app event',
      );
    }
    if (mounted) setState(() {});
  }

  /// The payload under an open event: app-supplied data, shown as inert JSON
  /// text, never as links or markup.
  Widget _payload(BuildContext context, String id) {
    final failure = _payloadFailures[id];
    if (failure != null) return RaftErrorBanner(failure, small: true);
    final t = RaftTokens.of(context);
    return SelectableText(
      _payloads.containsKey(id)
          ? const JsonEncoder.withIndent('  ').convert(_payloads[id])
          : raftText(context, 'Refreshing…'),
      key: ValueKey('app-event-payload-$id'),
      style: RaftPanelText.monoCaption(t),
    );
  }

  Widget _small(
    String label,
    VoidCallback? onPressed, {
    bool selected = false,
  }) => RaftRecipeTextButton(
    label: label,
    // `<Button size="sm" variant="outline"|"default" className="text-[11px]">`.
    variant: selected ? null : RaftButtonRecipeVariant.outline,
    text: RaftButtonText.px11,
    onPressed: onPressed,
  );

  /// AgentAppAccessTab.tsx: `flex-1 overflow-y-auto bg-layer-panel px-5
  /// py-4 space-y-6 theme-brutal:bg-white` with Applications and App events
  /// sections.
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final pending = access.where((i) => i['type'] == 'pending').toList();
    final active = access.where((i) => i['type'] != 'pending').toList();
    final empty = RaftPanelText.muted(t);
    return RaftPanelGroups(
      groups: [
        if (error != null) [RaftErrorBanner(error!, small: true, bold: true)],
        if (pending.isNotEmpty)
          [
            RaftSectionHeader(
              label: raftText(context, 'Pending requests'),
              count: pending.length,
            ),
            for (final item in pending) _accessCard(context, item),
          ],
        [
          RaftSectionHeader(
            label: raftText(context, 'Apps'),
            action: loading
                ? Text(
                    raftText(context, 'Loading apps…'),
                    style: RaftPanelText.caption(t),
                  )
                : manager
                ? RaftRecipeTextButton(
                    label: raftText(context, 'Grant access'),
                    size: RaftButtonRecipeSize.md,
                    onPressed: busy ? null : () => run(grant),
                  )
                : null,
          ),
          if (mcpError case final failure?)
            RaftLoadError(
              failure,
              onRetry: () => _loadMcp(w.client.generation, authority),
            ),
          if (active.isEmpty && !mcpApps.any((app) => app.granted))
            Text(raftText(context, 'No connected apps yet'), style: empty)
          else ...[
            for (final item in active) _accessCard(context, item),
            McpModelAgentAppRows(
              key: ValueKey((
                'mcp-model-agent-apps',
                widget.agentId,
                authority,
              )),
              workspace: w,
              api: McpAccountModelApi(w.client),
              agentId: widget.agentId,
              agentName: '${agent['displayName'] ?? agent['name'] ?? ''}',
              // Today's rows: shown while the Server says the account model
              // is off (its flag off, or the read answers the off refusal).
              fallback: [
                for (final app in mcpApps)
                  if (app.granted) _mcpAccessCard(app),
              ],
            ),
          ],
        ],
        [
          RaftDescribedSectionHeader(
            label: raftText(context, 'App events'),
            description: raftText(
              context,
              "Events apps sent to this agent. They're kept for 30 days after they expire.",
            ),
            action: _small(
              raftText(context, loading ? 'Refreshing…' : 'Refresh'),
              busy || loading ? null : reload,
            ),
          ),
          if (eventApps.length > 1)
            RaftButtonWrap(
              children: [
                _small(raftText(context, 'All Apps'), () {
                  setState(() => filter = null);
                  reload();
                }, selected: filter == null),
                for (final app in eventApps.entries)
                  _small(app.value, () {
                    setState(() => filter = app.key);
                    reload();
                  }, selected: filter == app.key),
              ],
            ),
          if (events.isEmpty && !loading)
            Text(raftText(context, 'No app events yet'), style: empty)
          else
            for (final event in events)
              RaftAccessCard(
                title: '${event['summary']}',
                subtitle:
                    '${managementMap(event['app'])['name']} · ${event['kind']} · ${agentTimeFormatter(context, w).shortDateTime(event['createdAt'])}',
                badge: _eventStatus(context, '${event['status']}'),
                details: [
                  if (_openEvents.contains('${event['id']}'))
                    _payload(context, '${event['id']}'),
                ],
                onTap: () => toggleEvent(event),
              ),
          if (nextCursor != null)
            Align(
              alignment: Alignment.centerLeft,
              child: _small(
                raftText(context, 'Load more'),
                () => run(moreEvents, refresh: false),
              ),
            ),
        ],
      ],
    );
  }

  Widget _mcpAccessCard(ManagedMcpAgentApp app) {
    final connection = app.connection;
    final name = connection['connectionName'] as String?;
    final pinned = connection['mode'] == 'pinned';
    final status = switch ((
      connection['status'],
      connection['connectionMissing'],
    )) {
      ('disabled', _) => 'Disabled on this server',
      (_, true) => 'No connection',
      ('login_required', _) => 'Needs sign-in',
      ('authorization_expired', _) => 'Authorization expired',
      _ => 'Active',
    };
    final connectionLabel = switch ((
      app.auth,
      connection['connectionMissing'],
    )) {
      (McpAuthKind.none, _) => raftText(context, 'No connection needed'),
      (_, true) => raftText(context, 'No connection selected'),
      _ when name == null => raftText(
        context,
        pinned ? 'Pinned to a connection' : 'Uses the server default',
      ),
      _ => raftFormat(
        context,
        pinned ? 'Pinned to {name}' : 'Uses the server default · {name}',
        {'name': name},
      ),
    };
    return RaftAccessCard(
      key: ValueKey('agent-mcp-app-row-${app.id}'),
      title: app.name,
      subtitle: connectionLabel,
      badge: RaftBadge(
        label: raftText(context, status),
        variant: switch (status) {
          'Active' => RaftBadgeRecipeVariant.success,
          // Switched off for the whole server: nothing here can fix it.
          'Disabled on this server' => RaftBadgeRecipeVariant.muted,
          _ => RaftBadgeRecipeVariant.warning,
        },
      ),
      details: [
        RaftAppEditorFootnote(
          raftText(
            context,
            app.grant == 'person'
                ? 'Granted by a person'
                : 'Granted automatically',
          ),
        ),
        RaftAppEditorFootnote(
          raftFormat(
            context,
            app.toolCount == 1 ? '{count} tool' : '{count} tools',
            {'count': app.toolCount},
          ),
        ),
      ],
      actions: [
        if (manager && app.auth != McpAuthKind.none)
          _small(
            raftText(context, 'Change connection'),
            busy ? null : () => run(() => _configureMcp(app), refresh: false),
          ),
        if (manager)
          _small(
            raftText(context, 'Revoke'),
            busy
                ? null
                : () => run(() => _setMcpEnabled(app, false), refresh: false),
          ),
        if (app.homepage case final homepage?)
          _small(
            raftText(context, 'View service'),
            () => run(() => managementLaunch(homepage), refresh: false),
          ),
      ],
    );
  }

  /// The delivery word beside an event: delivered / queued / expired.
  Widget? _eventStatus(BuildContext context, String status) {
    final label = switch (status) {
      'delivered' => 'Delivered',
      'queued' => 'Queued',
      'expired' => 'Expired',
      _ => null,
    };
    if (label == null) return null;
    return RaftRecipeBadge(
      raftText(context, label),
      variant: switch (status) {
        'delivered' => RaftBadgeRecipeVariant.success,
        'queued' => RaftBadgeRecipeVariant.warning,
        _ => RaftBadgeRecipeVariant.muted,
      },
    );
  }

  Widget _accessCard(BuildContext context, Map<String, dynamic> item) {
    final pending = item['type'] == 'pending';
    final t = RaftTokens.of(context);
    final source = switch (item['grantSource']) {
      'person' => 'Granted by a person',
      'agent_login' => 'Granted when the agent signed in',
      'app_request' => 'Granted automatically to the app',
      _ => null,
    };
    final description = item['clientDescription'];
    final manifest = item['clientAgentManifestUrl'];
    final homepage = item['clientHomepageUrl'];
    return RaftAccessCard(
      title: '${item['clientName']}',
      subtitle: agentTimeFormatter(context, w).shortDateTime(item['createdAt']),
      details: [
        if (!pending && source != null)
          Text(raftText(context, source), style: RaftPanelText.caption(t)),
        if (!pending && description is String && description.isNotEmpty)
          Text(description, style: RaftPanelText.muted(t)),
        if (!pending && manifest is String && manifest.isNotEmpty)
          Text(
            raftFormat(context, 'Agent manifest: {url}', {'url': manifest}),
            style: RaftPanelText.monoCaption(t),
          ),
      ],
      badge: RaftRecipeBadge(
        raftText(context, pending ? 'Pending' : 'Active'),
        variant: pending
            ? RaftBadgeRecipeVariant.warning
            : RaftBadgeRecipeVariant.success,
      ),
      chips: [
        for (final scope in managementStrings(item['scopes']))
          integrationScopeLabels[scope] ?? scope,
      ],
      actions: [
        if (manager && pending) ...[
          _small(
            raftText(context, 'Approve'),
            // Approving an app's access: "Verify it's you" first (Web
            // AgentAppAccessTab, reason agentAccess); deny never asks.
            () => run(
              () => withSecondFactorStepUp(
                context,
                w.client,
                () => _web('Failed to approve the request', () async {
                  await w.client.post(
                    '/integrations/requests/${item['id']}/approve',
                    data: {'remember': true},
                  );
                }),
                reason: StepUpReason.agentAccess,
              ),
            ),
            selected: true,
          ),
          _small(
            raftText(context, 'Deny'),
            () => run(
              () => _web('Failed to deny the request', () async {
                await w.client.post(
                  '/integrations/requests/${item['id']}/deny',
                );
              }),
            ),
          ),
        ] else if (manager)
          _small(
            raftText(context, 'Revoke'),
            () => run(() async {
              await confirm(
                'Revoke App Access',
                'Disconnect ${item['clientName']} from this agent.',
                () => _web('Failed to revoke app access', () async {
                  await w.client.post(
                    '/integrations/grants/${item['id']}/revoke',
                  );
                }),
                submit: 'Revoke App Access',
                cancel: 'Keep Access',
                destructive: true,
              );
            }),
          ),
        if (!pending && homepage is String && homepage.isNotEmpty)
          RaftRecipeTextButton(
            label: raftText(context, 'View service'),
            variant: null,
            onPressed: () =>
                run(() => managementLaunch(homepage), refresh: false),
          ),
      ],
    );
  }
}
