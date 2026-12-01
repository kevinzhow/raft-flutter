import 'package:flutter/material.dart';

import '../data/raft_location.dart';

class SettingsSubPage {
  const SettingsSubPage({
    required this.id,
    required this.parentTab,
    required this.title,
  });

  final String id;

  final String parentTab;

  final String title;

  String get slug => id.substring(id.indexOf('/') + 1);
}

const List<SettingsSubPage> settingsSubPages = [
  SettingsSubPage(
    id: 'account/delete',
    parentTab: 'account',
    title: 'Delete account',
  ),
];

SettingsSubPage? settingsSubPageFor(String tab, String? slug) {
  if (slug == null || slug.isEmpty) return null;
  for (final page in settingsSubPages) {
    if (page.parentTab == tab && page.slug == slug) return page;
  }
  return null;
}

SettingsSubPage? settingsSubPageById(String id) {
  for (final page in settingsSubPages) {
    if (page.id == id) return page;
  }
  return null;
}

class SettingsSubPageScope extends InheritedWidget {
  const SettingsSubPageScope({
    super.key,
    required this.open,
    this.query = const {},
    required super.child,
  });

  final void Function(String id, Map<String, String> query) open;

  final Map<String, String> query;

  static SettingsSubPageScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsSubPageScope>();

  @override
  bool updateShouldNotify(SettingsSubPageScope old) =>
      query != old.query || open != old.open;
}

void openSettingsSubPage(
  BuildContext context,
  String id, {
  Map<String, String> query = const {},
}) {
  final page = settingsSubPageById(id);
  if (page == null) {
    throw ArgumentError.value(id, 'id', 'No settings sub-page is registered');
  }
  final scope = SettingsSubPageScope.maybeOf(context);
  if (scope == null) {
    throw FlutterError(
      'openSettingsSubPage($id) was called outside a Settings surface '
      '(no SettingsSubPageScope above this context).',
    );
  }
  scope.open(id, query);
}

RaftLocation settingsSubPageLocation(
  String serverSlug,
  SettingsSubPage page, {
  Map<String, String> query = const {},
}) => RaftLocation.at(
  serverSlug: serverSlug,
  route: RaftRoute.settings,
  settingsPath: page.id.split('/'),
  query: query,
);
