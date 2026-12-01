import 'dart:async';

import 'package:path_provider/path_provider.dart';
import 'package:raft_client/raft_client.dart';

import '../data/attachment_disk_cache.dart';
import 'artifact_web_data.dart';
import 'cache_staging.dart';
import 'session_store.dart';
import 'video_cache.dart';

Future<List<(String, String)>?> _keptAccounts(
  Future<Map<String, Session>> Function() savedSessions,
) async {
  final Map<String, Session> sessions;
  try {
    sessions = await savedSessions();
  } catch (_) {
    return null;
  }
  final keep = <(String, String)>[];
  for (final MapEntry(:key, :value) in sessions.entries) {
    final principal = value.cachedUser?['id'];
    if (principal is! String || principal.isEmpty) return null;
    keep.add((key.replaceFirst(RegExp(r'/$'), ''), principal));
  }
  return keep;
}

Future<int> removeOrphanAttachmentAccounts(
  AttachmentDiskCache cache,
  Future<Map<String, Session>> Function() savedSessions,
) async {
  final keep = await _keptAccounts(savedSessions);
  return keep == null ? 0 : cache.removeOrphanAccounts(keep);
}

Future<int> removeOrphanVideoAccounts(
  Future<Map<String, Session>> Function() savedSessions,
) async {
  final keep = await _keptAccounts(savedSessions);
  return keep == null ? 0 : VideoCache.removeOrphanAccounts(keep);
}

Future<void> purgeAccountCaches(String origin, String principal) async {
  try {
    await AttachmentDiskCache.purgeInstalledAccount(origin, principal);
  } on Object {
    // Housekeeping never breaks sign-out.
  }
  try {
    await VideoCache.purgeAccount(origin, principal);
  } on Object {
    // Same.
  }
  await clearArtifactWebData();
}

Future<void> runStartupCacheHygiene({
  required AttachmentDiskCache cache,
  Future<Map<String, Session>> Function()? savedSessions,
}) async {
  try {
    await sweepStaging(
      staging: await cacheStagingDirectory(),
      legacyTemporary: await getTemporaryDirectory(),
    );
  } on Object {
    // Housekeeping never blocks or breaks the app.
  }
  final sessions = savedSessions ?? SecureSessionStore().readAll;
  try {
    await removeOrphanAttachmentAccounts(cache, sessions);
  } on Object {
    // Same.
  }
  try {
    await removeOrphanVideoAccounts(sessions);
  } on Object {
    // Same.
  }
}
