import 'package:raft_client/raft_client.dart';

typedef AccountDeletionNamed = ({String id, String name});

class AccountDeletionAgentGroup {
  const AccountDeletionAgentGroup({
    required this.key,
    required this.server,
    required this.computer,
    required this.agents,
    required this.owner,
    required this.handedOver,
    required this.hasAssistant,
    required this.othersAgents,
  });

  final String key;
  final AccountDeletionServer server;

  final AccountDeletionNamed? computer;

  final List<AccountDeletionAgent> agents;

  final AccountDeletionNamed? owner;

  final int handedOver;
  final bool hasAssistant;

  final List<AccountDeletionNamed> othersAgents;

  AccountDeletionAgentGroup withOwner(AccountDeletionNamed named) =>
      AccountDeletionAgentGroup(
        key: key,
        server: server,
        computer: computer,
        agents: agents,
        owner: named,
        handedOver: handedOver,
        hasAssistant: hasAssistant,
        othersAgents: othersAgents,
      );
}

int _byName(AccountDeletionNamed a, AccountDeletionNamed b) {
  final byName = a.name.compareTo(b.name);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

int _byServer(AccountDeletionServer a, AccountDeletionServer b) {
  final byName = a.name.compareTo(b.name);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

AccountDeletionAgentGroup _group(
  String key,
  AccountDeletionServer server,
  AccountDeletionNamed? computer,
  List<AccountDeletionAgent> agents,
  List<AccountDeletionNamed> others,
) {
  final handed = [
    for (final agent in agents)
      if (agent.outcome == AgentOutcome.transferToOwner) agent,
  ];
  return AccountDeletionAgentGroup(
    key: key,
    server: server,
    computer: computer,
    agents: [...agents]
      ..sort(
        (a, b) => _byName((id: a.id, name: a.name), (id: b.id, name: b.name)),
      ),
    owner: handed.where((a) => a.toUser != null).firstOrNull?.toUser,
    handedOver: handed.length,
    hasAssistant: agents.any(
      (agent) => agent.outcome == AgentOutcome.archivePersonalAssistant,
    ),
    othersAgents: [...others]..sort(_byName),
  );
}

List<AccountDeletionAgentGroup>? accountDeletionAgentGroups(
  AccountDeletionChecklist? checklist, [
  Map<String, String> newOwners = const {},
]) {
  final all = checklist?.agents;
  if (all == null) return null;
  final kept = {
    for (final agent in all)
      if (agent.outcome != AgentOutcome.closesWithServer) agent.id: agent,
  };
  final placed = <String>{};
  final computers = [...?checklist!.computers]
    ..sort((a, b) {
      final server = _byServer(a.server, b.server);
      return server != 0
          ? server
          : _byName((id: a.id, name: a.name), (id: b.id, name: b.name));
    });

  final groups = <AccountDeletionAgentGroup>[];
  for (final computer in computers) {
    final own = <AccountDeletionAgent>[];
    for (final bound in computer.agents) {
      final agent = bound.ownedByMe ? kept[bound.id] : null;
      if (agent != null && !placed.contains(agent.id)) own.add(agent);
    }
    final others = [
      for (final bound in computer.agents)
        if (!bound.ownedByMe) (id: bound.id, name: bound.name),
    ];
    if (own.isEmpty && others.isEmpty) continue;
    placed.addAll(own.map((agent) => agent.id));
    groups.add(
      _group(
        'computer:${computer.id}',
        computer.server,
        (id: computer.id, name: computer.name),
        own,
        others,
      ),
    );
  }

  final byServer = <String, List<AccountDeletionAgent>>{};
  for (final agent in kept.values) {
    if (placed.contains(agent.id)) continue;
    byServer.putIfAbsent(agent.server.id, () => []).add(agent);
  }
  final serverGroups = [
    for (final agents in byServer.values)
      _group(
        'server:${agents.first.server.id}',
        agents.first.server,
        null,
        agents,
        const [],
      ),
  ]..sort((a, b) => _byServer(a.server, b.server));
  return [
    for (final group in [...groups, ...serverGroups])
      if (group.owner == null &&
          group.handedOver > 0 &&
          newOwners.containsKey(group.server.id))
        group.withOwner((id: '', name: newOwners[group.server.id]!))
      else
        group,
  ];
}
