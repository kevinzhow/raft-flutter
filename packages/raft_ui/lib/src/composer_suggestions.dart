import 'package:flutter/widgets.dart';

class RaftComposerSuggestion {
  const RaftComposerSuggestion({
    required this.type,
    required this.id,
    required this.name,
    this.title,
    this.detail,
    this.serverLabel,
    this.originServers = const [],
    this.guest = false,
    this.inChannel = true,
    this.threadRank,
    this.archived = false,
    this.referenceText,
    this.avatar,
    this.mutedAvatar,
  });
  final String type, id, name;
  final String? title, detail, referenceText;

  final String? serverLabel;
  final List<String> originServers;
  final bool guest;

  final Widget? avatar, mutedAvatar;
  final bool inChannel;

  final int? threadRank;

  final bool archived;
  bool get isMention => type == 'user' || type == 'agent' || type == 'external';
  String get insertion =>
      referenceText ?? '${type == 'channel' ? '#' : '@'}$name';
  Map<String, dynamic> get mention => {'type': type, 'id': id, 'name': name};
}

bool raftStructuredMentionAppears(String text, String name) {
  if (!RegExp(r'^[\p{L}\p{N}_-]+$', unicode: true).hasMatch(name)) return false;
  final prose = text.replaceAll(
    RegExp(
      r'```[\s\S]*?(?:```|$)|~~~[\s\S]*?(?:~~~|$)|`[^`]*(?:`|$)|\\<@[\p{L}\p{N}_-]+>|\[(?:\\.|[^\]\\])*\]\(<(?:raft-ref://(?:computer|app)|computer:|app:)[^<>\n]*>\)',
      unicode: true,
    ),
    '',
  );
  return RegExp(
    '@${RegExp.escape(name)}(?![\\p{L}\\p{N}_-])',
    unicode: true,
  ).hasMatch(prose);
}

class RaftComposerTrigger {
  const RaftComposerTrigger(this.prefix, this.query, this.start, this.end);
  final String prefix, query;
  final int start, end;
}

RaftComposerTrigger? raftComposerTrigger(String text, int cursor) {
  if (cursor < 0 || cursor > text.length) return null;
  final before = text.substring(0, cursor);
  if (RegExp(r'```|~~~').allMatches(before).length.isOdd) return null;
  if ('`'.allMatches(before.replaceAll('```', '')).length.isOdd) return null;
  final match = RegExp(
    r'([@#])([\p{L}\p{N}_-]*)$',
    unicode: true,
  ).firstMatch(before);
  return match == null
      ? null
      : RaftComposerTrigger(match[1]!, match[2]!, match.start, cursor);
}
