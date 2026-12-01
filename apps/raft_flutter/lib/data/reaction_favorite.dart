import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'device_preferences.dart';

const defaultFavoriteReaction = '👍';

const reactionUsageLimit = 32;

typedef ReactionUsageEntry = ({int count, int lastUsedAt});
typedef ReactionUsage = Map<String, ReactionUsageEntry>;

String reactionUsageStorageKey(String origin, String userId) =>
    'raft:reaction-usage:${jsonEncode([origin, userId])}';

ReactionUsage parseReactionUsage(String? raw) {
  if (raw == null || raw.isEmpty) return {};
  try {
    final parsed = jsonDecode(raw);
    if (parsed is! Map) return {};
    return {
      for (final MapEntry(:key, :value) in parsed.entries)
        if (key is String &&
            value is Map &&
            value['count'] is num &&
            (value['count'] as num) > 0 &&
            value['lastUsedAt'] is num)
          key: (
            count: (value['count'] as num).toInt(),
            lastUsedAt: (value['lastUsedAt'] as num).toInt(),
          ),
    };
  } catch (_) {
    return {};
  }
}

String encodeReactionUsage(ReactionUsage usage) => jsonEncode({
  for (final MapEntry(:key, :value) in usage.entries)
    key: {'count': value.count, 'lastUsedAt': value.lastUsedAt},
});

String pickFavoriteReaction(ReactionUsage usage) {
  var favorite = defaultFavoriteReaction;
  ReactionUsageEntry? best;
  for (final MapEntry(key: emoji, value: entry) in usage.entries) {
    if (best == null ||
        entry.count > best.count ||
        (entry.count == best.count && entry.lastUsedAt > best.lastUsedAt)) {
      favorite = emoji;
      best = entry;
    }
  }
  return favorite;
}

ReactionUsage addReactionUsage(ReactionUsage usage, String emoji, int now) {
  final next = {
    ...usage,
    emoji: (count: (usage[emoji]?.count ?? 0) + 1, lastUsedAt: now),
  };
  final others = next.entries.where((e) => e.key != emoji).toList();
  if (others.length < reactionUsageLimit) return next;
  others.sort(
    (a, b) => a.value.count != b.value.count
        ? a.value.count.compareTo(b.value.count)
        : a.value.lastUsedAt.compareTo(b.value.lastUsedAt),
  );
  for (final entry in others.take(others.length - reactionUsageLimit + 1)) {
    next.remove(entry.key);
  }
  return next;
}

final _usageCache = <String, ReactionUsage>{};

ReactionUsage _read(String key) {
  try {
    return parseReactionUsage(DevicePreferences.current?.getString(key));
  } catch (_) {
    return {};
  }
}

void recordReactionUsage(String origin, String? userId, String emoji) {
  if (userId == null || userId.isEmpty) return;
  final key = reactionUsageStorageKey(origin, userId);
  final next = addReactionUsage(
    _usageCache[key] ?? _read(key),
    emoji,
    DateTime.now().millisecondsSinceEpoch,
  );
  _usageCache[key] = next;
  Future<void> write(SharedPreferences preferences) async {
    try {
      await preferences.setString(key, encodeReactionUsage(next));
    } catch (_) {}
  }

  final loaded = DevicePreferences.current;
  if (loaded != null) {
    write(loaded);
  } else {
    SharedPreferences.getInstance().then(write, onError: (_) {});
  }
}

String currentFavoriteReaction(String origin, String? userId) {
  if (userId == null || userId.isEmpty) return defaultFavoriteReaction;
  final key = reactionUsageStorageKey(origin, userId);
  return pickFavoriteReaction(_usageCache[key] ??= _read(key));
}

void resetReactionUsageCacheForTests() => _usageCache.clear();
