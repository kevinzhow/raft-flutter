// Who is here now and who has read this Artifact (#334's "Who's seen it"),
// as the Details draws it: here now first, then who has read it, the most
// recent first, each with the time, and "Updated since" on whoever stopped
// before the latest version.
//
// `presenceModel`'s rules are ported one for one. `agentWorking` is read for
// the phone's comment status line (W45-11-10, artifact_phone_status.dart),
// which re-reads it on the Artifact's `working` / `resync` object watch.
//
// Source: packages/web/src/apps/artifacts/{artifactPresenceModel.ts,
// ArtifactPresence.tsx} and packages/shared/src/workspaceArtifacts.ts at
// v1.45.0 (8a89bcc6).
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_models.dart';
import 'artifact_text.dart';

/// What the presence route says of one person: here now, or a read position.
/// Web `HereState`.
enum ArtifactHereState { viewing, reading, writing }

/// One person once, by `type:id` (Web `actorKey`).
String _key(ArtifactActor actor) => '${actor.type}:${actor.id}';

/// One row of the list. Web `PresenceRow`: here now ([here] non-null), or
/// someone whose read position is all we know ([at] non-null).
@immutable
class ArtifactPresenceRow {
  const ArtifactPresenceRow({
    required this.actor,
    this.here,
    this.self = false,
    this.at,
    required this.updatedSince,
  });

  final ArtifactActor actor;
  final ArtifactHereState? here;

  /// The reader's own row, which says "You" and is always here now.
  final bool self;
  final DateTime? at;

  /// Their read position is before the latest version.
  final bool updatedSince;
}

/// Web `PresenceModel`.
@immutable
class ArtifactPresenceModel {
  const ArtifactPresenceModel({
    required this.here,
    required this.rows,
    required this.seenLatest,
    required this.notSeenLatest,
  });

  /// Who is here now: the others, then the reader.
  final List<ArtifactPresenceRow> here;

  /// Here now first, then who has read it, the most recent first.
  final List<ArtifactPresenceRow> rows;

  /// How many have read the latest version, and how many stopped before it
  /// (the reader included where their own position is known).
  final int seenLatest, notSeenLatest;

  /// Web `someoneElse`: alone, the reader sees no presence at all.
  bool get someoneElse => rows.any((r) => !r.self);

  /// Web `othersHereNow`: how many besides the reader are here now.
  int get othersHereNow => here.where((r) => !r.self).length;
}

/// What the presence route answered. Web `ArtifactPresence`.
///
/// Rows whose actor has no id are dropped: this answer is only ever read for
/// an Artifact of the reader's own server, where every actor carries one, and
/// without it a person can be neither counted once nor opened.
@immutable
class ArtifactPresence {
  const ArtifactPresence({
    this.viewing = const [],
    this.readCurrentVersion = const [],
    this.readOtherVersion = const [],
    this.ownReadVersion,
    this.agentWorkingUntil,
  });

  static ArtifactPresence? fromJson(Object? json) {
    if (json is! Map) return null;
    final own = json['ownRead'];
    final working = json['agentWorking'];
    return ArtifactPresence(
      agentWorkingUntil: working is Map
          ? DateTime.tryParse('${working['expiresAt']}')
          : null,
      viewing: _viewing(json['viewing']),
      readCurrentVersion: _read(json['readCurrentVersion']),
      readOtherVersion: _read(json['readOtherVersion']),
      ownReadVersion: own is Map ? _version(own['version']) : null,
    );
  }

  /// People with it open and agents working on it: an agent is "reading"
  /// while it read the Artifact in its turn and "writing" while it is typing
  /// a comment or publishing.
  final List<({ArtifactActor actor, ArtifactHereState state})> viewing;

  /// Read the current version but not here now, the latest first.
  final List<({ArtifactActor actor, DateTime? at})> readCurrentVersion;

  /// Read it but not its current version, the latest first.
  final List<({ArtifactActor actor, DateTime? at})> readOtherVersion;

  /// `ownRead.version`: the reader's own read position, null where they have
  /// none and on Servers before it.
  final int? ownReadVersion;

  /// `agentWorking.expiresAt`: the Artifact's author agent was woken by a
  /// comment and works on it until then, unless it is done sooner (Web
  /// `ArtifactAgentWorking`). Null: it is not working.
  final DateTime? agentWorkingUntil;
}

ArtifactActor? _actor(Object? json) {
  if (json is! Map) return null;
  final actor = ArtifactActor.fromJson(json);
  return (actor.id ?? '').isEmpty ? null : actor;
}

List<({ArtifactActor actor, ArtifactHereState state})> _viewing(Object? rows) {
  final out = <({ArtifactActor actor, ArtifactHereState state})>[];
  if (rows is! List) return out;
  for (final row in rows) {
    if (row is! Map) continue;
    final actor = _actor(row['actor']);
    if (actor != null) out.add((actor: actor, state: _state(row['state'])));
  }
  return out;
}

List<({ArtifactActor actor, DateTime? at})> _read(Object? rows) {
  final out = <({ArtifactActor actor, DateTime? at})>[];
  if (rows is! List) return out;
  for (final row in rows) {
    if (row is! Map) continue;
    final actor = _actor(row['actor']);
    if (actor != null) {
      out.add((actor: actor, at: DateTime.tryParse('${row['at']}')));
    }
  }
  return out;
}

ArtifactHereState _state(Object? value) => switch (value) {
  'reading' => ArtifactHereState.reading,
  'writing' => ArtifactHereState.writing,
  _ => ArtifactHereState.viewing,
};

int? _version(Object? value) => value is num ? value.toInt() : null;

/// Web `presenceModel`, rule for rule.
///
/// Who is here now and who has seen the Artifact, the same on every version:
/// presence is per Artifact, and "updated since" is always measured against
/// the **latest** version, never the one on screen.
///
/// Each person counts once, by their read position. The route leaves the
/// reader out, so [viewer] is added here, here now: on the latest version
/// they have read it (opening it moves their position); on an older one only
/// `ownRead` says how far they got, and without it they are left out of both
/// counts. [viewer] null is the list outside a viewer, where nobody is added
/// and no count is the reader's.
ArtifactPresenceModel artifactPresenceModel(
  ArtifactPresence presence, {
  ArtifactActor? viewer,
  int? shownVersion,
  int? latestVersion,
}) {
  final own = viewer == null ? null : _key(viewer);
  // Each person's read position: true when it is before the latest version.
  final behind = <String, ({ArtifactActor actor, DateTime? at, bool behind})>{};
  for (final (rows, since) in [
    (presence.readCurrentVersion, false),
    (presence.readOtherVersion, true),
  ]) {
    for (final row in rows) {
      final key = _key(row.actor);
      if (key == own || behind.containsKey(key)) continue;
      behind[key] = (actor: row.actor, at: row.at, behind: since);
    }
  }
  // Null: the reader's own position is unknown, so neither count is theirs.
  final bool? ownBehind = viewer == null
      ? null
      : shownVersion == latestVersion
      ? false
      : presence.ownReadVersion == null
      ? null
      : presence.ownReadVersion! < (latestVersion ?? 0);

  final listed = <String>{?own};
  final here = <ArtifactPresenceRow>[];
  for (final person in presence.viewing) {
    final key = _key(person.actor);
    if (!listed.add(key)) continue;
    here.add(
      ArtifactPresenceRow(
        actor: person.actor,
        here: person.state,
        updatedSince: behind[key]?.behind ?? false,
      ),
    );
  }
  if (viewer != null) {
    here.add(
      ArtifactPresenceRow(
        actor: viewer,
        here: ArtifactHereState.viewing,
        self: true,
        updatedSince: ownBehind == true,
      ),
    );
  }
  final read =
      [
        for (final entry in behind.entries)
          if (!listed.contains(entry.key))
            ArtifactPresenceRow(
              actor: entry.value.actor,
              at: entry.value.at,
              updatedSince: entry.value.behind,
            ),
      ]..sort((a, b) {
        final at = a.at?.millisecondsSinceEpoch ?? 0;
        return (b.at?.millisecondsSinceEpoch ?? 0).compareTo(at);
      });
  final positions = [for (final row in behind.values) row.behind, ?ownBehind];
  return ArtifactPresenceModel(
    here: here,
    rows: [...here, ...read],
    seenLatest: positions.where((behind) => !behind).length,
    notSeenLatest: positions.where((behind) => behind).length,
  );
}

/// The most of a presence row's width its trailing meta may take. Not a
/// dimension and not a token: a share, the Flutter-only backstop for the one
/// thing Web's `shrink-0` does that a Flutter row cannot (see the rows below).
const _metaShare = 2 / 3;

/// Web `ArtifactPresenceRows`: here now first, then who has read it, the most
/// recent first, each with the time, and "Updated since" on whoever stopped
/// before the latest version (here now too, beside "Viewing"). No lead line:
/// the rows mark who is behind, and the head's version tag says which version
/// is shown.
///
/// Each row opens that person or agent and closes the surface it is on, as
/// Web's do. Nobody behind it (a deleted account or agent, Raft itself:
/// `gone`), or a host that opens no one, leaves the row plain text.
class ArtifactPresenceRows extends StatelessWidget {
  const ArtifactPresenceRows({super.key, required this.rows, this.onOpen});

  final List<ArtifactPresenceRow> rows;

  /// Opens that person or agent. Null: every row is plain text.
  final void Function(ArtifactActor actor)? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    // Web `text-footnote text-foreground-muted`.
    final meta = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    final open = onOpen;
    // The list's own width, so the trailing meta can be held to a share of it
    // (see the rows below). One builder for the list, not one per row.
    return LayoutBuilder(
      builder: (context, box) => _rows(context, meta, open, box.maxWidth),
    );
  }

  Widget _rows(
    BuildContext context,
    TextStyle meta,
    void Function(ArtifactActor actor)? open,
    double width,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows.map((row) {
        final name = row.self
            ? raftText(context, 'You')
            : artifactActorName(context, row.actor);
        final agent = row.actor.type == 'agent';
        final initials = raftAvatarInitials(name, max: 1);
        final press = open == null || row.actor.gone != null
            ? null
            : () => open(row.actor);
        final when = switch (row.here) {
          null => artifactRelativeTime(context, row.at),
          ArtifactHereState.viewing => raftText(context, 'Viewing'),
          ArtifactHereState.reading => raftText(context, 'Reading'),
          ArtifactHereState.writing => raftText(context, 'Writing…'),
        };
        // Web marks "Updated since" beside the name and puts the time at the
        // row's end, both `text-footnote text-foreground-muted`, each
        // `shrink-0`. One line here, joined as this app joins its meta: two
        // fixed spans cannot give way, and the sheet is 348px wide before a
        // long locale or a large text scale is counted.
        //
        // Which half gives way is Web's, not this join's: the **name** is
        // `min-w-0 truncate` and the meta is `shrink-0 whitespace-nowrap`
        // (`ArtifactPresence.tsx:212-219`), so a long name is cut and when
        // they read it survives whole. The trailing text is therefore laid
        // out at its own width and [RaftListRowBody] — the row's one
        // `Expanded` child — takes what is left, instead of the two halving
        // the row between them and cutting the time with the name's share
        // left empty.
        //
        // The one thing Web's `shrink-0` can do that this cannot is overrun
        // the row: a browser clips, Flutter has no box left to give. So the
        // meta is held to [_metaShare] of the list's width, which no real
        // locale reaches at any text scale this app draws, and past which a
        // name reduced to nothing would say less than a cut time does.
        final trailing = [
          if (row.updatedSince) raftText(context, 'Updated since'),
          if (when.isNotEmpty) when,
        ].join(' · ');
        return RaftListRow(
          key: ValueKey('artifact-presence-row-${_key(row.actor)}'),
          // Web draws its details rows as an `entry` ListRow too: no rule
          // between them, and the surface's own insets around them.
          variant: RaftListRowVariant.entry,
          interactive: press != null,
          onPressed: press,
          children: [
            ExcludeSemantics(
              child: RaftAvatar(
                name: name,
                uiSize: RaftAvatarSize.xs,
                imageUrl: row.actor.avatarUrl,
                content:
                    !agent &&
                        (row.actor.avatarUrl?.isEmpty ?? true) &&
                        initials.isNotEmpty
                    ? RaftAvatarInitials(initials, size: RaftAvatarSize.xs)
                    : null,
                kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
              ),
            ),
            RaftListRowBody(children: [RaftListRowTitle(name)]),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width * _metaShare),
              child: Text(
                trailing,
                key: ValueKey('artifact-presence-when-${_key(row.actor)}'),
                textAlign: TextAlign.end,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: meta,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
