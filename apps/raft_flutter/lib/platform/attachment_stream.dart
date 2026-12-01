import 'package:raft_client/raft_client.dart'
    show RequestPriority, ServerRateLimits;

import '../data/workspace_controller.dart';
import 'attachment_files.dart';
import 'attachment_http.dart';
import 'attachment_player.dart';
import 'video_cache.dart' show VideoCacheAccount;

String attachmentMediaKey(Map<String, dynamic> metadata) =>
    '${metadata['id']}|${metadata['contentVersion'] ?? metadata['contentHash'] ?? metadata['updatedAt'] ?? ''}';

Future<AttachmentSource> attachmentStreamSource(
  WorkspaceController controller,
  String id, {
  String? channelId,
  Duration start = Duration.zero,
}) async {
  Future<Uri> sign({bool refresh = false}) async {
    final url = await controller.attachmentMedia.url(
      id,
      channelId: channelId,
      coalesce: !refresh,
      refresh: refresh,
    );
    final uri = AttachmentFiles.attachmentUri(url);
    await _admit(uri);
    return uri;
  }

  final uri = await sign();
  return AttachmentSource.network(
    uri,
    start: start,
    cacheKey: id,
    cacheAccount: _account(controller),
    refresh: () {
      controller.attachmentMedia.invalidateUrl(id);
      return sign(refresh: true);
    },
  );
}

VideoCacheAccount? _account(WorkspaceController controller) {
  final principal = controller.client.user?.id;
  if (principal == null || principal.isEmpty) return null;
  return VideoCacheAccount(controller.client.origin, principal);
}

Future<void> _admit(Uri uri) async {
  if (!uri.path.startsWith('/api/')) return;
  final limits = ServerRateLimits.forRequest('GET', uri.path.substring(4));
  if (limits.isEmpty) return;
  await AttachmentHttp.governor.acquire(limits, RequestPriority.foreground);
}
