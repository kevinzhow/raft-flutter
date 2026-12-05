// The Artifacts this person opened lately beside a conversation (#334's last
// details section): kept on this device, one list per conversation, and listed
// in the Details so the reader can switch back to one.
//
// Flutter has no `localStorage`, so the one key lives in the app's per-device
// store ([DevicePreferences]), keyed the way `FeatureFlagMemory` keys its own:
// `raft:artifact-recent:v1:<json [origin, principal, server]>`. The key is
// nullable, as Web's `recentArtifactsStorageKey` is, and null means neither
// read nor write: a non-nullable one would encode nulls into the key and let
// every unidentified session on the device share one bucket.
//
// What is left out of Web's store: `subscribeRecentArtifacts` (the viewer
// reads its list when it writes one, there is no second tab to tell) and
// `forgetRecentArtifacts` (sign-out; this app has no `onDraftsForgotten`
// register, and the key is per person and per server, so another person never
// reads them). Both were seen and left.
//
// Source: packages/web/src/apps/artifacts/{artifactRecentStore.ts,
// artifactRecentConversation.ts, ArtifactRecentTitle.tsx} and
// packages/web/src/store/userLocalStore.ts at v1.45.0 (8a89bcc6).
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../data/device_preferences.dart';
import '../../data/workspace_controller.dart';
import 'artifact_models.dart';
import 'artifact_text.dart';

/// Web `ARTIFACT_RECENT_STORAGE_PREFIX`.
const artifactRecentStoragePrefix = 'raft:artifact-recent:v1:';

/// At most this many Artifacts per conversation (Web `ARTIFACT_RECENT_MAX`).
const artifactRecentMax = 5;

/// At most this many conversations in the one key, the least recently written
/// dropped first (Web `ARTIFACT_RECENT_MAX_CONVERSATIONS`).
const artifactRecentMaxConversations = 200;

/// A title is kept to this many characters (Web `MAX_TITLE`); a row shows far
/// less.
const _maxTitle = 300;

/// The blob's own version: anything else reads as nothing (Web `VERSION`).
const _storedVersion = 1;

/// Web `ID`: what a person, a server and a conversation id may look like.
final _idShape = RegExp(r'^[0-9A-Za-z_-]+$');

/// One conversation's list, and the millisecond it was last **written** — the
/// order the 200-entry cap drops them in, not when anything was opened
/// (Web `StoredConversation`).
typedef _Conversations =
    Map<String, ({int at, List<ArtifactRecentEntry> items})>;

/// One Artifact this person opened lately beside a conversation. Web
/// `RecentArtifact`.
@immutable
class ArtifactRecentEntry {
  const ArtifactRecentEntry({
    required this.id,
    required this.title,
    required this.version,
    required this.openedAt,
  });

  /// The short id, as `?artifact=` writes it ([artifactLinkId]).
  final String id;
  final String title;

  /// The version shown when it was last open here.
  final int version;

  /// When it was opened (ms): the place's own opening.
  final int openedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'version': version,
    'openedAt': openedAt,
  };

  /// Web `sameItems` compares exactly these four fields.
  @override
  bool operator ==(Object other) =>
      other is ArtifactRecentEntry &&
      other.id == id &&
      other.title == title &&
      other.version == version &&
      other.openedAt == openedAt;

  @override
  int get hashCode => Object.hash(id, title, version, openedAt);
}

/// `raft:artifact-recent:v1:<json [origin, principal, server]>`, keyed as
/// `FeatureFlagMemory._key` is. Null while there is no signed-in person or no
/// server to scope it to, and for an id that is not Web's `ID` shape: then
/// nothing is read and nothing is written (Web `recentArtifactsStorageKey`).
String? _recentKey(WorkspaceController w) {
  final principal = w.client.user?.id;
  final server = w.client.serverId;
  if (principal == null || server == null) return null;
  if (!_idShape.hasMatch(principal) || !_idShape.hasMatch(server)) return null;
  return '$artifactRecentStoragePrefix'
      '${jsonEncode([w.client.origin, principal, server])}';
}

/// Web `recentOf`: one stored entry, or null for one that does not parse.
/// Per entry and not per blob, so one bad row never drops the good ones.
ArtifactRecentEntry? _entryOf(Object? value) {
  if (value is! Map) return null;
  final id = value['id'];
  if (id is! String || parseArtifactId(id) == null) return null;
  final title = value['title'];
  if (title is! String) return null;
  final version = value['version'];
  if (version is! num ||
      !version.isFinite ||
      version != version.truncateToDouble() ||
      version < 1) {
    return null;
  }
  // Within what a DateTime holds: the row says how long ago it was.
  final openedAt = value['openedAt'];
  if (openedAt is! num || !openedAt.isFinite || openedAt.abs() > 8.64e15) {
    return null;
  }
  return ArtifactRecentEntry(
    id: id,
    title: title.length > _maxTitle ? title.substring(0, _maxTitle) : title,
    version: version.toInt(),
    openedAt: openedAt.toInt(),
  );
}

/// Web `normalizeItems`: most recently opened first, one row per Artifact, at
/// most [artifactRecentMax]. The sort is stable, as `Array.prototype.sort` is,
/// so two entries opened in the same millisecond keep the order they came in
/// (the one just remembered is first).
List<ArtifactRecentEntry> _normalize(List<ArtifactRecentEntry> items) {
  final ordered = items.indexed.toList()
    ..sort((a, b) {
      final by = b.$2.openedAt.compareTo(a.$2.openedAt);
      return by != 0 ? by : a.$1.compareTo(b.$1);
    });
  final seen = <String>{};
  final out = <ArtifactRecentEntry>[];
  for (final (_, item) in ordered) {
    if (!seen.add(item.id) || out.length >= artifactRecentMax) continue;
    out.add(item);
  }
  return out;
}

/// Web `readStored`: the `{v: 1, conversations}` envelope. A `v` that is not
/// 1, text that does not parse, and a store that throws all read as nothing;
/// a conversation whose every entry fails is dropped, and one with some good
/// rows keeps them.
_Conversations _readStored(String? raw) {
  final kept = <String, ({int at, List<ArtifactRecentEntry> items})>{};
  if (raw == null || raw.isEmpty) return kept;
  Object? parsed;
  try {
    parsed = jsonDecode(raw);
  } catch (_) {
    return kept;
  }
  if (parsed is! Map || parsed['v'] != _storedVersion) return kept;
  final conversations = parsed['conversations'];
  if (conversations is! Map) return kept;
  for (final entry in conversations.entries) {
    final id = entry.key;
    final stored = entry.value;
    if (id is! String || !_idShape.hasMatch(id) || stored is! Map) continue;
    final rows = stored['items'];
    final read = <ArtifactRecentEntry>[
      if (rows is List)
        for (final row in rows) ?_entryOf(row),
    ];
    if (read.isEmpty) continue;
    final at = stored['at'];
    kept[id] = (
      at: at is num && at.isFinite ? at.toInt() : 0,
      items: _normalize(read),
    );
  }
  return kept;
}

/// Web `pruneTimedEntries` (`store/userLocalStore.ts`): past the cap, the
/// conversations written longest ago go first.
_Conversations _pruned(_Conversations conversations) {
  if (conversations.length <= artifactRecentMaxConversations) {
    return conversations;
  }
  final ordered = conversations.entries.indexed.toList()
    ..sort((a, b) {
      final by = b.$2.value.at.compareTo(a.$2.value.at);
      return by != 0 ? by : a.$1.compareTo(b.$1);
    });
  return {
    for (final (_, entry) in ordered.take(artifactRecentMaxConversations))
      entry.key: entry.value,
  };
}

/// The Artifacts opened lately beside [conversationId], most recent first.
/// Nothing stored, nothing that parses, or no key: an empty list
/// (Web `recallRecentArtifacts`).
List<ArtifactRecentEntry> recallArtifactRecent(
  WorkspaceController w,
  String conversationId,
) {
  final key = _recentKey(w);
  final store = DevicePreferences.current;
  if (key == null || store == null || !_idShape.hasMatch(conversationId)) {
    return const [];
  }
  try {
    return _readStored(store.getString(key))[conversationId]?.items ?? const [];
  } catch (_) {
    return const [];
  }
}

/// Remembers [entry] open beside [conversationId]: in front where its opening
/// is the latest, its title and version replaced where it is listed already,
/// the oldest past [artifactRecentMax] dropped (Web `rememberRecentArtifact`).
///
/// An unchanged list is **not** written (Web `sameItems`), so re-opening the
/// same Artifact does not refresh that conversation's `at` and does not move
/// it up the [artifactRecentMaxConversations] cap.
void rememberArtifactRecent(
  WorkspaceController w,
  String conversationId,
  ArtifactRecentEntry entry, {
  DateTime? now,
}) {
  final key = _recentKey(w);
  final store = DevicePreferences.current;
  // The entry is read back through the same parse a stored one gets, so an id
  // or a version this store would not keep is never written either.
  final item = _entryOf(entry.toJson());
  if (key == null ||
      store == null ||
      item == null ||
      !_idShape.hasMatch(conversationId)) {
    return;
  }
  try {
    final stored = _readStored(store.getString(key));
    final before =
        stored[conversationId]?.items ?? const <ArtifactRecentEntry>[];
    final items = _normalize([
      item,
      for (final other in before)
        if (other.id != item.id) other,
    ]);
    if (items.length == before.length &&
        items.indexed.every((row) => row.$2 == before[row.$1])) {
      return;
    }
    final at = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final next = _pruned({...stored, conversationId: (at: at, items: items)});
    store.setString(
      key,
      jsonEncode({
        'v': _storedVersion,
        'conversations': {
          for (final entry in next.entries)
            entry.key: {
              'at': entry.value.at,
              'items': [for (final item in entry.value.items) item.toJson()],
            },
        },
      }),
    );
  } catch (_) {
    // A store that is full or blocked remembers nothing; the section stays
    // as it was.
    return;
  }
}

/// The conversation in this app's own words ("#design", a DM's peer), as
/// `artifactBacklinkWhere` says it for a discussion's conversation, which is
/// Web's `place.name`. Empty where this page cannot name it: the section's
/// heading is the plain one then (Web's `name: ""`).
String artifactRecentWhere(RaftChannel conversation) =>
    conversation.type == 'dm'
    ? conversation.peerLabel
    : conversation.name.isEmpty
    ? ''
    : '#${conversation.name}';

/// What the Details' last section lists, or null where there is no section at
/// all: fewer than two entries, and no conversation to list them beside
/// (R5, Web `useRecentArtifactsHere`'s `trigger` and `place`).
///
/// The Artifact in front is **one of the entries**, which is why the threshold
/// is two: with one, the only row would be the Artifact already shown and
/// there would be nothing to switch to (`artifactRecentStore.ts:53`).
@immutable
class ArtifactRecentShown {
  const ArtifactRecentShown({
    required this.items,
    required this.current,
    required this.where,
    required this.showAll,
  });

  /// Two entries or more, most recently opened first.
  final List<ArtifactRecentEntry> items;

  /// The link id of the Artifact in front: that row is marked and inert.
  final String current;

  /// [artifactRecentWhere] of the conversation; '' where it has no name.
  final String where;

  /// The conversation's Files card can be opened, so the list ends with "All
  /// Artifacts in …" (Web's `place.onShowAll`, `supportsSideCards`).
  final bool showAll;

  /// Web `isRecentTitleTrigger`.
  static bool switchable(List<ArtifactRecentEntry> items) => items.length >= 2;
}

/// Web `ArtifactRecentRows`: one row per Artifact opened lately here — the
/// title, and on the end its version and how long ago it was opened, as short
/// as the Artifacts home's rows say it — then the conversation's Files card,
/// where all of its Artifacts are.
///
/// The Artifact in front is among them, marked (Web's `aria-current`, on the
/// wash) and opening nothing (Web's `useRecentPick` returns early for it).
/// Each row that does open something closes the surface it is on first, as
/// Web's `onPicked` does.
class ArtifactRecentRows extends StatelessWidget {
  const ArtifactRecentRows({
    super.key,
    required this.shown,
    this.onOpen,
    this.onShowAll,
  });

  final ArtifactRecentShown shown;

  /// Opens that Artifact, by its link id. Null: every row is plain text.
  final void Function(String id)? onOpen;

  /// Opens the conversation's Files card. Null: no such row.
  final VoidCallback? onShowAll;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    // Web `font-mono text-mono-meta text-foreground-hint`.
    final meta = t.scale(
      RaftTypeScale.monoMeta,
      mono: true,
      color: t.ui.foregroundHint,
    );
    final open = onOpen;
    final all = onShowAll;
    final rows = <Widget>[];
    for (final item in shown.items) {
      final current = item.id == shown.current;
      final opened = DateTime.fromMillisecondsSinceEpoch(item.openedAt);
      rows.add(
        RaftListRow(
          key: ValueKey('artifact-recent-row-${item.id}'),
          // Web draws the details' rows as an `entry` ListRow: no rule
          // between them, and the surface's own insets around them.
          variant: RaftListRowVariant.entry,
          selected: current,
          interactive: open != null && !current,
          onPressed: open == null || current ? null : () => open(item.id),
          semanticLabel: raftFormat(
            context,
            '{title}, version {version}, opened {time}',
            {
              'title': item.title,
              'version': item.version,
              'time': artifactRelativeTime(context, opened),
            },
          ),
          children: [
            // No Artifact glyph in the design system yet, so the kind's
            // fallback (`artifactKindGlyph`'s), and the store keeps no kind
            // per entry anyway.
            RaftIcon(RaftGlyph.fileText, color: t.ui.foregroundMuted),
            RaftListRowBody(children: [RaftListRowTitle(item.title)]),
            Flexible(
              child: Text(
                raftFormat(context, 'v{version} · {time}', {
                  'version': item.version,
                  'time': artifactShortTime(context, opened),
                }),
                textAlign: TextAlign.end,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: meta,
              ),
            ),
          ],
        ),
      );
    }
    // Web formats this row with `place.name` whatever it is; a conversation
    // this page cannot name would read "All Artifacts in ", so the row waits
    // for a name here.
    if (all != null && shown.where.isNotEmpty) {
      rows.add(
        RaftListRow(
          key: const ValueKey('artifact-recent-all'),
          variant: RaftListRowVariant.entry,
          onPressed: all,
          children: [
            RaftIcon(RaftGlyph.paperclip, color: t.ui.foregroundMuted),
            RaftListRowBody(
              children: [
                RaftListRowTitle(
                  raftFormat(context, 'All Artifacts in {conversation}', {
                    'conversation': shown.where,
                  }),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}
