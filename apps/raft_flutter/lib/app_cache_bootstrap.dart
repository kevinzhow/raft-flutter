import 'dart:async';

import 'package:path_provider/path_provider.dart';

import 'data/attachment_disk_cache.dart';
import 'data/avatar_image_store.dart';
import 'data/cache_budget.dart';
import 'data/cache_clear.dart';
import 'platform/cache_hygiene.dart';
import 'platform/cache_staging.dart';
import 'platform/desktop_cache_scope.dart';

Future<void> initializeAppCaches({required bool isChild}) async {
  AttachmentDiskCache.installed ??= AttachmentDiskCache(
    () =>
        DesktopCacheScope.directory('attachments') ??
        getApplicationCacheDirectory(),
    maxBytes: CacheBudget.stored(),
    publicMaxBytes: attachmentPublicCacheMaxBytes,
  );
  unawaited(AttachmentDiskCache.installed!.warm());
  if (!isChild) {
    unawaited(runStartupCacheHygiene(cache: AttachmentDiskCache.installed!));
  }
  installAvatarImageCache(AttachmentDiskCache.installed!);
  CacheClear.instance.installAppLayers(
    cache: AttachmentDiskCache.installed,
    stagingDirectory: cacheStagingDirectory,
    legacyTemporary: () =>
        DesktopCacheScope.directory('legacy') ?? getTemporaryDirectory(),
  );
}
