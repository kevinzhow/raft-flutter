// Administration › Agent state history (Web v1.71.2
// features/settings/administration/AgentStateReadsSection.tsx and
// features/agent/stateHistory/StateReadLog.tsx): read-only audit log of
// agent state-history reads on this server. Owners and admins only; 403 hides
// the section.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_state_read_log.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'administration_support.dart' show adminRegion;
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'icu_message.dart';
import 'management_support.dart'
    show pageIdentity, readPageSnapshot, writePageSnapshot;

const _snapshotKey = 'admin:agent-state-reads';

class AdminAgentStateReadsSection extends StatelessWidget {
  const AdminAgentStateReadsSection({super.key, required this.w});
  final WorkspaceController w;

  @override
  Widget build(BuildContext context) {
    final server = w.server;
    if (server == null || !canSeeServerStateReads(server.string('role'))) {
      return const SizedBox.shrink();
    }
    return _AdminAgentStateReadsCard(w: w, serverId: server.id);
  }
}

class _AdminAgentStateReadsCard extends StatefulWidget {
  const _AdminAgentStateReadsCard({required this.w, required this.serverId});
  final WorkspaceController w;
  final String serverId;

  @override
  State<_AdminAgentStateReadsCard> createState() =>
      _AdminAgentStateReadsCardState();
}

class _AdminAgentStateReadsCardState extends State<_AdminAgentStateReadsCard> {
  WorkspaceController get w => widget.w;
  WorkspaceEntityDirectory get directory => w.services.entityDirectory;
  late final AgentStateReadLogController _controller;
  void Function()? _stopWorkspaceEnds;

  Object _scopeIdentity() =>
      (pageIdentity(w), w.client.authenticationGeneration);

  AgentStateReadLogPage? _readCachedPage() {
    final snapshot = readPageSnapshot(w, _snapshotKey);
    if (snapshot?['authGeneration'] != w.client.authenticationGeneration) {
      return null;
    }
    final page = snapshot?['page'];
    return page is AgentStateReadLogPage ? page : null;
  }

  void _writeCachedPage(AgentStateReadLogPage page, Object identity) {
    if (identity != _scopeIdentity()) return;
    writePageSnapshot(w, _snapshotKey, pageIdentity(w), {
      'page': page,
      'authGeneration': w.client.authenticationGeneration,
    });
  }

  void _clearCachedPage(Object identity) {
    if (identity != _scopeIdentity()) return;
    writePageSnapshot(w, _snapshotKey, pageIdentity(w), const {});
  }

  void _bindWorkspaceEnds() {
    _stopWorkspaceEnds?.call();
    _stopWorkspaceEnds = w.client.whenWorkspaceEnds(() {
      _controller.invalidate();
      if (mounted) _bindWorkspaceEnds();
    });
  }

  @override
  void initState() {
    super.initState();
    directory.addListener(_changed);
    directory.ensure(const [WorkspaceEntityKind.agents]);
    _controller = AgentStateReadLogController(
      query: (path, {query}) => w.query(path, query: query),
      serverId: widget.serverId,
      readScopeIdentity: _scopeIdentity,
      initialPage: _readCachedPage(),
      onPageAccepted: _writeCachedPage,
      onForbidden: _clearCachedPage,
    )..addListener(_changed);
    _bindWorkspaceEnds();
    unawaited(_controller.load());
  }

  @override
  void didUpdateWidget(covariant _AdminAgentStateReadsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serverId != widget.serverId ||
        !identical(oldWidget.w, widget.w)) {
      oldWidget.w.services.entityDirectory.removeListener(_changed);
      directory.addListener(_changed);
      directory.ensure(const [WorkspaceEntityKind.agents]);
    }
    if (!identical(oldWidget.w.client, widget.w.client)) {
      _bindWorkspaceEnds();
    }
    final changed = _controller.updateScope(
      query: (path, {query}) => w.query(path, query: query),
      serverId: widget.serverId,
      readScopeIdentity: _scopeIdentity,
      initialPage: _readCachedPage(),
    );
    if (changed) {
      unawaited(_controller.load());
    }
  }

  @override
  void dispose() {
    _stopWorkspaceEnds?.call();
    directory.removeListener(_changed);
    _controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  String _agentLabel(
    Map<String, Map<String, dynamic>> agentsById,
    AgentStateReadAgentRef ref,
  ) {
    final agent = agentsById[ref.id];
    final display = agent?['displayName'];
    if (display is String && display.isNotEmpty) return display;
    final name = agent?['name'];
    if (name is String && name.isNotEmpty) return name;
    return ref.name;
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;
    if (state is AgentStateReadLogForbidden) {
      return const SizedBox.shrink();
    }
    final formatter = agentTimeFormatter(context, w);
    final agentsById = {
      for (final agent in directory.authorAgents)
        if (agent['id'] is String) agent['id'] as String: agent,
    };
    return RaftAdminSection(
      regionKey: adminRegion('agent-state-reads'),
      label: 'Agent state history',
      glyph: RaftGlyph.history,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RaftListRowGroup(
            children: [
              RaftListRow(
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  RaftListRowBody(
                    children: [
                      RaftListRowDescription(
                        "Admin agents can read any agent's states and times on this server; member agents can't. Only states and times, at most 24 hours per read, and every read is listed here.",
                        wrap: true,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: RaftSpace.x4),
          KeyedSubtree(
            key: const ValueKey('state-history-reads'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RaftListRowGroup(
                  children: [
                    RaftListRow(
                      variant: RaftListRowVariant.plain,
                      interactive: false,
                      children: [
                        RaftListRowBody(
                          children: [
                            const RaftListRowTitle('Read log'),
                            if (state is AgentStateReadLogReady &&
                                state.reads.isEmpty)
                              const KeyedSubtree(
                                key: ValueKey('state-history-reads-empty'),
                                child: RaftListRowDescription(
                                  'No reads yet.',
                                  wrap: true,
                                ),
                              ),
                            if (state is AgentStateReadLogLoading)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: RaftSpace.x2,
                                ),
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Semantics(
                                    label: raftText(context, 'Loading…'),
                                    child: const RaftSpinner(
                                      key: ValueKey(
                                        'state-history-reads-loading',
                                      ),
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            if (state is AgentStateReadLogFailed)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: RaftSpace.x2,
                                ),
                                child: RaftBanner(
                                  key: const ValueKey(
                                    'state-history-reads-failed',
                                  ),
                                  status: RaftBannerRecipeStatus.warning,
                                  size: RaftBannerRecipeSize.sm,
                                  description: "Couldn't load the read log.",
                                  action: RaftSettingsRecipeButton(
                                    key: const ValueKey(
                                      'state-history-reads-retry',
                                    ),
                                    label: raftTextKeyed(
                                      context,
                                      'Try again',
                                      'agent.stateHistory.retry',
                                    ),
                                    variant: RaftButtonRecipeVariant.default_,
                                    size: RaftButtonRecipeSize.md,
                                    onPressed: _controller.reload,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (state is AgentStateReadLogReady)
                      for (final read in state.reads)
                        RaftListRow(
                          key: ValueKey('state-history-read-${read.id}'),
                          variant: RaftListRowVariant.plain,
                          interactive: false,
                          children: [
                            RaftListRowBody(
                              children: [
                                RaftListRowTitle(
                                  raftFormat(context, '{reader} → {target}', {
                                    'reader': _agentLabel(
                                      agentsById,
                                      read.reader,
                                    ),
                                    'target': _agentLabel(
                                      agentsById,
                                      read.target,
                                    ),
                                  }),
                                  localize: false,
                                ),
                                RaftListRowDescription(
                                  icuText(
                                    context,
                                    'Read {when} · covered {from} – {to} · {count, plural, one {# state change} other {# state changes}}',
                                    {
                                      'when': formatter.shortDateTime(
                                        read.readAt,
                                      ),
                                      'from': formatter.shortDateTime(
                                        read.from,
                                      ),
                                      'to': formatter.shortDateTime(read.to),
                                      'count': read.eventCount,
                                    },
                                  ),
                                  wrap: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                  ],
                ),
                if (state is AgentStateReadLogReady && state.moreFailed)
                  const Padding(
                    padding: EdgeInsets.only(top: RaftSpace.x2),
                    child: RaftBanner(
                      key: ValueKey('state-history-reads-more-failed'),
                      status: RaftBannerRecipeStatus.warning,
                      size: RaftBannerRecipeSize.sm,
                      description: "Couldn't load more reads.",
                    ),
                  ),
                if (state is AgentStateReadLogReady && state.next != null)
                  Padding(
                    padding: const EdgeInsets.only(top: RaftSpace.x2),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: RaftSettingsRecipeButton(
                        key: const ValueKey('state-history-reads-more'),
                        label: state.loadingMore
                            ? 'Loading…'
                            : 'Show older reads',
                        variant: RaftButtonRecipeVariant.ghost,
                        size: RaftButtonRecipeSize.md,
                        onPressed: state.loadingMore
                            ? null
                            : _controller.loadMore,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
