import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_activity_summaries.dart' show joinConjunction;
import 'icu_message.dart';
import 'management_support.dart' show managementMap, pageIdentity;

class MemberRemovalImpact {
  const MemberRemovalImpact({
    required this.computers,
    required this.computerNames,
    required this.othersAgents,
  });
  final int computers, othersAgents;
  final List<String> computerNames;

  static MemberRemovalImpact parse(Object? value) {
    final map = managementMap(value);
    int count(Object? n) => n is num ? n.toInt() : 0;
    return MemberRemovalImpact(
      computers: count(map['computers']),
      othersAgents: count(map['othersAgents']),
      computerNames: [
        for (final name in (map['computerNames'] as List? ?? const []))
          if (name is String) name,
      ],
    );
  }
}

enum MemberRemovalImpactKind { none, loading, ready, failed }

class MemberRemovalImpactRead {
  MemberRemovalImpactRead(this.w, this.onChange);
  final WorkspaceController w;
  final VoidCallback onChange;

  static const timeout = Duration(seconds: 10);

  String? _path;
  MemberRemovalImpactKind kind = MemberRemovalImpactKind.none;
  MemberRemovalImpact? impact;

  void sync(String? serverId, String? memberId) {
    final path = memberId == null || serverId == null
        ? null
        : '/servers/$serverId/members/$memberId/removal-impact';
    if (path == _path) return;
    _path = path;
    impact = null;
    if (path == null) {
      kind = MemberRemovalImpactKind.none;
      return;
    }
    kind = MemberRemovalImpactKind.loading;
    unawaited(_read(path));
  }

  Future<void> _read(String path) async {
    final identity = pageIdentity(w);
    try {
      final data = await w.query(path).timeout(timeout);
      if (path != _path || identity != pageIdentity(w)) return;
      impact = MemberRemovalImpact.parse(data);
      kind = MemberRemovalImpactKind.ready;
    } catch (_) {
      if (path != _path || identity != pageIdentity(w)) return;
      kind = MemberRemovalImpactKind.failed;
    }
    onChange();
  }
}

Widget? ownComputersTransferNote(
  BuildContext context,
  MemberRemovalImpactRead read,
) {
  final impact = read.impact;
  if (read.kind != MemberRemovalImpactKind.ready ||
      impact == null ||
      impact.computers <= 0) {
    return null;
  }
  final chinese = Localizations.localeOf(context).languageCode == 'zh';
  final names = joinConjunction([
    ...impact.computerNames,
    if (impact.computerNames.length < impact.computers)
      raftText(context, 'others'),
  ], chinese: chinese);
  return RaftOwnComputersTransferNote(
    icuText(
      context,
      "You attached {computers, plural, one {# Computer} other {# Computers}} here: {names}. {computers, plural, one {It stays} other {They stay}} online while you're a member. If you leave this server later, {computers, plural, one {it goes} other {they go}} offline until someone in the server sets up that machine again.",
      {'computers': impact.computers, 'names': names},
    ),
  );
}
