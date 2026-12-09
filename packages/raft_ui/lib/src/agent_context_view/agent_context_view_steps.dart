import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../agent_info_list.dart';
import '../design_primitives.dart';
import '../icons.dart';
import '../localization.dart';
import '../panel_layout.dart';
import '../raft/avatar.dart';
import '../raft/css_box.dart';
import '../raft/status.dart';
import '../raft/ui_tokens.dart';
import '../space.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'agent_context_view_filter.dart';
import 'agent_context_view_model.dart';
import 'agent_context_view_text.dart';

final _termWidthCache =
    raftTextMetricsCache<
      (String, TextStyle, TextDirection, TextScaler),
      double
    >();

/// The sent message preview attached to [RaftAgentContextViewSendStep].
@immutable
final class AgentContextViewSentMessage {
  const AgentContextViewSentMessage({
    required this.content,
    required this.createdAt,
  });

  final String content;
  final String createdAt;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewSentMessage &&
      other.content == content &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(content, createdAt);
}

/// Paired tool result passed into [RaftAgentContextViewToolStep].
@immutable
final class AgentContextViewStepResult {
  const AgentContextViewStepResult({
    required this.part,
    required this.messageIndex,
  });

  final AgentContextViewToolResultPart part;
  final int messageIndex;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewStepResult &&
      other.part == part &&
      other.messageIndex == messageIndex;

  @override
  int get hashCode => Object.hash(part, messageIndex);
}

RaftGlyph _toolGlyph(String toolName) =>
    switch (agentContextViewToolIconKind(toolName)) {
      AgentContextViewToolIconKind.terminal => RaftGlyph.squareTerminal,
      AgentContextViewToolIconKind.file => RaftGlyph.fileText,
      AgentContextViewToolIconKind.edit => RaftGlyph.pencil,
      AgentContextViewToolIconKind.search => RaftGlyph.search,
      AgentContextViewToolIconKind.web => RaftGlyph.globe,
      AgentContextViewToolIconKind.agent => RaftGlyph.bot,
      AgentContextViewToolIconKind.wrench => RaftGlyph.wrench,
    };

String _lineSizeLabel(BuildContext context, String output) {
  if (output.isEmpty) return raftText(context, 'empty');
  return agentContextViewFormatIcu(
    context,
    '{count, plural, one {# line} other {# lines}}',
    {'count': agentContextViewLineCount(output)},
  );
}

/// A tool call card (`ToolCall` in `AgentContextViewToolCall.tsx`): its name +
/// summary (or custom [label]), copyable call ID, and either flat `key: value`
/// argument rows or pretty JSON, folded unless [whole] is true.
class RaftAgentContextViewToolCall extends StatelessWidget {
  const RaftAgentContextViewToolCall({
    super.key,
    required this.part,
    this.whole = false,
    this.label,
    required this.open,
    required this.onToggle,
    this.search,
    this.onCopyText,
    this.currentMatchKey,
  });

  final AgentContextViewToolUsePart part;
  final bool whole;
  final Widget? label;
  final bool open;
  final VoidCallback onToggle;
  final AgentContextViewPartSearch? search;
  final ValueChanged<String>? onCopyText;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final input = agentContextViewToolInput(part);
    final summary = agentContextViewToolSummary(part.input);
    final fold = agentContextViewFoldText(input.text, whole: whole);
    final shown = fold.long && !open ? fold.folded : input.text;
    final callId = part.toolUseId;

    final Widget titleWidget =
        label ??
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: part.toolName,
                style: t.scale(
                  RaftTypeScale.monoMeta,
                  mono: true,
                  color: t.ui.foreground,
                ),
              ),
              if (summary != null)
                TextSpan(
                  text: '  $summary',
                  style: t.scale(
                    RaftTypeScale.caption,
                    color: t.ui.foregroundMuted,
                  ),
                ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );

    final Widget bodyContent = input.entries != null
        ? _ToolArguments(
            text: input.text,
            entries: input.entries!,
            end: shown.length,
            search: search,
            currentMatchKey: currentMatchKey,
          )
        : RaftAgentContextViewHighlightedText(
            text: shown,
            search: search,
            style: t.scale(
              RaftTypeScale.monoCode,
              mono: true,
              color: t.ui.foreground,
            ),
            currentMatchKey: currentMatchKey,
          );

    return RaftAgentContextViewCodeBlock(
      key: const ValueKey('agent-context-view-tool-use'),
      title: titleWidget,
      actions: [
        if (callId != null && callId.isNotEmpty)
          RaftAgentContextViewCopyIconButton(
            key: const ValueKey('agent-context-view-copy-call-id'),
            text: callId,
            copyLabel: raftFormat(context, 'Copy call ID {id}', {'id': callId}),
            copiedLabel: raftText(context, 'Call ID copied'),
            onCopyText: onCopyText,
          ),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          bodyContent,
          if (fold.long)
            RaftAgentContextViewFoldToggle(
              open: open,
              lines: fold.lines,
              onToggle: onToggle,
            ),
        ],
      ),
    );
  }
}

class _ToolArguments extends StatelessWidget {
  const _ToolArguments({
    required this.text,
    required this.entries,
    required this.end,
    required this.search,
    this.currentMatchKey,
  });

  final String text;
  final List<AgentContextViewInputEntry> entries;
  final int end;
  final AgentContextViewPartSearch? search;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final entry in entries)
        if (entry.keyStart < end) entry,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();
    final pattern = search?.pattern;
    final anyKeyHit =
        pattern != null &&
        visible.any(
          (e) => pattern.hasMatch(
            text.substring(
              e.keyStart,
              math.min(e.keyStart + e.key.length, end),
            ),
          ),
        );

    final detailsStyle = RaftInfoRow.detailsStyleOf(context);
    if (!anyKeyHit) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: RaftSpace.x1),
        child: RaftInfoList(
          children: [
            for (final entry in visible)
              RaftInfoRow(
                label: text.substring(
                  entry.keyStart,
                  math.min(entry.keyStart + entry.key.length, end),
                ),
                child: RaftAgentContextViewHighlightedSlice(
                  text: text,
                  start: entry.valueStart,
                  end: math.min(entry.valueStart + entry.value.length, end),
                  search: search,
                  style: detailsStyle,
                  currentMatchKey: currentMatchKey,
                ),
              ),
          ],
        ),
      );
    }

    // Preserve exact RaftInfoList term geometry when a search match lands inside a key.
    final termStyle = RaftInfoRow.termStyleOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    var widest = 0.0;
    for (final entry in visible) {
      final label = text.substring(
        entry.keyStart,
        math.min(entry.keyStart + entry.key.length, end),
      );
      final width = _termWidthCache.putIfAbsent(
        (label, termStyle, direction, scaler),
        () {
          final painter = TextPainter(
            text: TextSpan(text: label, style: termStyle),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final measured = painter.width;
          painter.dispose();
          return measured;
        },
      );
      widest = math.max(widest, width);
    }
    final termWidth = widest.clamp(88.0, 160.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RaftSpace.x1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : RaftSpace.half),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SizedBox(
                    width: termWidth,
                    child: RaftAgentContextViewHighlightedSlice(
                      text: text,
                      start: visible[i].keyStart,
                      end: math.min(
                        visible[i].keyStart + visible[i].key.length,
                        end,
                      ),
                      search: search,
                      style: termStyle,
                      currentMatchKey: currentMatchKey,
                    ),
                  ),
                  const SizedBox(width: RaftSpace.x4),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 32),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: RaftAgentContextViewHighlightedSlice(
                          text: text,
                          start: visible[i].valueStart,
                          end: math.min(
                            visible[i].valueStart + visible[i].value.length,
                            end,
                          ),
                          search: search,
                          style: detailsStyle,
                          currentMatchKey: currentMatchKey,
                        ),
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

/// Unpaired tool result card (`ToolResult` in `AgentContextViewToolCall.tsx`),
/// folded by default to one expandable header line.
class RaftAgentContextViewToolResult extends StatelessWidget {
  const RaftAgentContextViewToolResult({
    super.key,
    required this.part,
    this.call,
    required this.expanded,
    required this.onExpand,
    required this.textOpen,
    required this.onToggleText,
    this.search,
    this.currentMatchKey,
  });

  final AgentContextViewToolResultPart part;
  final AgentContextViewToolUsePart? call;
  final bool expanded;
  final VoidCallback onExpand;
  final bool textOpen;
  final VoidCallback onToggleText;
  final AgentContextViewPartSearch? search;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final toolName = part.toolName ?? call?.toolName;
    final title = toolName != null
        ? raftFormat(
            context,
            part.isError ? 'Error · {tool}' : 'Result · {tool}',
            {'tool': toolName},
          )
        : raftText(context, part.isError ? 'Error' : 'Result');
    final summary = call != null
        ? agentContextViewToolSummary(call!.input)
        : null;
    final preview = expanded || summary != null
        ? ''
        : agentContextViewResultPreview(part.output);
    final pattern = search?.pattern;
    final matches = expanded || pattern == null
        ? 0
        : agentContextViewCountHits(part.output, pattern);

    final header = Semantics(
      expanded: expanded,
      child: RaftInteractive(
        key: const ValueKey('agent-context-view-result-toggle'),
        onPressed: onExpand,
        builder: (context, state) {
          final monoMeta = t.scale(
            RaftTypeScale.monoMeta,
            mono: true,
            color: t.ui.foregroundHint,
          );
          final previewSpans = preview.isEmpty
              ? const <InlineSpan>[]
              : pattern == null
              ? [
                  TextSpan(
                    text: flattenAgentContextViewWhitespace(preview),
                    style: monoMeta.copyWith(color: t.ui.foregroundMuted),
                  ),
                ]
              : agentContextViewBuildHighlightedSpans(
                  context,
                  splitAgentContextViewHits(preview, pattern),
                  search: search,
                  baseStyle: monoMeta.copyWith(color: t.ui.foregroundMuted),
                  show: flattenAgentContextViewWhitespace,
                );
          return Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x3),
            decoration: BoxDecoration(
              color: state.hovered || state.pressed
                  ? t.ui.fillMuted
                  : agentContextViewTransparent,
              borderRadius: BorderRadius.circular(RaftRadius.chip),
              border: state.focusVisible
                  ? Border.all(color: t.ui.foreground, width: RaftSpace.half)
                  : null,
            ),
            child: Row(
              children: [
                RaftIcon(
                  expanded ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                  size: 16,
                  color: t.ui.foregroundHint,
                ),
                const SizedBox(width: RaftSpace.x2),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: monoMeta,
                      children: [
                        TextSpan(text: title),
                        if (summary != null)
                          TextSpan(
                            text: '  $summary',
                            style: t.scale(
                              RaftTypeScale.caption,
                              color: t.ui.foregroundMuted,
                            ),
                          ),
                        if (preview.isNotEmpty) ...[
                          const TextSpan(text: '  '),
                          ...previewSpans,
                          if (part.output.length >
                              agentContextViewToolResultPreviewChars)
                            TextSpan(
                              text: '…',
                              style: monoMeta.copyWith(
                                color: t.ui.foregroundMuted,
                              ),
                            ),
                        ],
                        if (matches > 0)
                          TextSpan(
                            text:
                                '  ${agentContextViewFormatIcu(context, '{count, plural, one {# match} other {# matches}}', {'count': matches})}',
                            style: t.scale(
                              RaftTypeScale.caption,
                              color: t.ui.foreground,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    return RaftAgentContextViewCodeBlock(
      key: const ValueKey('agent-context-view-tool-result'),
      header: header,
      showHeaderBorder: expanded,
      body: expanded
          ? RaftAgentContextViewFoldedText(
              text: part.output,
              mono: true,
              open: textOpen,
              onToggle: onToggleText,
              search: search,
              currentMatchKey: currentMatchKey,
            )
          : null,
    );
  }
}

/// A tool call and its paired result as one expandable timeline step
/// (`AgentContextViewToolStep` in `AgentContextViewToolStep.tsx`).
class RaftAgentContextViewToolStep extends StatelessWidget {
  const RaftAgentContextViewToolStep({
    super.key,
    this.joinTop = false,
    this.joinBottom = false,
    required this.call,
    required this.step,
    required this.result,
    required this.open,
    required this.onToggle,
    required this.inputOpen,
    required this.onToggleInput,
    required this.outputOpen,
    required this.onToggleOutput,
    this.callSearch,
    this.resultSearch,
    this.onCopyText,
    this.currentMatchKey,
  });

  final bool joinTop;
  final bool joinBottom;
  final AgentContextViewToolUsePart call;
  final int? step;
  final AgentContextViewStepResult? result;
  final bool open;
  final VoidCallback onToggle;
  final bool inputOpen;
  final VoidCallback onToggleInput;
  final bool outputOpen;
  final VoidCallback onToggleOutput;
  final AgentContextViewPartSearch? callSearch;
  final AgentContextViewPartSearch? resultSearch;
  final ValueChanged<String>? onCopyText;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hairline = t.ui.lineHairline;
    final summary = agentContextViewToolSummary(call.input);
    final pattern = callSearch?.pattern ?? resultSearch?.pattern;
    final matches = open || pattern == null
        ? 0
        : agentContextViewCountHits(
                agentContextViewToolInput(call).text,
                pattern,
              ) +
              (result != null
                  ? agentContextViewCountHits(result!.part.output, pattern)
                  : 0);
    final failed = result?.part.isError ?? false;
    final sizeLabel = result != null
        ? _lineSizeLabel(context, result!.part.output)
        : raftText(context, 'no result');

    final radius = BorderRadius.vertical(
      top: joinTop ? Radius.zero : const Radius.circular(RaftRadius.control),
      bottom: joinBottom
          ? Radius.zero
          : const Radius.circular(RaftRadius.control),
    );
    final borderSide = BorderSide(color: hairline, width: RaftSpace.hairline);

    return Container(
      key: const ValueKey('agent-context-view-tool-step'),
      decoration: raftSnapBorder(
        context,
        BoxDecoration(
          borderRadius: radius,
          border: Border(
            top: borderSide,
            left: borderSide,
            right: borderSide,
            bottom: joinBottom ? BorderSide.none : borderSide,
          ),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: open,
            child: RaftInteractive(
              key: const ValueKey('agent-context-view-step-toggle'),
              onPressed: onToggle,
              builder: (context, state) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: RaftSpace.x3,
                    vertical: RaftSpace.x2,
                  ),
                  decoration: BoxDecoration(
                    color: state.hovered || state.pressed
                        ? t.ui.fillMuted
                        : agentContextViewTransparent,
                    borderRadius: BorderRadius.circular(RaftRadius.chip),
                    border: state.focusVisible
                        ? Border.all(
                            color: t.ui.foreground,
                            width: RaftSpace.half,
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      RaftIcon(
                        open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                        size: 16,
                        color: t.ui.foreground,
                      ),
                      const SizedBox(width: RaftSpace.x2),
                      if (step != null) ...[
                        Text(
                          agentContextViewFormatNumber(context, step!),
                          style: t
                              .scale(
                                RaftTypeScale.monoMeta,
                                mono: true,
                                color: t.ui.foregroundHint,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        const SizedBox(width: RaftSpace.x2),
                      ],
                      RaftIcon(
                        _toolGlyph(call.toolName),
                        size: 16,
                        color: t.ui.foregroundMuted,
                      ),
                      const SizedBox(width: RaftSpace.x2),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: call.toolName,
                                style: t.scale(
                                  RaftTypeScale.monoMeta,
                                  mono: true,
                                  weight: FontWeight.w600,
                                  color: t.ui.foreground,
                                ),
                              ),
                              if (summary != null)
                                TextSpan(
                                  text: '  $summary',
                                  style: t.scale(
                                    RaftTypeScale.callout,
                                    color: t.ui.foregroundMuted,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (matches > 0) ...[
                        const SizedBox(width: RaftSpace.x2),
                        Text(
                          agentContextViewFormatIcu(
                            context,
                            '{count, plural, one {# match} other {# matches}}',
                            {'count': matches},
                          ),
                          style: t.scale(
                            RaftTypeScale.caption,
                            color: t.ui.foreground,
                          ),
                        ),
                      ],
                      const SizedBox(width: RaftSpace.x2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: RaftSpace.x1_5,
                        children: [
                          if (result != null)
                            RaftStatus(
                              key: const ValueKey(
                                'agent-context-view-step-status',
                              ),
                              size: RaftStatusSize.xs,
                              variant: failed
                                  ? RaftStatusVariant.warning
                                  : RaftStatusVariant.success,
                              semanticLabel: failed
                                  ? raftTextKeyed(
                                      context,
                                      'Failed',
                                      'agentContextView.step.failed',
                                    )
                                  : raftTextKeyed(
                                      context,
                                      'Succeeded',
                                      'agentContextView.step.succeeded',
                                    ),
                            ),
                          Text(
                            sizeLabel,
                            style: t.scale(
                              RaftTypeScale.monoMeta,
                              mono: true,
                              color: t.ui.foregroundHint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (open)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: RaftSpace.x3,
                vertical: RaftSpace.x2,
              ),
              decoration: BoxDecoration(border: Border(top: borderSide)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.x2,
                children: [
                  RaftAgentContextViewToolCall(
                    part: call,
                    label: Text(
                      raftTextKeyed(
                        context,
                        'Input',
                        'agentContextView.step.input',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    open: inputOpen,
                    onToggle: onToggleInput,
                    search: callSearch,
                    onCopyText: onCopyText,
                    currentMatchKey: currentMatchKey,
                  ),
                  if (result != null)
                    _StepOutput(
                      result: result!,
                      open: outputOpen,
                      onToggle: onToggleOutput,
                      search: resultSearch,
                      currentMatchKey: currentMatchKey,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepOutput extends StatelessWidget {
  const _StepOutput({
    required this.result,
    required this.open,
    required this.onToggle,
    required this.search,
    this.currentMatchKey,
  });

  final AgentContextViewStepResult result;
  final bool open;
  final VoidCallback onToggle;
  final AgentContextViewPartSearch? search;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final part = result.part;
    final heading = part.isError
        ? raftText(context, 'Error')
        : raftTextKeyed(context, 'Output', 'agentContextView.step.output');
    final sizeLabel = _lineSizeLabel(context, part.output);

    return RaftAgentContextViewCodeBlock(
      key: const ValueKey('agent-context-view-tool-output'),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: heading),
            TextSpan(
              text: '  $sizeLabel',
              style: t.scale(
                RaftTypeScale.caption,
                color: t.ui.foregroundMuted,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      body: part.output.isNotEmpty
          ? RaftAgentContextViewFoldedText(
              text: part.output,
              mono: true,
              foldTo: agentContextViewToolOutputFoldLines,
              open: open,
              onToggle: onToggle,
              search: search,
              currentMatchKey: currentMatchKey,
            )
          : null,
    );
  }
}

const String _sendCommandName = 'raft message send';

/// Highlighted trigger call that produced the Raft message
/// (`AgentContextViewSendStep` in `AgentContextViewToolStep.tsx`).
class RaftAgentContextViewSendStep extends StatelessWidget {
  const RaftAgentContextViewSendStep({
    super.key,
    required this.call,
    required this.step,
    required this.index,
    required this.sent,
    required this.agentName,
    required this.agentAvatarUrl,
    required this.open,
    required this.onToggle,
    required this.inputOpen,
    required this.onToggleInput,
    this.search,
    this.buildAvatar,
    this.formatMessageTime,
    this.onCopyText,
    this.onOpenUrl,
    this.currentMatchKey,
  });

  final AgentContextViewToolUsePart call;
  final int? step;
  final int index;
  final AgentContextViewSentMessage? sent;
  final String agentName;
  final String? agentAvatarUrl;
  final bool open;
  final VoidCallback onToggle;
  final bool inputOpen;
  final VoidCallback onToggleInput;
  final AgentContextViewPartSearch? search;
  final AgentContextViewAvatarBuilder? buildAvatar;
  final AgentContextViewTimeFormatter? formatMessageTime;
  final ValueChanged<String>? onCopyText;
  final ValueChanged<String>? onOpenUrl;
  final GlobalKey? currentMatchKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final target = agentContextViewSendTarget(call.input);
    final commandShown = open || sent == null;
    final headerTitle = step == null
        ? raftText(context, 'Sent this message')
        : raftFormat(context, 'Step {step} · Sent this message', {
            'step': step,
          });
    final indexLabel = raftFormat(context, '#{index}', {'index': index});
    final renderAvatar = buildAvatar ?? agentContextViewDefaultAvatar;
    final fmtTime =
        formatMessageTime ?? agentContextViewDefaultFormatMessageTime;

    return Semantics(
      label: raftText(context, 'This message was sent by this call'),
      container: true,
      child: Container(
        key: const ValueKey('agent-context-view-trigger'),
        padding: const EdgeInsets.all(RaftSpace.x2),
        decoration: BoxDecoration(
          color: t.ui['info-soft'],
          borderRadius: BorderRadius.circular(
            RaftScale.radius['xl'] ?? RaftRadius.container,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x2,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      headerTitle,
                      style: t.scale(
                        RaftTypeScale.callout,
                        weight: FontWeight.w600,
                        color: t.ui.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: RaftSpace.x2),
                  Text(
                    indexLabel,
                    style: t
                        .scale(
                          RaftTypeScale.monoMeta,
                          mono: true,
                          color: t.ui.foregroundHint,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: t.ui.layerCanvas,
                borderRadius: BorderRadius.circular(RaftRadius.control),
                border: Border.all(
                  color: t.ui.foreground,
                  width: RaftSpace.half,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    key: const ValueKey('agent-context-view-trigger-command'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: RaftSpace.x3,
                      vertical: RaftSpace.x2,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: t.ui.lineHairline,
                          width: RaftSpace.hairline,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        RaftIcon(
                          RaftGlyph.locateFixed,
                          size: 16,
                          color: t.ui.foregroundMuted,
                        ),
                        const SizedBox(width: RaftSpace.x2),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      call.toolName == 'Bash' || target != null
                                      ? _sendCommandName
                                      : call.toolName,
                                  style: t.scale(
                                    RaftTypeScale.monoMeta,
                                    mono: true,
                                    color: t.ui.foreground,
                                  ),
                                ),
                                if (target != null)
                                  TextSpan(
                                    text:
                                        '  ${raftFormat(context, 'to {target}', {'target': target})}',
                                    style: t.scale(
                                      RaftTypeScale.callout,
                                      color: t.ui.foregroundMuted,
                                    ),
                                  ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (sent != null)
                    Padding(
                      key: const ValueKey('agent-context-view-sent-message'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: RaftSpace.x3,
                        vertical: RaftSpace.x2,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          renderAvatar(
                            context,
                            isAgent: true,
                            name: agentName,
                            avatarUrl: agentAvatarUrl,
                            size: RaftAvatarSize.md,
                          ),
                          const SizedBox(width: RaftSpace.x3),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: RaftSpace.x1,
                              children: [
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final gap = math.min(
                                      RaftSpace.x1_5,
                                      constraints.maxWidth,
                                    );
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      spacing: gap,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            agentName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.scale(
                                              RaftTypeScale.subhead,
                                              weight: FontWeight.w700,
                                              color: t.ui.foreground,
                                            ),
                                          ),
                                        ),
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth:
                                                constraints.maxWidth - gap,
                                          ),
                                          child: Text(
                                            fmtTime(sent!.createdAt),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.scale(
                                              RaftTypeScale.monoMeta,
                                              mono: true,
                                              color: t.ui.foregroundHint,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                RaftAgentContextViewMarkdown(
                                  source: sent!.content,
                                  onOpenUrl: onOpenUrl,
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Semantics(
                                    expanded: open,
                                    child: RaftTextLink(
                                      key: const ValueKey(
                                        'agent-context-view-show-command',
                                      ),
                                      label: raftText(
                                        context,
                                        open ? 'Hide command' : 'Show command',
                                      ),
                                      variant: RaftTextLinkVariant.strong,
                                      underlineAtRest: true,
                                      scale: RaftTypeScale.caption,
                                      onPressed: onToggle,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (commandShown)
                    Padding(
                      padding: const EdgeInsets.all(RaftSpace.x2),
                      child: RaftAgentContextViewToolCall(
                        part: call,
                        whole: true,
                        open: inputOpen,
                        onToggle: onToggleInput,
                        search: search,
                        onCopyText: onCopyText,
                        currentMatchKey: currentMatchKey,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
