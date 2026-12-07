import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../../data/cause_notice.dart';
import '../../data/user_error.dart' show isDisplayableServerMessage;
import 'artifact_comment_models.dart';
import 'artifact_comment_store.dart';

final class ArtifactReviewDraft {
  ArtifactReviewDraft.fromJson(Map<String, Object?> row)
    : id = row['id'] as String,
      version = row['version'] as int,
      place = ArtifactCommentPlace.fromJson(row['target']),
      replyTo = row['replyTo'] as String?,
      body = readCommentBody(row['body']),
      images = commentRows(row['images'])
          .map((image) => image['fileId'])
          .whereType<String>()
          .toList();

  final String id;
  final int version;
  final ArtifactCommentPlace place;
  final String? replyTo;
  final List<ArtifactCommentPart> body;
  final List<String> images;
}

final class ArtifactReviewStore extends ChangeNotifier {
  ArtifactReviewStore(this.discussion) {
    unawaited(load());
  }

  final ArtifactCommentStore discussion;
  final _drafts = <String, ArtifactReviewDraft>{};
  final problem = CauseNotice();

  /// Web `ArtifactReviewRejected` resolved for one draft: the draft the server
  /// refused, and the sentence shown on that draft's own card (`draftReason`).
  /// Cleared by anything that writes a draft, as editing it is the way out.
  ({String draftId, String reason})? rejected;
  (int, String)? _attempt;
  bool _disposed = false;
  bool loaded = false, failed = false, busy = false;
  bool _reading = false;
  bool get _current => !_disposed && discussion.current;
  List<ArtifactReviewDraft> get drafts => List.unmodifiable(_drafts.values);
  RaftClient get _client => discussion.api.client;
  String get _path => '${discussion.api.path}/review/drafts';
  String _draftPath(String id) => '$_path/${Uri.encodeComponent(id)}';

  Future<void> load() async {
    if (!_current || _reading) return;
    _reading = true;
    failed = false;
    notifyListeners();
    try {
      final result = commentMap(await _client.get(_path));
      if (!_current) return;
      final rows = commentRows(result['drafts'])
          .map(ArtifactReviewDraft.fromJson);
      _drafts
        ..clear()
        ..addEntries(rows.map((draft) => MapEntry(draft.id, draft)));
      loaded = true;
    } catch (_) {
      failed = !loaded;
    } finally {
      _reading = false;
      if (_current) notifyListeners();
    }
  }

  Future<void> save(ArtifactCommentInput input) => _change(() async {
    final result = commentMap(await _client.post(_path, data: input.toJson()));
    if (!_current) return;
    final draft = ArtifactReviewDraft.fromJson(commentMap(result['draft']));
    _drafts[draft.id] = draft;
  });

  Future<void> edit(String id, List<ArtifactCommentPart> body) =>
      _change(() async {
        final result = commentMap(
          await _client.patch(
            _draftPath(id),
            data: {'body': body.map((part) => part.toJson()).toList()},
          ),
        );
        if (!_current) return;
        final draft = ArtifactReviewDraft.fromJson(commentMap(result['draft']));
        _drafts[draft.id] = draft;
      });

  Future<void> delete(String? id) => _change(() async {
    await _client.delete(id == null ? _path : _draftPath(id));
    if (!_current) return;
    if (id == null) {
      _drafts.clear();
    } else {
      _drafts.remove(id);
    }
  });

  Future<void> _change(Future<void> Function() write) async {
    if (!_current || busy || !loaded || _reading) {
      throw const RaftApiException('The drafts are unavailable.');
    }
    busy = true;
    problem.clear();
    rejected = null;
    notifyListeners();
    try {
      await write();
      _attempt = null;
    } finally {
      busy = false;
      if (_current) notifyListeners();
    }
  }

  /// Web `sendDraft` (#421): posts only the draft [id], leaving the rest of
  /// the batch where it is. A refusal that names this draft is an answer, not
  /// a failure: nothing was posted and the draft says why on its own card.
  Future<bool> sendOne(String id) async {
    if (!_current || busy || !loaded || _reading) return false;
    busy = true;
    problem.clear();
    rejected = null;
    // The batch is no longer the one this key stood for.
    _attempt = null;
    notifyListeners();
    try {
      final response = commentMap(await _client.post('${_draftPath(id)}/send'));
      if (!_current) return false;
      discussion.accept([
        ArtifactComment.fromJson(commentMap(response['comment'])),
      ]);
      _drafts.remove(id);
      return true;
    } on RaftApiException catch (error) {
      if (_current) await _sendRefused(id, error);
      return false;
    } catch (_) {
      if (_current) problem.raise(_sendFailed);
      return false;
    } finally {
      busy = false;
      if (_current) notifyListeners();
    }
  }

  Future<void> _sendRefused(String id, RaftApiException error) async {
    final status = error.status;
    // Web `isTransient`: no status of its own, 5xx, 408 or 429. The draft and
    // the batch are untouched, so the answer is only to try again.
    if (status == null || status >= 500 || status == 408 || status == 429) {
      problem.raise(_sendFailed);
      return;
    }
    // Web `rejectedOf`: a 422 carries the refusal of this very draft.
    if (status == 422) {
      rejected = (draftId: id, reason: _draftReason(error));
      problem.raise(
        'Nothing was sent. Fix or delete the marked draft, then send again.',
      );
      return;
    }
    switch (error.code) {
      case 'DRAFT_NOT_FOUND':
        await load();
        if (!_current) return;
        problem.raise('No drafts to send: they were sent or discarded.');
        unawaited(discussion.refresh());
      case 'DRAFTS_CHANGED':
        await load();
        if (_current) {
          problem.raise(
            "Your drafts changed while this was being sent, so nothing was sent. They're up to date now: check them and send again.",
          );
        }
      case 'NOT_VISIBLE':
        problem.raise(
          "Nothing was sent: you can't see this Artifact any more.",
        );
      case 'VERSION_NOT_FOUND':
        problem.raise(
          "Nothing was sent: this version can't be reviewed any more. Open the current version and send again.",
        );
      case 'FORBIDDEN':
        problem.raise(
          "Nothing was sent: you can't comment on this Artifact any more.",
        );
      default:
        problem.raise("Nothing was sent: the review can't be posted as it is.");
    }
  }

  /// Web `draftReason`: the server's own sentence for the refusal, else the
  /// line for its code. A refused mention is always said in our own words:
  /// Web names the people from details the client does not keep.
  static String _draftReason(RaftApiException error) {
    final sentence = error.message.trim();
    if (error.code != 'MENTION_NOT_VISIBLE' &&
        error.structured &&
        isDisplayableServerMessage(sentence)) {
      return sentence;
    }
    return _rejectionText[error.code] ??
        "This draft can't be posted as it is. Edit or delete it.";
  }

  static const _sendFailed = "Couldn't send. Your drafts are kept; try again.";

  static const _rejectionText = {
    'MENTION_NOT_VISIBLE': "Someone this draft mentions can't see this Artifact. Remove the mention or delete the draft.",
    'FILE_NOT_FOUND': "The file this draft is on isn't in the Artifact any more. Delete the draft.",
    'VERSION_NOT_FOUND':
        'The version this draft was written on is gone. Delete the draft.',
    'COMMENT_NOT_FOUND':
        'The comment this draft replies to was deleted. Delete the draft.',
  };

  /// Sends the whole batch (Web `submit`). What came of it is for the
  /// surface that pressed Send: a refusal is said in [problem] and the
  /// drafts are where to fix it; drafts already gone leave no problem, only
  /// [ArtifactReviewSubmitted.info] to say once.
  Future<ArtifactReviewSubmitted> submit(int version) async {
    if (!_current || busy || _drafts.isEmpty || _reading) {
      return ArtifactReviewSubmitted.skipped;
    }
    if (_attempt?.$1 != version) {
      final random = Random.secure();
      _attempt = (
        version,
        List.generate(
          16,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join(),
      );
    }
    final key = _attempt!.$2;
    busy = true;
    problem.clear();
    rejected = null;
    notifyListeners();
    try {
      final response = commentMap(
        await _client.post(
          '${discussion.api.path}/review/submit',
          data: {'version': version, 'summary': null, 'clientKey': key},
        ),
      );
      if (!_current) return ArtifactReviewSubmitted.skipped;
      _attempt = null;
      // Web `result.status === "rejected"`: nothing was posted, the drafts
      // need looking at.
      if (response['status'] != 'ok') {
        problem.raise("Nothing was sent: the review can't be posted as it is.");
        return ArtifactReviewSubmitted.refused;
      }
      discussion.accept(
        commentRows(response['comments']).map(ArtifactComment.fromJson),
      );
      _drafts.clear();
      return ArtifactReviewSubmitted.sent;
    } on RaftApiException catch (error) {
      if (!_current) return ArtifactReviewSubmitted.skipped;
      return _submitRefused(error);
    } catch (_) {
      if (_current) problem.raise(_sendFailed);
      return ArtifactReviewSubmitted.failed;
    } finally {
      busy = false;
      if (_current) notifyListeners();
    }
  }

  /// Web `submit`'s refusals (ArtifactReviewContext.tsx:361-386).
  Future<ArtifactReviewSubmitted> _submitRefused(RaftApiException error) async {
    final status = error.status;
    // Web `isTransient`: the same batch, under the same key, can go again.
    if (status == null || status >= 500 || status == 408 || status == 429) {
      problem.raise(_sendFailed);
      return ArtifactReviewSubmitted.failed;
    }
    _attempt = null;
    switch (error.code) {
      // Sent or discarded elsewhere: nothing is wrong, the drafts are read
      // again and the comments too (Web `setProblem(null)`, `toast.info`).
      case 'NO_DRAFTS' || 'CLIENT_KEY_REUSED':
        _drafts.clear();
        unawaited(load());
        unawaited(discussion.refresh());
        return error.code == 'NO_DRAFTS'
            ? ArtifactReviewSubmitted.noDrafts
            : ArtifactReviewSubmitted.alreadySent;
      case 'DRAFTS_CHANGED':
        await load();
        if (_current) {
          problem.raise(
            "Your drafts changed while this was being sent, so nothing was sent. They're up to date now: check them and send again.",
          );
        }
      case 'COMMENT_NOT_FOUND':
        problem.raise(
          'The comment this draft replies to was deleted. Delete the draft.',
        );
      case 'MENTION_NOT_VISIBLE':
        problem.raise(
          "Someone this draft mentions can't see this Artifact. Remove the mention or delete the draft.",
        );
      case 'FILE_NOT_FOUND':
        problem.raise(
          "The file this draft is on isn't in the Artifact any more. Delete the draft.",
        );
      case 'VERSION_NOT_FOUND':
        problem.raise(
          "Nothing was sent: this version can't be reviewed any more. Open the current version and send again.",
        );
      case 'NOT_VISIBLE':
        problem.raise(
          "Nothing was sent: you can't see this Artifact any more.",
        );
      case 'FORBIDDEN':
        problem.raise(
          "Nothing was sent: you can't comment on this Artifact any more.",
        );
      default:
        problem.raise("Nothing was sent: the review can't be posted as it is.");
    }
    return ArtifactReviewSubmitted.refused;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// What one [ArtifactReviewStore.submit] came to.
enum ArtifactReviewSubmitted {
  /// Posted: the drafts are comments now.
  sent,

  /// Not posted, and worth trying again as it is (Web `isTransient`).
  failed,

  /// Refused as it is: the drafts need fixing or deleting (Web
  /// `openReview()`), and [ArtifactReviewStore.problem] says why.
  refused,

  /// There were none left to send (Web `NO_DRAFTS`).
  noDrafts,

  /// This very batch was sent already (Web `CLIENT_KEY_REUSED`).
  alreadySent,

  /// Nothing was asked: busy, reading, or no drafts.
  skipped;

  /// The sentence of an answer that is no problem (Web `toast.info`).
  String? get info => switch (this) {
    noDrafts => 'No drafts to send: they were sent or discarded.',
    alreadySent => 'These drafts were already sent.',
    _ => null,
  };
}
