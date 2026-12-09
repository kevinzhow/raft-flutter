import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:markdown/markdown.dart' as md;

import '../markdown_cjk_emphasis.dart';
import 'agent_context_view_model.dart';
import 'raft_delivery_parse.dart';

/// Debounce delay (ms) before running context search while typing.
const int agentContextViewSearchDebounceMs = 150;

/// Maximum length of a collapsed single-line tool call summary.
const int agentContextViewToolSummaryChars = 160;

/// Characters kept in a folded tool-result preview line.
const int agentContextViewToolResultPreviewChars = 80;

/// Default fold thresholds and limits (`useAgentContextViewFold.ts`).
const int agentContextViewFoldLines = 8;
const int agentContextViewFoldChars = 1200;
const int agentContextViewFoldedLines = 4;
const int agentContextViewFoldedChars = 600;
const int agentContextViewCharsPerFoldedLine = 150;

/// Line fold limit for tool output blocks (yields 12 lines / 1800 chars).
const int agentContextViewToolOutputFoldLines = 12;

/// Message filter pills in the Agent Context View toolbar.
enum AgentContextViewFilter { all, conversation, notices, tools }

/// Key for a message part in fold/search maps.
String agentContextViewPartKey(int messageIndex, int partIndex) =>
    '$messageIndex:$partIndex';

/// Key for one notice segment inside a user message text part.
String agentContextViewNoticeKey(
  int messageIndex,
  int partIndex,
  int segment,
) => '${agentContextViewPartKey(messageIndex, partIndex)}:$segment';

/// Parses and memoizes the Raft delivery of a user text part; null otherwise.
RaftDelivery? agentContextViewDelivery(
  AgentContextViewMessage message,
  AgentContextViewPart part,
) {
  if (message.role == AgentContextViewMessageRole.user &&
      part is AgentContextViewTextPart) {
    return raftDeliveryOfPart(part);
  }
  return null;
}

bool _partShown(
  AgentContextViewFilter filter,
  AgentContextViewMessage message,
  AgentContextViewPart part,
) {
  return switch (filter) {
    AgentContextViewFilter.all => true,
    AgentContextViewFilter.conversation =>
      part is AgentContextViewTextPart &&
          (message.role == AgentContextViewMessageRole.user ||
              message.role == AgentContextViewMessageRole.assistant),
    AgentContextViewFilter.notices =>
      agentContextViewDelivery(message, part) != null,
    AgentContextViewFilter.tools =>
      part is AgentContextViewToolUsePart ||
          part is AgentContextViewToolResultPart,
  };
}

/// Location of a part within [AgentContextView.messages].
@immutable
final class AgentContextViewPartPlace {
  const AgentContextViewPartPlace({
    required this.messageIndex,
    required this.partIndex,
  });

  final int messageIndex;
  final int partIndex;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewPartPlace &&
      other.messageIndex == messageIndex &&
      other.partIndex == partIndex;

  @override
  int get hashCode => Object.hash(messageIndex, partIndex);
}

/// Tool call / tool result pairing (`agentContextViewMessageFilter.ts`).
@immutable
final class AgentContextViewPairs {
  const AgentContextViewPairs({
    required this.absorbedInto,
    required this.resultOf,
    required this.callOf,
  });

  /// Tool-result-only message index -> assistant call message index it folds into.
  final Map<int, int> absorbedInto;

  /// Call part key -> paired result location.
  final Map<String, AgentContextViewPartPlace> resultOf;

  /// Result part key -> paired call part key.
  final Map<String, String> callOf;
}

/// Pairs tool calls with immediately following result-only messages; the trigger
/// send call is never paired.
AgentContextViewPairs agentContextViewPairs(AgentContextView context) {
  final absorbedInto = <int, int>{};
  final resultOf = <String, AgentContextViewPartPlace>{};
  final callOf = <String, String>{};
  final trigger = context.trigger;

  int? head;
  var open = <String, int>{};

  for (
    var messageIndex = 0;
    messageIndex < context.messages.length;
    messageIndex++
  ) {
    final message = context.messages[messageIndex];
    final seenIds = <String>{};
    final isResultsOnly =
        message.role != AgentContextViewMessageRole.assistant &&
        message.parts.isNotEmpty &&
        message.parts.every(
          (part) =>
              part is AgentContextViewToolResultPart &&
              part.toolUseId != null &&
              open.containsKey(part.toolUseId) &&
              seenIds.add(part.toolUseId!),
        );
    if (isResultsOnly && head != null) {
      final callMessage = head;
      absorbedInto[messageIndex] = callMessage;
      for (var partIndex = 0; partIndex < message.parts.length; partIndex++) {
        final part = message.parts[partIndex] as AgentContextViewToolResultPart;
        final id = part.toolUseId!;
        final callPartIndex = open.remove(id);
        if (callPartIndex == null) continue;
        final callKey = agentContextViewPartKey(callMessage, callPartIndex);
        resultOf[callKey] = AgentContextViewPartPlace(
          messageIndex: messageIndex,
          partIndex: partIndex,
        );
        callOf[agentContextViewPartKey(messageIndex, partIndex)] = callKey;
      }
      continue;
    }

    head = null;
    open = <String, int>{};
    if (message.role != AgentContextViewMessageRole.assistant) continue;
    for (var partIndex = 0; partIndex < message.parts.length; partIndex++) {
      final part = message.parts[partIndex];
      final sends =
          trigger != null &&
          trigger.messageIndex == messageIndex &&
          trigger.partIndex == partIndex;
      if (part is AgentContextViewToolUsePart &&
          part.toolUseId != null &&
          part.toolUseId!.isNotEmpty &&
          !sends) {
        open[part.toolUseId!] = partIndex;
      }
    }
    if (open.isNotEmpty) head = messageIndex;
  }

  return AgentContextViewPairs(
    absorbedInto: Map<int, int>.unmodifiable(absorbedInto),
    resultOf: Map<String, AgentContextViewPartPlace>.unmodifiable(resultOf),
    callOf: Map<String, String>.unmodifiable(callOf),
  );
}

/// A message folded into another message's row (a tool result into its call).
@immutable
final class AgentContextViewRowMember {
  const AgentContextViewRowMember({
    required this.messageIndex,
    required this.parts,
  });

  final int messageIndex;
  final List<int> parts;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewRowMember &&
      other.messageIndex == messageIndex &&
      listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(messageIndex, Object.hashAll(parts));
}

/// One displayed row in the filtered messages list.
@immutable
final class AgentContextViewRow {
  const AgentContextViewRow({
    required this.messageIndex,
    required this.parts,
    required this.members,
    required this.last,
  });

  final int messageIndex;
  final List<int> parts;
  final List<AgentContextViewRowMember> members;
  final int last;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewRow &&
      other.messageIndex == messageIndex &&
      listEquals(other.parts, parts) &&
      listEquals(other.members, members) &&
      other.last == last;

  @override
  int get hashCode => Object.hash(
    messageIndex,
    Object.hashAll(parts),
    Object.hashAll(members),
    last,
  );
}

final class _MutableRow {
  _MutableRow(this.messageIndex, this.parts) : last = messageIndex;

  final int messageIndex;
  final List<int> parts;
  final List<AgentContextViewRowMember> members = [];
  int last;

  AgentContextViewRow build() => AgentContextViewRow(
    messageIndex: messageIndex,
    parts: List<int>.unmodifiable(parts),
    members: List<AgentContextViewRowMember>.unmodifiable(members),
    last: last,
  );
}

/// Computes the filtered rows for all four filters in a single pass.
Map<AgentContextViewFilter, List<AgentContextViewRow>> agentContextViewRows(
  AgentContextView context,
  AgentContextViewPairs pairs,
) {
  final rows = <AgentContextViewFilter, List<_MutableRow>>{
    for (final filter in AgentContextViewFilter.values) filter: <_MutableRow>[],
  };

  for (
    var messageIndex = 0;
    messageIndex < context.messages.length;
    messageIndex++
  ) {
    final message = context.messages[messageIndex];
    final head = pairs.absorbedInto[messageIndex];
    for (final filter in AgentContextViewFilter.values) {
      final parts = <int>[];
      for (var partIndex = 0; partIndex < message.parts.length; partIndex++) {
        if (_partShown(filter, message, message.parts[partIndex])) {
          parts.add(partIndex);
        }
      }
      final list = rows[filter]!;
      final previous = list.isEmpty ? null : list.last;
      if (head != null &&
          parts.isNotEmpty &&
          previous != null &&
          previous.messageIndex == head) {
        previous.members.add(
          AgentContextViewRowMember(
            messageIndex: messageIndex,
            parts: List<int>.unmodifiable(parts),
          ),
        );
        previous.last = messageIndex;
        continue;
      }
      if (parts.isNotEmpty || filter == AgentContextViewFilter.all) {
        list.add(_MutableRow(messageIndex, parts));
      }
    }
  }

  return Map<AgentContextViewFilter, List<AgentContextViewRow>>.unmodifiable({
    for (final entry in rows.entries)
      entry.key: List<AgentContextViewRow>.unmodifiable(
        entry.value.map((r) => r.build()),
      ),
  });
}

/// Precomputed rows and message counts for every [AgentContextViewFilter].
@immutable
final class AgentContextViewFiltered {
  const AgentContextViewFiltered({
    required this.pairs,
    required this.rowsByFilter,
    required this.countsByFilter,
  });

  final AgentContextViewPairs pairs;
  final Map<AgentContextViewFilter, List<AgentContextViewRow>> rowsByFilter;
  final Map<AgentContextViewFilter, int> countsByFilter;

  List<AgentContextViewRow> rowsFor(AgentContextViewFilter filter) =>
      rowsByFilter[filter]!;

  int countFor(AgentContextViewFilter filter) => countsByFilter[filter]!;
}

/// Computes pairs, rows, and message counts across all filters.
AgentContextViewFiltered agentContextViewFilter(
  AgentContextView context, {
  AgentContextViewPairs? pairs,
}) {
  final resolvedPairs = pairs ?? agentContextViewPairs(context);
  final rowsByFilter = agentContextViewRows(context, resolvedPairs);
  final countsByFilter = Map<AgentContextViewFilter, int>.unmodifiable({
    for (final entry in rowsByFilter.entries)
      entry.key: agentContextViewMessageCount(entry.value),
  });
  return AgentContextViewFiltered(
    pairs: resolvedPairs,
    rowsByFilter: rowsByFilter,
    countsByFilter: countsByFilter,
  );
}

/// Whether a row starts or ends with a non-trigger tool-use step (for joining
/// consecutive step cards across adjacent rows).
@immutable
final class AgentContextViewRowStepEdges {
  const AgentContextViewRowStepEdges({
    required this.starts,
    required this.ends,
  });

  final bool starts;
  final bool ends;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewRowStepEdges &&
      other.starts == starts &&
      other.ends == ends;

  @override
  int get hashCode => Object.hash(starts, ends);
}

AgentContextViewRowStepEdges agentContextViewRowStepEdges(
  AgentContextView context,
  AgentContextViewRow row,
) {
  bool isStep(int? partIndex) {
    if (partIndex == null) return false;
    final trigger = context.trigger;
    final sends =
        trigger != null &&
        trigger.messageIndex == row.messageIndex &&
        trigger.partIndex == partIndex;
    return !sends &&
        context.messages[row.messageIndex].parts[partIndex]
            is AgentContextViewToolUsePart;
  }

  return AgentContextViewRowStepEdges(
    starts: isStep(row.parts.isEmpty ? null : row.parts.first),
    ends: isStep(row.parts.isEmpty ? null : row.parts.last),
  );
}

/// Counts total messages represented by [rows] (including folded result members).
int agentContextViewMessageCount(List<AgentContextViewRow> rows) {
  var total = 0;
  for (final row in rows) {
    total += 1 + row.members.length;
  }
  return total;
}

/// Returns the index of the row containing [messageIndex] or the first row after
/// it (clamped to the last row); returns -1 when [rows] is empty.
int agentContextViewRowAtOrAfter(
  List<AgentContextViewRow> rows,
  int messageIndex,
) {
  if (rows.isEmpty) return -1;
  var low = 0;
  var high = rows.length;
  while (low < high) {
    final mid = (low + high) >> 1;
    if (rows[mid].last < messageIndex) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return math.min(low, rows.length - 1);
}

// ---------------------------------------------------------------------------
// Timeline turns

/// Side of a grouped timeline turn.
enum AgentContextViewTurnKind { system, user, agent }

/// Consecutive messages from one side in the context timeline.
@immutable
final class AgentContextViewTurn {
  const AgentContextViewTurn({
    required this.kind,
    required this.first,
    required this.last,
    required this.steps,
    required this.fromRaft,
  });

  final AgentContextViewTurnKind kind;
  final int first;
  final int last;
  final int steps;
  final bool fromRaft;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewTurn &&
      other.kind == kind &&
      other.first == first &&
      other.last == last &&
      other.steps == steps &&
      other.fromRaft == fromRaft;

  @override
  int get hashCode => Object.hash(kind, first, last, steps, fromRaft);
}

/// Grouped turns and per-call 1-based step numbering.
@immutable
final class AgentContextViewTimeline {
  const AgentContextViewTimeline({
    required this.turns,
    required this.turnOf,
    required this.stepOf,
  });

  final List<AgentContextViewTurn> turns;
  final List<int> turnOf;
  final Map<String, int> stepOf;
}

AgentContextViewTurnKind _turnKind(AgentContextViewMessage message) {
  return switch (message.role) {
    AgentContextViewMessageRole.assistant ||
    AgentContextViewMessageRole.tool => AgentContextViewTurnKind.agent,
    AgentContextViewMessageRole.system => AgentContextViewTurnKind.system,
    AgentContextViewMessageRole.user =>
      message.parts.isNotEmpty &&
              message.parts.every((p) => p is AgentContextViewToolResultPart)
          ? AgentContextViewTurnKind.agent
          : AgentContextViewTurnKind.user,
  };
}

final class _MutableTurn {
  _MutableTurn(this.kind, this.first) : last = first;

  final AgentContextViewTurnKind kind;
  final int first;
  int last;
  int steps = 0;
  bool fromRaft = false;

  AgentContextViewTurn build() => AgentContextViewTurn(
    kind: kind,
    first: first,
    last: last,
    steps: steps,
    fromRaft: fromRaft,
  );
}

/// Groups consecutive messages into turns and assigns 1-based step numbers per agent turn.
AgentContextViewTimeline agentContextViewTimeline(AgentContextView context) {
  final turns = <_MutableTurn>[];
  final turnOf = <int>[];
  final stepOf = <String, int>{};

  for (
    var messageIndex = 0;
    messageIndex < context.messages.length;
    messageIndex++
  ) {
    final message = context.messages[messageIndex];
    final kind = _turnKind(message);
    var current = turns.isEmpty ? null : turns.last;
    if (current == null || current.kind != kind) {
      current = _MutableTurn(kind, messageIndex);
      turns.add(current);
    }
    current.last = messageIndex;
    turnOf.add(turns.length - 1);
    for (var partIndex = 0; partIndex < message.parts.length; partIndex++) {
      final part = message.parts[partIndex];
      if (part is AgentContextViewToolUsePart &&
          kind == AgentContextViewTurnKind.agent) {
        stepOf[agentContextViewPartKey(messageIndex, partIndex)] =
            ++current.steps;
      } else if (agentContextViewDelivery(message, part) != null) {
        current.fromRaft = true;
      }
    }
  }

  return AgentContextViewTimeline(
    turns: List<AgentContextViewTurn>.unmodifiable(turns.map((t) => t.build())),
    turnOf: List<int>.unmodifiable(turnOf),
    stepOf: Map<String, int>.unmodifiable(stepOf),
  );
}

// ---------------------------------------------------------------------------
// Tool input, summary, icon kind, send target

/// One argument of a flat tool input (`key: value` line).
@immutable
final class AgentContextViewInputEntry {
  const AgentContextViewInputEntry({
    required this.key,
    required this.value,
    required this.keyStart,
    required this.valueStart,
  });

  final String key;
  final String value;
  final int keyStart;
  final int valueStart;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewInputEntry &&
      other.key == key &&
      other.value == value &&
      other.keyStart == keyStart &&
      other.valueStart == valueStart;

  @override
  int get hashCode => Object.hash(key, value, keyStart, valueStart);
}

/// Formatted tool input: either flat `entries` (`key: value` lines) or pretty JSON.
@immutable
final class AgentContextViewToolInput {
  const AgentContextViewToolInput({required this.text, required this.entries});

  final String text;
  final List<AgentContextViewInputEntry>? entries;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewToolInput &&
      other.text == text &&
      listEquals(other.entries, entries);

  @override
  int get hashCode =>
      Object.hash(text, entries == null ? null : Object.hashAll(entries!));
}

const _prettyJson = JsonEncoder.withIndent('  ');

final Expando<AgentContextViewToolInput> _toolInputs =
    Expando<AgentContextViewToolInput>('agentContextViewToolInput');

List<(String, String)>? _flatEntries(Object? input) {
  if (input is! Map) return null;
  if (input.isEmpty) return null;
  final flat = <(String, String)>[];
  for (final entry in input.entries) {
    final key = entry.key;
    if (key is! String) return null;
    final value = entry.value;
    if (value is String) {
      flat.add((key, value));
    } else if (value == null || value is num || value is bool) {
      flat.add((key, value.toString()));
    } else {
      return null;
    }
  }
  return flat;
}

/// Formats and memoizes a tool call's input as flat `key: value` lines or pretty JSON.
AgentContextViewToolInput agentContextViewToolInput(
  AgentContextViewToolUsePart part,
) {
  final cached = _toolInputs[part];
  if (cached != null) return cached;
  final flat = _flatEntries(part.input);
  final AgentContextViewToolInput shown;
  if (flat != null) {
    final entries = <AgentContextViewInputEntry>[];
    final buffer = StringBuffer();
    for (final (key, value) in flat) {
      if (buffer.isNotEmpty) buffer.write('\n');
      final keyStart = buffer.length;
      final valueStart = keyStart + key.length + 2;
      entries.add(
        AgentContextViewInputEntry(
          key: key,
          value: value,
          keyStart: keyStart,
          valueStart: valueStart,
        ),
      );
      buffer
        ..write(key)
        ..write(': ')
        ..write(value);
    }
    shown = AgentContextViewToolInput(
      text: buffer.toString(),
      entries: List<AgentContextViewInputEntry>.unmodifiable(entries),
    );
  } else {
    shown = AgentContextViewToolInput(
      text: _prettyJson.convert(part.input),
      entries: null,
    );
  }
  _toolInputs[part] = shown;
  return shown;
}

final RegExp _collapseWhitespaceRe = RegExp(r'\s+');

/// Extracts a single-line summary (max 160 chars) from a tool input's
/// `description` or first non-empty string argument.
String? agentContextViewToolSummary(Object? input) {
  String? summary;
  if (input is String) {
    summary = input;
  } else if (input is Map) {
    final description = input['description'];
    if (description is String && description.trim().isNotEmpty) {
      summary = description;
    } else {
      for (final value in input.values) {
        if (value is String && value.trim().isNotEmpty) {
          summary = value;
          break;
        }
      }
    }
  }
  if (summary == null) return null;
  final line = summary.replaceAll(_collapseWhitespaceRe, ' ').trim();
  if (line.isEmpty) return null;
  return line.length > agentContextViewToolSummaryChars
      ? line.substring(0, agentContextViewToolSummaryChars)
      : line;
}

/// Icon family for a tool call step (`AgentContextViewToolStep.tsx`).
enum AgentContextViewToolIconKind {
  terminal,
  file,
  edit,
  search,
  web,
  agent,
  wrench,
}

final List<(RegExp, AgentContextViewToolIconKind)> _toolIconMatchers = [
  (
    RegExp(r'^(bash|shell|exec|run|terminal)', caseSensitive: false),
    AgentContextViewToolIconKind.terminal,
  ),
  (
    RegExp(r'^(read|view|cat)', caseSensitive: false),
    AgentContextViewToolIconKind.file,
  ),
  (
    RegExp(r'(edit|write|patch|update)', caseSensitive: false),
    AgentContextViewToolIconKind.edit,
  ),
  (
    RegExp(r'(grep|glob|search|find)', caseSensitive: false),
    AgentContextViewToolIconKind.search,
  ),
  (
    RegExp(r'(web|fetch|url|browser)', caseSensitive: false),
    AgentContextViewToolIconKind.web,
  ),
  (
    RegExp(r'^(agent|task)$', caseSensitive: false),
    AgentContextViewToolIconKind.agent,
  ),
];

/// Resolves the icon kind for [toolName] matching Web's `TOOL_ICONS`.
AgentContextViewToolIconKind agentContextViewToolIconKind(String toolName) {
  for (final (pattern, kind) in _toolIconMatchers) {
    if (pattern.hasMatch(toolName)) return kind;
  }
  return AgentContextViewToolIconKind.wrench;
}

final RegExp _sendTargetRe = RegExp(
  r"""--(?:target|channel)[= ](?:'([^']*)'|"([^"]*)"|(\S+))""",
);

/// Extracts `--target` / `--channel` from a send tool call's `input.command` (or string input).
String? agentContextViewSendTarget(Object? input) {
  final command = input is Map ? input['command'] : input;
  if (command is! String) return null;
  final match = _sendTargetRe.firstMatch(command);
  if (match == null) return null;
  return match.group(1) ?? match.group(2) ?? match.group(3);
}

/// Maps every `tool_use` part with a non-empty `toolUseId` by its id.
Map<String, AgentContextViewToolUsePart> agentContextViewCallsById(
  AgentContextView context,
) {
  final calls = <String, AgentContextViewToolUsePart>{};
  for (final message in context.messages) {
    for (final part in message.parts) {
      if (part is AgentContextViewToolUsePart &&
          part.toolUseId != null &&
          part.toolUseId!.isNotEmpty) {
        calls[part.toolUseId!] = part;
      }
    }
  }
  return Map<String, AgentContextViewToolUsePart>.unmodifiable(calls);
}

/// Returns the searchable text of [part], or null for parts with no text.
String? agentContextViewPartText(AgentContextViewPart part) {
  return switch (part) {
    AgentContextViewTextPart(:final text) => text,
    AgentContextViewThinkingPart(:final text) => text,
    AgentContextViewToolUsePart() => agentContextViewToolInput(part).text,
    AgentContextViewToolResultPart(:final output) => output,
    AgentContextViewCompactionPart(:final text) => text,
    AgentContextViewImagePart() || AgentContextViewUnknownPart() => null,
  };
}

// ---------------------------------------------------------------------------
// Markdown subset parser & literal extractor (`agentContextViewMarkdownSubset.ts`)

const int _markdownMaxNesting = 3;

/// Block node in the safe Agent Context View Markdown allowlist.
@immutable
sealed class AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownBlock();
}

final class AgentContextViewMarkdownParagraph
    extends AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownParagraph(this.children);

  final List<AgentContextViewMarkdownInline> children;
}

final class AgentContextViewMarkdownHeading
    extends AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownHeading({
    required this.level,
    required this.children,
  });

  final int level;
  final List<AgentContextViewMarkdownInline> children;
}

final class AgentContextViewMarkdownThematicBreak
    extends AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownThematicBreak();
}

final class AgentContextViewMarkdownCodeBlock
    extends AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownCodeBlock({required this.code, this.language});

  final String code;
  final String? language;
}

final class AgentContextViewMarkdownBlockquote
    extends AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownBlockquote(this.children);

  final List<AgentContextViewMarkdownBlock> children;
}

final class AgentContextViewMarkdownListItem {
  const AgentContextViewMarkdownListItem(this.blocks);

  final List<AgentContextViewMarkdownBlock> blocks;
}

final class AgentContextViewMarkdownList extends AgentContextViewMarkdownBlock {
  const AgentContextViewMarkdownList({
    required this.ordered,
    required this.start,
    required this.items,
  });

  final bool ordered;
  final int start;
  final List<AgentContextViewMarkdownListItem> items;
}

/// Inline node in the safe Agent Context View Markdown allowlist.
@immutable
sealed class AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownInline();
}

final class AgentContextViewMarkdownText
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownText(this.text);

  final String text;
}

final class AgentContextViewMarkdownLineBreak
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownLineBreak();
}

final class AgentContextViewMarkdownStrong
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownStrong(this.children);

  final List<AgentContextViewMarkdownInline> children;
}

final class AgentContextViewMarkdownEmphasis
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownEmphasis(this.children);

  final List<AgentContextViewMarkdownInline> children;
}

final class AgentContextViewMarkdownStrikethrough
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownStrikethrough(this.children);

  final List<AgentContextViewMarkdownInline> children;
}

final class AgentContextViewMarkdownInlineCode
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownInlineCode(this.code);

  final String code;
}

final class AgentContextViewMarkdownLink
    extends AgentContextViewMarkdownInline {
  const AgentContextViewMarkdownLink({
    required this.url,
    required this.children,
  });

  final String url;
  final List<AgentContextViewMarkdownInline> children;
}

/// Wrapper for raw source text that must not be re-parsed by inline syntaxes.
final class _RawSourceElement extends md.Element {
  _RawSourceElement(String raw) : super('p', [md.Text(raw)]);
}

/// Inline outside-allowlist replacement wrapped as an Element so
/// `package:markdown`'s `InlineParser` never merges it into adjacent `Text` nodes.
final class _RawInlineElement extends md.Element {
  _RawInlineElement(String raw) : super('raw-inline', [md.Text(raw)]);
}

int _parserIndex(md.BlockParser parser) =>
    parser.isDone ? parser.lines.length : parser.lines.indexOf(parser.current);

String _sliceRawLines(md.BlockParser parser, int start, int end) =>
    parser.lines.sublist(start, end).map((l) => l.content).join('\n');

/// Tracks original source lines and list/blockquote nesting depth across
/// nested [md.BlockParser] runs so depth >= 3 fallbacks and task list items
/// recover the exact original source lines instead of delegate-stripped lines.
final class _SourceContext {
  _SourceContext(this.rawLines);

  final List<String> rawLines;
  final Expando<int> _lineIndices = Expando<int>('acvMdLineIndex');
  int depth = 0;

  List<md.Line> initialLines() {
    final out = <md.Line>[];
    for (var i = 0; i < rawLines.length; i++) {
      final line = md.Line(rawLines[i]);
      _lineIndices[line] = i;
      out.add(line);
    }
    return out;
  }

  md.Line derivedLine(String content, md.Line source, {int? tabRemaining}) {
    final line = md.Line(content, tabRemaining: tabRemaining);
    final idx = _lineIndices[source];
    if (idx != null) _lineIndices[line] = idx;
    return line;
  }

  String originalLine(md.Line line) {
    final idx = _lineIndices[line];
    if (idx != null && idx >= 0 && idx < rawLines.length) {
      return rawLines[idx];
    }
    return line.content;
  }

  String sliceOriginalLines(md.BlockParser parser, int start, int end) {
    if (start >= end) return '';
    final firstIdx = _lineIndices[parser.lines[start]];
    final lastIdx = _lineIndices[parser.lines[end - 1]];
    if (firstIdx != null && lastIdx != null && firstIdx <= lastIdx) {
      return rawLines.sublist(firstIdx, lastIdx + 1).join('\n');
    }
    return _sliceRawLines(parser, start, end);
  }
}

final RegExp _mathFlowOpenRe = RegExp(r'^ {0,3}(\${2,})[^\n\r$]*$');

bool _isClosingFenceLine(String line, String fenceChar, int minLen) {
  final fenceCode = fenceChar.codeUnitAt(0);
  var i = 0;
  while (i < line.length && i < 3 && line.codeUnitAt(i) == 0x20) {
    i++;
  }
  final fenceStart = i;
  while (i < line.length && line.codeUnitAt(i) == fenceCode) {
    i++;
  }
  if (i - fenceStart < minLen) return false;
  return i == line.length || line.substring(i).trim().isEmpty;
}

/// Captures `$$...$$` display math blocks as raw source text (outside allowlist).
final class _RawMathBlockSyntax extends md.BlockSyntax {
  const _RawMathBlockSyntax();

  @override
  RegExp get pattern => _mathFlowOpenRe;

  @override
  md.Node? parse(md.BlockParser parser) {
    final openMatch = pattern.firstMatch(parser.current.content);
    if (openMatch == null) return null;
    final openLen = openMatch.group(1)!.length;
    final lines = <String>[parser.current.content];
    parser.advance();
    while (!parser.isDone) {
      final content = parser.current.content;
      lines.add(content);
      parser.advance();
      if (_isClosingFenceLine(content, '\$', openLen)) break;
    }
    return _RawSourceElement(lines.join('\n'));
  }
}

/// Captures GFM pipe tables as raw source text (outside allowlist).
final class _RawTableBlockSyntax extends md.BlockSyntax {
  const _RawTableBlockSyntax();

  static const md.TableSyntax _delegate = md.TableSyntax();

  @override
  RegExp get pattern => _delegate.pattern;

  @override
  bool canParse(md.BlockParser parser) => _delegate.canParse(parser);

  @override
  md.Node? parse(md.BlockParser parser) {
    final start = _parserIndex(parser);
    final parsed = _delegate.parse(parser);
    if (parsed == null) return null;
    final end = _parserIndex(parser);
    return _RawSourceElement(_sliceRawLines(parser, start, end));
  }
}

/// Captures HTML blocks as raw source text (outside allowlist).
final class _RawHtmlBlockSyntax extends md.BlockSyntax {
  const _RawHtmlBlockSyntax();

  static const md.HtmlBlockSyntax _delegate = md.HtmlBlockSyntax();

  @override
  RegExp get pattern => _delegate.pattern;

  @override
  bool canParse(md.BlockParser parser) => _delegate.canParse(parser);

  @override
  md.Node? parse(md.BlockParser parser) {
    final start = _parserIndex(parser);
    _delegate.parse(parser);
    final end = _parserIndex(parser);
    return _RawSourceElement(_sliceRawLines(parser, start, end));
  }
}

/// Captures link reference definitions as raw source text without registering them.
final class _RawLinkDefBlockSyntax extends md.BlockSyntax {
  const _RawLinkDefBlockSyntax();

  static const md.LinkReferenceDefinitionSyntax _delegate =
      md.LinkReferenceDefinitionSyntax();

  @override
  RegExp get pattern => _delegate.pattern;

  @override
  bool canParse(md.BlockParser parser) => _delegate.canParse(parser);

  @override
  md.Node? parse(md.BlockParser parser) {
    final start = _parserIndex(parser);
    final beforeKeys = parser.document.linkReferences.keys.toSet();
    final parsed = _delegate.parse(parser);
    final end = _parserIndex(parser);
    // Remove any reference added by the delegate so `[a][b]` never resolves.
    parser.document.linkReferences.removeWhere(
      (key, _) => !beforeKeys.contains(key),
    );
    if (end <= start) return parsed;
    return _RawSourceElement(_sliceRawLines(parser, start, end));
  }
}

final class _BoundedBlockquoteSyntax extends md.BlockSyntax {
  const _BoundedBlockquoteSyntax(this._ctx);

  final _SourceContext _ctx;
  static const md.BlockquoteSyntax _delegate = md.BlockquoteSyntax();

  @override
  RegExp get pattern => _delegate.pattern;

  @override
  md.Node? parse(md.BlockParser parser) {
    final start = _parserIndex(parser);
    if (_ctx.depth >= _markdownMaxNesting) {
      _delegate.parseChildLines(parser);
      final end = _parserIndex(parser);
      return _RawSourceElement(_ctx.sliceOriginalLines(parser, start, end));
    }
    final rawChildLines = _delegate.parseChildLines(parser);
    final end = _parserIndex(parser);
    final mappedLines = <md.Line>[
      for (var k = 0; k < rawChildLines.length; k++)
        if (start + k < end)
          _ctx.derivedLine(
            rawChildLines[k].content,
            parser.lines[start + k],
            tabRemaining: rawChildLines[k].tabRemaining,
          )
        else
          rawChildLines[k],
    ];
    _ctx.depth++;
    try {
      final children = md.BlockParser(
        mappedLines,
        parser.document,
      ).parseLines(parentSyntax: _delegate);
      return md.Element('blockquote', children);
    } finally {
      _ctx.depth--;
    }
  }
}

final RegExp _listItemOpenRe = RegExp(
  r'^[ ]{0,3}(?:([-*+])|(\d{1,9})([.)]))(?:[ \t]+|$)',
);
final RegExp _taskCheckboxPrefixRe = RegExp(r'^ {0,3}\[[ xX]\](?:[ \t]|$)');

int _lineIndentation(md.Line line) {
  var cols = line.tabRemaining ?? 0;
  final content = line.content;
  for (var i = 0; i < content.length; i++) {
    final c = content.codeUnitAt(i);
    if (c == 0x20) {
      cols++;
    } else if (c == 0x09) {
      cols += 4 - (cols % 4);
    } else {
      break;
    }
  }
  return cols;
}

({String text, int? tabRemaining}) _dedentColumns(String content, int indent) {
  var cols = 0;
  var i = 0;
  while (i < content.length && cols < indent) {
    final c = content.codeUnitAt(i);
    if (c == 0x20) {
      cols++;
      i++;
    } else if (c == 0x09) {
      final step = 4 - (cols % 4);
      if (cols + step > indent) {
        return (
          text: content.substring(i + 1),
          tabRemaining: (cols + step) - indent,
        );
      }
      cols += step;
      i++;
    } else {
      break;
    }
  }
  return (text: content.substring(i), tabRemaining: null);
}

final class _ParsedListItem {
  _ParsedListItem({
    required this.startLineIdx,
    required this.endLineIdx,
    required this.lines,
    required this.isTaskItem,
  });

  final int startLineIdx;
  int endLineIdx;
  final List<md.Line> lines;
  bool isTaskItem;
}

final class _BoundedListSyntax extends md.BlockSyntax {
  const _BoundedListSyntax(this._delegate, this._ctx);

  final md.ListSyntax _delegate;
  final _SourceContext _ctx;

  @override
  RegExp get pattern => _delegate.pattern;

  @override
  bool canParse(md.BlockParser parser) => _delegate.canParse(parser);

  @override
  bool canEndBlock(md.BlockParser parser) => _delegate.canEndBlock(parser);

  @override
  md.Node? parse(md.BlockParser parser) {
    final start = _parserIndex(parser);
    if (_ctx.depth >= _markdownMaxNesting) {
      _delegate.parse(parser);
      final end = _parserIndex(parser);
      return _RawSourceElement(_ctx.sliceOriginalLines(parser, start, end));
    }

    final firstMatch = _listItemOpenRe.firstMatch(parser.current.content);
    if (firstMatch == null) return _delegate.parse(parser);
    final ordered = firstMatch.group(2) != null;

    final items = <_ParsedListItem>[];
    var childLines = <md.Line>[];
    var itemStartIdx = start;
    var itemEndIdx = start;
    var itemIsTask = false;
    String? listMarker;
    int? indent;
    int? startNumber;
    int? blankLines;

    void endItem() {
      if (childLines.isNotEmpty) {
        items.add(
          _ParsedListItem(
            startLineIdx: itemStartIdx,
            endLineIdx: itemEndIdx,
            lines: childLines,
            isTaskItem: itemIsTask,
          ),
        );
        childLines = <md.Line>[];
      }
    }

    while (!parser.isDone) {
      final lineIdx = _parserIndex(parser);
      final current = parser.current;
      final currentIndent = _lineIndentation(current);

      if (current.isBlankLine) {
        childLines.add(current);
        itemEndIdx = lineIdx + 1;
        if (blankLines != null) blankLines++;
      } else if (indent != null && indent <= currentIndent) {
        if (blankLines != null && blankLines > 1) break;
        final dedented = _dedentColumns(current.content, indent);
        if (blankLines != null &&
            childLines.every((l) => l.isBlankLine) &&
            _taskCheckboxPrefixRe.hasMatch(dedented.text)) {
          itemIsTask = true;
        }
        childLines.add(
          _ctx.derivedLine(
            dedented.text,
            current,
            tabRemaining: dedented.tabRemaining,
          ),
        );
        itemEndIdx = lineIdx + 1;
      } else if (const md.HorizontalRuleSyntax().canParse(parser)) {
        break;
      } else {
        final markerMatch = _listItemOpenRe.firstMatch(current.content);
        if (markerMatch != null) {
          final digits = markerMatch.group(2) ?? '';
          final delim = markerMatch.group(1) ?? markerMatch.group(3)!;
          if (listMarker != null && listMarker != delim) break;
          if (ordered && digits.isEmpty) break;
          if (!ordered && digits.isNotEmpty) break;

          endItem();
          blankLines = null;
          listMarker = delim;
          if (digits.isNotEmpty) startNumber ??= int.parse(digits);

          itemStartIdx = lineIdx;
          itemEndIdx = lineIdx + 1;
          itemIsTask = false;

          final content = current.content;
          var pos = 0;
          var cols = current.tabRemaining ?? 0;
          while (pos < content.length && content.codeUnitAt(pos) == 0x20) {
            pos++;
            cols++;
          }
          pos += digits.length + 1;
          cols += digits.length + 1;

          var isBlank = true;
          var contentSpaces = 0;
          var containsTab = false;
          int? contentStart;

          if (pos < content.length) {
            containsTab = content.codeUnitAt(pos) == 0x09;
            pos++;
            cols++;
            contentStart = pos;
            var scan = pos;
            while (scan < content.length &&
                (content.codeUnitAt(scan) == 0x20 ||
                    content.codeUnitAt(scan) == 0x09)) {
              contentSpaces += content.codeUnitAt(scan) == 0x09 ? 4 : 1;
              scan++;
            }
            if (scan < content.length) isBlank = false;
          } else {
            cols++;
          }

          if (isBlank) {
            blankLines = 1;
            indent = cols;
          } else if (contentSpaces >= 4) {
            indent = cols;
          } else {
            indent = cols + contentSpaces;
          }

          final firstLineText = contentStart != null && !isBlank
              ? content.substring(contentStart)
              : '';
          if (_taskCheckboxPrefixRe.hasMatch(firstLineText)) {
            itemIsTask = true;
          }
          final itemLineText = firstLineText.isEmpty && containsTab
              ? '  '
              : firstLineText;
          childLines.add(
            _ctx.derivedLine(
              itemLineText,
              current,
              tabRemaining: containsTab ? 2 : null,
            ),
          );
        } else if (md.BlockSyntax.isAtBlockEnd(parser)) {
          break;
        } else {
          if (childLines.isNotEmpty && childLines.last.isBlankLine) {
            parser.encounteredBlankLine = true;
            break;
          }
          childLines.add(current);
          itemEndIdx = lineIdx + 1;
        }
      }
      parser.advance();
    }

    endItem();

    // Trim leading/trailing empty lines as CommonMark specifies.
    var anyEmptyLines = false;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.lines.isNotEmpty && item.lines.first.isBlankLine) {
        item.lines.removeAt(0);
      }
      if (item.lines.length > 1) {
        while (item.lines.isNotEmpty && item.lines.last.isBlankLine) {
          if (i < items.length - 1) anyEmptyLines = true;
          item.lines.removeLast();
          if (item.endLineIdx > item.startLineIdx + 1) {
            item.endLineIdx--;
          }
        }
      }
    }

    final itemNodes = <md.Element>[];
    var anyEmptyBetweenBlocks = false;
    _ctx.depth++;
    try {
      for (final item in items) {
        if (item.isTaskItem) {
          final rawBuffer = StringBuffer();
          for (var k = item.startLineIdx; k < item.endLineIdx; k++) {
            if (k > item.startLineIdx) rawBuffer.write('\n');
            final line = parser.lines[k];
            rawBuffer.write(
              k == item.startLineIdx
                  ? line.content.trimLeft()
                  : _ctx.originalLine(line),
            );
          }
          itemNodes.add(
            md.Element('li', [_RawSourceElement(rawBuffer.toString())]),
          );
          continue;
        }
        final itemParser = md.BlockParser(item.lines, parser.document);
        final children = itemParser.parseLines(parentSyntax: _delegate);
        itemNodes.add(md.Element('li', children));
        anyEmptyBetweenBlocks =
            anyEmptyBetweenBlocks || itemParser.encounteredBlankLine;
      }
    } finally {
      _ctx.depth--;
    }

    final listIsTight = !anyEmptyLines && !anyEmptyBetweenBlocks;
    if (listIsTight) {
      for (final item in itemNodes) {
        final children = item.children;
        if (children == null) continue;
        md.Node? lastNode;
        for (var i = 0; i < children.length; i++) {
          final child = children[i];
          if (child is md.Element &&
              child.tag == 'p' &&
              child is! _RawSourceElement) {
            final childContent = child.children ?? <md.Node>[];
            if (lastNode is md.Element) {
              childContent.insert(0, md.Text('\n'));
            }
            children
              ..removeAt(i)
              ..insertAll(i, childContent);
          }
          lastNode = child;
        }
      }
    }

    final listElement = md.Element(ordered ? 'ol' : 'ul', itemNodes);
    if (ordered && startNumber != null && startNumber != 1) {
      listElement.attributes['start'] = '$startNumber';
    }
    return listElement;
  }
}

bool _isHttpUrl(String raw) {
  final uri = Uri.tryParse(raw);
  if (uri == null) return false;
  final scheme = uri.scheme.toLowerCase();
  return (scheme == 'http' || scheme == 'https') && uri.host.isNotEmpty;
}

/// Captures Raft inline math (`$...$` / `$$...$$`) as raw source text.
/// Matches `packages/shared/src/markdownMath.ts` including the CJK prose guard.
final class _RawMathInlineSyntax extends md.InlineSyntax {
  _RawMathInlineSyntax() : super(r'\$', startCharacter: 0x24);

  static bool _isLineEnding(int c) => c == 0x0a || c == 0x0d;
  static bool _isWs(int c) => c == 0x20 || c == 0x09 || _isLineEnding(c);
  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;
  static bool _isAsciiLetter(int c) =>
      (c >= 0x41 && c <= 0x5a) || (c >= 0x61 && c <= 0x7a);
  static bool _isCjk(int c) =>
      (c >= 0x2e80 && c <= 0x9fff) ||
      (c >= 0xac00 && c <= 0xd7af) ||
      (c >= 0xf900 && c <= 0xfaff) ||
      (c >= 0xfe30 && c <= 0xfe4f) ||
      (c >= 0xff00 && c <= 0xffef) ||
      (c >= 0xd840 && c <= 0xd884);

  @override
  bool tryMatch(md.InlineParser parser, [int? startMatchPos]) {
    final source = parser.source;
    final start = startMatchPos ?? parser.pos;
    if (source.codeUnitAt(start) != 0x24) return false;
    if (start > 0 && source.codeUnitAt(start - 1) == 0x24) {
      var slashes = 0;
      for (var i = start - 2; i >= 0 && source.codeUnitAt(i) == 0x5c; i--) {
        slashes++;
      }
      if (slashes.isEven) return false;
    }
    final end = source.length;
    var i = start;
    while (i < end && source.codeUnitAt(i) == 0x24) {
      i++;
    }
    final sizeOpen = i - start;
    if (sizeOpen == 1 && (i == end || _isWs(source.codeUnitAt(i)))) {
      return false;
    }
    var lastWasWs = false;
    var sawCjk = false;
    var sawCommand = false;
    var lastWasBackslash = false;
    while (i < end) {
      final c = source.codeUnitAt(i);
      if (c == 0x24) {
        final runStart = i;
        while (i < end && source.codeUnitAt(i) == 0x24) {
          i++;
        }
        final size = i - runStart;
        final closes =
            size == sizeOpen &&
            (sizeOpen != 1 ||
                (!lastWasWs &&
                    (i == end || !_isDigit(source.codeUnitAt(i))) &&
                    (!sawCjk || sawCommand)));
        if (closes) {
          parser.writeText();
          parser.addNode(_RawInlineElement(source.substring(start, i)));
          parser.consume(i - start);
          return true;
        }
        lastWasWs = false;
        lastWasBackslash = false;
        continue;
      }
      if (_isLineEnding(c)) {
        if (sizeOpen == 1) return false;
        lastWasWs = true;
        lastWasBackslash = false;
      } else {
        lastWasWs = _isWs(c);
        if (_isCjk(c)) sawCjk = true;
        if (lastWasBackslash && _isAsciiLetter(c)) sawCommand = true;
        lastWasBackslash = c == 0x5c;
      }
      i++;
    }
    return false;
  }

  @override
  bool onMatch(md.InlineParser parser, Match match) => false;
}

/// Captures inline images `![alt](url)` as raw source text (outside allowlist).
final class _RawImageInlineSyntax extends md.ImageSyntax {
  @override
  Iterable<md.Node>? close(
    md.InlineParser parser,
    covariant md.SimpleDelimiter opener,
    md.Delimiter? closer, {
    String? tag,
    required List<md.Node> Function() getChildren,
  }) {
    final start = opener.endPos - opener.length;
    final closed = super.close(
      parser,
      opener,
      closer,
      tag: tag,
      getChildren: getChildren,
    );
    if (closed == null) return null;
    final end = (parser.pos + 1).clamp(start, parser.source.length);
    return [_RawInlineElement(parser.source.substring(start, end))];
  }
}

/// Allows only `http:` / `https:` links; any other scheme becomes raw source text.
final class _HttpOnlyLinkSyntax extends md.LinkSyntax {
  @override
  Iterable<md.Node>? close(
    md.InlineParser parser,
    covariant md.SimpleDelimiter opener,
    md.Delimiter? closer, {
    String? tag,
    required List<md.Node> Function() getChildren,
  }) {
    final start = opener.endPos - opener.length;
    final closed = super.close(
      parser,
      opener,
      closer,
      tag: tag,
      getChildren: getChildren,
    );
    if (closed == null) return null;
    final end = (parser.pos + 1).clamp(start, parser.source.length);
    final nodes = closed.toList();
    if (nodes.length == 1 && nodes.first is md.Element) {
      final el = nodes.first as md.Element;
      if (el.tag == 'a') {
        final href = el.attributes['href'] ?? '';
        if (!_isHttpUrl(href)) {
          return [_RawInlineElement(parser.source.substring(start, end))];
        }
      }
    }
    return nodes;
  }
}

/// Allows `<https://...>` autolinks only; `<mailto:...>` or `<user@host>` stays raw text.
final class _HttpOnlyAutolinkSyntax extends md.AutolinkSyntax {
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final url = match.group(1)!;
    if (!_isHttpUrl(url)) {
      parser.addNode(_RawInlineElement(match.group(0)!));
      return true;
    }
    return super.onMatch(parser, match);
  }
}

final RegExp _wwwAutolinkPrefixRe = RegExp(r'^www\.', caseSensitive: false);

/// Captures inline HTML tags and comments as raw source text.
final class _RawHtmlInlineSyntax extends md.InlineSyntax {
  _RawHtmlInlineSyntax()
    : super(
        r'<!--[\s\S]*?-->|</?[A-Za-z][A-Za-z0-9-]*(?:\s+[^<>]*)?/?>',
        startCharacter: 0x3c,
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(_RawInlineElement(match.group(0)!));
    return true;
  }
}

List<md.Node> _parseSubsetNodes(String source) {
  final ctx = _SourceContext(const LineSplitter().convert(source));
  final document = md.Document(
    extensionSet: md.ExtensionSet(
      [
        const _RawMathBlockSyntax(),
        const _RawTableBlockSyntax(),
        const _RawHtmlBlockSyntax(),
        const md.FencedCodeBlockSyntax(),
        const md.EmptyBlockSyntax(),
        const md.SetextHeaderSyntax(),
        const md.HeaderSyntax(),
        _BoundedBlockquoteSyntax(ctx),
        const md.HorizontalRuleSyntax(),
        _BoundedListSyntax(const md.UnorderedListSyntax(), ctx),
        _BoundedListSyntax(const md.OrderedListSyntax(), ctx),
        const _RawLinkDefBlockSyntax(),
        const md.ParagraphSyntax(),
      ],
      [
        _RawMathInlineSyntax(),
        _RawImageInlineSyntax(),
        _HttpOnlyLinkSyntax(),
        _HttpOnlyAutolinkSyntax(),
        _RawHtmlInlineSyntax(),
        ...raftCjkEmphasisSyntaxes(),
        md.StrikethroughSyntax(),
        md.AutolinkExtensionSyntax(),
        md.CodeSyntax(),
        md.LineBreakSyntax(),
        md.EscapeSyntax(),
      ],
    ),
    withDefaultBlockSyntaxes: false,
    withDefaultInlineSyntaxes: false,
    encodeHtml: false,
  );
  return document.parseLineList(ctx.initialLines());
}

final RegExp _dedentLineIndentRe = RegExp(r'\n[ \t]+');

List<AgentContextViewMarkdownInline> _convertInlines(
  List<md.Node> nodes, {
  bool dedent = false,
}) {
  final out = <AgentContextViewMarkdownInline>[];
  var lastWasIsolated = false;

  void emitText(String value, {bool isolated = false}) {
    if (value.isEmpty) return;
    if (!isolated &&
        !lastWasIsolated &&
        out.isNotEmpty &&
        out.last is AgentContextViewMarkdownText) {
      final prev = out.removeLast() as AgentContextViewMarkdownText;
      out.add(AgentContextViewMarkdownText(prev.text + value));
    } else {
      out.add(AgentContextViewMarkdownText(value));
    }
    lastWasIsolated = isolated;
  }

  for (var i = 0; i < nodes.length; i++) {
    final node = nodes[i];
    if (node is _RawInlineElement) {
      emitText(node.textContent, isolated: true);
      continue;
    }
    if (node is md.Text) {
      final text = dedent
          ? (i == 0
                ? node.text.replaceAll(_dedentLineIndentRe, '\n').trimLeft()
                : node.text.replaceAll(_dedentLineIndentRe, '\n'))
          : node.text;
      emitText(text);
      continue;
    }
    if (node is! md.Element) continue;
    lastWasIsolated = false;
    final children = node.children ?? const <md.Node>[];
    switch (node.tag) {
      case 'br':
        out.add(const AgentContextViewMarkdownLineBreak());
      case 'strong':
        out.add(
          AgentContextViewMarkdownStrong(
            _convertInlines(children, dedent: dedent),
          ),
        );
      case 'em':
        out.add(
          AgentContextViewMarkdownEmphasis(
            _convertInlines(children, dedent: dedent),
          ),
        );
      case 'del':
        out.add(
          AgentContextViewMarkdownStrikethrough(
            _convertInlines(children, dedent: dedent),
          ),
        );
      case 'code':
        out.add(AgentContextViewMarkdownInlineCode(node.textContent));
      case 'a':
        final rawHref = node.attributes['href'] ?? '';
        // `package:markdown`'s AutolinkExtensionSyntax only prepends `http://`
        // for lowercase `w`; normalize uppercase `Www.` autolinks too.
        final href = _wwwAutolinkPrefixRe.hasMatch(rawHref)
            ? 'http://$rawHref'
            : rawHref;
        if (_isHttpUrl(href)) {
          out.add(
            AgentContextViewMarkdownLink(
              url: href,
              children: _convertInlines(children, dedent: dedent),
            ),
          );
        } else {
          // Bare email or disallowed scheme autolink: keep as an isolated
          // plain-text literal so search does not match across node boundaries.
          emitText(node.textContent, isolated: true);
        }
      default:
        emitText(node.textContent, isolated: true);
    }
  }

  return List<AgentContextViewMarkdownInline>.unmodifiable(out);
}

List<AgentContextViewMarkdownBlock> _convertBlocks(List<md.Node> nodes) {
  final out = <AgentContextViewMarkdownBlock>[];
  for (final node in nodes) {
    if (node is md.Text) {
      if (node.text.isNotEmpty) {
        out.add(
          AgentContextViewMarkdownParagraph([
            AgentContextViewMarkdownText(node.text),
          ]),
        );
      }
      continue;
    }
    if (node is! md.Element) continue;
    final children = node.children ?? const <md.Node>[];
    switch (node.tag) {
      case 'p':
        out.add(
          AgentContextViewMarkdownParagraph(
            _convertInlines(children, dedent: node is! _RawSourceElement),
          ),
        );
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        out.add(
          AgentContextViewMarkdownHeading(
            level: int.parse(node.tag.substring(1)),
            children: _convertInlines(children),
          ),
        );
      case 'hr':
        out.add(const AgentContextViewMarkdownThematicBreak());
      case 'pre':
        final codeEl = children.isNotEmpty && children.first is md.Element
            ? children.first as md.Element
            : null;
        var code = codeEl?.textContent ?? node.textContent;
        // mdast `code.value` omits the single trailing newline that package:markdown adds.
        if (code.endsWith('\n')) {
          code = code.substring(0, code.length - 1);
        }
        final classAttr = codeEl?.attributes['class'];
        final language = classAttr != null && classAttr.startsWith('language-')
            ? classAttr.substring('language-'.length)
            : null;
        out.add(
          AgentContextViewMarkdownCodeBlock(code: code, language: language),
        );
      case 'blockquote':
        out.add(AgentContextViewMarkdownBlockquote(_convertBlocks(children)));
      case 'ul' || 'ol':
        final ordered = node.tag == 'ol';
        final start = int.tryParse(node.attributes['start'] ?? '') ?? 1;
        final items = <AgentContextViewMarkdownListItem>[];
        for (final child in children) {
          if (child is md.Element && child.tag == 'li') {
            items.add(
              AgentContextViewMarkdownListItem(
                _convertListItemBlocks(child.children ?? const []),
              ),
            );
          }
        }
        out.add(
          AgentContextViewMarkdownList(
            ordered: ordered,
            start: start,
            items: List<AgentContextViewMarkdownListItem>.unmodifiable(items),
          ),
        );
      default:
        out.add(
          AgentContextViewMarkdownParagraph(
            _convertInlines(children, dedent: true),
          ),
        );
    }
  }
  return List<AgentContextViewMarkdownBlock>.unmodifiable(out);
}

bool _isBlockElement(md.Node node) =>
    node is md.Element &&
    const {
      'p',
      'h1',
      'h2',
      'h3',
      'h4',
      'h5',
      'h6',
      'hr',
      'pre',
      'blockquote',
      'ul',
      'ol',
    }.contains(node.tag);

List<AgentContextViewMarkdownBlock> _convertListItemBlocks(
  List<md.Node> children,
) {
  final blocks = <AgentContextViewMarkdownBlock>[];
  final pendingInlines = <md.Node>[];

  void flushInlines() {
    if (pendingInlines.isEmpty) return;
    final inlines = _convertInlines(pendingInlines, dedent: true);
    if (inlines.isNotEmpty) {
      blocks.add(AgentContextViewMarkdownParagraph(inlines));
    }
    pendingInlines.clear();
  }

  for (final child in children) {
    if (_isBlockElement(child)) {
      flushInlines();
      blocks.addAll(_convertBlocks([child]));
    } else {
      pendingInlines.add(child);
    }
  }
  flushInlines();
  return List<AgentContextViewMarkdownBlock>.unmodifiable(blocks);
}

/// Parses [source] into the safe Agent Context View Markdown AST subset
/// (`agentContextViewMarkdownSubset.ts`).
List<AgentContextViewMarkdownBlock> parseAgentContextViewMarkdown(
  String source,
) => _convertBlocks(_parseSubsetNodes(source));

void _collectInlineLiterals(
  List<AgentContextViewMarkdownInline> inlines,
  List<String> out,
) {
  for (final inline in inlines) {
    switch (inline) {
      case AgentContextViewMarkdownText(:final text):
        out.add(text);
      case AgentContextViewMarkdownInlineCode(:final code):
        out.add(code);
      case AgentContextViewMarkdownStrong(:final children) ||
          AgentContextViewMarkdownEmphasis(:final children) ||
          AgentContextViewMarkdownStrikethrough(:final children) ||
          AgentContextViewMarkdownLink(:final children):
        _collectInlineLiterals(children, out);
      case AgentContextViewMarkdownLineBreak():
        break;
    }
  }
}

void _collectBlockLiterals(
  List<AgentContextViewMarkdownBlock> blocks,
  List<String> out,
) {
  for (final block in blocks) {
    switch (block) {
      case AgentContextViewMarkdownParagraph(:final children) ||
          AgentContextViewMarkdownHeading(:final children):
        _collectInlineLiterals(children, out);
      case AgentContextViewMarkdownCodeBlock(:final code):
        out.add(code);
      case AgentContextViewMarkdownBlockquote(:final children):
        _collectBlockLiterals(children, out);
      case AgentContextViewMarkdownList(:final items):
        for (final item in items) {
          _collectBlockLiterals(item.blocks, out);
        }
      case AgentContextViewMarkdownThematicBreak():
        break;
    }
  }
}

/// Extracts the visible text literals of [source] in document order
/// (`text`, `inlineCode`, `code`), matching `agentContextViewMarkdownLiterals`.
List<String> agentContextViewMarkdownLiterals(String source) {
  final literals = <String>[];
  _collectBlockLiterals(parseAgentContextViewMarkdown(source), literals);
  return List<String>.unmodifiable(literals);
}

final RegExp _longTokenRe = RegExp(r'\S{31,}');

/// Mutable break budget shared across a whole Markdown document (`addBreaks` in
/// `agentContextViewMarkdownSubset.ts`, 200 breaks per document).
final class AgentContextViewBreakBudget {
  AgentContextViewBreakBudget([this.left = 200]);

  int left;
}

/// Splits [line] after single `/` characters inside tokens longer than 30 chars,
/// up to [maxBreaks] break points (`breakLongTokens` in `agentContextViewMarkdownSubset.ts`).
/// When [budget] is provided, decrements [budget.left] across calls so one
/// document shares a single 200-break budget.
List<String> agentContextViewBreakLongTokens(
  String line, {
  int maxBreaks = 200,
  AgentContextViewBreakBudget? budget,
}) {
  final available = budget?.left ?? maxBreaks;
  if (available <= 0 || !line.contains('/')) return [line];
  final out = <String>[];
  var from = 0;
  var left = available;
  for (final token in _longTokenRe.allMatches(line)) {
    if (left <= 0) break;
    final tokenEnd = token.end;
    var slash = line.indexOf('/', token.start);
    while (slash != -1 && slash < tokenEnd - 1 && left > 0) {
      if (line.codeUnitAt(slash + 1) != 0x2f) {
        out.add(line.substring(from, slash + 1));
        from = slash + 1;
        left--;
      }
      slash = line.indexOf('/', slash + 1);
    }
  }
  if (budget != null) budget.left = left;
  if (from < line.length) out.add(line.substring(from));
  return out;
}

// ---------------------------------------------------------------------------
// Search & match highlighting (`agentContextViewMessageFilter.ts`)

/// Builds a case-insensitive substring pattern for [query], or null when blank.
RegExp? agentContextViewSearchPattern(String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return null;
  return RegExp(RegExp.escape(trimmed), caseSensitive: false);
}

/// Counts non-overlapping matches of [pattern] in [text].
int agentContextViewCountHits(String text, RegExp pattern) =>
    pattern.allMatches(text).length;

final Expando<List<String>> _markdownLiteralsCache = Expando<List<String>>(
  'agentContextViewMarkdownLiterals',
);

int _partHits(
  AgentContextViewMessage message,
  AgentContextViewPart part,
  RegExp pattern,
) {
  if (part is AgentContextViewTextPart &&
      agentContextViewDelivery(message, part) != null) {
    return agentContextViewCountHits(part.text, pattern);
  }
  if (part is AgentContextViewTextPart) {
    var literals = _markdownLiteralsCache[part];
    if (literals == null) {
      literals = agentContextViewMarkdownLiterals(part.text);
      _markdownLiteralsCache[part] = literals;
    }
    var total = 0;
    for (final literal in literals) {
      total += agentContextViewCountHits(literal, pattern);
    }
    return total;
  }
  final text = agentContextViewPartText(part);
  return text != null && text.isNotEmpty
      ? agentContextViewCountHits(text, pattern)
      : 0;
}

/// One contiguous slice of text: plain (`hit == null`) or match #`hit` (0-based).
@immutable
final class AgentContextViewTextPiece {
  const AgentContextViewTextPiece({
    required this.start,
    required this.text,
    required this.hit,
  });

  final int start;
  final String text;
  final int? hit;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewTextPiece &&
      other.start == start &&
      other.text == text &&
      other.hit == hit;

  @override
  int get hashCode => Object.hash(start, text, hit);
}

/// Start offset of the 0-based [hit]-th match of [pattern] in [text], or -1.
int agentContextViewHitOffset(String text, RegExp pattern, int hit) {
  if (hit < 0) return -1;
  var count = 0;
  for (final match in pattern.allMatches(text)) {
    if (count++ == hit) return match.start;
  }
  return -1;
}

/// Cuts [text] into plain and matched pieces numbered sequentially from 0.
List<AgentContextViewTextPiece> splitAgentContextViewHits(
  String text,
  RegExp pattern,
) {
  final pieces = <AgentContextViewTextPiece>[];
  var from = 0;
  var hit = 0;
  for (final match in pattern.allMatches(text)) {
    if (match.start > from) {
      pieces.add(
        AgentContextViewTextPiece(
          start: from,
          text: text.substring(from, match.start),
          hit: null,
        ),
      );
    }
    pieces.add(
      AgentContextViewTextPiece(
        start: match.start,
        text: match.group(0)!,
        hit: hit++,
      ),
    );
    from = match.end;
  }
  if (from < text.length) {
    pieces.add(
      AgentContextViewTextPiece(
        start: from,
        text: text.substring(from),
        hit: null,
      ),
    );
  }
  return List<AgentContextViewTextPiece>.unmodifiable(pieces);
}

/// Slices [text] from [start] to [end], preserving whole-text match numbers;
/// matches partially outside `[start, end)` become plain text.
List<AgentContextViewTextPiece> splitAgentContextViewSliceHits(
  String text,
  int start,
  int end,
  RegExp pattern,
) => sliceAgentContextViewPieces(
  splitAgentContextViewHits(text, pattern),
  start,
  end,
);

/// Extracts pieces overlapping `[start, end)` from pre-split [all], rebasing
/// `start` relative to [start] and merging adjacent plain segments.
List<AgentContextViewTextPiece> sliceAgentContextViewPieces(
  List<AgentContextViewTextPiece> all,
  int start,
  int end,
) {
  final pieces = <AgentContextViewTextPiece>[];
  var low = 0;
  var high = all.length;
  while (low < high) {
    final mid = (low + high) >> 1;
    final piece = all[mid];
    if (piece.start + piece.text.length <= start) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  for (var index = low; index < all.length; index++) {
    final piece = all[index];
    final pieceEnd = piece.start + piece.text.length;
    if (piece.start >= end) break;
    final inside = piece.start >= start && pieceEnd <= end;
    final from = math.max(piece.start, start);
    final clipped = piece.text.substring(
      from - piece.start,
      math.min(pieceEnd, end) - piece.start,
    );
    if (!inside || piece.hit == null) {
      if (pieces.isNotEmpty && pieces.last.hit == null) {
        final prev = pieces.removeLast();
        pieces.add(
          AgentContextViewTextPiece(
            start: prev.start,
            text: prev.text + clipped,
            hit: null,
          ),
        );
      } else {
        pieces.add(
          AgentContextViewTextPiece(
            start: from - start,
            text: clipped,
            hit: null,
          ),
        );
      }
    } else {
      pieces.add(
        AgentContextViewTextPiece(
          start: from - start,
          text: clipped,
          hit: piece.hit,
        ),
      );
    }
  }
  return List<AgentContextViewTextPiece>.unmodifiable(pieces);
}

/// Match range belonging to one visible part.
@immutable
final class AgentContextViewPartHits {
  const AgentContextViewPartHits({
    required this.row,
    required this.messageIndex,
    required this.partIndex,
    required this.first,
    required this.count,
  });

  final int row;
  final int messageIndex;
  final int partIndex;
  final int first;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewPartHits &&
      other.row == row &&
      other.messageIndex == messageIndex &&
      other.partIndex == partIndex &&
      other.first == first &&
      other.count == count;

  @override
  int get hashCode => Object.hash(row, messageIndex, partIndex, first, count);
}

/// All matches across the visible rows.
@immutable
final class AgentContextViewMatches {
  const AgentContextViewMatches({required this.parts, required this.total});

  final List<AgentContextViewPartHits> parts;
  final int total;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewMatches &&
      other.total == total &&
      listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(total, Object.hashAll(parts));
}

/// A single match resolved by global match index.
@immutable
final class AgentContextViewMatch {
  const AgentContextViewMatch({
    required this.row,
    required this.messageIndex,
    required this.partIndex,
    required this.hit,
  });

  final int row;
  final int messageIndex;
  final int partIndex;
  final int hit;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewMatch &&
      other.row == row &&
      other.messageIndex == messageIndex &&
      other.partIndex == partIndex &&
      other.hit == hit;

  @override
  int get hashCode => Object.hash(row, messageIndex, partIndex, hit);
}

/// Finds every match across [rows] in display order, placing paired `tool_result`
/// hits immediately after their `tool_use` call.
AgentContextViewMatches findAgentContextViewMatches(
  AgentContextView context,
  List<AgentContextViewRow> rows,
  RegExp pattern,
  AgentContextViewPairs pairs,
) {
  final parts = <AgentContextViewPartHits>[];
  var total = 0;

  for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
    final row = rows[rowIndex];
    void add(int messageIndex, int partIndex) {
      final message = context.messages[messageIndex];
      final count = _partHits(message, message.parts[partIndex], pattern);
      if (count == 0) return;
      parts.add(
        AgentContextViewPartHits(
          row: rowIndex,
          messageIndex: messageIndex,
          partIndex: partIndex,
          first: total,
          count: count,
        ),
      );
      total += count;
    }

    final counted = <String>{};
    for (final partIndex in row.parts) {
      add(row.messageIndex, partIndex);
      final result =
          pairs.resultOf[agentContextViewPartKey(row.messageIndex, partIndex)];
      if (result != null &&
          row.members.any(
            (m) =>
                m.messageIndex == result.messageIndex &&
                m.parts.contains(result.partIndex),
          )) {
        add(result.messageIndex, result.partIndex);
        counted.add(
          agentContextViewPartKey(result.messageIndex, result.partIndex),
        );
      }
    }
    for (final member in row.members) {
      for (final partIndex in member.parts) {
        if (!counted.contains(
          agentContextViewPartKey(member.messageIndex, partIndex),
        )) {
          add(member.messageIndex, partIndex);
        }
      }
    }
  }

  return AgentContextViewMatches(
    parts: List<AgentContextViewPartHits>.unmodifiable(parts),
    total: total,
  );
}

/// Searches [rows] for [query]; returns null when [query] is blank.
AgentContextViewMatches? agentContextViewSearch(
  AgentContextView context,
  List<AgentContextViewRow> rows,
  String query,
  AgentContextViewPairs pairs,
) {
  final pattern = agentContextViewSearchPattern(query);
  if (pattern == null) return null;
  return findAgentContextViewMatches(context, rows, pattern, pairs);
}

/// Locates the 0-based [index]-th match inside [matches].
AgentContextViewMatch locateAgentContextViewMatch(
  AgentContextViewMatches matches,
  int index,
) {
  var low = 0;
  var high = matches.parts.length - 1;
  while (low < high) {
    final mid = (low + high + 1) >> 1;
    if (matches.parts[mid].first <= index) {
      low = mid;
    } else {
      high = mid - 1;
    }
  }
  final part = matches.parts[low];
  return AgentContextViewMatch(
    row: part.row,
    messageIndex: part.messageIndex,
    partIndex: part.partIndex,
    hit: index - part.first,
  );
}

/// Returns the global index of the first match at or after [row], wrapping to 0.
int firstAgentContextViewMatchFrom(AgentContextViewMatches matches, int row) {
  for (final candidate in matches.parts) {
    if (candidate.row >= row) return candidate.first;
  }
  return 0;
}

/// Returns the first [agentContextViewToolResultPreviewChars] characters of [output].
String agentContextViewResultPreview(String output) =>
    output.length > agentContextViewToolResultPreviewChars
    ? output.substring(0, agentContextViewToolResultPreviewChars)
    : output;

final RegExp _singleWhitespaceRe = RegExp(r'\s');

/// Replaces each whitespace character with a single ASCII space.
String flattenAgentContextViewWhitespace(String text) =>
    text.replaceAll(_singleWhitespaceRe, ' ');

// ---------------------------------------------------------------------------
// Text folding (`useAgentContextViewFold.ts`)

/// Counts lines in [text] (`'\n'` count + 1; empty string has 1 line).
int agentContextViewLineCount(String text) {
  var lines = 1;
  for (var i = text.indexOf('\n'); i != -1; i = text.indexOf('\n', i + 1)) {
    lines++;
  }
  return lines;
}

/// Fold decision and prefix text (`useAgentContextViewFold.ts`).
@immutable
final class AgentContextViewFoldedText {
  const AgentContextViewFoldedText({
    required this.lines,
    required this.long,
    required this.folded,
  });

  final int lines;
  final bool long;
  final String folded;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewFoldedText &&
      other.lines == lines &&
      other.long == long &&
      other.folded == folded;

  @override
  int get hashCode => Object.hash(lines, long, folded);
}

/// Folds [text] to a prefix when it exceeds line or character limits, unless
/// [whole] is true.
///
/// Default limits: folds when > 8 lines or > 1200 chars, showing 4 lines / 600 chars.
/// With [foldTo] (e.g. `12` for tool output): folds when > `foldTo` lines or
/// > `foldTo * 150` chars, showing `foldTo` lines / `foldTo * 150` chars.
AgentContextViewFoldedText agentContextViewFoldText(
  String text, {
  bool whole = false,
  int? foldTo,
}) {
  final lines = agentContextViewLineCount(text);
  final effectiveFoldTo = foldTo != null && foldTo > 0 ? foldTo : null;
  final maxChars = effectiveFoldTo != null
      ? effectiveFoldTo * agentContextViewCharsPerFoldedLine
      : agentContextViewFoldChars;
  final long =
      !whole &&
      (lines > (effectiveFoldTo ?? agentContextViewFoldLines) ||
          text.length > maxChars);
  final shownLines = effectiveFoldTo ?? agentContextViewFoldedLines;
  final shownChars = effectiveFoldTo != null
      ? maxChars
      : agentContextViewFoldedChars;
  if (!long) {
    return AgentContextViewFoldedText(lines: lines, long: false, folded: text);
  }
  final prefixByLines = _firstNLines(text, shownLines);
  final folded = prefixByLines.length > shownChars
      ? prefixByLines.substring(0, shownChars)
      : prefixByLines;
  return AgentContextViewFoldedText(lines: lines, long: true, folded: folded);
}

String _firstNLines(String text, int count) {
  var found = 0;
  var index = -1;
  while (found < count) {
    index = text.indexOf('\n', index + 1);
    if (index == -1) return text;
    found++;
  }
  return text.substring(0, index);
}
