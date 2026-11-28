import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/place_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

RaftLocation at(String path) => RaftLocation.parse('/s/demo$path');

const _origin = 'https://fixture.invalid';
String get _scope => '${Uri.encodeComponent(_origin)}.alice';
String get _placeKey => 'raft.place.v1.$_scope.demo';
String _railKey(String tab) => 'raft.rail-memory.v1.$_scope.demo.$tab';
String _surfaceKey(String serverId) => 'raft.server-surface.$_scope.$serverId';

Future<SharedPreferences> _prefs(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  DevicePreferences.adopt(prefs);
  return prefs;
}

PlaceMemory _memory() => PlaceMemory(origin: _origin, userId: 'alice');

void main() {
  tearDown(DevicePreferences.reset);

  group('a place is a page, never a pane', () {
    test('a single item is its list page', () {
      expect(placeOf(at('/agent/a1'))?.place, '/s/demo/members');
      expect(placeOf(at('/human/u1'))?.place, '/s/demo/members');
      expect(placeOf(at('/computer/m1'))?.place, '/s/demo/computers');
      expect(placeOf(at('/members'))?.place, '/s/demo/members');
      expect(placeOf(at('/computers'))?.place, '/s/demo/computers');
    });

    test('only the page own query parameters survive', () {
      // A thread, a profile, a message to jump to and a dialog are panes or
      // one-shot intents.
      expect(
        placeOf(at('/channel/c1?thread=c1%3Aroot&msg=r1&chatTab=files'))?.place,
        '/s/demo/channel/c1?chatTab=files',
      );
      expect(
        placeOf(at('/channel/c1?thread=c1%3Aroot'))?.place,
        '/s/demo/channel/c1',
      );
      expect(
        placeOf(at('/computers?filter=online&profile=agent%3Aa1'))?.place,
        '/s/demo/computers?filter=online',
      );
      expect(
        placeOf(at('/tasks?tab=open&sort=newest&task=c1%3Atask%3At1'))?.place,
        '/s/demo/tasks?tab=open&sort=newest',
      );
      // Search and Activity keep their own state, so their place is the bare
      // page and never a result.
      expect(placeOf(at('/search?q=hello'))?.place, '/s/demo/search');
      expect(
        placeOf(at('/activity?open=thread%3At1'))?.place,
        '/s/demo/activity',
      );
    });

    test('the rail tab of each page', () {
      expect(railTabOfLocation(at('')), RailTab.chat);
      expect(railTabOfLocation(at('/channel/c1')), RailTab.chat);
      expect(railTabOfLocation(at('/saved')), RailTab.chat);
      expect(railTabOfLocation(at('/drafts')), RailTab.chat);
      expect(railTabOfLocation(at('/search')), RailTab.search);
      expect(railTabOfLocation(at('/activity')), RailTab.activity);
      expect(railTabOfLocation(at('/tasks')), RailTab.tasks);
      expect(railTabOfLocation(at('/agent/a1')), RailTab.members);
      expect(railTabOfLocation(at('/computer/m1')), RailTab.computers);
      expect(railTabOfLocation(at('/apps')), RailTab.apps);
      expect(railTabOfLocation(at('/artifacts')), RailTab.artifacts);
      expect(railTabOfLocation(at('/settings/account')), RailTab.settings);
      expect(railTabOfLocation(at('/release-notes')), RailTab.settings);
    });

    test('a redirect or a transient page is no place', () {
      // Legacy redirects.
      expect(placeOf(at('/inbox')), isNull);
      expect(placeOf(at('/threads')), isNull);
      // Settings > Applications redirects to Apps, and a cancelled account
      // deletion left its page stuck loading.
      expect(placeOf(at('/settings/applications')), isNull);
      expect(placeOf(at('/settings/mcp-servers')), isNull);
      expect(placeOf(at('/settings/account/delete')), isNull);
      expect(placeOf(at('/raftbench')), isNull);
      expect(placeOf(at('/settings/account')), isNotNull);
      // The viewer own assistant DM shows the assistant page.
      expect(placeOf(at('/dm/d1'), assistantDmId: 'd1'), isNull);
      expect(
        placeOf(at('/dm/d2'), assistantDmId: 'd1')?.place,
        '/s/demo/dm/d2',
      );
    });
  });

  group('the legacy keys upgrade once', () {
    test('a stored address that held a pane comes back as its page, and the '
        'old keys are gone', () async {
      final prefs = await _prefs({
        // v1.24 kept whole addresses, panes included.
        _railKey('chat'): '/s/demo/channel/c1?thread=c1%3Aroot&msg=r1',
        _railKey('members'): '/s/demo/agent/a1',
        _railKey('computers'): '/s/demo/computer/m1?filter=online',
        // The server last surface is keyed by server id, and is the latest of
        // all, so it also says which tab was last.
        _surfaceKey('s1'): '/s/demo/tasks?tab=open&task=c1%3Atask%3At1',
        // Not a place: the last server slug.
        'raft.server-surface.$_scope.last': 'demo',
      });
      final memory = _memory();

      final places = memory.read(
        'demo',
        legacySurfaces: {'s1': prefs.getString(_surfaceKey('s1'))!},
      );

      expect(places.tab, RailTab.tasks);
      expect(places.places[RailTab.chat], '/s/demo/channel/c1');
      expect(places.places[RailTab.members], '/s/demo/members');
      expect(
        places.places[RailTab.computers],
        '/s/demo/computers?filter=online',
      );
      expect(places.places[RailTab.tasks], '/s/demo/tasks?tab=open');

      await Future<void>.delayed(Duration.zero);
      // The upgraded record is written, and every legacy key it read is gone.
      final stored = jsonDecode(prefs.getString(_placeKey)!) as Map;
      expect(stored['tab'], 'tasks');
      expect(
        (stored['places'] as Map)[RailTab.chat.name],
        '/s/demo/channel/c1',
      );
      expect(prefs.containsKey(_railKey('chat')), isFalse);
      expect(prefs.containsKey(_railKey('members')), isFalse);
      expect(prefs.containsKey(_railKey('computers')), isFalse);
      expect(prefs.containsKey(_surfaceKey('s1')), isFalse);
      // The last-server slug is not a place and is left alone.
      expect(prefs.getString('raft.server-surface.$_scope.last'), 'demo');
    });

    test('an upgraded record is not imported over again', () async {
      final prefs = await _prefs({
        _placeKey: jsonEncode({
          'tab': 'members',
          'places': {'members': '/s/demo/members'},
        }),
        _railKey('chat'): '/s/demo/channel/c1',
      });
      final places = _memory().read('demo');
      expect(places.tab, RailTab.members);
      expect(places.places.containsKey(RailTab.chat), isFalse);
      // A record already there is never overwritten by the legacy import, so
      // the legacy key stays until the record is absent.
      expect(prefs.containsKey(_railKey('chat')), isTrue);
    });

    test(
      'a legacy address of another server, or of no page, is dropped',
      () async {
        await _prefs({
          _railKey('members'): '/s/other/agent/a1',
          _railKey('settings'): '/s/demo/settings/applications',
          _railKey('chat'): 'not a path',
        });
        expect(_memory().read('demo').isEmpty, isTrue);
      },
    );

    test('the keys the crash screen forgets', () {
      expect(
        PlaceMemory.rememberedKeys([
          _placeKey,
          _railKey('chat'),
          _surfaceKey('s1'),
          'raft.server-surface.$_scope.last',
          'raft:feature-flags:x',
        ]),
        [_placeKey, _railKey('chat'), _surfaceKey('s1')],
      );
    });
  });

  group('where a press lands', () {
    test('a remembered page, else the tab home', () async {
      await _prefs({
        _placeKey: jsonEncode({
          'tab': 'members',
          'places': {
            'members': '/s/demo/members',
            'chat': '/s/demo/channel/c1',
          },
        }),
      });
      final memory = _memory();
      expect(
        memory.placeFor('demo', tab: RailTab.chat)?.toString(),
        '/s/demo/channel/c1',
      );
      expect(
        memory.placeFor('demo', tab: RailTab.members)?.toString(),
        '/s/demo/members',
      );
      // Nothing remembered for Tasks: its home.
      expect(
        memory.placeFor('demo', tab: RailTab.tasks)?.toString(),
        '/s/demo/tasks',
      );
      expect(
        memory.placeFor('demo', tab: RailTab.settings)?.toString(),
        '/s/demo/settings/account',
      );
      // No tab asked for: the server last tab.
      expect(memory.placeFor('demo')?.toString(), '/s/demo/members');
    });

    test('a guest Chat and a phone Home tab always land on the root', () async {
      await _prefs({
        _placeKey: jsonEncode({
          'tab': 'chat',
          'places': {'chat': '/s/demo/channel/c1'},
        }),
      });
      final memory = _memory();
      expect(
        memory.placeFor('demo', tab: RailTab.chat, guest: true)?.toString(),
        '/s/demo',
      );
      expect(
        memory.placeFor('demo', tab: RailTab.chat, phone: true)?.toString(),
        '/s/demo',
      );
      expect(
        memory.placeFor('demo', tab: RailTab.chat)?.toString(),
        '/s/demo/channel/c1',
      );
      // A guest Members tab is unaffected.
      expect(
        memory.placeFor('demo', tab: RailTab.members, guest: true)?.toString(),
        '/s/demo/members',
      );
    });

    test('nothing remembered and no tab asked for lands nowhere', () async {
      await _prefs({});
      // No tab was asked for and no tab was last: the caller opens the server
      // root itself, as before.
      expect(_memory().placeFor('demo'), isNull);
      // A tab was asked for, so it lands on that tab home even with nothing
      // remembered.
      expect(
        _memory().placeFor('demo', tab: RailTab.tasks)?.toString(),
        '/s/demo/tasks',
      );
      // Without an account nothing can be remembered, so a tab press still
      // lands on its home and never on a stale page.
      expect(
        PlaceMemory().placeFor('demo', tab: RailTab.chat)?.toString(),
        '/s/demo',
      );
      expect(PlaceMemory().placeFor('demo'), isNull);
    });

    test(
      'a record written by a newer build keeps only what it understands',
      () async {
        await _prefs({
          _placeKey: jsonEncode({
            'tab': 'inbox',
            'places': {
              'chat': '/s/demo/channel/c1',
              'inbox': '/s/demo/inbox',
              'tasks': 7,
            },
          }),
        });
        final places = _memory().read('demo');
        expect(places.tab, isNull);
        expect(places.places.keys, [RailTab.chat]);
      },
    );
  });
}
