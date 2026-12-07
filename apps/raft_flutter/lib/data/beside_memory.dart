// What was open beside each conversation, per person and server, kept on
// this device: switching back to a conversation brings back the Artifact and
// the profile that were open beside it. Source: Web 1.45
// packages/web/src/store/besideMemory.ts (the store) and
// components/layout/useBesideMemory.ts (when it is written and restored; here
// `features/beside_memory_sync.dart`).
//
// - One preferences entry per person and server
//   (`raft.beside-memory.v1.<origin>.<userId>.<serverId>`), holding at most
//   [besideMemoryMaxConversations] conversations, the least recently written
//   dropped first. Never synced. Sign-out removes every entry of that person
//   (platform/cache_hygiene.dart).
// - Remembered: the open Artifact with its pinned version (null: the latest),
//   the open profile (`agent:<id>`, `human:<id>`, `computer:<id>`) with an
//   agent's tab, and which of the two is in front. Not widths and nothing live.
// - A conversation with nothing remembered has no entry. Data that doesn't
//   parse, or of another version, reads as nothing; a storage that throws is
//   treated as empty.
//
// Web also remembers the open thread in the same entry. The app restores a
// thread through the rail memory (features/rail_location_memory.dart) and
// keeps it as a layer of the conversation rather than a pane beside it, so
// the thread is not part of this record.
import 'dart:async';
import 'dart:convert';

import 'device_preferences.dart';

const besideMemoryStoragePrefix = 'raft.beside-memory.v1';
const besideMemoryMaxConversations = 200;
const _version = 1;

/// The things beside a conversation, front to back where nothing says
/// otherwise (Web `BESIDE_KINDS` without the thread).
enum BesideKind { artifact, profile }

final _id = RegExp(r'^[0-9A-Za-z_-]+$');
final _profile = RegExp(r'^(?:agent|human|computer):[0-9A-Za-z_-]+$');
final _tab = RegExp(r'^[0-9A-Za-z_-]{1,64}$');
final _trailingSlash = RegExp(r'/$');

/// An Artifact as remembered: its id and its pinned version (null: the
/// latest).
typedef BesideArtifact = ({String id, int? version});

/// What is open beside one conversation (Web `BesideState`).
class BesideState {
  const BesideState({this.artifact, this.profile, this.agentTab, this.front});

  final BesideArtifact? artifact;

  /// `agent:<id>`, `human:<id>` or `computer:<id>`.
  final String? profile;

  /// The agent profile's tab.
  final String? agentTab;

  /// Which of the open ones is in front.
  final BesideKind? front;

  static const empty = BesideState();

  /// The open kinds, in [BesideKind] order.
  List<BesideKind> get kinds => [
    if (artifact != null) BesideKind.artifact,
    if (profile != null) BesideKind.profile,
  ];

  bool get isEmpty => artifact == null && profile == null;

  bool has(BesideKind kind) => switch (kind) {
    BesideKind.artifact => artifact != null,
    BesideKind.profile => profile != null,
  };

  /// A stored or built value as a state: only well-formed parts, a tab only
  /// with an agent's profile, and a front only among what is open (else the
  /// first open one).
  static BesideState normalize({
    Object? artifactId,
    Object? artifactVersion,
    Object? profile,
    Object? agentTab,
    Object? front,
  }) {
    final artifact = artifactId is String && _id.hasMatch(artifactId)
        ? (
            id: artifactId,
            version: artifactVersion is int && artifactVersion > 0
                ? artifactVersion
                : null,
          )
        : null;
    final keptProfile = profile is String && _profile.hasMatch(profile)
        ? profile
        : null;
    final tab =
        keptProfile != null &&
            keptProfile.startsWith('agent:') &&
            agentTab is String &&
            _tab.hasMatch(agentTab)
        ? agentTab
        : null;
    final open = [
      if (artifact != null) BesideKind.artifact,
      if (keptProfile != null) BesideKind.profile,
    ];
    final picked = open.where((kind) => kind == front || kind.name == front);
    return BesideState(
      artifact: artifact,
      profile: keptProfile,
      agentTab: tab,
      front: picked.isNotEmpty ? picked.first : open.firstOrNull,
    );
  }

  BesideState normalized() => normalize(
    artifactId: artifact?.id,
    artifactVersion: artifact?.version,
    profile: profile,
    agentTab: agentTab,
    front: front,
  );

  static BesideState fromJson(Object? value) {
    if (value is! Map) return empty;
    final artifact = value['artifact'];
    return normalize(
      artifactId: artifact is Map ? artifact['id'] : null,
      artifactVersion: artifact is Map ? artifact['version'] : null,
      profile: value['profile'],
      agentTab: value['agentTab'],
      front: value['front'],
    );
  }

  Map<String, Object?> toJson() => {
    if (artifact case final a?) 'artifact': {'id': a.id, 'version': a.version},
    'profile': ?profile,
    'agentTab': ?agentTab,
    if (front case final f?) 'front': f.name,
  };

  /// The same [kind] open in both (an Artifact at the same version).
  bool sameKind(BesideState other, BesideKind kind) => switch (kind) {
    BesideKind.artifact =>
      artifact?.id == other.artifact?.id &&
          artifact?.version == other.artifact?.version,
    BesideKind.profile => profile == other.profile,
  };

  /// Only [keep] of this state (a profile with its tab); the front is this
  /// state's if it is one of them, else the first.
  BesideState only(Iterable<BesideKind> keep) =>
      without(BesideKind.values.where((kind) => !keep.contains(kind)));

  /// This state without [drop].
  BesideState without(Iterable<BesideKind> drop) => normalize(
    artifactId: drop.contains(BesideKind.artifact) ? null : artifact?.id,
    artifactVersion: artifact?.version,
    profile: drop.contains(BesideKind.profile) ? null : profile,
    agentTab: agentTab,
    front: front,
  );

  BesideState withFront(BesideKind? next) => normalize(
    artifactId: artifact?.id,
    artifactVersion: artifact?.version,
    profile: profile,
    agentTab: agentTab,
    front: next,
  );

  /// [other]'s kinds over this one's (Web `{...this, ...other}`).
  BesideState mergedWith(BesideState other, {BesideKind? front}) => normalize(
    artifactId: (other.artifact ?? artifact)?.id,
    artifactVersion: (other.artifact ?? artifact)?.version,
    profile: other.profile ?? profile,
    agentTab: other.profile != null ? other.agentTab : agentTab,
    front: front,
  );

  @override
  bool operator ==(Object other) =>
      other is BesideState &&
      sameKind(other, BesideKind.artifact) &&
      sameKind(other, BesideKind.profile) &&
      agentTab == other.agentTab &&
      front == other.front;

  @override
  int get hashCode => Object.hash(artifact, profile, agentTab, front);

  @override
  String toString() => 'BesideState(${jsonEncode(toJson())})';
}

/// What to remember once the conversation shows [current], having shown
/// [previous] (Web `nextBesideState`): [picked] is in front if it is open;
/// else whatever just opened or changed; else what was in front, if still
/// open.
BesideState nextBesideState(
  BesideState? previous,
  BesideState current, [
  BesideKind? picked,
]) {
  final before = previous ?? BesideState.empty;
  final open = current.kinds;
  final opened = open.where((kind) => !before.sameKind(current, kind));
  final front = picked != null && open.contains(picked)
      ? picked
      : opened.firstOrNull ??
            (before.front != null && open.contains(before.front)
                ? before.front
                : null);
  return current.withFront(front);
}

/// What a restore opens, and what is in front once it has (Web
/// `BesideRestorePlan`).
typedef BesideRestorePlan = ({BesideState restore, BesideKind? front});

/// What is shown wins (Web `planBesideRestore`): every kind [named] already
/// has stays as it is and in front; the remembered kinds it doesn't have are
/// restored behind it. Nothing shown restores the remembered state as it was.
BesideRestorePlan planBesideRestore(
  BesideState? remembered,
  BesideState named,
) {
  final kept = (remembered ?? BesideState.empty).normalized();
  final restore = kept.without(named.kinds);
  final restored = restore.kinds;
  final front =
      named.kinds.firstOrNull ??
      (kept.front != null && restored.contains(kept.front)
          ? kept.front
          : restored.firstOrNull);
  return (restore: restore, front: front);
}

/// The preferences entry of one person and server on this device.
class BesideMemoryStore {
  const BesideMemoryStore({
    required this.origin,
    required this.userId,
    required this.serverId,
  });

  final String origin, userId, serverId;

  /// Every key of [origin]'s [userId] (all servers): what sign-out removes.
  static String accountPrefix(String encodedOrigin, String userId) =>
      '$besideMemoryStoragePrefix.$encodedOrigin.$userId.';

  String? get _key =>
      userId.isEmpty ||
          serverId.isEmpty ||
          !_id.hasMatch(userId) ||
          !_id.hasMatch(serverId)
      ? null
      : '${accountPrefix(Uri.encodeComponent(origin.replaceFirst(_trailingSlash, '')), userId)}$serverId';

  Map<String, ({BesideState state, int at})> _read(String key) {
    final raw = DevicePreferences.current?.getString(key);
    if (raw == null || raw.isEmpty) return {};
    Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } catch (_) {
      return {};
    }
    if (parsed is! Map || parsed['v'] != _version) return {};
    final conversations = parsed['conversations'];
    if (conversations is! Map) return {};
    return {
      for (final entry in conversations.entries)
        if (entry.key is String && _id.hasMatch(entry.key as String))
          if (BesideState.fromJson(entry.value) case final state
              when !state.isEmpty)
            entry.key as String: (
              state: state,
              at: switch (entry.value) {
                {'at': final num at} when at.isFinite => at.toInt(),
                _ => 0,
              },
            ),
    };
  }

  /// What was open beside [conversationId]; null for nothing (or nothing
  /// readable).
  BesideState? recall(String conversationId) {
    final key = _key;
    if (key == null || !_id.hasMatch(conversationId)) return null;
    try {
      return _read(key)[conversationId]?.state;
    } catch (_) {
      return null;
    }
  }

  /// Remembers [state] for [conversationId] (nothing open: forgets it), and
  /// keeps the entry within [besideMemoryMaxConversations].
  void remember(String conversationId, BesideState state, {int? now}) {
    final key = _key;
    final prefs = DevicePreferences.current;
    if (key == null || prefs == null || !_id.hasMatch(conversationId)) return;
    try {
      final stored = _read(key);
      final next = state.normalized();
      if (next.isEmpty) {
        if (stored.remove(conversationId) == null) return;
      } else {
        stored[conversationId] = (
          state: next,
          at: now ?? DateTime.now().millisecondsSinceEpoch,
        );
      }
      final kept = stored.entries.toList()
        ..sort((a, b) => b.value.at.compareTo(a.value.at));
      if (kept.length > besideMemoryMaxConversations) {
        kept.removeRange(besideMemoryMaxConversations, kept.length);
      }
      if (kept.isEmpty) {
        unawaited(prefs.remove(key).catchError((_) => false));
        return;
      }
      unawaited(
        prefs
            .setString(
              key,
              jsonEncode({
                'v': _version,
                'conversations': {
                  for (final e in kept)
                    e.key: {...e.value.state.toJson(), 'at': e.value.at},
                },
              }),
            )
            .catchError((_) => false),
      );
    } catch (_) {
      // Storage full or blocked: nothing is remembered; what is open stays.
    }
  }
}
