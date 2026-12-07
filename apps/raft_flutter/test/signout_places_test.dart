import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_global_server_selector_test.dart' show RootFixture;

void main() {
  for (final trailingSlash in [false, true]) {
    testWidgets(
      'sign out forgets navigation with trailing slash: $trailingSlash',
      (t) async {
        final fixture = RootFixture();
        final storedOrigin = trailingSlash
            ? 'https://fixture.invalid/'
            : 'https://fixture.invalid';
        final origin = Uri.encodeComponent('https://fixture.invalid');
        final surface =
            'raft.server-surface.${Uri.encodeComponent(storedOrigin)}.alice';
        final own = {
          '$surface.last': 'beta',
          '$surface.b': '/s/beta/settings/account',
          '$surface.window.aux.b': '/s/beta/computers',
          'raft.rail-memory.v1.$origin.alice.beta.chat': '/s/beta/saved',
          'raft.place.v1.$origin.alice.beta': '{"tab":"chat"}',
          // W45-09-02: what was open beside each conversation, every server.
          'raft.beside-memory.v1.$origin.alice.s1':
              '{"v":1,"conversations":{"c1":{"profile":"agent:a1"}}}',
          'raft.beside-memory.v1.$origin.alice.s2':
              '{"v":1,"conversations":{"c9":{"profile":"agent:a1"}}}',
        };
        final retained = {
          'raft.server-surface.$origin.alice2.last': 'beta',
          'raft.rail-memory.v1.$origin.bob.beta.chat': '/s/beta/saved',
          'raft.place.v1.$origin.bob.beta': '{"tab":"chat"}',
          'raft.beside-memory.v1.$origin.bob.s1':
              '{"v":1,"conversations":{"c1":{"profile":"agent:a1"}}}',
          'raft.beside-memory.v1.other.alice.s1':
              '{"v":1,"conversations":{"c1":{"profile":"agent:a1"}}}',
          'raft.server-surface.other.alice.b': '/s/beta/settings',
        };
        await fixture.mount(
          t,
          'light',
          1280,
          preferences: {'raft.origin': storedOrigin, ...own, ...retained},
        );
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
      },
    );
  }
}
