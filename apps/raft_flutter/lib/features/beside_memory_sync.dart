// Switching back to a conversation brings back the Artifact and the profile
// that were open beside it, and which of them was in front. Source: Web 1.45
// packages/web/src/components/layout/useBesideMemory.ts and
// besideVisibility.ts; the record itself is data/beside_memory.dart.
//
// - Each time what stands beside a conversation's page changes, what it shows
//   is remembered (per person, server and conversation, on this device), so a
//   restart loses nothing. The Artifact is this conversation's
//   ChannelArtifactPlace; the profile is the address's `profile=` and
//   `agentTab=`.
// - On entering a conversation the remembered rest opens behind what is
//   already shown (what is shown wins and stays in front), without a history
//   entry. Each remembered thing is first checked to be visible still; one
//   that is gone is forgotten, one with no answer is left closed and kept.
// - Forgotten is only what the person closed during a visit, and what is
//   gone. A remembered thing that was not restored (Back or Forward onto an
//   entry, no answer about it, a compact layout) is held as it was.
// - Not in the compact layout (no column beside the conversation there:
//   Artifact and profile are pages), not in a projected window, and not on
//   Back or Forward, whose entry already says what it showed.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:raft_client/raft_client.dart';

import '../data/beside_memory.dart';
import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'artifacts/artifact_models.dart';
import 'artifacts/artifact_session.dart';
import 'channel_artifact_place.dart';
import 'channel_side_layout.dart';
import 'channel_side_store.dart';

/// Whether the person can still see a remembered thing (Web
/// `BesideVisibility`): `gone` is final and forgets it, `unknown` (offline, a
/// 5xx, a list still loading, no answer in time) leaves it closed and kept.
enum BesideVisibility { visible, gone, unknown }

typedef BesideVisibilityAnswers = Map<BesideKind, BesideVisibility>;

/// Checks each open kind of a state; never throws.
typedef BesideVisibilityCheck = Future<BesideVisibilityAnswers> Function(
  WorkspaceController w,
  BesideState state,
);

/// How long a request may take before its thing is left closed for this
/// visit (Web `BESIDE_VISIBILITY_TIMEOUT_MS`).
const besideVisibilityTimeout = Duration(seconds: 4);

class _Visit {
  _Visit(this.key, {required this.shown, required this.held, this.heldFront});

  /// Person, server and conversation.
  final String key;

  /// What the page showed last, with what is in front.
  BesideState shown;

  /// Remembered things not shown in this visit: kept as they were.
  BesideState held;

  /// What was remembered in front on entering.
  final BesideKind? heldFront;

  /// What a restore puts in front, for the write that follows it.
  BesideKind? pick;

  /// What the page showed at the last write, and what was written.
  BesideState? named;
  BesideState? written;

  /// The remembered Artifact this conversation's place still held from
  /// earlier in this session (ChannelArtifactPlace outlives a visit). Until
  /// the restore has run it counts as restored, not as opened by hand, so it
  /// neither takes the front nor stops the rest coming back.
  BesideArtifact? carried;
}

typedef _Page = ({String key, String conversation, BesideMemoryStore store});

class BesideMemorySync {
  BesideMemorySync._(this.w) : _artifacts = ChannelArtifactPlace.of(w) {
    w.addListener(_changed);
    _artifacts.addListener(_changed);
    w.services.disposeWithSession(_dispose);
  }

  static final _owners = Expando<BesideMemorySync>('beside memory');

  /// [w]'s memory (created on first use, disposed with the session).
  static BesideMemorySync of(WorkspaceController w) =>
      _owners[w] ??= BesideMemorySync._(w);

  final WorkspaceController w;
  final ChannelArtifactPlace _artifacts;

  /// Tests answer the visibility checks without a server.
  @visibleForTesting
  BesideVisibilityCheck check = checkBesideVisibility;

  bool _wide = false;
  bool _ended = false;
  bool _restoring = false;
  bool _scheduled = false;
  _Visit? _visit;

  /// The last location shown in the compact layout: widening onto it enters
  /// nothing (Web `phoneAt`).
  RaftLocation? _narrowAt;

  /// The layout has a column beside the conversation (not compact). Set by
  /// the workspace view while it builds; acted on after the frame.
  set wide(bool value) {
    if (!value) _narrowAt = w.location;
    if (value == _wide) return;
    _wide = value;
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _changed();
    });
  }

  void _dispose() {
    if (_ended) return;
    _ended = true;
    _visit = null;
    w.removeListener(_changed);
    _artifacts.removeListener(_changed);
  }

  /// The conversation page on screen and its memory, or null where nothing
  /// is remembered.
  _Page? _page() {
    if (_ended || !_wide || w.presentationSource != null) return null;
    final user = w.client.user?.id, server = w.server;
    if (user == null || server == null) return null;
    final location = w.location;
    if (location.route != RaftRoute.channel && location.route != RaftRoute.dm) {
      return null;
    }
    final id = location.entityId;
    if (id == null ||
        id.isEmpty ||
        location.serverSlug != server.string('slug') ||
        w.channel?.id != id ||
        w.section != 'chat') {
      return null;
    }
    return (
      key: '$user:${server.id}:$id',
      conversation: id,
      store: BesideMemoryStore(
        origin: w.client.origin,
        userId: user,
        serverId: server.id,
      ),
    );
  }

  /// What stands beside [conversation] now, without what [visit] carried
  /// (while it is still the same Artifact).
  BesideState _named(String conversation, [_Visit? visit]) {
    final artifact = _artifacts.forConversation(conversation)?.target;
    final location = w.location;
    final profile = location.profile;
    final kept = profile != null && profile.kind != RaftProfileKind.external;
    final named = BesideState.normalize(
      artifactId: artifact?.id,
      artifactVersion: artifact?.version,
      profile: kept ? '${profile.kind.name}:${profile.id}' : null,
      agentTab: kept ? location.agentTab : null,
    );
    final carried = visit?.carried;
    if (carried == null) return named;
    if (named.artifact != carried) {
      visit!.carried = null;
      return named;
    }
    return named.without(const [BesideKind.artifact]);
  }

  void _changed() {
    if (_restoring || _ended) return;
    if (!_wide) _narrowAt = w.location;
    final page = _page();
    if (page == null) {
      _visit = null;
      return;
    }
    if (_narrowAt != null && _narrowAt != w.location) _narrowAt = null;
    if (_visit?.key == page.key) {
      _commit(page);
      return;
    }
    _enter(page);
  }

  /// Remembers what the page shows now, with what is held.
  void _commit(_Page page, {bool force = false}) {
    final visit = _visit;
    if (visit == null || visit.key != page.key) return;
    final named = _named(page.conversation, visit);
    final pick = visit.pick;
    if (!force && pick == null && named == visit.named) return;
    visit.named = named;
    visit.shown = nextBesideState(visit.shown, named, pick);
    visit.pick = null;
    visit.held = visit.held.without(named.kinds);
    final next = visit.held.mergedWith(
      visit.shown,
      front: visit.shown.front ?? visit.heldFront,
    );
    if (next == visit.written) return;
    visit.written = next;
    page.store.remember(page.conversation, next);
  }

  void _enter(_Page page) {
    final remembered = page.store.recall(page.conversation);
    final kept = remembered ?? BesideState.empty;
    var named = _named(page.conversation);
    final carried = kept.artifact != null && named.artifact == kept.artifact
        ? kept.artifact
        : null;
    if (carried != null) named = named.without(const [BesideKind.artifact]);
    final visit = _visit =
        _Visit(
            page.key,
            shown: kept.only(named.kinds),
            held: kept.without(named.kinds),
            heldFront: remembered?.front,
          )
          ..written = kept
          ..carried = carried;
    _commit(page);
    // Back and Forward land on an entry that says what it showed; a window
    // widened from the compact layout entered nothing.
    final plan = planBesideRestore(
      visit.held.withFront(visit.heldFront),
      named,
    );
    if (w.navigation.traversed ||
        _narrowAt == w.location ||
        plan.restore.isEmpty) {
      _settle(page, visit);
      return;
    }
    // What the place still holds is shown already: only the rest is asked.
    final asked = carried == null
        ? plan.restore
        : plan.restore.without(const [BesideKind.artifact]);
    BesideVisibilityAnswers withCarried(BesideVisibilityAnswers answers) => {
      ...answers,
      if (carried != null) BesideKind.artifact: BesideVisibility.visible,
    };
    final known = check == checkBesideVisibility
        ? peekBesideVisibility(w, asked)
        : null;
    if (known != null) {
      _whenIdle(() => _restore(visit, plan, withCarried(known)));
      return;
    }
    unawaited(
      check(w, asked).then(
        (answers) =>
            _whenIdle(() => _restore(visit, plan, withCarried(answers))),
        onError: (_) => _whenIdle(() => _restore(visit, plan, withCarried({}))),
      ),
    );
  }

  /// Nothing (more) to restore: a carried Artifact is the conversation's own
  /// again.
  void _settle(_Page page, _Visit visit) {
    if (visit.carried == null) return;
    visit.carried = null;
    _commit(page, force: true);
  }

  /// Runs [action] now, or after the frame when the tree is building.
  void _whenIdle(VoidCallback action) {
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      action();
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) => action());
  }

  void _restore(
    _Visit visit,
    BesideRestorePlan plan,
    BesideVisibilityAnswers answers,
  ) {
    // The person may have moved on, or opened and closed things by hand,
    // while the answers were on their way.
    final page = _page();
    if (_visit != visit || page == null || page.key != visit.key) return;
    final now = _named(page.conversation, visit);
    final carried = visit.carried;
    final waiting = [
      for (final kind in plan.restore.kinds)
        if (visit.held.only([kind]) == plan.restore.only([kind])) kind,
    ];
    visit.held = visit.held.without([
      for (final kind in waiting)
        if (answers[kind] == BesideVisibility.gone) kind,
    ]);
    final opening = [
      for (final kind in waiting)
        if (answers[kind] == BesideVisibility.visible && !now.has(kind)) kind,
    ];
    if (opening.isEmpty) {
      visit.carried = null;
      _commit(page, force: true);
      return;
    }
    final front =
        now.kinds.firstOrNull ??
        (opening.contains(plan.front) ? plan.front! : opening.first);
    visit.pick = front;
    final restore = plan.restore;
    visit.carried = null;
    _restoring = true;
    try {
      // A carried Artifact is open already; it only takes its place in the
      // stack.
      if (opening.contains(BesideKind.artifact) && carried == null) {
        final artifact = restore.artifact!;
        _artifacts.show(
          page.conversation,
          ArtifactLinkTarget(artifact.id, artifact.version),
          returnFocus: () {},
        );
      }
      ChannelSideStore.of(w).raiseOnOpen(switch (front) {
        BesideKind.artifact => ChannelSideSection.artifact,
        BesideKind.profile => ChannelSideSection.profile,
      });
    } finally {
      _restoring = false;
    }
    final profile = RaftProfileLocation.parse(restore.profile);
    if (opening.contains(BesideKind.profile) && profile != null) {
      // In place of the entry: Back is unchanged. Its own change commits
      // what is shown, with the front picked above.
      w.restoreProfile(profile.kind, profile.id, agentTab: restore.agentTab);
    }
    _commit(page);
  }
}

/// Every open kind of [state] answered from what the app already holds, with
/// no request; null if any needs one (Web `peekBesideVisibility`).
BesideVisibilityAnswers? peekBesideVisibility(
  WorkspaceController w,
  BesideState state,
) {
  final answers = <BesideKind, BesideVisibility>{};
  for (final kind in state.kinds) {
    final answer = _local(w, state, kind);
    if (answer == null) return null;
    answers[kind] = answer;
  }
  return answers;
}

/// Each open kind of [state], checked together: from what the app holds where
/// it can be, else by a request given [timeout]. Never throws: a check that
/// fails or runs out of time is `unknown` (Web `checkBesideVisibility`).
Future<BesideVisibilityAnswers> checkBesideVisibility(
  WorkspaceController w,
  BesideState state, {
  Duration timeout = besideVisibilityTimeout,
}) async {
  final kinds = state.kinds;
  final answers = await Future.wait([
    for (final kind in kinds)
      if (_local(w, state, kind) case final known?)
        Future.value(known)
      else
        _remote(w, state, kind)
            .timeout(timeout, onTimeout: () => BesideVisibility.unknown)
            .catchError((Object _) => BesideVisibility.unknown),
  ]);
  return {for (var i = 0; i < kinds.length; i++) kinds[i]: answers[i]};
}

BesideVisibility? _local(
  WorkspaceController w,
  BesideState state,
  BesideKind kind,
) {
  try {
    return switch (kind) {
      BesideKind.artifact => _artifactLocal(w, state.artifact!),
      BesideKind.profile => _profileLocal(w, state.profile!),
    };
  } catch (_) {
    return null;
  }
}

Future<BesideVisibility> _remote(
  WorkspaceController w,
  BesideState state,
  BesideKind kind,
) => switch (kind) {
  BesideKind.artifact => _artifactRemote(w, state.artifact!),
  BesideKind.profile => _profileRemote(w, state.profile!),
};

/// The Artifact at its version, as the object summaries answer for this
/// reader (kept, batched and shared with the message cards).
BesideVisibility? _artifactLocal(WorkspaceController w, BesideArtifact a) {
  if (parseArtifactId(a.id) == null) return BesideVisibility.gone;
  final session = ArtifactSession.of(w);
  // With Artifacts off here nothing can show it now; it stays remembered.
  if (!session.enabled) return BesideVisibility.unknown;
  return switch (session.summaries.stateOf(
    ArtifactLinkTarget(a.id, a.version),
  )) {
    ArtifactLinkOk() => BesideVisibility.visible,
    ArtifactLinkDeleted() => BesideVisibility.gone,
    ArtifactLinkUnavailable(error: false) => BesideVisibility.gone,
    ArtifactLinkUnavailable() || ArtifactLinkLoading() => null,
  };
}

Future<BesideVisibility> _artifactRemote(
  WorkspaceController w,
  BesideArtifact a,
) {
  final session = ArtifactSession.of(w);
  final target = ArtifactLinkTarget(a.id, a.version);
  final answer = Completer<BesideVisibility>();
  void read() {
    final state = session.summaries.stateOf(target);
    if (state is ArtifactLinkLoading) return;
    session.removeListener(read);
    if (answer.isCompleted) return;
    answer.complete(switch (state) {
      ArtifactLinkOk() => BesideVisibility.visible,
      ArtifactLinkUnavailable(error: true) => BesideVisibility.unknown,
      _ => BesideVisibility.gone,
    });
  }

  session.addListener(read);
  read();
  return answer.future.whenComplete(() => session.removeListener(read));
}

BesideVisibility? _profileLocal(WorkspaceController w, String profile) {
  final location = RaftProfileLocation.parse(profile);
  if (location == null) return BesideVisibility.gone;
  final directory = w.entityDirectory;
  return switch (location.kind) {
    RaftProfileKind.agent =>
      directory.agent(location.id) != null ? BesideVisibility.visible : null,
    RaftProfileKind.human =>
      directory.member(location.id) != null ? BesideVisibility.visible : null,
    RaftProfileKind.computer =>
      directory.computer(location.id) != null
          ? BesideVisibility.visible
          : directory.state(WorkspaceEntityKind.computers).loaded
          ? BesideVisibility.gone
          : BesideVisibility.unknown,
    RaftProfileKind.external => BesideVisibility.gone,
  };
}

Future<BesideVisibility> _profileRemote(
  WorkspaceController w,
  String profile,
) async {
  final location = RaftProfileLocation.parse(profile);
  final server = w.server?.id;
  if (location == null || server == null) return BesideVisibility.unknown;
  final path = switch (location.kind) {
    RaftProfileKind.agent => '/agents/${location.id}',
    RaftProfileKind.human => '/servers/$server/members/${location.id}/profile',
    _ => null,
  };
  if (path == null) return BesideVisibility.unknown;
  try {
    final value = await w.query(path);
    return value is Map ? BesideVisibility.visible : BesideVisibility.gone;
  } on RaftApiException catch (error) {
    // A final answer for this reader (as the message context route's).
    return const {400, 403, 404}.contains(error.status)
        ? BesideVisibility.gone
        : BesideVisibility.unknown;
  }
}
