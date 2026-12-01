import 'package:flutter/widgets.dart' show Widget;

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';

class SettingsLink {
  const SettingsLink({
    this.subPage,
    this.query = const {},
    this.anchor,
    this.revision = 0,
  });

  factory SettingsLink.of(WorkspaceController controller) {
    final location = controller.location;
    final fragment = location.uri.fragment;
    return SettingsLink(
      subPage: location.settingsPath.elementAtOrNull(1),
      query: location.uri.queryParameters,
      anchor: fragment.isEmpty ? null : fragment,
      revision: fragment.isEmpty ? 0 : controller.navigation.revision,
    );
  }

  final String? subPage;
  final Map<String, String> query;
  final String? anchor;
  final int revision;

  @override
  bool operator ==(Object other) =>
      other is SettingsLink &&
      other.subPage == subPage &&
      other.anchor == anchor &&
      other.revision == revision &&
      other.query.length == query.length &&
      query.entries.every((e) => other.query[e.key] == e.value);

  @override
  int get hashCode => Object.hash(subPage, anchor, revision, query.length);
}

void Function(RaftLocation) settingsLocationOpener(
  WorkspaceController controller, {
  required bool allowed,
}) => (location) {
  if (!allowed) return;
  controller.navigation.navigate(location, kind: RaftNavigationKind.push);
  controller.notifyListeners();
};

class AccountSettingsCache {
  Object? inputs;
  Widget? widget;
}

final _accountSettingsCache = Expando<AccountSettingsCache>();

AccountSettingsCache accountSettingsCacheOf(Object key) =>
    _accountSettingsCache[key] ??= AccountSettingsCache();

void clearWorkspaceSettingsCache(Object key) {
  final cache = _accountSettingsCache[key];
  if (cache == null) return;
  cache.inputs = null;
  cache.widget = null;
}
