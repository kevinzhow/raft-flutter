import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_global_server_selector_test.dart' show RootFixture;

void main() {
  testWidgets('sign out forgets this account’s remembered navigation', (
    t,
  ) async {
    final fixture = RootFixture();
    final origin = Uri.encodeComponent('https://fixture.invalid');
    final surface = 'raft.server-surface.$origin.alice';
    final own = {
      '$surface.last': 'beta',
      '$surface.b': '/s/beta/settings/account',
      '$surface.window.aux.b': '/s/beta/computers',
      'raft.rail-memory.v1.$origin.alice.beta.chat': '/s/beta/saved',
      'raft.place.v1.$origin.alice.beta': '{"tab":"chat"}',
    };
    final retained = {
      'raft.server-surface.$origin.bob.last': 'beta',
      'raft.rail-memory.v1.$origin.bob.beta.chat': '/s/beta/saved',
      'raft.place.v1.$origin.bob.beta': '{"tab":"chat"}',
      'raft.server-surface.other.alice.b': '/s/beta/settings',
    };
    await fixture.mount(t, 'light', 1280, preferences: {...own, ...retained});
    expect(
      fixture.router(t).currentConfiguration.toString(),
      own['$surface.b'],
    );
    final logout = t
        .widget<WorkspaceView>(find.byType(WorkspaceView))
        .onLogout();
    await fixture.flush(t);
    await logout;
    final prefs = await SharedPreferences.getInstance();
    final left = prefs.getKeys().intersection(own.keys.toSet());
    final survivors = {
      for (final key in retained.keys) key: prefs.getString(key),
    };
    await fixture.close(t);
    expect(left, isEmpty);
    expect(survivors, retained);
  });
}
