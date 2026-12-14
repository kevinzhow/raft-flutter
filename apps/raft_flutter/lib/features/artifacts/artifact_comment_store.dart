import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../../data/object_watch.dart';
import '../../data/workspace_controller.dart';
import '../private_route_guard.dart';
import 'artifact_comment_api.dart';
import 'artifact_comment_models.dart';
import 'artifact_comment_reading.dart';
import 'artifact_models.dart';

class ArtifactCommentStore extends ChangeNotifier {
  ArtifactCommentStore(
    this.workspace,
    String id, {
    this.reviewId,
    this.viewer,
    this.opener,
    this.openedVersion,
  }) : api = ArtifactCommentApi(workspace.client, id),
       authority = channelSearchPageAuthority(workspace),
       serverId = workspace.server?.id {
    final cached = _cache[workspace]?[_key];
    if (cached != null) {
      _rows.addAll(cached.rows);
      cursor = cached.cursor;
      review = cached.review;
      loaded = true;
    }
    _events = workspace.client.events.listen(_event);
    _unwatch = RaftObjectWatch.of(workspace.client)
        .watch('artifact', id, _changed);
    workspace.addListener(_scopeChanged);
    unawaited(refresh());
  }

  final WorkspaceController workspace;
  final ArtifactCommentApi api;
  final String authority;
  final String? serverId;
  String? reviewId;

  /// Who reads, and what was new to them as the viewer opened
  /// ([artifactOpenerUnseen]).
  final ArtifactViewerActor? viewer;
  final ArtifactUnseen? opener;

  /// Where the reader had read the comments to, across the list's openings
  /// beside this viewer (Web `useArtifactCommentReading`): set as the
  /// Artifact's comments first come from the server (not one review's), moved
  /// past all of them each time the list closes ([looked]). Null until then.
  ArtifactCommentReadMark? readMark;

  /// The phone status line's opening (W45-11-10, Web
  /// `ArtifactPhoneTalkProvider` `baseline`): the version shown as the viewer
  /// opened, the comments there were as the Artifact's comments first came
  /// (what comes after is new in this opening), and what the reader already
  /// opened from the line.
  final int? openedVersion;
  Set<String>? openingIds;
  String? dismissedReply;
  int? dismissedVersion;

  /// Every comment loaded, in no order.
  Iterable<ArtifactComment> get comments => _rows.values;

  /// The lines or rows of each text or csv file this viewer has drawn, by
  /// version and path (Web `shellUnits`): the list marks a line or row
  /// anchor that is no longer in them as lost.
  final Map<(int, String), List<String>> shellUnits = {};

  /// The comments whose page place (an annotation, a place the page names)
  /// the frame could not find in the shown page (Web `useAnchorFound`,
  /// Porthole P104). Fed by the frame ([showFrameLost]).
  Set<String> frameLost = const {};

  void showShellUnits(int version, String path, List<String> units) {
    if (_disposed) return;
    shellUnits[(version, path)] = units;
    notifyListeners();
  }

  void showFrameLost(Set<String> lost) {
    if (_disposed || setEquals(lost, frameLost)) return;
    frameLost = Set.unmodifiable(lost);
    notifyListeners();
  }

  final _rows = <String, ArtifactComment>{};
  final _writesInFlight = <String>{};
  late final StreamSubscription<RaftEvent> _events;

  /// Stops hearing the Artifact's live pings; the watch is let go only when
  /// nothing else on this client watches it too. Called when the scope
  /// changes and again on dispose: the stop lets go once.
  late final VoidCallback _unwatch;
  bool _disposed = false, _revoked = false;
  bool _reading = false, _queued = false;
  bool loaded = false,
      failed = false,
      earlierFailed = false,
      loadingEarlier = false;
  int _revision = 0;
  String? cursor;
  Map<String, Object?>? review;

  static final _cache =
      Expando<
        LinkedHashMap<
          (String, String, String?),
          ({
            Map<String, ArtifactComment> rows,
            String? cursor,
            Map<String, Object?>? review,
          })
        >
      >();

  (String, String, String?) get _key => (authority, api.artifactId, reviewId);
  bool get current =>
      !_disposed &&
      !_revoked &&
      channelSearchPageAuthority(workspace) == authority;

  int? get completeCommentCount => loaded && cursor == null && reviewId == null
      ? _rows.values.where((comment) => !comment.deleted).length
      : null;

  List<ArtifactCommentThread> get threads {
    final ordered = _rows.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return artifactCommentThreads(ordered);
  }

  /// Another server, person or role: what was read is dropped, and the
  /// Artifact is no longer heard. The client outlives the switch, so a watch
  /// kept would be asked again on the next server's socket.
  void _scopeChanged() {
    if (current || _disposed || _revoked) return;
    _revoked = true;
    _unwatch();
    unawaited(_events.cancel());
    _cache[workspace]?.clear();
    _rows.clear();
    review = null;
    cursor = null;
    notifyListeners();
  }

  /// The comments of an Artifact this reader has open are kept live by core's
  /// object watch, whoever wrote, edited, deleted, resolved or reopened a
  /// comment and whether or not this reader follows the Artifact (Web
  /// `useArtifactActivityRefresh.ts:19-33`; the server pings `comments` in
  /// `apps/artifacts/live.ts`). [RaftObjectWatch.resync]: a reconnect, which
  /// may have hidden pings.
  void _changed(String signal) {
    if (signal == 'comments' || signal == RaftObjectWatch.resync) {
      unawaited(refresh());
    }
  }

  void _event(RaftEvent event) {
    if (event.name == 'activity:changed') {
      final payload = commentMap(event.payload);
      if (payload['serverId'] == null || payload['serverId'] == serverId) {
        unawaited(refresh());
      }
    }
  }

  void _save() {
    final cache = _cache[workspace] ??= LinkedHashMap();
    cache.remove(_key);
    cache[_key] = (rows: Map.of(_rows), cursor: cursor, review: review);
    if (cache.length > 24) cache.remove(cache.keys.first);
    notifyListeners();
  }

  /// The list closed: what it had is read.
  void looked() {
    if (readMark == null || _disposed) return;
    readMark = artifactReadMarkAfterLook(_rows.values);
  }

  void showAll() {
    if (reviewId == null) return;
    reviewId = null;
    review = null;
    cursor = null;
    loaded = false;
    _revision++;
    _rows.clear();
    notifyListeners();
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (!current) return;
    if (_reading) {
      _queued = true;
      return;
    }
    _reading = true;
    try {
      do {
        _queued = false;
        final revision = _revision;
        final filter = reviewId;
        try {
          if (failed) {
            failed = false;
            notifyListeners();
          }
          final result = await api.list(review: filter);
          if (!current) return;
          if (revision != _revision) {
            _queued = true;
            continue;
          }
          final first = result.comments.firstOrNull?.createdAt;
          final before = result.cursor != null && first != null
              ? _rows.values
                    .where((row) => row.createdAt.compareTo(first) < 0)
                    .toList()
              : const <ArtifactComment>[];
          _rows
            ..clear()
            ..addEntries([
              for (final row in [...before, ...result.comments])
                MapEntry(row.id, row),
            ]);
          cursor = before.isEmpty ? result.cursor : cursor;
          review = result.review;
          loaded = true;
          // One review's comments are not the Artifact's: the mark waits
          // for the whole list (Web reads it from all of them).
          if (filter == null) {
            readMark ??= artifactReadMarkAtLoad(_rows.values, viewer, opener);
            openingIds ??= {..._rows.keys};
          }
          _save();
        } catch (_) {
          if (!current) return;
          if (!loaded && revision == _revision) {
            failed = true;
            notifyListeners();
          }
        }
      } while (_queued && current);
    } finally {
      _reading = false;
    }
  }

  Future<void> earlier() async {
    final before = cursor;
    if (!current || loadingEarlier || before == null) return;
    final filter = reviewId;
    loadingEarlier = true;
    earlierFailed = false;
    notifyListeners();
    try {
      final page = await api.list(before: before, review: filter);
      if (!current || reviewId != filter) return;
      for (final row in page.comments) {
        _rows.putIfAbsent(row.id, () => row);
      }
      cursor = page.cursor;
    } catch (_) {
      if (!current || reviewId != filter) return;
      earlierFailed = true;
    } finally {
      loadingEarlier = false;
      if (current) _save();
    }
  }

  void accept(Iterable<ArtifactComment> comments) {
    if (!current) return;
    _revision++;
    for (final comment in comments) {
      if (reviewId == null || reviewId == comment.reviewId) {
        _rows[comment.id] = comment;
      }
    }
    _save();
  }

  Future<ArtifactComment> send(ArtifactCommentInput input) async {
    _requireCurrent();
    final result = await api.post(input);
    if (result.replyTo case final parent?) {
      final root = threads
          .where(
            (thread) =>
                thread.id == parent ||
                thread.replies.any((row) => row.id == parent),
          )
          .firstOrNull
          ?.root;
      if (root?.resolvedAt != null) unawaited(refresh());
    }
    accept([result]);
    return result;
  }

  Future<void> edit(String id, List<ArtifactCommentPart> body) async {
    _requireCurrent();
    accept([await api.edit(id, body)]);
  }

  bool changing(String id) => _writesInFlight.contains(id);

  Future<void> changeThread(ArtifactComment root, bool resolved) async {
    _requireCurrent();
    if (!_writesInFlight.add(root.id)) return;
    notifyListeners();
    try {
      accept([await api.resolve(root.id, resolved)]);
    } finally {
      _writesInFlight.remove(root.id);
      if (current) notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    _requireCurrent();
    await api.delete(id);
    if (!current) return;
    _revision++;
    if (_rows.values.any((row) => row.replyTo == id)) {
      await refresh();
    } else {
      _rows.remove(id);
      _save();
    }
  }

  void _requireCurrent() {
    if (!current) {
      throw const RaftApiException('Artifact is no longer available.');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    workspace.removeListener(_scopeChanged);
    _unwatch();
    unawaited(_events.cancel());
    super.dispose();
  }
}
