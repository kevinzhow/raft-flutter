// What removing a member, or leaving, takes offline (Web v1.71.2
// packages/shared/src/memberRemovalImpact.ts,
// components/member/useMemberRemovalImpact.ts and MemberRemovalImpactNote.tsx):
// read from `GET /servers/:id/members/:memberId/removal-impact`.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException, RaftClient;
import 'package:raft_ui/raft_ui.dart';

import '../data/source_list_format.dart';
import '../data/workspace_controller.dart';
import 'icu_message.dart';
import 'management_support.dart' show managementMap, pageIdentity;

/// `MemberAttachedComputer`: a live Computer the departing person is the
/// Attached by of, as the 409 `member_has_computer` refusal and the removal
/// impact list it.
class MemberAttachedComputer {
  const MemberAttachedComputer({
    required this.id,
    required this.machineId,
    required this.name,
    required this.agentCount,
    required this.othersAgentCount,
  });

  final String id;
  final String? machineId;
  final String name;
  final int agentCount;
  final int othersAgentCount;

  static MemberAttachedComputer? parse(Object? value) {
    final map = managementMap(value);
    final id = map['id'];
    final name = map['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    int count(Object? n) => n is num ? n.toInt() : 0;
    final machineId = map['machineId'];
    return MemberAttachedComputer(
      id: id,
      machineId: machineId is String && machineId.isNotEmpty ? machineId : null,
      name: name,
      agentCount: count(map['agentCount']),
      othersAgentCount: count(map['othersAgentCount']),
    );
  }
}

/// `MemberHandedOverComputer`: a live Computer here the person handed over to
/// someone else (a consumed handover from them; they are no longer Attached by).
class MemberHandedOverComputer {
  const MemberHandedOverComputer({
    required this.id,
    required this.machineId,
    required this.name,
  });

  final String id;
  final String? machineId;
  final String name;

  static MemberHandedOverComputer? parse(Object? value) {
    final map = managementMap(value);
    final id = map['id'];
    final name = map['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    final machineId = map['machineId'];
    return MemberHandedOverComputer(
      id: id,
      machineId: machineId is String && machineId.isNotEmpty ? machineId : null,
      name: name,
    );
  }
}

/// `MemberRemovalImpact`: the Computers the member attached (the route names
/// at most three), live blocking Computers, handed-over Computers, and agents
/// of other people on them.
class MemberRemovalImpact {
  const MemberRemovalImpact({
    required this.computers,
    required this.computerNames,
    required this.othersAgents,
    this.agents = 0,
    this.blocking = false,
    this.attachedComputers = const [],
    this.handedOverComputers = const [],
  });

  final int computers, agents, othersAgents;
  final List<String> computerNames;
  final bool blocking;
  final List<MemberAttachedComputer> attachedComputers;
  final List<MemberHandedOverComputer> handedOverComputers;

  /// Leaving or removing is refused while the person is the Attached by of a
  /// live Computer here (409 `member_has_computer`): those Computers.
  List<MemberAttachedComputer> get blockingComputers =>
      blocking ? attachedComputers : const [];

  static MemberRemovalImpact parse(Object? value) {
    final map = managementMap(value);
    int count(Object? n) => n is num ? n.toInt() : 0;
    return MemberRemovalImpact(
      computers: count(map['computers']),
      agents: count(map['agents']),
      othersAgents: count(map['othersAgents']),
      computerNames: [
        for (final name in (map['computerNames'] as List? ?? const []))
          if (name is String) name,
      ],
      blocking: map['blocking'] == true,
      attachedComputers: [
        for (final entry in (map['attachedComputers'] as List? ?? const []))
          ?MemberAttachedComputer.parse(entry),
      ],
      handedOverComputers: [
        for (final entry in (map['handedOverComputers'] as List? ?? const []))
          ?MemberHandedOverComputer.parse(entry),
      ],
    );
  }
}

enum MemberRemovalImpactKind { none, loading, ready, failed }

/// `refreshesOnMemberHasComputer`: when leaving or removing fails with 409
/// `member_has_computer`, re-reads the live Computers while keeping the dialog
/// error visible.
bool isMemberHasComputerError(Object error) =>
    error is RaftApiException && error.details['code'] == 'member_has_computer';

Future<T> refreshOnMemberHasComputer<T>(
  Future<T> Function() run,
  VoidCallback reload,
) async {
  try {
    return await run();
  } catch (error) {
    if (isMemberHasComputerError(error)) reload();
    rethrow;
  }
}

/// `useMemberRemovalImpact`: one read per path/revision; a path of null reads
/// nothing, and the answer of an earlier path/revision is never shown for a
/// later one.
class MemberRemovalImpactRead {
  MemberRemovalImpactRead(this.w, this.onChange);
  final WorkspaceController w;
  final VoidCallback onChange;

  /// A read that hangs must not hold anything back: after this it counts as
  /// failed (`IMPACT_READ_TIMEOUT_MS`).
  static const timeout = Duration(seconds: 10);

  String? _path;
  int _revision = 0;
  MemberRemovalImpactKind kind = MemberRemovalImpactKind.none;
  MemberRemovalImpact? impact;

  List<MemberAttachedComputer> get blockingComputers =>
      kind == MemberRemovalImpactKind.ready && impact != null
      ? impact!.blockingComputers
      : const [];

  /// Reads `/servers/:serverId/members/:memberId/removal-impact`; [skip] asks
  /// nothing (e.g. a Guest leaving), while a missing [serverId] or [memberId]
  /// without [skip] marks the read failed (`useMemberRemovalImpact.ts:28,44`).
  void sync(String? serverId, String? memberId, {bool skip = false}) {
    if (skip) {
      if (_path == null && kind == MemberRemovalImpactKind.none) return;
      _path = null;
      _revision++;
      impact = null;
      kind = MemberRemovalImpactKind.none;
      return;
    }
    final path = memberId == null || serverId == null
        ? ''
        : '/servers/$serverId/members/$memberId/removal-impact';
    if (path == _path) return;
    _path = path;
    _revision++;
    impact = null;
    if (path.isEmpty) {
      kind = MemberRemovalImpactKind.failed;
      return;
    }
    kind = MemberRemovalImpactKind.loading;
    unawaited(_read(path, _revision, fresh: false));
  }

  /// Re-reads the current path (e.g. after 409 `member_has_computer`).
  void reload() {
    final path = _path;
    if (path == null || path.isEmpty) return;
    _revision++;
    impact = null;
    kind = MemberRemovalImpactKind.loading;
    onChange();
    unawaited(_read(path, _revision, fresh: true));
  }

  Future<void> _read(String path, int revision, {required bool fresh}) async {
    final identity = pageIdentity(w);
    try {
      final data =
          await (fresh
                  ? RaftClient.runFresh(() => w.query(path))
                  : w.query(path))
              .timeout(timeout);
      if (path != _path ||
          revision != _revision ||
          identity != pageIdentity(w)) {
        return;
      }
      impact = MemberRemovalImpact.parse(data);
      kind = MemberRemovalImpactKind.ready;
    } catch (_) {
      if (path != _path ||
          revision != _revision ||
          identity != pageIdentity(w)) {
        return;
      }
      kind = MemberRemovalImpactKind.failed;
    }
    onChange();
  }
}

String _formatImpactNames(BuildContext context, List<String> names, int total) {
  final chinese = Localizations.localeOf(context).languageCode == 'zh';
  final shown = names.take(3).toList();
  return joinConjunction([
    ...shown,
    if (shown.length < total) raftText(context, 'others'),
  ], chinese: chinese);
}

/// `MemberRemovalImpactNote`: the impact part of the Leave or Remove
/// confirmation, or nothing when there is none.
class MemberRemovalImpactNote extends StatelessWidget {
  const MemberRemovalImpactNote({
    super.key,
    required this.read,
    this.memberName,
    this.banner = false,
    this.disconnectsOnConfirm = false,
    this.onOpenComputer,
  });

  final MemberRemovalImpactRead read;
  final String? memberName;
  final bool banner;
  final bool disconnectsOnConfirm;
  final ValueChanged<String>? onOpenComputer;

  @override
  Widget build(BuildContext context) {
    switch (read.kind) {
      case MemberRemovalImpactKind.none:
        return const SizedBox.shrink();
      case MemberRemovalImpactKind.loading:
        return Padding(
          padding: const EdgeInsets.only(top: RaftSpace.x2),
          child: RaftGapRow(
            key: const ValueKey('member-removal-impact-loading'),
            gap: RaftSpace.x2,
            children: [
              const RaftSpinner(recipeSize: RaftSpinnerRecipeSize.xs),
              Flexible(
                child: RaftCssText(
                  raftText(
                    context,
                    'Checking which Computers this takes offline…',
                  ),
                ),
              ),
            ],
          ),
        );
      case MemberRemovalImpactKind.failed:
        return Padding(
          padding: const EdgeInsets.only(top: RaftSpace.x2),
          child: RaftCssText(
            raftText(
              context,
              "Couldn't check which Computers this takes offline.",
            ),
            key: const ValueKey('member-removal-impact-failed'),
          ),
        );
      case MemberRemovalImpactKind.ready:
        final impact = read.impact!;
        final blocking = impact.blockingComputers;
        if (blocking.isNotEmpty) {
          final names = _formatImpactNames(context, [
            for (final c in blocking) c.name,
          ], blocking.length);
          final totalAgents = blocking.fold<int>(
            0,
            (sum, computer) => sum + computer.agentCount,
          );
          final line = memberName != null
              ? icuText(
                  context,
                  '{name} attached {computers, plural, one {# Computer} other {# Computers}} here: {names} ({agents, plural, one {# agent} other {# agents}} in all).',
                  {
                    'name': memberName,
                    'computers': blocking.length,
                    'agents': totalAgents,
                    'names': names,
                  },
                )
              : icuText(
                  context,
                  'You attached {computers, plural, one {# Computer} other {# Computers}} here: {names} ({agents, plural, one {# agent} other {# agents}} in all). Delete {computers, plural, one {it} other {them}} before you can leave.',
                  {
                    'computers': blocking.length,
                    'agents': totalAgents,
                    'names': names,
                  },
                );
          if (banner) {
            return Padding(
              padding: const EdgeInsets.only(top: RaftSpace.x3),
              child: RaftBanner(
                key: const ValueKey('member-removal-impact'),
                status: RaftBannerRecipeStatus.warning,
                live: false,
                descriptionBuilder: (style) => RaftGapColumn(
                  gap: RaftSpace.x2,
                  children: [
                    RaftCssText(
                      line,
                      key: const ValueKey('member-removal-impact-line'),
                      style: style,
                    ),
                    _BlockingComputerList(
                      computers: blocking,
                      disconnects: disconnectsOnConfirm,
                      onOpenComputer: onOpenComputer,
                    ),
                    if (disconnectsOnConfirm && memberName != null)
                      RaftCssText(
                        raftFormat(
                          context,
                          'Confirming disconnects the Computers listed above, then removes {name}. Their agents stay on them, offline, and have to be moved to another computer.',
                          {'name': memberName},
                        ),
                        key: const ValueKey(
                          'member-removal-impact-disconnects',
                        ),
                        style: style,
                      ),
                  ],
                ),
              ),
            );
          }
          return Padding(
            key: const ValueKey('member-removal-impact'),
            padding: const EdgeInsets.only(top: RaftSpace.x2),
            child: RaftGapColumn(
              gap: RaftSpace.x2,
              children: [
                RaftCssText(
                  line,
                  key: const ValueKey('member-removal-impact-line'),
                ),
                _BlockingComputerList(
                  computers: blocking,
                  disconnects: disconnectsOnConfirm,
                  onOpenComputer: onOpenComputer,
                ),
                if (disconnectsOnConfirm && memberName != null)
                  RaftCssText(
                    raftFormat(
                      context,
                      'Confirming disconnects the Computers listed above, then removes {name}. Their agents stay on them, offline, and have to be moved to another computer.',
                      {'name': memberName},
                    ),
                    key: const ValueKey('member-removal-impact-disconnects'),
                  ),
              ],
            ),
          );
        }

        if (impact.computers <= 0) return const SizedBox.shrink();
        final names = _formatImpactNames(
          context,
          impact.computerNames,
          impact.computers,
        );
        final computersLine = memberName != null
            ? icuText(
                context,
                'Removing {name} takes {computers, plural, one {# Computer} other {# Computers}} offline: {names}.',
                {
                  'name': memberName,
                  'computers': impact.computers,
                  'names': names,
                },
              )
            : icuText(
                context,
                'Leaving takes {computers, plural, one {the # Computer} other {the # Computers}} you attached offline: {names}.',
                {'computers': impact.computers, 'names': names},
              );
        final details = impact.othersAgents == 0
            ? computersLine
            : raftFormat(context, '{computersLine} {othersLine}', {
                'computersLine': computersLine,
                'othersLine': icuText(
                  context,
                  '{count, plural, one {# agent on them belongs to other people and goes offline too.} other {# agents on them belong to other people and go offline too.}}',
                  {'count': impact.othersAgents},
                ),
              });
        final recover = icuText(
          context,
          'To get {computers, plural, one {its agents} other {their agents}} running again, move them to another computer. They keep their settings.',
          {'computers': impact.computers},
        );
        if (banner) {
          return Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x3),
            child: RaftBanner(
              key: const ValueKey('member-removal-impact'),
              status: RaftBannerRecipeStatus.warning,
              live: false,
              descriptionBuilder: (style) => RaftGapColumn(
                gap: RaftSpace.x1,
                children: [
                  RaftCssText(
                    details,
                    key: const ValueKey('member-removal-impact-line'),
                    style: style,
                  ),
                  RaftCssText(
                    recover,
                    key: const ValueKey('member-removal-impact-recover'),
                    style: style,
                  ),
                ],
              ),
            ),
          );
        }
        return Padding(
          key: const ValueKey('member-removal-impact'),
          padding: const EdgeInsets.only(top: RaftSpace.x2),
          child: RaftGapColumn(
            gap: RaftSpace.x1,
            children: [
              RaftCssText(
                details,
                key: const ValueKey('member-removal-impact-line'),
              ),
              RaftCssText(
                recover,
                key: const ValueKey('member-removal-impact-recover'),
              ),
            ],
          ),
        );
    }
  }
}

class _BlockingComputerList extends StatelessWidget {
  const _BlockingComputerList({
    required this.computers,
    required this.disconnects,
    this.onOpenComputer,
  });

  final List<MemberAttachedComputer> computers;
  final bool disconnects;
  final ValueChanged<String>? onOpenComputer;

  @override
  Widget build(BuildContext context) {
    final stacked = RaftScaled.grows(context);
    return RaftListRowGroup(
      key: const ValueKey('member-removal-impact-computers'),
      children: [
        for (final computer in computers)
          RaftListRow(
            key: ValueKey('member-removal-impact-computer-${computer.id}'),
            variant: RaftListRowVariant.plain,
            interactive: false,
            children: [
              RaftListRowBody(
                children: [
                  RaftListRowTitle(computer.name, localize: false),
                  RaftListRowSubtitle(
                    icuText(
                      context,
                      "{agents, plural, =0 {No agents} one {# agent} other {# agents}}{others, plural, =0 {} one {, # of them someone else's} other {, # of them other people's}}",
                      {
                        'agents': computer.agentCount,
                        'others': computer.othersAgentCount,
                      },
                    ),
                    localize: false,
                  ),
                  if (disconnects)
                    const RaftListRowDescription(
                      "Can't be reconnected afterwards: setting it up again adds a new Computer.",
                      key: ValueKey('member-removal-impact-no-reconnect'),
                      wrap: true,
                    ),
                  if (stacked &&
                      !disconnects &&
                      onOpenComputer != null &&
                      computer.machineId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: RaftSpace.x1),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: RaftTextLink(
                          key: ValueKey(
                            'member-removal-impact-delete-computer-${computer.id}',
                          ),
                          variant: RaftTextLinkVariant.muted,
                          label: raftText(context, 'Delete computer'),
                          onPressed: () => onOpenComputer!(computer.machineId!),
                        ),
                      ),
                    ),
                ],
              ),
              if (!stacked &&
                  !disconnects &&
                  onOpenComputer != null &&
                  computer.machineId != null)
                RaftTextLink(
                  key: ValueKey(
                    'member-removal-impact-delete-computer-${computer.id}',
                  ),
                  variant: RaftTextLinkVariant.muted,
                  label: raftText(context, 'Delete computer'),
                  onPressed: () => onOpenComputer!(computer.machineId!),
                ),
            ],
          ),
      ],
    );
  }
}

/// `HandedOverComputersNote`: Computers here the person handed over to someone
/// else (`handedOverComputers`). Does not block leaving.
class HandedOverComputersNote extends StatelessWidget {
  const HandedOverComputersNote({super.key, required this.read});

  final MemberRemovalImpactRead read;

  @override
  Widget build(BuildContext context) {
    final impact = read.impact;
    if (read.kind != MemberRemovalImpactKind.ready ||
        impact == null ||
        impact.handedOverComputers.isEmpty) {
      return const SizedBox.shrink();
    }
    final computers = impact.handedOverComputers;
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final names = joinConjunction([
      for (final c in computers) c.name,
    ], chinese: chinese);
    return Padding(
      padding: const EdgeInsets.only(top: RaftSpace.x3),
      child: RaftBanner(
        key: const ValueKey('member-removal-impact-handed-over'),
        status: RaftBannerRecipeStatus.warning,
        live: false,
        description: icuText(
          context,
          'You handed over {names} here. Your Claude and Codex sign-ins on {computers, plural, one {it} other {them}} stay in use: sign out of them on {computers, plural, one {that machine} other {each machine}}.',
          {'computers': computers.length, 'names': names},
        ),
      ),
    );
  }
}

/// `OwnComputersTransferNote`: the note under the "Add owner/admin" row or
/// role-change confirmation when the viewer, an owner, makes someone else an
/// owner (or steps down) and is Attached by of live Computers here.
Widget? ownComputersTransferNote(
  BuildContext context,
  MemberRemovalImpactRead read,
) {
  final blocking = read.blockingComputers;
  if (blocking.isEmpty) return null;
  final names = _formatImpactNames(context, [
    for (final c in blocking) c.name,
  ], blocking.length);
  return RaftOwnComputersTransferNote(
    icuText(
      context,
      "You attached {computers, plural, one {# Computer} other {# Computers}} here: {names}. To leave this server later, you'll first delete {computers, plural, one {it} other {them}}.",
      {'computers': blocking.length, 'names': names},
    ),
  );
}
