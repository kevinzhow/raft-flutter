// The Agents as account-model picker rows (Web v1.71.2
// components/settings/mcpApps/accountModel/mcpModelAgentItems.tsx): in the
// server's order, an App's own bot left out unless it is already ticked so
// it can still be unticked.

import '../data/mcp_account_model_view.dart';

class McpModelAgentItem {
  const McpModelAgentItem({
    required this.agentId,
    required this.name,
    this.avatarUrl,
    this.note,
  });

  final String agentId;
  final String name;
  final String? avatarUrl;

  /// One helper line under the name (who turned the App off for it).
  final String? note;
}

List<McpModelAgentItem> mcpModelAgentItems(
  Iterable<String> agentIds,
  McpModelAgentInfo Function(String) lookup,
  Set<String> ticked, {
  String? Function(String agentId)? note,
}) {
  final items = <McpModelAgentItem>[];
  for (final agentId in agentIds) {
    final agent = lookup(agentId);
    if (agent.appBot && !ticked.contains(agentId)) continue;
    items.add(
      McpModelAgentItem(
        agentId: agentId,
        name: agent.name,
        avatarUrl: agent.avatarUrl,
        note: note?.call(agentId),
      ),
    );
  }
  return items;
}
