import 'package:shared_preferences/shared_preferences.dart';

import 'attachment_disk_cache.dart';
import 'device_preferences.dart';

class CacheBudget {
  CacheBudget._();

  static const preferenceKey = 'raft.cacheBudget';

  static int stored([SharedPreferences? preferences]) {
    try {
      final value = (preferences ?? DevicePreferences.current)?.getInt(
        preferenceKey,
      );
      if (value != null && attachmentCacheBudgetTiers.contains(value)) {
        return value;
      }
    } catch (_) {}
    return attachmentCacheMaxBytes;
  }

  static Future<void> save(int bytes) async {
    final preferences =
        DevicePreferences.current ?? await DevicePreferences.load();
    if (preferences == null) return;
    try {
      bytes == attachmentCacheMaxBytes
          ? await preferences.remove(preferenceKey)
          : await preferences.setInt(preferenceKey, bytes);
    } catch (_) {}
  }

  static String label(int bytes) => bytes >= 1024 * 1024 * 1024
      ? '${bytes ~/ (1024 * 1024 * 1024)} GB'
      : '${bytes ~/ (1024 * 1024)} MB';
}
