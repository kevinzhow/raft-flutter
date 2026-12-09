import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../design_primitives.dart';
import '../icons.dart';
import '../localization.dart';
import '../panel_layout.dart';
import '../raft/badge.dart';
import '../raft/ui_tokens.dart';
import '../recipes/badge.g.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'agent_context_view_messages.dart';
import 'agent_context_view_model.dart';
import 'agent_context_view_steps.dart';
import 'agent_context_view_text.dart';

const _prettyJson = JsonEncoder.withIndent('  ');

String _redactionLabel(BuildContext context, DiagnosticRedactionKind kind) {
  final source = switch (kind) {
    DiagnosticRedactionKind.privateKey => 'private key',
    DiagnosticRedactionKind.raftKey => 'Raft key',
    DiagnosticRedactionKind.bearer => 'bearer token',
    DiagnosticRedactionKind.authorization => 'authorization header',
    DiagnosticRedactionKind.vendorKey => 'vendor API key',
    DiagnosticRedactionKind.githubToken => 'GitHub token',
    DiagnosticRedactionKind.awsKey => 'AWS key',
    DiagnosticRedactionKind.googleApiKey => 'Google API key',
    DiagnosticRedactionKind.xaiKey => 'xAI key',
    DiagnosticRedactionKind.jwt => 'JWT',
    DiagnosticRedactionKind.secretAssignment => 'secret value',
    DiagnosticRedactionKind.hexBlob => 'hex blob',
    DiagnosticRedactionKind.urlQuery => 'URL query',
    DiagnosticRedactionKind.urlCredentials => 'URL credentials',
  };
  return raftText(context, source);
}

int _partChars(AgentContextViewPart part) => switch (part) {
  AgentContextViewTextPart(:final text) => text.length,
  AgentContextViewThinkingPart(:final text) => text?.length ?? 0,
  AgentContextViewToolUsePart(:final input) => jsonEncode(input).length,
  AgentContextViewToolResultPart(:final output) => output.length,
  AgentContextViewCompactionPart(:final text) => text?.length ?? 0,
  AgentContextViewImagePart() || AgentContextViewUnknownPart() => 0,
};

int _toolChars(AgentContextViewTool tool) =>
    tool.name.length +
    tool.description.length +
    (tool.inputSchema == null ? 0 : jsonEncode(tool.inputSchema).length);

/// Character totals (UTF-16 units) for each collapsible section of [context].
({int system, int tools, int messages}) agentContextViewSectionChars(
  AgentContextView context,
) {
  var system = 0;
  for (final block in context.system) {
    system += block.text.length;
  }
  var tools = 0;
  for (final tool in context.tools) {
    tools += _toolChars(tool);
  }
  var messages = 0;
  for (final msg in context.messages) {
    for (final part in msg.parts) {
      messages += _partChars(part);
    }
  }
  return (system: system, tools: tools, messages: messages);
}

/// Formats `{count} · {N characters}` for a collapsible section header.
String agentContextViewSectionMeta(
  BuildContext context, {
  required String countLabel,
  required int characters,
}) {
  final charsLabel = agentContextViewFormatIcu(
    context,
    '{count, plural, one {# character} other {# characters}}',
    {'count': characters},
  );
  return raftFormat(context, '{count} · {chars}', {
    'count': countLabel,
    'chars': charsLabel,
  });
}

/// Facts description list (`Runtime`, `Model`, `Tokens`, `Sent to the model`,
/// `Read from`, optional `Contexts kept since`, and `Contents` + badges).
class RaftAgentContextViewFactsSection extends StatelessWidget {
  const RaftAgentContextViewFactsSection({
    super.key,
    required this.contextData,
    this.computerName,
    this.retainedSince,
    this.runtimeDisplayName,
    this.formatMediumDateTime,
    this.formatCompactDate,
  });

  final AgentContextView contextData;
  final String? computerName;
  final String? retainedSince;
  final String Function(String runtime)? runtimeDisplayName;
  final AgentContextViewTimeFormatter? formatMediumDateTime;
  final AgentContextViewTimeFormatter? formatCompactDate;

  @override
  Widget build(BuildContext context) {
    final inset = agentContextViewSurfaceInset(context);
    final unknown = raftTextKeyed(
      context,
      'Unknown',
      'agentContextView.unknown',
    );
    final fmtRuntime =
        runtimeDisplayName ?? agentContextViewDefaultRuntimeDisplayName;
    final fmtMedium =
        formatMediumDateTime ?? agentContextViewDefaultFormatMediumDateTime;
    final fmtCompact =
        formatCompactDate ?? agentContextViewDefaultFormatCompactDate;
    final monoStyle = RaftInfoRow.monoStyleOf(context);

    final redactions = contextData.redactions.entries
        .where((e) => e.value > 0)
        .toList();
    var redactedTotal = 0;
    for (final entry in redactions) {
      redactedTotal += entry.value;
    }

    final totalTokens = contextData.tokens.total;
    final cacheReadTokens = contextData.tokens.cacheRead;
    final tokensLabel = totalTokens == null
        ? unknown
        : cacheReadTokens == null
        ? agentContextViewFormatNumber(context, totalTokens)
        : raftFormat(context, '{total} ({cached} from cache)', {
            'total': agentContextViewFormatNumber(context, totalTokens),
            'cached': agentContextViewFormatNumber(context, cacheReadTokens),
          });

    final sourceLabel =
        contextData.source.version != null &&
            contextData.source.version!.isNotEmpty
        ? raftFormat(context, '{format} {version}', {
            'format': contextData.source.format,
            'version': contextData.source.version!,
          })
        : contextData.source.format;
    final readFromLabel = computerName != null && computerName!.isNotEmpty
        ? raftFormat(context, '{computer} · {source}', {
            'computer': computerName!,
            'source': sourceLabel,
          })
        : sourceLabel;

    final contentsSummary = agentContextViewFormatIcu(
      context,
      '{messages, plural, one {# message} other {# messages}} · '
      '{blocks, plural, =0 {no system prompt} one {system prompt} other {system prompt in # blocks}} · '
      '{tools, plural, one {# tool} other {# tools}}',
      {
        'messages': contextData.messages.length,
        'blocks': contextData.system.length,
        'tools': contextData.tools.length,
      },
    );

    final runtimeText = fmtRuntime(contextData.runtime);
    final modelText = contextData.model ?? unknown;
    final requestAtText = contextData.requestAt != null
        ? fmtMedium(contextData.requestAt!)
        : unknown;
    final keptSinceText = retainedSince != null && retainedSince!.isNotEmpty
        ? fmtCompact(retainedSince!)
        : null;
    final detailsStyle = RaftInfoRow.detailsStyleOf(context);

    return Padding(
      key: const ValueKey('agent-context-view-facts'),
      padding: EdgeInsets.symmetric(horizontal: inset, vertical: RaftSpace.x4),
      child: RaftAgentContextViewDescriptionList(
        items: [
          RaftAgentContextViewDescriptionItem(
            label: raftTextKeyed(
              context,
              'Runtime',
              'agentContextView.fact.runtime',
            ),
            measureText: runtimeText,
            measureStyle: monoStyle,
            child: Text(runtimeText, style: monoStyle),
          ),
          RaftAgentContextViewDescriptionItem(
            label: raftText(context, 'Model'),
            measureText: modelText,
            measureStyle: monoStyle,
            child: Text(modelText, style: monoStyle),
          ),
          RaftAgentContextViewDescriptionItem(
            label: raftText(context, 'Tokens'),
            measureText: tokensLabel,
            measureStyle: monoStyle,
            child: Text(tokensLabel, style: monoStyle),
          ),
          RaftAgentContextViewDescriptionItem(
            label: raftText(context, 'Sent to the model'),
            measureText: requestAtText,
            measureStyle: monoStyle,
            child: Text(requestAtText, style: monoStyle),
          ),
          RaftAgentContextViewDescriptionItem(
            label: raftText(context, 'Read from'),
            measureText: readFromLabel,
            measureStyle: monoStyle,
            child: Text(readFromLabel, style: monoStyle),
          ),
          if (keptSinceText != null)
            RaftAgentContextViewDescriptionItem(
              label: raftText(context, 'Contexts kept since'),
              measureText: keptSinceText,
              measureStyle: monoStyle,
              child: Text(keptSinceText, style: monoStyle),
            ),
          RaftAgentContextViewDescriptionItem(
            label: raftText(context, 'Contents'),
            measureText: contentsSummary,
            measureStyle: detailsStyle,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RaftSpace.x1_5,
              children: [
                Text(contentsSummary),
                if (contextData.compaction.happened)
                  RaftBadge(
                    key: const ValueKey('agent-context-view-compacted'),
                    appearance: RaftBadgeRecipeAppearance.soft,
                    variant: RaftBadgeRecipeVariant.information,
                    label: raftText(context, 'Compacted'),
                  ),
                if (redactedTotal > 0)
                  RaftBadge(
                    key: const ValueKey('agent-context-view-redacted'),
                    appearance: RaftBadgeRecipeAppearance.soft,
                    variant: RaftBadgeRecipeVariant.muted,
                    wrap: true,
                    label: raftFormat(context, '{count} redacted · {kinds}', {
                      'count': redactedTotal,
                      'kinds': agentContextViewFormatList(context, [
                        for (final entry in redactions)
                          raftFormat(context, '{count} {kind}', {
                            'count': entry.value,
                            'kind': _redactionLabel(context, entry.key),
                          }),
                      ]),
                    }),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Header button for a collapsible `PanelSection` (`Section` in
/// `AgentContextViewContent.tsx`).
class RaftAgentContextViewSectionHeader extends StatelessWidget {
  const RaftAgentContextViewSectionHeader({
    super.key,
    required this.title,
    required this.meta,
    required this.open,
    required this.onToggle,
    this.topBorder = true,
    this.bottomPadding = true,
  });

  final String title;
  final String meta;
  final bool open;
  final VoidCallback onToggle;
  final bool topBorder;
  final bool bottomPadding;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final margin = agentContextViewColumnMargin(context);
    return Container(
      padding: EdgeInsets.only(
        top: RaftSpace.x4,
        bottom: bottomPadding ? RaftSpace.x4 : 0,
      ),
      decoration: BoxDecoration(
        border: topBorder
            ? Border(
                top: BorderSide(
                  color: t.ui.lineHairline,
                  width: RaftSpace.hairline,
                ),
              )
            : null,
      ),
      child: Semantics(
        header: true,
        expanded: open,
        child: RaftInteractive(
          onPressed: onToggle,
          builder: (context, state) {
            return Container(
              padding: EdgeInsets.symmetric(
                horizontal: margin,
                vertical: RaftSpace.x2,
              ),
              decoration: BoxDecoration(
                color: state.hovered || state.pressed
                    ? t.ui.fillMuted
                    : agentContextViewTransparent,
                borderRadius: BorderRadius.circular(RaftRadius.chip),
                border: state.focusVisible
                    ? Border.all(color: t.ui.foreground, width: RaftSpace.half)
                    : null,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: RaftSpace.x6),
                child: Row(
                  children: [
                    RaftIcon(
                      open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                      size: 16,
                      color: t.ui.foreground,
                    ),
                    const SizedBox(width: RaftSpace.x2),
                    Expanded(
                      child: Text(
                        title,
                        style: t.scale(
                          t.desktop
                              ? RaftTypeScale.headline
                              : RaftTypeScale.body,
                          weight: FontWeight.w600,
                          color: t.ui.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: RaftSpace.x2),
                    Text(
                      meta,
                      style: t.scale(
                        RaftTypeScale.monoMeta,
                        mono: true,
                        color: t.ui.foregroundMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Collapsible `System prompt` blocks list.
class RaftAgentContextViewSystemBlocks extends StatelessWidget {
  const RaftAgentContextViewSystemBlocks({
    super.key,
    required this.blocks,
    this.onOpenUrl,
  });

  final List<AgentContextViewSystemBlock> blocks;
  final ValueChanged<String>? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final margin = agentContextViewColumnMargin(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(margin, RaftSpace.x2, margin, RaftSpace.x4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x3,
        children: [
          for (var i = 0; i < blocks.length; i++)
            Container(
              key: ValueKey('agent-context-view-system-block-$i'),
              padding: const EdgeInsets.only(left: RaftSpace.x3),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: t.ui.lineSeam, width: RaftSpace.half),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.x1,
                children: [
                  Text(
                    raftFormat(context, 'system[{index}]', {'index': i}),
                    style: t.scale(
                      RaftTypeScale.monoMeta,
                      mono: true,
                      color: t.ui.foregroundHint,
                    ),
                  ),
                  RaftAgentContextViewFoldedText(
                    text: blocks[i].text,
                    markdown: true,
                    onOpenUrl: onOpenUrl,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Collapsible `Tools` declarations list.
class RaftAgentContextViewToolsList extends StatelessWidget {
  const RaftAgentContextViewToolsList({
    super.key,
    required this.tools,
    this.onOpenUrl,
  });

  final List<AgentContextViewTool> tools;
  final ValueChanged<String>? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final margin = agentContextViewColumnMargin(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(margin, RaftSpace.x2, margin, RaftSpace.x4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x2,
        children: [
          for (var i = 0; i < tools.length; i++)
            _ToolDeclarationRow(
              key: ValueKey('${tools[i].name}:$i'),
              tool: tools[i],
              onOpenUrl: onOpenUrl,
            ),
        ],
      ),
    );
  }
}

class _ToolDeclarationRow extends StatefulWidget {
  const _ToolDeclarationRow({super.key, required this.tool, this.onOpenUrl});

  final AgentContextViewTool tool;
  final ValueChanged<String>? onOpenUrl;

  @override
  State<_ToolDeclarationRow> createState() => _ToolDeclarationRowState();
}

class _ToolDeclarationRowState extends State<_ToolDeclarationRow> {
  bool _open = false;
  String? _formattedSchema;

  void _toggle() {
    setState(() {
      _open = !_open;
      if (_open &&
          _formattedSchema == null &&
          widget.tool.inputSchema != null) {
        _formattedSchema = _prettyJson.convert(widget.tool.inputSchema);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x2,
      children: [
        Semantics(
          expanded: _open,
          child: RaftInteractive(
            onPressed: _toggle,
            builder: (context, state) {
              return Row(
                children: [
                  RaftIcon(
                    _open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                    size: 16,
                    color: t.ui.foreground,
                  ),
                  const SizedBox(width: RaftSpace.x2),
                  Expanded(
                    child: Text(
                      widget.tool.name,
                      style: t.scale(
                        RaftTypeScale.callout,
                        mono: true,
                        color: t.ui.foreground,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(left: RaftSpace.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x2,
              children: [
                if (widget.tool.description.isNotEmpty)
                  RaftAgentContextViewFoldedText(
                    text: widget.tool.description,
                    markdown: true,
                    onOpenUrl: widget.onOpenUrl,
                  ),
                if (_formattedSchema == null)
                  RaftAgentContextViewHint(
                    text: raftText(context, 'No input schema kept'),
                  )
                else
                  RaftAgentContextViewCodeCard(
                    title: Text(raftText(context, 'Input schema')),
                    text: _formattedSchema!,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Complete restored context content (`AgentContextViewContent.tsx`): facts,
/// collapsible System prompt and Tools sections, and the Messages timeline.
class RaftAgentContextViewContent extends StatefulWidget {
  const RaftAgentContextViewContent({
    super.key,
    required this.contextData,
    this.computerName,
    this.retainedSince,
    required this.agentName,
    this.agentAvatarUrl,
    this.sentContent,
    this.sentAt,
    this.runtimeDisplayName,
    this.avatarBuilder,
    this.formatMessageTime,
    this.formatMediumDateTime,
    this.formatCompactDate,
    this.onCopyText,
    this.onOpenUrl,
    this.scrollController,
    this.autoScrollToTrigger = true,
  });

  final AgentContextView contextData;
  final String? computerName;
  final String? retainedSince;
  final String agentName;
  final String? agentAvatarUrl;
  final String? sentContent;
  final String? sentAt;
  final String Function(String runtime)? runtimeDisplayName;
  final AgentContextViewAvatarBuilder? avatarBuilder;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final AgentContextViewTimeFormatter? formatMediumDateTime;
  final AgentContextViewTimeFormatter? formatCompactDate;
  final ValueChanged<String>? onCopyText;
  final ValueChanged<String>? onOpenUrl;
  final ScrollController? scrollController;
  final bool autoScrollToTrigger;

  @override
  State<RaftAgentContextViewContent> createState() =>
      _RaftAgentContextViewContentState();
}

class _RaftAgentContextViewContentState
    extends State<RaftAgentContextViewContent> {
  bool _systemOpen = false;
  bool _toolsOpen = false;
  bool _messagesOpen = true;

  @override
  Widget build(BuildContext context) {
    final chars = agentContextViewSectionChars(widget.contextData);
    final sent = widget.sentContent != null && widget.sentAt != null
        ? AgentContextViewSentMessage(
            content: widget.sentContent!,
            createdAt: widget.sentAt!,
          )
        : null;

    final systemMeta = agentContextViewSectionMeta(
      context,
      countLabel: agentContextViewFormatIcu(
        context,
        '{count, plural, one {# block} other {# blocks}}',
        {'count': widget.contextData.system.length},
      ),
      characters: chars.system,
    );
    final toolsMeta = agentContextViewSectionMeta(
      context,
      countLabel: agentContextViewFormatNumber(
        context,
        widget.contextData.tools.length,
      ),
      characters: chars.tools,
    );
    final messagesMeta = agentContextViewSectionMeta(
      context,
      countLabel: agentContextViewFormatNumber(
        context,
        widget.contextData.messages.length,
      ),
      characters: chars.messages,
    );

    return Column(
      key: const ValueKey('agent-context-view-content'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftAgentContextViewFactsSection(
          contextData: widget.contextData,
          computerName: widget.computerName,
          retainedSince: widget.retainedSince,
          runtimeDisplayName: widget.runtimeDisplayName,
          formatMediumDateTime: widget.formatMediumDateTime,
          formatCompactDate: widget.formatCompactDate,
        ),
        RaftAgentContextViewSectionHeader(
          key: const ValueKey('agent-context-view-system-toggle'),
          title: raftText(context, 'System prompt'),
          meta: systemMeta,
          open: _systemOpen,
          onToggle: () => setState(() => _systemOpen = !_systemOpen),
          bottomPadding: !_systemOpen,
        ),
        if (_systemOpen)
          RaftAgentContextViewSystemBlocks(
            blocks: widget.contextData.system,
            onOpenUrl: widget.onOpenUrl,
          ),
        RaftAgentContextViewSectionHeader(
          key: const ValueKey('agent-context-view-tools-toggle'),
          title: raftText(context, 'Tools'),
          meta: toolsMeta,
          open: _toolsOpen,
          onToggle: () => setState(() => _toolsOpen = !_toolsOpen),
          bottomPadding: !_toolsOpen,
        ),
        if (_toolsOpen)
          RaftAgentContextViewToolsList(
            tools: widget.contextData.tools,
            onOpenUrl: widget.onOpenUrl,
          ),
        RaftAgentContextViewSectionHeader(
          key: const ValueKey('agent-context-view-messages-toggle'),
          title: raftText(context, 'Messages'),
          meta: messagesMeta,
          open: _messagesOpen,
          onToggle: () => setState(() => _messagesOpen = !_messagesOpen),
          bottomPadding: !_messagesOpen,
        ),
        if (_messagesOpen)
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x2),
            child: RaftAgentContextViewMessageList(
              context: widget.contextData,
              agentName: widget.agentName,
              agentAvatarUrl: widget.agentAvatarUrl,
              sent: sent,
              avatarBuilder: widget.avatarBuilder,
              formatMessageTime: widget.formatMessageTime,
              onCopyText: widget.onCopyText,
              onOpenUrl: widget.onOpenUrl,
              scrollController: widget.scrollController,
              autoScrollToTrigger: widget.autoScrollToTrigger,
            ),
          ),
      ],
    );
  }
}
