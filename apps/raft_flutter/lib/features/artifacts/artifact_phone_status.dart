// The phone's comment status line (W45-11-10): one sentence above the
// comment entry, by a fixed priority (Web v1.45
// packages/web/src/apps/artifacts/artifactPhoneStatusModel.ts, its inputs from
// ArtifactPhoneTalkBar.tsx `ArtifactPhoneTalkProvider`):
//   1. the drafts failed to load (Try again)
//   2. the drafts failed to send (Try again)
//   3. the author agent is working on the comments
//   4. the author agent published a new version
//   5. the author agent replied to a comment
//   6. N drafts not sent yet (Send)
//   7. a comment was sent to the author agent
// Web draws it over its phone talk bar at the foot of the page; this app has
// no talk bar, so it is the page's last row on a phone.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'artifact_api.dart' show ArtifactPaths;
import 'artifact_comment_models.dart';
import 'artifact_models.dart';
import 'artifact_presence.dart';

enum ArtifactPhoneStatusKind {
  draftsLoadFailed,
  draftsSendFailed,
  agentWorking,
  agentPublished,
  agentReplied,
  drafts,
  sent,
}

/// Web `PhoneStatusLine`: which sentence, and what it points at.
@immutable
class ArtifactPhoneStatusLine {
  const ArtifactPhoneStatusLine(
    this.kind, {
    this.commentId,
    this.version,
    this.note,
    this.count = 0,
  });

  final ArtifactPhoneStatusKind kind;

  /// The comment it opens: the reader's own sent one (working, sent), the
  /// agent's reply (replied, published).
  final String? commentId;

  /// The version published, and its note.
  final int? version;
  final String? note;

  /// How many drafts wait.
  final int count;

  @override
  bool operator ==(Object other) =>
      other is ArtifactPhoneStatusLine &&
      other.kind == kind &&
      other.commentId == commentId &&
      other.version == version &&
      other.note == note &&
      other.count == count;

  @override
  int get hashCode => Object.hash(kind, commentId, version, note, count);

  @override
  String toString() =>
      'ArtifactPhoneStatusLine($kind, $commentId, $version, $note, $count)';
}

/// The author agent's new version (Web `agentPublished`): [replyCommentId]
/// is its reply since the page opened, which the line opens instead of the
/// versions.
typedef ArtifactPhonePublished = ({
  int version,
  String? note,
  String? replyCommentId,
});

/// Web `resolvePhoneStatusLine`: the first that holds, or nothing.
ArtifactPhoneStatusLine? resolveArtifactPhoneStatus({
  required bool authorIsAgent,
  required bool draftsFailed,
  required bool draftsSendFailed,
  required bool agentWorking,
  required ArtifactPhonePublished? agentPublished,
  required String? agentReplied,
  required int draftCount,
  required String? sentCommentId,
}) {
  if (draftsFailed) {
    return const ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.draftsLoadFailed,
    );
  }
  if (draftsSendFailed) {
    return const ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.draftsSendFailed,
    );
  }
  if (authorIsAgent && agentWorking) {
    return ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.agentWorking,
      commentId: sentCommentId,
    );
  }
  if (authorIsAgent && agentPublished != null) {
    return ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.agentPublished,
      version: agentPublished.version,
      note: agentPublished.note,
      commentId: agentPublished.replyCommentId,
    );
  }
  if (authorIsAgent && agentReplied != null) {
    return ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.agentReplied,
      commentId: agentReplied,
    );
  }
  if (draftCount > 0) {
    return ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.drafts,
      count: draftCount,
    );
  }
  if (authorIsAgent && sentCommentId != null) {
    return ArtifactPhoneStatusLine(
      ArtifactPhoneStatusKind.sent,
      commentId: sentCommentId,
    );
  }
  return null;
}

/// Web `sentCommentId` / `latestAgentReplyId`: the reader's own latest
/// comment and the author agent's latest one since the opening ([opening]:
/// the comments there were then; null before they came, and then nothing is
/// new).
({String? sent, String? agentReply}) artifactPhoneNews(
  Iterable<ArtifactComment> comments, {
  required Set<String>? opening,
  required ArtifactViewerActor? viewer,
  required ArtifactActor author,
}) {
  if (opening == null) return (sent: null, agentReply: null);
  String? sent, reply;
  final ordered =
      comments.where((comment) => !opening.contains(comment.id)).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final comment in ordered) {
    final by = comment.author;
    if (viewer != null && by.id == viewer.id && by.type == viewer.type) {
      sent = comment.id;
    } else if (author.type == 'agent' &&
        by.type == 'agent' &&
        by.id == author.id) {
      reply = comment.id;
    }
  }
  return (sent: sent, agentReply: reply);
}

/// Web `agentPublished`: the author agent published the version shown since
/// the opening ([openedVersion]) and it is the latest; a version another
/// published, or one the reader already opened from the line
/// ([dismissedVersion]), says nothing.
ArtifactPhonePublished? artifactPhonePublished(
  ArtifactViewerData data, {
  required int? openedVersion,
  required int? dismissedVersion,
  required String? reply,
}) {
  final card = data.card;
  final author = card.author;
  if (author.type != 'agent' ||
      openedVersion == null ||
      card.version <= openedVersion ||
      card.version != card.latestVersion ||
      card.version == dismissedVersion) {
    return null;
  }
  final summary = data.versions
      .where((version) => version.number == card.version)
      .firstOrNull;
  if (summary != null &&
      (summary.publisher.type != 'agent' ||
          summary.publisher.id != author.id)) {
    return null;
  }
  final note = summary?.note?.trim();
  return (
    version: card.version,
    note: note == null || note.isEmpty ? null : note,
    replyCommentId: reply,
  );
}

/// Whether the Artifact's author agent is working on its comments now (Web
/// `useArtifactPresence` + `useAgentWorkingActive`): the presence route's
/// `agentWorking`, read as it starts and again on the Artifact's live
/// `working` ping and on every reconnect (`resync`: pings may have been
/// missed), through core's object watch (shared objectWatch.ts
/// `object:watch`); it ends by itself at `expiresAt`. A failed read keeps the
/// last answer.
class ArtifactAgentWorking extends ChangeNotifier {
  ArtifactAgentWorking(this.client, this.id) {
    _events = client.events.listen(_event);
    _watch();
    unawaited(_read());
  }

  static const watchEvent = 'object:watch',
      unwatchEvent = 'object:unwatch',
      changedEvent = 'object:changed';

  final RaftClient client;

  /// The Artifact's own id (`pt_…`), the one pings carry.
  final String id;
  late final StreamSubscription<RaftEvent> _events;
  DateTime? _until;
  Timer? _expiry;
  bool _disposed = false, _reading = false, _queued = false;

  bool get active => _until?.isAfter(DateTime.now()) ?? false;

  Map<String, String> get _object => {'kind': 'artifact', 'id': id};

  void _watch() => client.emitSocketEvent(watchEvent, _object);

  void _event(RaftEvent event) {
    if (event.name == 'connected') {
      _watch();
      unawaited(_read());
    } else if (event.name == changedEvent) {
      if (event.payload
          case {
            'kind': 'artifact',
            'id': final String changed,
            'part': 'working',
          }
          when changed == id) {
        unawaited(_read());
      }
    }
  }

  Future<void> _read() async {
    if (_reading) {
      _queued = true;
      return;
    }
    _reading = true;
    try {
      do {
        _queued = false;
        try {
          final answer = ArtifactPresence.fromJson(
            await client.get(ArtifactPaths.presence(id)),
          );
          if (_disposed) return;
          if (answer != null) _set(answer.agentWorkingUntil);
        } catch (_) {
          if (_disposed) return;
        }
      } while (_queued);
    } finally {
      _reading = false;
    }
  }

  void _set(DateTime? until) {
    _expiry?.cancel();
    _expiry = null;
    _until = until;
    final left = until?.difference(DateTime.now());
    if (left != null && left > Duration.zero) {
      _expiry = Timer(left, notifyListeners);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    unawaited(_events.cancel());
    client.emitSocketEvent(unwatchEvent, _object);
    super.dispose();
  }
}
