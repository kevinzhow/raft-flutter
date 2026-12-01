import 'package:shared_preferences/shared_preferences.dart';

import 'device_preferences.dart';

const activityPageSize = 50;

enum ActivityFilterChoice {
  all,
  unread,
  mentions,
  pinned,
  saved,
  artifacts;

  static ActivityFilterChoice parse(Object? raw) => values.firstWhere(
    (choice) => choice.name == raw,
    orElse: () => ActivityFilterChoice.all,
  );

  static ActivityFilterChoice fromQuery(String filter, String? scope) {
    if (scope != null) return parse(scope);
    if (filter == 'unread_mentions') return mentions;
    return parse(filter);
  }

  bool get isScope => scope != null;

  String? get scope => switch (this) {
    pinned || saved || artifacts => name,
    _ => null,
  };

  String get readFilter => switch (this) {
    unread || mentions => name,
    _ => 'all',
  };

  Map<String, String> get query => {'filter': readFilter, 'scope': ?scope};

  String get emptyTitle => switch (this) {
    pinned => 'No pinned conversations',
    saved => 'No saved threads',
    artifacts => 'No Artifacts here',
    mentions => 'No mentions',
    unread => 'No unread conversations',
    all => 'No conversations',
  };

  String get emptyDescription => switch (this) {
    pinned => 'Channels and DMs you pin in the sidebar show up here, with their threads.',
    saved => 'Save a message and its thread shows up here.',
    artifacts => 'Comment on an Artifact or follow it, and its new comments and versions show up here.',
    mentions => 'Channels, DMs, and threads where someone @mentions you will appear here.',
    _ => 'Channels, DMs, and followed threads stay here until they are done.',
  };
}

abstract final class ActivityFilterPreference {
  static const keyPrefix = 'raft.activity.filter.';

  static String key(String serverId) => '$keyPrefix$serverId';

  static ActivityFilterChoice read(String? serverId) {
    if (serverId == null || serverId.isEmpty) return ActivityFilterChoice.all;
    try {
      return ActivityFilterChoice.parse(
        DevicePreferences.current?.getString(key(serverId)),
      );
    } catch (_) {
      return ActivityFilterChoice.all;
    }
  }

  static void write(String? serverId, ActivityFilterChoice choice) {
    if (serverId == null || serverId.isEmpty) return;
    final loaded = DevicePreferences.current;
    Future<void> store(SharedPreferences p) async {
      try {
        if (choice == ActivityFilterChoice.all) {
          await p.remove(key(serverId));
        } else {
          await p.setString(key(serverId), choice.name);
        }
      } catch (_) {}
    }

    if (loaded != null) {
      store(loaded);
    } else {
      SharedPreferences.getInstance().then(store, onError: (_) {});
    }
  }
}
