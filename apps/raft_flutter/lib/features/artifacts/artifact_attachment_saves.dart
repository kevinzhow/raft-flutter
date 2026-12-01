import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'artifact_api.dart';

const artifactSaveMaxTextBytes = 16 * 1024 * 1024;
const artifactSaveMaxBinaryBytes = 15 * 1024 * 1024;

const artifactAttachmentSavesMaxIds = 50;

const _textExtensions = {
  'html', 'htm', 'md', 'markdown', 'txt', 'csv', 'tsv', 'css', 'js', 'mjs', //
  'json', 'xml', 'yaml', 'yml', 'svg',
};

bool canSaveAsArtifact({
  required String id,
  required String filename,
  required int sizeBytes,
}) {
  if (id.startsWith('optimistic-att-')) return false;
  final name = filename.substring(filename.lastIndexOf('/') + 1);
  final dot = name.lastIndexOf('.');
  final text =
      dot > 0 &&
      _textExtensions.contains(name.substring(dot + 1).toLowerCase());
  return sizeBytes <=
      (text ? artifactSaveMaxTextBytes : artifactSaveMaxBinaryBytes);
}

enum ArtifactSaveFailure { uploading, tooLarge, notFound, quota, failed }

class ArtifactSaveAttempt {
  const ArtifactSaveAttempt.saving() : failure = null;
  const ArtifactSaveAttempt.failed(ArtifactSaveFailure this.failure);
  final ArtifactSaveFailure? failure;
  bool get saving => failure == null;

  bool get retryable =>
      failure == ArtifactSaveFailure.uploading ||
      failure == ArtifactSaveFailure.failed;
}

enum ArtifactSaveOutcome { created, existing, hidden, failed, ignored }

class AttachmentSaves extends ChangeNotifier {
  AttachmentSaves({required this.api});

  final ArtifactApi api;

  final _fetched = <String, ArtifactAttachmentSave?>{};
  final _savedHere = <String, ArtifactAttachmentSave>{};
  final _attempts = <String, ArtifactSaveAttempt>{};
  final _pending = <String>{};
  final _inFlight = <String>{};
  bool _scheduled = false;
  bool _ended = false;
  int _generation = 0;

  ArtifactAttachmentSave? savedAs(String id) => _fetched[id] ?? _savedHere[id];

  ArtifactSaveAttempt? attempt(String id) => _attempts[id];

  bool knows(String id) =>
      _fetched.containsKey(id) ||
      _inFlight.contains(id) ||
      _pending.contains(id);

  void request(Iterable<String> ids, {bool again = false}) {
    for (final id in ids) {
      if (!again && (_fetched.containsKey(id) || _inFlight.contains(id))) {
        continue;
      }
      _pending.add(id);
    }
    if (_pending.isEmpty || _scheduled || _ended) return;
    _scheduled = true;
    // ignore: raft_lints/avoid_unreviewed_idle_work -- one microtask per batch, only after a request; it batches the same turn's asks (Web setTimeout 0) and ends.
    scheduleMicrotask(_flush);
  }

  Future<void> _flush() async {
    _scheduled = false;
    if (_ended) return;
    final ids = _pending.toList();
    _pending.clear();
    final asked = _generation;
    for (var i = 0; i < ids.length; i += artifactAttachmentSavesMaxIds) {
      final chunk = ids.skip(i).take(artifactAttachmentSavesMaxIds).toList();
      _inFlight.addAll(chunk);
      unawaited(() async {
        try {
          final answered = await api.attachmentSaves(chunk);
          if (asked != _generation || _ended) return;
          for (final id in chunk) {
            _fetched[id] = answered[id];
          }
          notifyListeners();
        } catch (_) {
        } finally {
          if (asked == _generation) _inFlight.removeAll(chunk);
        }
      }());
    }
  }

  Future<({ArtifactSaveOutcome outcome, String? title})> save(String id) async {
    if (_attempts[id]?.saving == true) {
      return (outcome: ArtifactSaveOutcome.ignored, title: null);
    }
    final generation = _generation;
    _attempts[id] = const ArtifactSaveAttempt.saving();
    notifyListeners();
    try {
      final saved = await api.saveAttachment(id);
      if (generation != _generation || _ended) {
        return (outcome: ArtifactSaveOutcome.ignored, title: null);
      }
      _savedHere[id] = ArtifactAttachmentSave(card: saved.card);
      _attempts.remove(id);
      notifyListeners();
      request([id], again: true);
      return (
        outcome: saved.created
            ? ArtifactSaveOutcome.created
            : ArtifactSaveOutcome.existing,
        title: saved.card.title,
      );
    } catch (error) {
      if (generation != _generation || _ended) {
        return (outcome: ArtifactSaveOutcome.ignored, title: null);
      }
      final code = error is RaftApiException ? error.code : null;
      if (code == 'ALREADY_SAVED') {
        _attempts.remove(id);
        notifyListeners();
        return (outcome: ArtifactSaveOutcome.hidden, title: null);
      }
      final details = error is RaftApiException
          ? error.details['details']
          : null;
      final uploading = details is Map && details['reason'] == 'uploading';
      _attempts[id] = ArtifactSaveAttempt.failed(
        code == 'ATTACHMENT_NOT_SAVABLE'
            ? (uploading
                  ? ArtifactSaveFailure.uploading
                  : ArtifactSaveFailure.tooLarge)
            : code == 'ATTACHMENT_NOT_FOUND'
            ? ArtifactSaveFailure.notFound
            : code == 'FILE_UPLOAD_QUOTA_EXCEEDED'
            ? ArtifactSaveFailure.quota
            : ArtifactSaveFailure.failed,
      );
      notifyListeners();
      return (outcome: ArtifactSaveOutcome.failed, title: null);
    }
  }

  void saved(String attachmentId) {
    if (knows(attachmentId)) request([attachmentId], again: true);
  }

  void clear() {
    _generation++;
    _fetched.clear();
    _savedHere.clear();
    _attempts.clear();
    _pending.clear();
    _inFlight.clear();
    if (!_ended) notifyListeners();
  }

  @override
  void dispose() {
    _ended = true;
    super.dispose();
  }
}
