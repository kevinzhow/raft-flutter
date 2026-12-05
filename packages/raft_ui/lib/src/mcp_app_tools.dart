// Web 1.45 McpAppServerSection.tsx McpAppServerOverview, as a member reads
// it: whether the App's MCP server answers and its tools in v6's groups, with
// no Refresh and no Check again (an admin's).
import 'package:flutter/material.dart';

import 'banner.dart';
import 'localization.dart';
import 'name_description_row.dart';
import 'raft/button.dart';
import 'raft/status.dart';
import 'raft/ui_tokens.dart';
import 'settings_applications.dart' show RaftConnectedAppDetailSection;
import 'space.dart';
import 'theme.dart';
import 'token_geometry.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

enum RaftMcpHealth { reachable, unreachable, unknown }

/// What the server says a tool does (its annotations).
enum RaftMcpToolKind { readOnly, writes, unmarked }

typedef RaftMcpAppTool = ({
  String name,
  String? description,
  RaftMcpToolKind kind,
});

/// MCP_APP_TOOL_PREVIEW_COUNT: how many tools show before "Show all".
const _previewCount = 8;

class RaftMcpAppTools extends StatefulWidget {
  const RaftMcpAppTools({
    super.key,
    required this.serverName,
    required this.health,
    required this.toolCount,
    required this.tools,
    this.checked,
    this.error,
  });

  /// Who runs the server (its publisher, else the App's name).
  final String serverName;
  final RaftMcpHealth health;
  final int toolCount;
  final List<RaftMcpAppTool> tools;

  /// When the server was last checked, relative ("3 hours ago").
  final String? checked;

  /// The server's own words for why it didn't answer.
  final String? error;

  @override
  State<RaftMcpAppTools> createState() => _RaftMcpAppToolsState();
}

class _RaftMcpAppToolsState extends State<RaftMcpAppTools> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    String tr(String text) => raftText(context, text);
    final t = RaftTokens.of(context);
    final muted = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    final unreachable = widget.health == RaftMcpHealth.unreachable;
    final checked = widget.checked == null
        ? null
        : raftFormat(context, 'checked {when}', {'when': widget.checked});
    final tools = widget.tools;
    final collapsible = tools.length > _previewCount;
    // The first eight tools across the groups, in order, until Show all.
    var room = collapsible && !expanded ? _previewCount : tools.length;
    final shown =
        <({RaftMcpToolKind kind, int count, List<RaftMcpAppTool> tools})>[];
    for (final kind in RaftMcpToolKind.values) {
      final all = tools.where((tool) => tool.kind == kind).toList();
      if (all.isEmpty || room <= 0) continue;
      shown.add((
        kind: kind,
        count: all.length,
        tools: all.take(room).toList(),
      ));
      room -= all.length;
    }
    return RaftConnectedAppDetailSection(
      key: const ValueKey('mcp-app-server'),
      title: 'Tools',
      description: raftFormat(
        context,
        "Listed as {name}'s MCP server reports them, in its own words.",
        {'name': widget.serverName},
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x3,
        children: [
          if (unreachable)
            RaftBanner(
              key: const ValueKey('mcp-app-unreachable'),
              live: false,
              size: RaftBannerRecipeSize.sm,
              title: tr("Can't reach the server"),
              description: tr(
                "Agents can't use its tools until it answers. An admin can check it again.",
              ),
            )
          else
            Wrap(
              key: const ValueKey('mcp-app-health'),
              spacing: RaftSpace.x2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                RaftStatus(
                  size: RaftStatusSize.sm,
                  presence: widget.health == RaftMcpHealth.reachable
                      ? RaftPresence.online
                      : RaftPresence.offline,
                ),
                Text(
                  tr(switch (widget.health) {
                    RaftMcpHealth.reachable => 'Reachable',
                    _ => 'Not checked yet',
                  }),
                  style: t.scale(
                    RaftTypeScale.callout,
                    weight: FontWeight.w600,
                  ),
                ),
                Text('·', style: muted),
                Text(
                  raftFormat(
                    context,
                    widget.toolCount == 1 ? '{count} tool' : '{count} tools',
                    {'count': widget.toolCount},
                  ),
                  style: t.scale(RaftTypeScale.callout),
                ),
                if (checked != null) ...[
                  Text('·', style: muted),
                  Text(checked, style: t.scale(RaftTypeScale.callout)),
                ],
              ],
            ),
          if (unreachable && (widget.error != null || checked != null))
            Text(
              [?widget.error, ?checked].join('  '),
              key: const ValueKey('mcp-app-health-error'),
              style: muted,
            ),
          for (final group in shown)
            _ToolGroup(
              label: tr(switch (group.kind) {
                RaftMcpToolKind.readOnly => 'Read-only',
                RaftMcpToolKind.writes => 'Makes changes',
                RaftMcpToolKind.unmarked => 'Not marked by the server',
              }),
              count: group.count,
              tools: group.tools,
            ),
          if (collapsible)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RaftButton(
                key: const ValueKey('mcp-app-tools-toggle'),
                uiVariant: RaftButtonVariant.ghost,
                label: expanded
                    ? tr('Show fewer')
                    : raftFormat(context, 'Show all {count}', {
                        'count': tools.length,
                      }),
                onPressed: () => setState(() => expanded = !expanded),
              ),
            ),
        ],
      ),
    );
  }
}

/// One group's card: its name and count, then a row per tool, its name and
/// the first line of what it says it does.
class _ToolGroup extends StatelessWidget {
  const _ToolGroup({
    required this.label,
    required this.count,
    required this.tools,
  });

  final String label;
  final int count;
  final List<RaftMcpAppTool> tools;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hairline = BorderSide(color: t.ui.lineHairline);
    final mono = t.scale(RaftTypeScale.monoMeta, mono: true);
    final note = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    const inset = EdgeInsets.symmetric(horizontal: 14, vertical: RaftSpace.x2);
    return Container(
      key: const ValueKey('mcp-app-tool-group'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.ui.layerCard,
        border: Border.fromBorderSide(hairline),
        borderRadius: t.corner('radius.container', fallback: 10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: inset,
            decoration: BoxDecoration(
              color: t.ui['fill-subtle'],
              border: Border(bottom: hairline),
            ),
            child: Wrap(
              spacing: RaftSpace.x1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  label,
                  style: t.scale(
                    RaftTypeScale.footnote,
                    weight: FontWeight.w600,
                  ),
                ),
                Text('$count', style: mono),
              ],
            ),
          ),
          for (final (index, tool) in tools.indexed)
            Container(
              key: const ValueKey('mcp-app-tool'),
              padding: inset,
              decoration: index == tools.length - 1
                  ? null
                  : BoxDecoration(border: Border(bottom: hairline)),
              child: switch (_firstLine(tool.description)) {
                null => Text(tool.name, style: mono),
                final description => RaftNameDescriptionRow(
                  hasTag: false,
                  gap: RaftSpace.x3,
                  stackGap: RaftSpace.x1,
                  children: [
                    Text(tool.name, style: mono),
                    Text(
                      description,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: note,
                    ),
                  ],
                ),
              },
            ),
        ],
      ),
    );
  }
}

/// A description is written for the model and can run to paragraphs.
String? _firstLine(String? text) {
  final line = text?.trim().split('\n').first.trim();
  return line == null || line.isEmpty ? null : line;
}
