// Web v1.71.2 features/computer/MachinePrivateNetworkSection.tsx: read-only
// summary of private-network grants in force on this Server, shown on a
// Computer's page only (never a raw daemon) and reloaded when its Owner changes.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:raft_ui/raft_ui.dart';

import '../data/computer_private_network_grants.dart';
import '../data/workspace_controller.dart';

class ComputerPrivateNetworkSection extends StatefulWidget {
  const ComputerPrivateNetworkSection({
    super.key,
    required this.controller,
    required this.machine,
  });

  final WorkspaceController controller;
  final Map<String, dynamic> machine;

  @override
  State<ComputerPrivateNetworkSection> createState() =>
      _ComputerPrivateNetworkSectionState();
}

class _ComputerPrivateNetworkSectionState
    extends State<ComputerPrivateNetworkSection> {
  WorkspaceController get w => widget.controller;
  Map<String, dynamic> get m => widget.machine;

  late int _generation = w.client.generation;
  late int _authGeneration = w.client.authenticationGeneration;
  VoidCallback? _stopWorkspaceEnds;
  bool _ended = false;
  int _epoch = 0;
  Object? _key;
  ComputerPrivateNetworkGrants _answer = ComputerPrivateNetworkGrants.none;

  @override
  void initState() {
    super.initState();
    w.addListener(_sync);
    _stopWorkspaceEnds = w.client.whenWorkspaceEnds(_endWorkspace);
    _sync(quiet: true);
  }

  @override
  void didUpdateWidget(ComputerPrivateNetworkSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_sync);
      _stopWorkspaceEnds?.call();
      _generation = w.client.generation;
      _authGeneration = w.client.authenticationGeneration;
      _ended = false;
      w.addListener(_sync);
      _stopWorkspaceEnds = w.client.whenWorkspaceEnds(_endWorkspace);
    }
    _sync(quiet: true);
  }

  @override
  void dispose() {
    w.removeListener(_sync);
    _stopWorkspaceEnds?.call();
    _epoch++;
    super.dispose();
  }

  void _endWorkspace() {
    _ended = true;
    _epoch++;
    _key = null;
    if (_answer.grants.isNotEmpty || _answer.appliesToComputer) {
      _answer = ComputerPrivateNetworkGrants.none;
      if (mounted) setState(() {});
    }
  }

  Object? _computeKey() {
    if (_ended ||
        w.client.generation != _generation ||
        w.client.authenticationGeneration != _authGeneration) {
      return null;
    }
    if (m['isComputer'] != true) return null;
    final serverId = w.server?.id;
    final machineId = m['id'];
    if (serverId == null ||
        serverId.isEmpty ||
        machineId is! String ||
        machineId.isEmpty) {
      return null;
    }
    final owner = m['ownerUserId'];
    final ownerUserId = owner is String && owner.isNotEmpty ? owner : '';
    return (
      w.client,
      serverId,
      machineId,
      ownerUserId,
      w.client.user?.id ?? '',
      w.server?.string('role') ?? '',
    );
  }

  void _sync({bool quiet = false}) {
    final nextKey = _computeKey();
    if (nextKey == _key) return;
    _epoch++;
    _key = nextKey;
    _answer = ComputerPrivateNetworkGrants.none;
    if (!quiet && mounted) setState(() {});
    if (nextKey == null) return;
    final machineId = m['id'] as String;
    unawaited(_load(nextKey, _epoch, machineId));
  }

  Future<void> _load(Object key, int epoch, String machineId) async {
    ComputerPrivateNetworkGrants next = ComputerPrivateNetworkGrants.none;
    try {
      next = await ComputerPrivateNetworkGrantsApi(w.client).read(machineId);
    } catch (_) {
      /* Web hides any failed or 403 read. */
    }
    if (!mounted ||
        _ended ||
        epoch != _epoch ||
        key != _key ||
        w.client.generation != _generation ||
        w.client.authenticationGeneration != _authGeneration) {
      return;
    }
    setState(() => _answer = next);
  }

  String _allowedByText(BuildContext context, PrivateNetworkGrantInForce g) {
    final parsed = DateTime.tryParse(g.updatedAt);
    final date = parsed == null
        ? g.updatedAt
        : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
              .format(parsed.toLocal());
    final by = g.updatedBy;
    return by == null
        ? raftFormat(context, 'Allowed on {date}.', {'date': date})
        : raftFormat(context, 'Allowed by {name} on {date}.', {
            'name': by.name,
            'date': date,
          });
  }

  @override
  Widget build(BuildContext context) {
    if (_answer.grants.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final monoStyle = t
        .scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted)
        .copyWith(fontFamily: t.monoFont);
    return DecoratedBox(
      key: const ValueKey('computer-private-network'),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: computerPanelRule(t))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x5,
          vertical: RaftSpace.x4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x3,
          children: [
            RaftDescribedSectionHeader(
              label: raftText(context, 'Private network access'),
              description: raftText(
                context,
                _answer.appliesToComputer
                    ? 'Agents on this Computer can reach these Apps at private addresses, because its Owner is an owner or admin of this server.'
                    : "Agents on this Computer can't reach these Apps at private addresses. That needs an Owner, set on this page, who is an owner or admin of this server.",
              ),
            ),
            RaftListRowGroup(
              children: [
                for (final grant in _answer.grants)
                  RaftListRow(
                    key: ValueKey(
                      'computer-private-network-grant-${grant.appId}',
                    ),
                    variant: RaftListRowVariant.plain,
                    interactive: false,
                    children: [
                      RaftListRowBody(
                        children: [
                          Text(
                            grant.appName,
                            style: t.scale(
                              RaftTypeScale.subhead,
                              weight: FontWeight.w600,
                              color: t.ui.foreground,
                            ),
                          ),
                          Text(grant.origin, style: monoStyle),
                          RaftListRowDescription(
                            raftFormat(context, 'Address ranges: {ranges}', {
                              'ranges': grant.addressRanges.join(', '),
                            }),
                            wrap: true,
                          ),
                          RaftListRowDescription(
                            _allowedByText(context, grant),
                            wrap: true,
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
