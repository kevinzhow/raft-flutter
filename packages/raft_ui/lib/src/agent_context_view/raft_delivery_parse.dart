import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'agent_context_view_model.dart';

/// Continuation prefix Raft puts on every body line after the first.
const String agentBodyContinuationPrefix = '  │ ';

/// The gutter character (U+2502) that marks an attached-frame content line.
const String raftFrameGutter = '│';
const String _raftFrameContentPrefix = '│ ';

const int _maxNoticeLines = 2000;
const int _maxNoticeChars = 64 * 1024;
const int _externalDisplayNameMaxCodePoints = 80;
const String _externalSenderUnnamed = 'unknown';

/// Universal-newline break code points (`attachedFrames.ts`).
const Set<int> raftFrameBreaks = {
  0x0a,
  0x0d,
  0x0b,
  0x0c,
  0x1c,
  0x1d,
  0x1e,
  0x85,
  0x2028,
  0x2029,
};

const String _unsafeCharClass =
    r'\u000a\u000d\u000b\u000c\u001c\u001d\u001e\u0085\u2028\u2029\u2502';

final RegExp _raftLineUnsafeRe = RegExp('[$_unsafeCharClass]');

/// Service source of an author that is not a Raft account
/// (shared `AGENT_EXTERNAL_SENDER_SOURCES`; v1.63 put Feishu beside Slack).
enum AgentExternalSenderSource {
  slack('slack'),
  feishu('feishu'),
  external('external');

  const AgentExternalSenderSource(this.wire);

  final String wire;

  static AgentExternalSenderSource? fromWire(String value) =>
      AgentExternalSenderSource.values
          .where((source) => source.wire == value)
          .firstOrNull;
}

/// An author mirrored from another service (`slack:"Cindy Z"`).
@immutable
final class AgentExternalSender {
  const AgentExternalSender({required this.source, required this.displayName});

  final AgentExternalSenderSource source;
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is AgentExternalSender &&
      other.source == source &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(source, displayName);
}

final RegExp _agentOneLineFoldRe = RegExp(
  r'(?:\r\n|[\n\r\v\f\x1c\x1d\x1e\u0085\u2028\u2029]|\s)+',
);
final RegExp _externalInvisibleRe = RegExp(r'[\p{Cc}\p{Cf}]', unicode: true);
final RegExp _externalReservedRe = RegExp(r'[@#:+\[\]│\u2014\u2013\u2015]');

String _foldAgentOneLineText(String text) =>
    text.replaceAll(_agentOneLineFoldRe, ' ').trim();

/// Normalizes an external display name (`agentMessageText.ts`).
String normalizeAgentExternalSenderDisplayName(String displayName) {
  final kept = unorm.nfkc(
    _foldAgentOneLineText(unorm.nfkc(displayName))
        .replaceAll(_externalInvisibleRe, '')
        .replaceAll(_externalReservedRe, ''),
  );
  final folded = _foldAgentOneLineText(kept);
  final capped = String.fromCharCodes(
    folded.runes.take(_externalDisplayNameMaxCodePoints),
  ).trimRight();
  return capped.isEmpty ? _externalSenderUnnamed : capped;
}

/// Parses a structured external sender; returns null for unknown sources.
AgentExternalSender? parseAgentExternalSender(
  String source,
  String displayName,
) {
  final parsedSource = AgentExternalSenderSource.fromWire(source);
  if (parsedSource == null) return null;
  return AgentExternalSender(
    source: parsedSource,
    displayName: normalizeAgentExternalSenderDisplayName(displayName),
  );
}

// ---------------------------------------------------------------------------
// Raft blocks (`raftBlocks.ts`)

const String _raftBlockTagNames =
    'objects-in-play|object|recent-messages|recent-actions|last-notes|'
    'last-note|turn-note|open-todos|memory-index|interrupted-turn|'
    'raft-standing-prompt-update';

/// Matches a line that opens or closes one of Raft's quoted blocks.
final RegExp raftBlockTagLineRe = RegExp(
  '^</?(?:$_raftBlockTagNames)(?![\\w-])',
);
final RegExp _raftBlockOpenLineRe = RegExp('^<($_raftBlockTagNames)(?=[\\s>])');

/// Returns which lines stand inside one of Raft's quoted blocks (tag lines included).
List<bool> linesInsideRaftBlocks(List<String> lines) {
  final inside = List<bool>.filled(lines.length, false);
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final name = _raftBlockOpenLineRe.firstMatch(line)?.group(1);
    if (name == null) continue;
    var end = i;
    if (!line.trimRight().endsWith('/>')) {
      final closing = '</$name>';
      end = lines.length - 1;
      for (var j = lines.length - 1; j > i; j--) {
        if (lines[j].startsWith(closing)) {
          end = j;
          break;
        }
      }
    }
    for (var j = i; j <= end; j++) {
      inside[j] = true;
    }
    i = end;
  }
  return inside;
}

// ---------------------------------------------------------------------------
// Attached frames (`attachedFrames.ts`)

/// Strict message header pattern required before `frames=1` is honored.
final RegExp raftMessageHeaderRe = RegExp(
  r'^\[target=\S+ msg=[0-9a-f]{8} time=\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}Z '
  r'type=(?:human|agent|system|third_party_app)(?: [^\]\n]*)?\] ',
);

final RegExp _nameRe = RegExp(r'^[\p{L}][\p{L}\p{N}_-]*$', unicode: true);
final RegExp _channelTaskRefRe = RegExp(
  r'^#[\p{L}\p{N}_-]+:#[1-9]\d*$',
  unicode: true,
);
final RegExp _dmTaskRefRe = RegExp(
  r'^dm:@[\w.-]+(?:~(?:[Aa][Gg][Ee][Nn][Tt]|[Hh][Uu][Mm][Aa][Nn]))?:#[1-9]\d*$',
);
final RegExp _loungeTaskRefRe = RegExp(
  r'^lounge:@[\p{L}\p{N}_-]+:#[1-9]\d*$',
  unicode: true,
);

final RegExp _frameHeaderRe = RegExp(
  '^\\[raft ([a-z][a-z0-9_-]*)((?: [a-z][a-z0-9_]*=[^\\s\\]=$_unsafeCharClass]+)*)\\]\$',
  unicode: true,
);
final RegExp _frameFieldRe = RegExp(
  '([a-z][a-z0-9_]*)=([^\\s\\]=$_unsafeCharClass]+)',
  unicode: true,
);
final RegExp _frameAttachmentIdRe = RegExp(
  r'^(?:[0-9a-f]{8}|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$',
);
final RegExp _frameTaskStatusRe = RegExp(r'^[a-z][a-z_]*$');
final RegExp _frameReplySentenceRe = RegExp(
  '^Reply: raft task reply "([^"\\s$_unsafeCharClass]+)"\$',
  unicode: true,
);

const String _downloadLabel = 'Download: ';
const String _replyLabel = 'Reply: ';
const String _viewLabel = 'View: ';

const Map<String, String> _frameSentenceUnder = {
  'attachment': _downloadLabel,
  'card-status': _viewLabel,
};

bool _raftLineIsUnsafe(String line) => _raftLineUnsafeRe.hasMatch(line);

/// Whether [line] is a canonical message header carrying `frames=1` once.
bool raftMessageHeaderHasFrames(String line) {
  final header = raftMessageHeaderRe.firstMatch(line)?.group(0);
  if (header == null || header.indexOf(']') != header.length - 2) return false;
  if (_raftLineIsUnsafe(header)) return false;
  final fields = header.substring(1, header.length - 2).split(' ');
  final named = fields.where((f) => f.startsWith('frames=')).toList();
  return !fields.contains('') && named.length == 1 && named[0] == 'frames=1';
}

/// Strips the column-0 gutter (`│` or `│ `) from a content line; null if not one.
String? stripRaftFrameGutter(String line) {
  if (!line.startsWith(raftFrameGutter)) return null;
  return line.startsWith(_raftFrameContentPrefix)
      ? line.substring(_raftFrameContentPrefix.length)
      : line.substring(raftFrameGutter.length);
}

/// Whether [value] is a valid `@handle` in a frame header.
bool isRaftFrameHandle(String value) =>
    value.startsWith('@') && _nameRe.hasMatch(value.substring(1));

/// Whether [value] is a canonical task ref (`#ch:#7`, `dm:@peer:#7`, `lounge:@agent:#7`).
bool isRaftFrameTaskRef(String value) {
  if (value.trim() != value) return false;
  return _channelTaskRefRe.hasMatch(value) ||
      _dmTaskRefRe.hasMatch(value) ||
      _loungeTaskRefRe.hasMatch(value);
}

/// Parsed `[raft <kind> k=v ...]` frame header.
@immutable
final class RaftFrameHeader {
  const RaftFrameHeader({required this.kind, required this.fields});

  final String kind;
  final Map<String, String> fields;
}

/// Parses a column-0 `[raft ...]` header line; null if malformed or duplicate keys.
RaftFrameHeader? parseRaftFrameHeader(String line) {
  final match = _frameHeaderRe.firstMatch(line);
  if (match == null) return null;
  final fields = <String, String>{};
  for (final field in _frameFieldRe.allMatches(match.group(2)!)) {
    final key = field.group(1)!;
    if (fields.containsKey(key)) return null;
    fields[key] = field.group(2)!;
  }
  return RaftFrameHeader(
    kind: match.group(1)!,
    fields: Map<String, String>.unmodifiable(fields),
  );
}

/// Sender self-description attached to a message (`[raft about who=@x by=self]`).
@immutable
final class RaftAttachedAbout {
  const RaftAttachedAbout({required this.who, required this.description});

  final String who;
  final String description;

  @override
  bool operator ==(Object other) =>
      other is RaftAttachedAbout &&
      other.who == who &&
      other.description == description;

  @override
  int get hashCode => Object.hash(who, description);
}

/// File attached to a message (`[raft attachment id=...]`).
@immutable
final class RaftAttachedAttachment {
  const RaftAttachedAttachment({required this.id, required this.filename});

  final String id;
  final String filename;

  @override
  bool operator ==(Object other) =>
      other is RaftAttachedAttachment &&
      other.id == id &&
      other.filename == filename;

  @override
  int get hashCode => Object.hash(id, filename);
}

/// Task attached to a message (`[raft task ref=... status=... assignee=...]`).
@immutable
final class RaftAttachedTask {
  const RaftAttachedTask({
    required this.ref,
    required this.status,
    required this.assignee,
  });

  final String ref;
  final String status;
  final String? assignee;

  @override
  bool operator ==(Object other) =>
      other is RaftAttachedTask &&
      other.ref == ref &&
      other.status == status &&
      other.assignee == assignee;

  @override
  int get hashCode => Object.hash(ref, status, assignee);
}

/// Free-text value frame (`[raft value key=...]`).
@immutable
final class RaftAttachedValue {
  const RaftAttachedValue({required this.key, required this.text});

  final String key;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is RaftAttachedValue && other.key == key && other.text == text;

  @override
  int get hashCode => Object.hash(key, text);
}

/// Structured frames attached under a `frames=1` message.
@immutable
final class RaftAttached {
  const RaftAttached({
    required this.about,
    required this.attachments,
    required this.tasks,
    required this.replyRef,
    required this.values,
    required this.skipped,
  });

  final RaftAttachedAbout? about;
  final List<RaftAttachedAttachment> attachments;
  final List<RaftAttachedTask> tasks;
  final String? replyRef;
  final List<RaftAttachedValue> values;
  final List<String> skipped;

  @override
  bool operator ==(Object other) =>
      other is RaftAttached &&
      other.about == about &&
      listEquals(other.attachments, attachments) &&
      listEquals(other.tasks, tasks) &&
      other.replyRef == replyRef &&
      listEquals(other.values, values) &&
      listEquals(other.skipped, skipped);

  @override
  int get hashCode => Object.hash(
    about,
    Object.hashAll(attachments),
    Object.hashAll(tasks),
    replyRef,
    Object.hashAll(values),
    Object.hashAll(skipped),
  );
}

/// Line range `[start, end)` of one frame or sentence in an attached run.
@immutable
final class RaftAttachedUnit {
  const RaftAttachedUnit({required this.start, required this.end});

  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is RaftAttachedUnit && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// Result of [readRaftAttached].
@immutable
final class RaftAttachedRun {
  const RaftAttachedRun({
    required this.attached,
    required this.units,
    required this.end,
  });

  final RaftAttached attached;
  final List<RaftAttachedUnit> units;
  final int end;
}

/// Whether [line] begins an attached-frame run at column 0.
bool startsRaftAttached(String line) {
  if (stripRaftFrameGutter(line) != null) return false;
  return parseRaftFrameHeader(line) != null ||
      _frameReplySentenceRe.hasMatch(line);
}

/// Reads a contiguous run of attached frames starting at [from] under a `frames=1` header.
RaftAttachedRun? readRaftAttached(
  List<String> lines,
  int from, {
  required String? sender,
  int? until,
  RaftAttached? into,
}) {
  final limit = until ?? lines.length;
  if (from >= limit || !startsRaftAttached(lines[from])) return null;

  var about = into?.about;
  final attachments = <RaftAttachedAttachment>[...?into?.attachments];
  final tasks = <RaftAttachedTask>[...?into?.tasks];
  var replyRef = into?.replyRef;
  final values = <RaftAttachedValue>[...?into?.values];
  final skipped = <String>[...?into?.skipped];
  final units = <RaftAttachedUnit>[];

  String? sentenceAbove;
  var at = from;
  while (at < limit) {
    final line = lines[at];
    if (stripRaftFrameGutter(line) != null) break;
    final header = parseRaftFrameHeader(line);
    if (header == null) {
      if (_raftLineIsUnsafe(line)) break;
      if (line.startsWith(_replyLabel)) {
        final reply = _frameReplySentenceRe.firstMatch(line);
        if (reply != null && isRaftFrameTaskRef(reply.group(1)!)) {
          replyRef ??= reply.group(1)!;
        }
        units.add(RaftAttachedUnit(start: at, end: at + 1));
      } else if (sentenceAbove != null && line.startsWith(sentenceAbove)) {
        final previous = units.removeLast();
        units.add(RaftAttachedUnit(start: previous.start, end: at + 1));
      } else {
        break;
      }
      sentenceAbove = null;
      at++;
      continue;
    }

    final content = <String>[];
    var next = at + 1;
    for (; next < limit; next++) {
      final text = stripRaftFrameGutter(lines[next]);
      if (text == null) break;
      content.add(text);
    }
    units.add(RaftAttachedUnit(start: at, end: next));
    at = next;
    sentenceAbove = _frameSentenceUnder[header.kind];

    final who = header.fields['who'];
    final id = header.fields['id'];
    final ref = header.fields['ref'];
    final status = header.fields['status'];
    final assignee = header.fields['assignee'];
    final key = header.fields['key'];

    if (header.kind == 'about' &&
        about == null &&
        who != null &&
        isRaftFrameHandle(who) &&
        who == sender &&
        header.fields['by'] == 'self') {
      about = RaftAttachedAbout(who: who, description: content.join('\n'));
    } else if (header.kind == 'attachment' &&
        id != null &&
        _frameAttachmentIdRe.hasMatch(id) &&
        content.isNotEmpty) {
      attachments.add(
        RaftAttachedAttachment(id: id, filename: content.join('\n')),
      );
    } else if (header.kind == 'task' &&
        ref != null &&
        isRaftFrameTaskRef(ref) &&
        status != null &&
        _frameTaskStatusRe.hasMatch(status) &&
        (assignee == null || isRaftFrameHandle(assignee))) {
      tasks.add(RaftAttachedTask(ref: ref, status: status, assignee: assignee));
    } else if (header.kind == 'value' && key != null) {
      values.add(RaftAttachedValue(key: key, text: content.join('\n')));
    } else {
      skipped.add(header.kind);
    }
  }

  return RaftAttachedRun(
    attached: RaftAttached(
      about: about,
      attachments: List<RaftAttachedAttachment>.unmodifiable(attachments),
      tasks: List<RaftAttachedTask>.unmodifiable(tasks),
      replyRef: replyRef,
      values: List<RaftAttachedValue>.unmodifiable(values),
      skipped: List<String>.unmodifiable(skipped),
    ),
    units: List<RaftAttachedUnit>.unmodifiable(units),
    end: at,
  );
}

// ---------------------------------------------------------------------------
// Delivery segments & parser (`raftDeliveryParse.ts`)

/// Why an opener-header inbox notice arrived.
enum RaftInboxReason { newMessages, away, idle }

/// Summary of older unread messages outside the listed targets.
@immutable
final class RaftInboxOlderUnread {
  const RaftInboxOlderUnread({required this.messages, required this.targets});

  final int messages;
  final int targets;

  @override
  bool operator ==(Object other) =>
      other is RaftInboxOlderUnread &&
      other.messages == messages &&
      other.targets == targets;

  @override
  int get hashCode => Object.hash(messages, targets);
}

/// One target row inside a `[Raft inbox notice: ...]` block.
@immutable
final class RaftInboxTarget {
  const RaftInboxTarget({
    required this.target,
    required this.pending,
    required this.latestSender,
    this.latestExternalSender,
    required this.preview,
    required this.mentioned,
  });

  final String target;
  final int? pending;
  final String? latestSender;
  final AgentExternalSender? latestExternalSender;
  final String? preview;
  final bool mentioned;

  @override
  bool operator ==(Object other) =>
      other is RaftInboxTarget &&
      other.target == target &&
      other.pending == pending &&
      other.latestSender == latestSender &&
      other.latestExternalSender == latestExternalSender &&
      other.preview == preview &&
      other.mentioned == mentioned;

  @override
  int get hashCode => Object.hash(
    target,
    pending,
    latestSender,
    latestExternalSender,
    preview,
    mentioned,
  );
}

/// One task line inside a `[Raft task notice: ...]` block.
@immutable
final class RaftTaskItem {
  const RaftTaskItem({
    required this.ref,
    required this.status,
    required this.title,
    required this.why,
  });

  final String ref;
  final String status;
  final String title;
  final String? why;

  @override
  bool operator ==(Object other) =>
      other is RaftTaskItem &&
      other.ref == ref &&
      other.status == status &&
      other.title == title &&
      other.why == why;

  @override
  int get hashCode => Object.hash(ref, status, title, why);
}

/// One `key=value` header field of a delivered message.
@immutable
final class RaftField {
  const RaftField({required this.key, required this.value});

  final String key;
  final String value;

  @override
  bool operator ==(Object other) =>
      other is RaftField && other.key == key && other.value == value;

  @override
  int get hashCode => Object.hash(key, value);
}

/// One segment of a Raft delivery text, spanning `[start, end)`.
@immutable
sealed class RaftNoticeSegment {
  const RaftNoticeSegment({required this.start, required this.end});

  final int start;
  final int end;
}

final class RaftTextSegment extends RaftNoticeSegment {
  const RaftTextSegment({required super.start, required super.end});

  @override
  bool operator ==(Object other) =>
      other is RaftTextSegment && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash('text', start, end);
}

final class RaftInboxNoticeSegment extends RaftNoticeSegment {
  const RaftInboxNoticeSegment({
    required super.start,
    required super.end,
    required this.pendingTotal,
    required this.targets,
    this.reason,
    this.older,
  });

  final int? pendingTotal;
  final List<RaftInboxTarget> targets;
  final RaftInboxReason? reason;
  final RaftInboxOlderUnread? older;

  @override
  bool operator ==(Object other) =>
      other is RaftInboxNoticeSegment &&
      other.start == start &&
      other.end == end &&
      other.pendingTotal == pendingTotal &&
      listEquals(other.targets, targets) &&
      other.reason == reason &&
      other.older == older;

  @override
  int get hashCode => Object.hash(
    'inbox',
    start,
    end,
    pendingTotal,
    Object.hashAll(targets),
    reason,
    older,
  );
}

final class RaftTaskNoticeSegment extends RaftNoticeSegment {
  const RaftTaskNoticeSegment({
    required super.start,
    required super.end,
    required this.count,
    required this.tasks,
  });

  final int? count;
  final List<RaftTaskItem> tasks;

  @override
  bool operator ==(Object other) =>
      other is RaftTaskNoticeSegment &&
      other.start == start &&
      other.end == end &&
      other.count == count &&
      listEquals(other.tasks, tasks);

  @override
  int get hashCode =>
      Object.hash('task', start, end, count, Object.hashAll(tasks));
}

final class RaftMessageNoticeSegment extends RaftNoticeSegment {
  const RaftMessageNoticeSegment({
    required super.start,
    required super.end,
    required this.fields,
    required this.target,
    required this.time,
    required this.sender,
    this.externalSender,
    required this.body,
    this.attached,
  });

  final List<RaftField> fields;
  final String? target;
  final String? time;
  final String? sender;
  final AgentExternalSender? externalSender;
  final String body;
  final RaftAttached? attached;

  @override
  bool operator ==(Object other) =>
      other is RaftMessageNoticeSegment &&
      other.start == start &&
      other.end == end &&
      listEquals(other.fields, fields) &&
      other.target == target &&
      other.time == time &&
      other.sender == sender &&
      other.externalSender == externalSender &&
      other.body == body &&
      other.attached == attached;

  @override
  int get hashCode => Object.hash(
    'message',
    start,
    end,
    Object.hashAll(fields),
    target,
    time,
    sender,
    externalSender,
    body,
    attached,
  );
}

final class RaftGenericNoticeSegment extends RaftNoticeSegment {
  const RaftGenericNoticeSegment({
    required super.start,
    required super.end,
    required this.label,
  });

  final String label;

  @override
  bool operator ==(Object other) =>
      other is RaftGenericNoticeSegment &&
      other.start == start &&
      other.end == end &&
      other.label == label;

  @override
  int get hashCode => Object.hash('generic', start, end, label);
}

/// Parsed Raft delivery containing at least one notice segment.
@immutable
final class RaftDelivery {
  const RaftDelivery({required this.segments, required this.notices});

  final List<RaftNoticeSegment> segments;
  final int notices;

  @override
  bool operator ==(Object other) =>
      other is RaftDelivery &&
      other.notices == notices &&
      listEquals(other.segments, segments);

  @override
  int get hashCode => Object.hash(notices, Object.hashAll(segments));
}

final class _Line {
  const _Line(this.start, this.text);

  final int start;
  final String text;

  int get end => start + text.length;
}

final class _Scan {
  const _Scan({
    required this.text,
    required this.lines,
    required this.texts,
    required this.nextOpener,
    required this.inBlock,
  });

  final String text;
  final List<_Line> lines;
  final List<String> texts;
  final List<int> nextOpener;
  final List<bool> inBlock;
}

final class _Found {
  const _Found(this.segment, this.next);

  final RaftNoticeSegment segment;
  final int next;
}

final class _MutableInboxTarget {
  _MutableInboxTarget({
    required this.target,
    required this.pending,
    required this.latestSender,
    this.latestExternalSender,
    required this.preview,
    required this.mentioned,
  });

  final String target;
  final int? pending;
  String? latestSender;
  AgentExternalSender? latestExternalSender;
  String? preview;
  final bool mentioned;

  RaftInboxTarget build() => RaftInboxTarget(
    target: target,
    pending: pending,
    latestSender: latestSender,
    latestExternalSender: latestExternalSender,
    preview: preview,
    mentioned: mentioned,
  );
}

List<_Line> _splitLines(String text) {
  final lines = <_Line>[];
  var start = 0;
  while (true) {
    final newline = text.indexOf('\n', start);
    if (newline == -1) {
      lines.add(_Line(start, text.substring(start)));
      return lines;
    }
    lines.add(_Line(start, text.substring(start, newline)));
    start = newline + 1;
  }
}

int _noticeLimit(_Scan scan, int index) {
  final lines = scan.lines;
  final start = lines[index].start;
  final cap = math.min(
    math.min(scan.nextOpener[index] - 1, index + _maxNoticeLines - 1),
    lines.length - 1,
  );
  var last = index;
  while (last < cap && lines[last + 1].start - start <= _maxNoticeChars) {
    last++;
  }
  return last;
}

int _closingBracket(String text, int from, int until) {
  var depth = 0;
  final end = math.min(until, from + _maxNoticeChars);
  for (var index = from; index < end; index++) {
    final unit = text.codeUnitAt(index);
    if (unit == 0x5b) {
      depth++;
    } else if (unit == 0x5d && --depth == 0) {
      return index;
    }
  }
  return -1;
}

int _lineAt(List<_Line> lines, int first, int offset) {
  var index = first;
  while (index + 1 < lines.length && lines[index + 1].start <= offset) {
    index++;
  }
  return index;
}

final RegExp _genericLabelRe = RegExp(r'^\[Raft ([^:\]]+)');

_Found _generic(_Scan scan, int index) {
  final lines = scan.lines;
  final line = lines[index];
  final close = _closingBracket(
    scan.text,
    line.start,
    lines[_noticeLimit(scan, index)].end,
  );
  final last = close == -1 ? index : _lineAt(lines, index, close);
  final label = _genericLabelRe.firstMatch(line.text)?.group(1)?.trim() ?? '';
  return _Found(
    RaftGenericNoticeSegment(
      label: label,
      start: line.start,
      end: lines[last].end,
    ),
    last + 1,
  );
}

/// Shared `EXTERNAL_SOURCE`: the wire names, as the daemon writes them.
final String _externalSourcePattern =
    '(?:${AgentExternalSenderSource.values.map((s) => s.wire).join('|')})';
final String _externalSenderSource =
    '($_externalSourcePattern:"(?:[^"\\\\]|\\\\.)*")';
final String _externalSenderPlain = '@\\+($_externalSourcePattern:[^:]+?)';

final RegExp _inboxHeaderRe = RegExp(
  r'^Inbox update: (?:(\d+) messages? pending)?',
);
final RegExp _inboxRowRe = RegExp(r'^(\S.*?) {2}pending: (\d+) messages?(.*)$');
final RegExp _inboxPreviewRe = RegExp(
  r'^ {2}latest(?: @([^:]+))?: ("(?:[^"\\]|\\.)*")',
);
final RegExp _inboxPreviewExternalRe = RegExp(
  '^ {2}latest (?:$_externalSenderSource|$_externalSenderPlain): ("(?:[^"\\\\]|\\\\.)*")',
);
final RegExp _inboxLatestExternalRe = RegExp(
  '(?:^| · | )latest (?:sender )?(?:$_externalSenderSource|$_externalSenderPlain(?= · |\$))',
);
final RegExp _inboxLatestSenderRe = RegExp(r' latest sender @(\S+)');
final RegExp _inboxRowV2Re = RegExp(r'^(\S[^·]*?) · (.+)$');
final RegExp _inboxPreviewV2Re = RegExp(
  r'^ {2}("(?:[^"\\]|\\.)*") \((?:truncated )?preview\)',
);
final RegExp _v2LatestRe = RegExp(r'^latest @(\S+)(?: \(agent\))?$');
final RegExp _v2UnreadRe = RegExp(r'^(\d+) unread$');
final RegExp _v2NewRe = RegExp(r'^(\d+) new, not yet delivered$');
final RegExp _v2PendingRe = RegExp(r'^(\d+) pending$');
final RegExp _v2NotInListRe = RegExp(r'^(\d+) not in this list$');
final RegExp _v2BelowRe = RegExp(r'^(\d+) messages? below$');
final RegExp _v2MentionedRe = RegExp(r'^mentions you(?: \d+x)?$');
final RegExp _taskPrefixRe = RegExp(r'^task ');

final RegExp _inboxOpenerRe = RegExp(
  r'^\[Raft inbox notice: (?:(new since your last notice|unread from while you were away), in \d+ targets?'
  r'(?:; (?:a person is waiting on you in 1 conversation|people are waiting on you in \d+ conversations))?'
  r'|nothing new(?:, \d+ tasks? waiting on you)?(?:, \d+ reminders? not acked)?)$',
);
final RegExp _inboxOlderRe = RegExp(
  r'^Older unread: (\d+) messages? in (\d+) targets?\.',
);
final RegExp _inboxNotARowRe = RegExp(
  r'^(?:Waiting on you, longest first:|Everything else, newest first:|\d+ more conversations? where (?:a person is|people are) waiting: .*)$',
);

String? _unquoteJsonString(String value) {
  try {
    final decoded = jsonDecode(value);
    return decoded is String ? decoded : null;
  } on FormatException {
    return null;
  }
}

AgentExternalSender? _externalSenderOf(String? quoted, [String? plain]) {
  final text = quoted ?? plain;
  if (text == null || text.isEmpty) return null;
  final colon = text.indexOf(':');
  if (colon == -1) return null;
  final name = quoted != null
      ? _unquoteJsonString(text.substring(colon + 1))
      : text.substring(colon + 1);
  if (name == null) return null;
  return parseAgentExternalSender(text.substring(0, colon), name);
}

_MutableInboxTarget? _inboxRowV2(String line) {
  final row = _inboxRowV2Re.firstMatch(line);
  if (row == null) return null;
  final rest = row.group(2)!;
  final parts = rest.split(' · ');
  int? count(RegExp pattern) {
    for (final part in parts) {
      final match = pattern.firstMatch(part);
      if (match != null) return int.parse(match.group(1)!);
    }
    return null;
  }

  final external = _inboxLatestExternalRe.firstMatch(rest);
  final latestExternalSender = external != null
      ? _externalSenderOf(external.group(1), external.group(2))
      : null;
  String? latest;
  if (latestExternalSender == null) {
    for (final part in parts) {
      final match = _v2LatestRe.firstMatch(part);
      if (match != null) {
        latest = match.group(1);
        break;
      }
    }
  }
  return _MutableInboxTarget(
    target: row.group(1)!.replaceFirst(_taskPrefixRe, ''),
    pending:
        count(_v2UnreadRe) ??
        count(_v2NewRe) ??
        count(_v2PendingRe) ??
        count(_v2NotInListRe) ??
        count(_v2BelowRe),
    latestSender: latest,
    latestExternalSender: latestExternalSender,
    preview: null,
    mentioned: parts.any(_v2MentionedRe.hasMatch),
  );
}

_Found _inboxWithHeader(_Scan scan, int index, RegExpMatch opener) {
  final lines = scan.lines;
  final limit = _noticeLimit(scan, index);
  var close = -1;
  for (var at = index + 1; at <= limit; at++) {
    if (lines[at].text == ']') {
      close = at;
      break;
    }
  }
  if (close == -1) return _generic(scan, index);

  final targets = <_MutableInboxTarget>[];
  RaftInboxOlderUnread? older;
  var localSection = false;
  _MutableInboxTarget? current;
  for (var at = index + 1; at < close; at++) {
    final text = lines[at].text;
    if (text.trim().isEmpty) {
      localSection = true;
      continue;
    }
    if (text.startsWith(' ')) {
      final preview = current != null
          ? _inboxPreviewV2Re.firstMatch(text)
          : null;
      if (preview != null && current != null) {
        current.preview = _unquoteJsonString(preview.group(1)!);
      }
      continue;
    }
    final olderLine = _inboxOlderRe.firstMatch(text);
    if (olderLine != null) {
      older = RaftInboxOlderUnread(
        messages: int.parse(olderLine.group(1)!),
        targets: int.parse(olderLine.group(2)!),
      );
      continue;
    }
    if (_inboxNotARowRe.hasMatch(text)) {
      current = null;
      continue;
    }
    current =
        _inboxRowV2(text) ??
        (localSection
            ? null
            : _MutableInboxTarget(
                target: text.replaceFirst(_taskPrefixRe, ''),
                pending: null,
                latestSender: null,
                preview: null,
                mentioned: false,
              ));
    if (current != null) targets.add(current);
  }

  final openerReason = opener.group(1);
  final reason = openerReason == null
      ? RaftInboxReason.idle
      : openerReason.startsWith('new')
      ? RaftInboxReason.newMessages
      : RaftInboxReason.away;

  return _Found(
    RaftInboxNoticeSegment(
      pendingTotal: null,
      targets: List<RaftInboxTarget>.unmodifiable(
        targets.map((t) => t.build()),
      ),
      reason: reason,
      older: older,
      start: lines[index].start,
      end: lines[close].end,
    ),
    close + 1,
  );
}

_Found _inbox(_Scan scan, int index) {
  final lines = scan.lines;
  final opener = _inboxOpenerRe.firstMatch(lines[index].text);
  if (opener != null) return _inboxWithHeader(scan, index, opener);
  final limit = _noticeLimit(scan, index);
  var close = -1;
  for (var at = index + 1; at <= limit; at++) {
    if (lines[at].text.trim() == ']') {
      close = at;
      break;
    }
  }
  final header = close == -1 || index + 1 >= lines.length
      ? null
      : _inboxHeaderRe.firstMatch(lines[index + 1].text);
  if (close == -1 || header == null) return _generic(scan, index);

  final targets = <_MutableInboxTarget>[];
  for (var at = index + 2; at < close; at++) {
    final lineText = lines[at].text;
    final row = _inboxRowRe.firstMatch(lineText);
    if (row != null) {
      final details = row.group(3) ?? '';
      final external = _inboxLatestExternalRe.firstMatch(details);
      final latestExternalSender = external != null
          ? _externalSenderOf(external.group(1), external.group(2))
          : null;
      targets.add(
        _MutableInboxTarget(
          target: row.group(1)!,
          pending: int.parse(row.group(2)!),
          latestSender: latestExternalSender != null
              ? null
              : _inboxLatestSenderRe.firstMatch(details)?.group(1),
          latestExternalSender: latestExternalSender,
          preview: null,
          mentioned: details.contains('you were mentioned'),
        ),
      );
      continue;
    }
    final rowV2 = _inboxRowV2(lineText);
    if (rowV2 != null) {
      targets.add(rowV2);
      continue;
    }
    final previewV2 = _inboxPreviewV2Re.firstMatch(lineText);
    if (previewV2 != null && targets.isNotEmpty) {
      targets.last.preview = _unquoteJsonString(previewV2.group(1)!);
      continue;
    }
    final externalPreview = _inboxPreviewExternalRe.firstMatch(lineText);
    if (externalPreview != null && targets.isNotEmpty) {
      final last = targets.last;
      last.preview = _unquoteJsonString(externalPreview.group(3)!);
      final previewSender =
          last.latestExternalSender ??
          _externalSenderOf(externalPreview.group(1), externalPreview.group(2));
      if (previewSender != null) {
        last.latestSender = null;
        last.latestExternalSender = previewSender;
      }
      continue;
    }
    final preview = _inboxPreviewRe.firstMatch(lineText);
    if (preview != null && targets.isNotEmpty) {
      final last = targets.last;
      last.preview = _unquoteJsonString(preview.group(2)!);
      last.latestSender ??= preview.group(1)?.trim();
    }
  }

  final guidance = close + 1 < lines.length ? lines[close + 1].text : '';
  final last =
      guidance.startsWith('These messages have not been read') ||
          guidance.contains('raft inbox read --target <item>')
      ? close + 1
      : close;
  return _Found(
    RaftInboxNoticeSegment(
      pendingTotal: header.group(1) != null
          ? int.parse(header.group(1)!)
          : null,
      targets: List<RaftInboxTarget>.unmodifiable(
        targets.map((t) => t.build()),
      ),
      start: lines[index].start,
      end: lines[last].end,
    ),
    last + 1,
  );
}

final RegExp _taskHeaderRe = RegExp(
  r'^\[Raft task notice: (?:(\d+) tasks? (?:is|are) waiting on you(?:; (\d+) you created (?:has|have) no assignee)?|(\d+) tasks? you created (?:has|have) no assignee)\.',
);
final RegExp _taskLineRe = RegExp(
  r'^(\S*#\d+) \[([a-z_]+)\] (.*?)(?: — (.*))?$',
);
final RegExp _taskEndRe = RegExp(r'no reply needed\.\]\s*$');

_Found _task(_Scan scan, int index) {
  final lines = scan.lines;
  final limit = _noticeLimit(scan, index);
  var last = -1;
  for (var at = index; at <= limit; at++) {
    if (_taskEndRe.hasMatch(lines[at].text)) {
      last = at;
      break;
    }
  }
  if (last == -1) {
    final close = _closingBracket(
      scan.text,
      lines[index].start,
      lines[limit].end,
    );
    if (close != -1) last = _lineAt(lines, index, close);
  }
  final header = _taskHeaderRe.firstMatch(lines[index].text);
  final tasks = <RaftTaskItem>[];
  for (var at = index + 1; last != -1 && at <= last; at++) {
    final item = _taskLineRe.firstMatch(lines[at].text);
    if (item != null) {
      tasks.add(
        RaftTaskItem(
          ref: item.group(1)!,
          status: item.group(2)!,
          title: item.group(3)!,
          why: item.group(4),
        ),
      );
    }
  }
  if (last == -1 || (header == null && tasks.isEmpty)) {
    return _generic(scan, index);
  }
  final count = header == null
      ? null
      : (header.group(1) != null ? int.parse(header.group(1)!) : 0) +
            (header.group(2) != null ? int.parse(header.group(2)!) : 0) +
            (header.group(3) != null ? int.parse(header.group(3)!) : 0);
  return _Found(
    RaftTaskNoticeSegment(
      count: count,
      tasks: List<RaftTaskItem>.unmodifiable(tasks),
      start: lines[index].start,
      end: lines[last].end,
    ),
    last + 1,
  );
}

final RegExp _headerRe = RegExp(r'^\[(target=[^\]]*)\] ?(.*)$');
final RegExp _senderRe = RegExp(
  r'^@([^\s:]+)(?: \([^)]*\))?(?: — (.*)|: ?(.*))$',
);
final RegExp _senderExternalRe = RegExp(
  '^$_externalSenderSource(?: \\([^)]*\\))?(?: — (.*)|: ?(.*))\$',
);
final RegExp _senderExternalPlainRe = RegExp('^$_externalSenderPlain: ?(.*)\$');
final RegExp _headerFieldRe = RegExp(r'(\w+)=(.*?)(?= \w+=|$)');
final RegExp _catchupSkippedEarlierRe = RegExp(
  r"^\d+ earlier messages? here weren't sent and now counts? as read\.",
);

List<RaftField> _headerFields(String source) => [
  for (final match in _headerFieldRe.allMatches(source))
    RaftField(key: match.group(1)!, value: match.group(2)!),
];

bool _startsNotice(String line) =>
    line.startsWith('[target=') || line.startsWith('[Raft ');

enum _PayloadState { label, open }

_Found? _message(_Scan scan, int index) {
  final lines = scan.lines;
  final inBlock = scan.inBlock;
  final line = lines[index];
  final header = _headerRe.firstMatch(line.text);
  if (header == null) return null;

  var last = index;
  while (last + 1 < lines.length) {
    final next = lines[last + 1].text;
    if (next.trim().isEmpty ||
        inBlock[last + 1] ||
        _startsNotice(next) ||
        next.startsWith('Respond as appropriate') ||
        _catchupSkippedEarlierRe.hasMatch(next)) {
      break;
    }
    last++;
  }

  final fields = _headerFields(header.group(1)!);
  String? field(String key) {
    for (final entry in fields) {
      if (entry.key == key) return entry.value;
    }
    return null;
  }

  final rest = header.group(2) ?? '';
  final external = _senderExternalRe.firstMatch(rest);
  final plain = external != null
      ? null
      : _senderExternalPlainRe.firstMatch(rest);
  final externalSender = external != null
      ? _externalSenderOf(external.group(1))
      : plain != null
      ? _externalSenderOf(null, plain.group(1))
      : null;
  final sender = externalSender != null ? null : _senderRe.firstMatch(rest);
  final externalBody = external != null
      ? (external.group(2) ?? external.group(3) ?? '')
      : plain != null
      ? (plain.group(2) ?? '')
      : null;

  final firstBodyLine = externalSender != null && externalBody != null
      ? externalBody
      : sender != null
      ? (sender.group(2) ?? sender.group(3) ?? '')
      : rest;
  final bodyLines = <String>[firstBodyLine];

  RaftAttached? attached;
  final framed = raftMessageHeaderHasFrames(line.text);
  _PayloadState? payload;
  final senderHandle = sender != null ? '@${sender.group(1)!}' : null;

  for (var at = index + 1; at <= last;) {
    final run = framed && payload != _PayloadState.open
        ? readRaftAttached(
            scan.texts,
            at,
            sender: senderHandle,
            until: last + 1,
            into: attached,
          )
        : null;
    if (run != null) {
      attached = run.attached;
      at = run.end;
      payload = null;
      continue;
    }
    final text = lines[at].text;
    if (payload == _PayloadState.label && text == '{') {
      payload = _PayloadState.open;
    } else if (payload == _PayloadState.open && text.startsWith('  ')) {
      payload = _PayloadState.open;
    } else {
      payload = text == 'payload:' ? _PayloadState.label : null;
    }
    bodyLines.add(
      text.startsWith(agentBodyContinuationPrefix)
          ? text.substring(agentBodyContinuationPrefix.length)
          : text,
    );
    at++;
  }

  return _Found(
    RaftMessageNoticeSegment(
      fields: List<RaftField>.unmodifiable(fields),
      target: field('target'),
      time: field('time'),
      sender: sender?.group(1),
      externalSender: externalSender,
      body: bodyLines.join('\n'),
      attached: attached,
      start: line.start,
      end: lines[last].end,
    ),
    last + 1,
  );
}

_Found? _noticeAt(_Scan scan, int index) {
  if (scan.inBlock[index]) return null;
  final line = scan.lines[index].text;
  if (line.startsWith('[target=')) return _message(scan, index);
  if (line.startsWith('[Raft inbox notice:')) return _inbox(scan, index);
  if (line.startsWith('[Raft task notice:')) return _task(scan, index);
  if (line.startsWith('[Raft ')) return _generic(scan, index);
  return null;
}

final RegExp _whitespaceCharRe = RegExp(r'\s');

/// Parses a Raft turn-input delivery into notices and interleaved text segments;
/// returns null when [text] contains no notices.
RaftDelivery? parseRaftDelivery(String text) {
  if (!text.contains('[target=') && !text.contains('[Raft ')) return null;
  final lines = _splitLines(text);
  final texts = [for (final line in lines) line.text];
  final inBlock = linesInsideRaftBlocks(texts);
  for (var index = 0; index < lines.length; index++) {
    if (raftBlockTagLineRe.hasMatch(lines[index].text)) inBlock[index] = true;
  }
  final nextOpener = List<int>.filled(lines.length, lines.length);
  for (var index = lines.length - 1, next = lines.length; index >= 0; index--) {
    nextOpener[index] = next;
    if (inBlock[index] || _startsNotice(lines[index].text)) next = index;
  }
  final scan = _Scan(
    text: text,
    lines: lines,
    texts: texts,
    nextOpener: nextOpener,
    inBlock: inBlock,
  );

  final segments = <RaftNoticeSegment>[];
  int? textStart;
  void flush(int until) {
    if (textStart == null) return;
    var start = textStart!;
    var end = until;
    while (start < end && _whitespaceCharRe.hasMatch(text[start])) {
      start++;
    }
    while (end > start && _whitespaceCharRe.hasMatch(text[end - 1])) {
      end--;
    }
    if (end > start) {
      segments.add(RaftTextSegment(start: start, end: end));
    }
    textStart = null;
  }

  var notices = 0;
  for (var index = 0; index < lines.length;) {
    final found = _noticeAt(scan, index);
    if (found != null) {
      flush(lines[index].start);
      segments.add(found.segment);
      notices++;
      index = found.next;
      continue;
    }
    textStart ??= lines[index].start;
    index++;
  }
  flush(text.length);
  if (notices == 0) return null;
  return RaftDelivery(
    segments: List<RaftNoticeSegment>.unmodifiable(segments),
    notices: notices,
  );
}

final class _CachedDelivery {
  const _CachedDelivery(this.value);
  final RaftDelivery? value;
}

final Expando<_CachedDelivery> _partDeliveries = Expando<_CachedDelivery>(
  'raftDeliveryOfPart',
);

/// Parses and memoizes the delivery of [part] per part instance.
RaftDelivery? raftDeliveryOfPart(AgentContextViewTextPart part) {
  final cached = _partDeliveries[part];
  if (cached != null) return cached.value;
  final delivery = parseRaftDelivery(part.text);
  _partDeliveries[part] = _CachedDelivery(delivery);
  return delivery;
}

/// Returns the index of the segment containing [offset], or -1.
int raftSegmentAt(List<RaftNoticeSegment> segments, int offset) {
  for (var i = 0; i < segments.length; i++) {
    final segment = segments[i];
    if (segment.start <= offset && offset < segment.end) return i;
  }
  return -1;
}
