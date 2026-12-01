import 'dart:async';

import 'package:raft_client/raft_client.dart';

import '../data/device_preferences.dart';
import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_navigation.dart';

const memorizedRailModes = {
  'chat',
  'tasks',
  'members',
  'computers',
  'settings',
};

String? railModeOfLocation(RaftLocation location) => switch (location.route) {
  RaftRoute.home ||
  RaftRoute.channel ||
  RaftRoute.dm ||
  RaftRoute.saved ||
  RaftRoute.drafts => 'chat',
  RaftRoute.tasks => 'tasks',
  RaftRoute.members || RaftRoute.agent || RaftRoute.human => 'members',
  RaftRoute.computers || RaftRoute.computer => 'computers',
  RaftRoute.settings || RaftRoute.releaseNotes => 'settings',
  _ => null,
};

class RailLocationMemory {
  RailLocationMemory();

  final _last = <String, String>{};

  String? _key(WorkspaceController w, String slug, String mode) {
    final user = w.client.user?.id;
    return user == null
        ? null
        : 'raft.rail-memory.v1.${Uri.encodeComponent(w.client.origin)}.$user.$slug.$mode';
  }

  void record(WorkspaceController w) {
    final slug = w.server?.string('slug');
    if (slug == null || slug.isEmpty) return;
    final location = w.location;
    if (location.serverSlug != slug) return;
    final mode = railModeOfLocation(location);
    final key = mode == null ? null : _key(w, slug, mode);
    if (key == null) return;
    final value = location.toString();
    if (_last[key] == value) return;
    _last[key] = value;
    unawaited(
      DevicePreferences.current?.setString(key, value).catchError((_) => false),
    );
  }

  RaftLocation? recall(WorkspaceController w, String mode) {
    final slug = w.server?.string('slug');
    final key = slug == null || slug.isEmpty ? null : _key(w, slug, mode);
    final prefs = DevicePreferences.current;
    final stored = key == null ? null : _last[key] ?? prefs?.getString(key);
    if (key == null || stored == null || stored.isEmpty) return null;
    RaftLocation? location;
    try {
      location = RaftLocation.fromUri(
        RaftLocation.canonicalLegacy(Uri.parse(stored)),
      );
    } catch (_) {
      location = null;
    }
    if (location == null ||
        location.serverSlug != slug ||
        railModeOfLocation(location) != mode ||
        !w.canVisitSection(WorkspaceNavigation.sectionFor(location))) {
      _last.remove(key);
      unawaited(prefs?.remove(key).catchError((_) => false));
      return null;
    }
    return location;
  }

  bool enter(WorkspaceController w, String section) {
    if (!memorizedRailModes.contains(section)) return false;
    final target = recall(w, section);
    if (target == null) return false;
    if (target == w.location) return true;
    final wide = target.withQuery({'channelPage': null});
    if ({RaftRoute.channel, RaftRoute.dm}.contains(wide.route)) {
      final id = wide.entityId;
      final channel = [
        ...w.channels,
        ...w.dms,
      ].where((c) => c.id == id).firstOrNull;
      if (channel == null) return false;
      unawaited(_openConversation(w, channel, wide));
      return true;
    }
    w.navigation.navigate(wide);
    w.notifyListeners();
    return true;
  }

  Future<void> _openConversation(
    WorkspaceController w,
    RaftChannel channel,
    RaftLocation target,
  ) async {
    try {
      final authority = w.navigationAuthority;
      final selecting = w.selectChannel(channel);
      final revision = w.navigationRevision;
      await selecting;
      if (w.messageDomain.context.disposed ||
          w.navigationAuthority != authority ||
          w.navigationRevision != revision ||
          w.channel?.id != channel.id) {
        return;
      }
      final thread = target.thread;
      if (thread != null) {
        await w.openThreadIdentity(
          parentChannelId: thread.channelId,
          parentMessageId: thread.itemId,
          focusedMessageId: target.messageId,
        );
      }
    } catch (_) {}
  }
}
