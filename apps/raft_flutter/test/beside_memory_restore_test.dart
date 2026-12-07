// W45-09-02: switching back to a conversation brings back the Artifact
// (with its pinned version) and the profile (with an agent's tab) that were
// open beside it, and which of them was in front (Web 1.45
// useBesideMemory.ts, besideMemory.ts).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/beside_memory.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_detail_view.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/features/beside_memory_sync.dart';
import 'package:raft_flutter/features/channel_artifact_place.dart';
import 'package:raft_flutter/features/channel_side_area.dart';
import 'package:raft_flutter/features/channel_side_layout.dart';
import 'package:raft_flutter/features/workspace_history_controls.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'support/app_services_fixture.dart';
import 'support/artifact_fake_client.dart'
    show artifactCardJson, artifactId, artifactViewerJson;
import 'support/close_support.dart' show closeRows, frames;
import 'support/fake_artifact_webview.dart';
import 'workspace_source_location_contract_test.dart' show pageFixture;

const _artifact = 'pt_launch-plan';
const _desktop = Size(1280, 800);

final _c2 = RaftChannel({'id': 'c2', 'name': 'two', 'joined': true});

/// Every remembered thing answers visible, at once.
Future<BesideVisibilityAnswers> _allVisible(
  WorkspaceController w,
  BesideState state,
  BesideCheckCancel cancel,
) async => {for (final kind in state.kinds) kind: BesideVisibility.visible};

BesideMemoryStore _store(WorkspaceController w, {String server = 's1'}) =>
    BesideMemoryStore(
      origin: w.client.origin,
      userId: 'alice',
      serverId: server,
    );

/// The workspace on `c1` (a second channel `c2` beside it), with [seed]
/// written to the device first, as a previous run left it.
Future<(WorkspaceController, MessageAdapter)> _mount(
  WidgetTester t, {
  Size size = _desktop,
  void Function(WorkspaceController w)? seed,
  BesideVisibilityCheck? check = _allVisible,
  void Function(MessageAdapter api)? routes,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final (w, api) = await pageFixture(t, section: 'chat');
  await t.runAsync(() async {
    DevicePreferences.adopt(await SharedPreferences.getInstance());
  });
  addTearDown(DevicePreferences.reset);
  w.channels = [...w.channels, _c2];
  api.routes['GET /messages/channel/c1'] = (_) => {'messages': closeRows()};
  api.routes['GET /messages/channel/c2'] = (_) => {'messages': []};
  const agent = {
    'id': 'a1',
    'name': 'cindy',
    'displayName': 'Cindy',
    'status': 'active',
    'runtime': 'claude',
    'model': 'sonnet',
  };
  api.routes['GET /agents'] = (_) => [agent];
  api.routes['GET /agents/a1'] = (_) => agent;
  api.routes['GET /servers/s1/machines'] = (_) => {'machines': []};
  api.routes['GET /servers/s1/members'] = (_) => [
    {'userId': 'bob', 'name': 'bob', 'displayName': 'Bob', 'role': 'member'},
  ];
  api.routes['GET /servers/s1/members/bob/profile'] = (_) => {
    'userId': 'bob',
    'name': 'bob',
    'displayName': 'Bob',
  };
  routes?.call(api);
  await t.runAsync(() => w.entityDirectory.preload());
  seed?.call(w);
  if (check != null) BesideMemorySync.of(w).check = check;
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      home: withAppServices(
        WorkspaceView(
          controller: w,
          appearance: RaftAppearance(),
          onAppearance: (_) async {},
          onLogout: () async {},
        ),
      ),
    ),
  );
  await frames(t, 30);
  return (w, api);
}

Future<void> _open(WidgetTester t, WorkspaceController w, RaftChannel c) async {
  await t.runAsync(() => w.selectChannel(c));
  await frames(t, 25);
}

ArtifactLinkTarget? _artifactOf(WorkspaceController w, String channel) =>
    ChannelArtifactPlace.of(w).forConversation(channel)?.target;

void _openArtifact(WorkspaceController w, int? version) =>
    ChannelArtifactPlace.of(w)
        .show('c1', ArtifactLinkTarget(_artifact, version), returnFocus: () {});

/// Of the Artifact and the profile, the pane on top of the side stack.
ChannelSideSection? _front(WidgetTester t) {
  final stack = t
      .state<ChannelSideAreaState>(find.byType(ChannelSideArea).first)
      .openStack;
  final artifact = stack?.openedAt[ChannelSideSection.artifact];
  final profile = stack?.openedAt[ChannelSideSection.profile];
  if (artifact == null || profile == null) return null;
  return artifact > profile
      ? ChannelSideSection.artifact
      : ChannelSideSection.profile;
}

void main() {
  testWidgets(
    'switching away and back brings the agent profile back with its tab, '
    'behind the Artifact opened after it, without a history entry',
    (t) async {
      final (w, _) = await _mount(t);
      w.openProfile(RaftProfileKind.agent, 'a1', agentTab: 'activity');
      await frames(t);
      _openArtifact(w, 3);
      await frames(t);
      expect(_front(t), ChannelSideSection.artifact);

      await _open(t, w, _c2);
      expect(w.location.profile, isNull);
      expect(_artifactOf(w, 'c2'), isNull);
      final entries = w.navigation.entries.length;

      await _open(t, w, w.channels.first);
      expect(w.location.entityId, 'c1');
      expect(w.location.profile?.kind, RaftProfileKind.agent);
      expect(w.location.profile?.id, 'a1');
      expect(w.location.agentTab, 'activity');
      expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(_artifact, 3));
      expect(_front(t), ChannelSideSection.artifact);
      // The restore replaced the conversation's entry instead of adding one.
      expect(w.navigation.entries.length, entries + 1);
      expect(
        _store(w).recall('c1'),
        const BesideState(
          artifact: (id: _artifact, version: 3),
          profile: 'agent:a1',
          agentTab: 'activity',
          front: BesideKind.artifact,
        ),
      );
    },
  );

  testWidgets('a profile that was in front comes back in front', (t) async {
    final (w, _) = await _mount(t);
    _openArtifact(w, null);
    await frames(t);
    w.openProfile(RaftProfileKind.human, 'bob');
    await frames(t);
    expect(_front(t), ChannelSideSection.profile);
    expect(_store(w).recall('c1')?.front, BesideKind.profile);

    await _open(t, w, _c2);
    await _open(t, w, w.channels.first);
    expect(w.location.profile?.id, 'bob');
    expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(_artifact));
    expect(_front(t), ChannelSideSection.profile);
    expect(_store(w).recall('c1')?.front, BesideKind.profile);
  });

  for (final front in BesideKind.values) {
    testWidgets(
      'after a restart the pinned Artifact, the agent tab and the front '
      '(${front.name}) come back',
      (t) async {
        final (w, _) = await _mount(
          t,
          seed: (w) => _store(w).remember(
            'c1',
            BesideState(
              artifact: (id: _artifact, version: 2),
              profile: 'agent:a1',
              agentTab: 'usage',
              front: front,
            ),
          ),
        );
        expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(_artifact, 2));
        expect(w.location.profile?.id, 'a1');
        expect(w.location.agentTab, 'usage');
        expect(_front(t), switch (front) {
          BesideKind.artifact => ChannelSideSection.artifact,
          BesideKind.profile => ChannelSideSection.profile,
        });
      },
    );
  }

  testWidgets(
    'closing them forgets them: the conversation comes back with nothing',
    (t) async {
      final (w, _) = await _mount(t);
      w.openProfile(RaftProfileKind.agent, 'a1');
      _openArtifact(w, 1);
      await frames(t);
      expect(_store(w).recall('c1'), isNotNull);
      w.closeProfile();
      await frames(t);
      expect(_store(w).recall('c1')?.profile, isNull);
      ChannelArtifactPlace.of(w).close('c1');
      await frames(t);
      expect(_store(w).recall('c1'), isNull);
      final prefs = DevicePreferences.current!;
      expect(
        prefs.getKeys().where((k) => k.startsWith(besideMemoryStoragePrefix)),
        isEmpty,
      );

      await _open(t, w, _c2);
      await _open(t, w, w.channels.first);
      expect(w.location.profile, isNull);
      expect(_artifactOf(w, 'c1'), isNull);
    },
  );

  testWidgets(
    'what is gone is forgotten and stays closed; no answer keeps it',
    (t) async {
      final (w, _) = await _mount(
        t,
        check: null,
        routes: (api) {
          api.routes['POST /objects/summaries'] = (_) => {
            'kind': 'artifact',
            'summaries': [
              {
                'ref': {'id': _artifact},
                'ok': false,
                'reason': 'not_found',
              },
            ],
          };
          // A server error is no answer about the person.
          api.routes['GET /servers/s1/members/zed/profile'] = (_) =>
              (500, {'error': 'boom'});
        },
        seed: (w) {
          ArtifactSession.of(w).debugSetEnabled(true);
          _store(w).remember(
            'c1',
            const BesideState(
              artifact: (id: _artifact, version: null),
              profile: 'human:zed',
              front: BesideKind.profile,
            ),
          );
        },
      );
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await frames(t, 10);
      expect(_artifactOf(w, 'c1'), isNull);
      expect(w.location.profile, isNull);
      expect(
        _store(w).recall('c1'),
        const BesideState(profile: 'human:zed', front: BesideKind.profile),
      );
    },
  );

  testWidgets('a deleted agent is gone; a listed member opens', (t) async {
    final (w, _) = await _mount(
      t,
      check: null,
      routes: (api) {
        api.routes['GET /agents/gone'] = (_) => (404, {'error': 'Not found'});
      },
      seed: (w) {
        _store(w).remember(
          'c1',
          const BesideState(profile: 'agent:gone', agentTab: 'activity'),
        );
        _store(w).remember('c2', const BesideState(profile: 'human:bob'));
      },
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await frames(t, 10);
    expect(w.location.profile, isNull);
    expect(_store(w).recall('c1'), isNull);

    await _open(t, w, _c2);
    expect(w.location.profile?.kind, RaftProfileKind.human);
    expect(w.location.profile?.id, 'bob');
  });

  testWidgets('another server\'s memory is not restored', (t) async {
    final (w, _) = await _mount(
      t,
      seed: (w) => _store(w, server: 's2').remember(
        'c1',
        const BesideState(
          artifact: (id: _artifact, version: 4),
          profile: 'agent:a1',
        ),
      ),
    );
    expect(_artifactOf(w, 'c1'), isNull);
    expect(w.location.profile, isNull);
    w.openProfile(RaftProfileKind.human, 'bob');
    await frames(t);
    expect(_store(w).recall('c1')?.profile, 'human:bob');
    expect(_store(w, server: 's2').recall('c1')?.profile, 'agent:a1');
  });

  testWidgets(
    'the compact layout neither restores nor forgets (no column beside it)',
    (t) async {
      const remembered = BesideState(
        artifact: (id: _artifact, version: 2),
        profile: 'agent:a1',
        front: BesideKind.profile,
      );
      final (w, _) = await _mount(
        t,
        size: const Size(390, 844),
        seed: (w) => _store(w).remember('c1', remembered),
      );
      expect(_artifactOf(w, 'c1'), isNull);
      expect(w.location.profile, isNull);
      await _open(t, w, _c2);
      await _open(t, w, w.channels.first);
      expect(w.location.profile, isNull);
      expect(_store(w).recall('c1'), remembered);
    },
  );

  testWidgets('the medium layout (800 wide, panes over the chat) neither '
      'restores nor forgets', (t) async {
    const remembered = BesideState(
      artifact: (id: _artifact, version: 2),
      profile: 'agent:a1',
      front: BesideKind.profile,
    );
    final (w, _) = await _mount(
      t,
      size: const Size(800, 800),
      seed: (w) => _store(w).remember('c1', remembered),
    );
    expect(_artifactOf(w, 'c1'), isNull);
    expect(w.location.profile, isNull);
    await _open(t, w, _c2);
    await _open(t, w, w.channels.first);
    expect(_artifactOf(w, 'c1'), isNull);
    expect(w.location.profile, isNull);
    expect(_store(w).recall('c1'), remembered);
  });

  testWidgets(
    'an Artifact still open from earlier, closed while the profile is '
    'checked, stays closed and is forgotten',
    (t) async {
      final asked = <Completer<BesideVisibilityAnswers>>[];
      final (w, _) = await _mount(
        t,
        check: (w, state, cancel) {
          final answer = Completer<BesideVisibilityAnswers>();
          asked.add(answer);
          return answer.future;
        },
      );
      w.openProfile(RaftProfileKind.agent, 'a1');
      await frames(t);
      _openArtifact(w, 2);
      await frames(t);
      await _open(t, w, _c2);
      await _open(t, w, w.channels.first);
      // The place still holds the Artifact; only the profile is asked.
      expect(asked, hasLength(1));
      expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(_artifact, 2));

      ChannelArtifactPlace.of(w).close('c1');
      await frames(t);
      // The check was asked while the channel opened (outside the fake
      // clock): its answer arrives there too.
      await t.runAsync(() async {
        asked.single.complete({BesideKind.profile: BesideVisibility.visible});
        await Future<void>.delayed(Duration.zero);
      });
      await frames(t);
      expect(_artifactOf(w, 'c1'), isNull);
      expect(w.location.profile?.id, 'a1');
      expect(_store(w).recall('c1')?.artifact, isNull);
      expect(_store(w).recall('c1')?.profile, 'agent:a1');
    },
  );

  testWidgets(
    'a check with no answer gives up after 4 s and lets go of the session',
    (t) async {
      final (w, api) = await _mount(
        t,
        check: null,
        routes: (api) =>
            api.routes['POST /objects/summaries'] = (_) =>
                Completer<Object?>().future,
        seed: (w) {
          ArtifactSession.of(w).debugSetEnabled(true);
          _store(w).remember(
            'c1',
            const BesideState(artifact: (id: _artifact, version: null)),
          );
        },
      );
      expect(_summaryPosts(api), 1);
      // 1.5 s mounted: still waiting.
      await t.pump(const Duration(seconds: 2));
      expect(_artifactOf(w, 'c1'), isNull);
      await t.pump(const Duration(seconds: 1));
      await frames(t, 4);
      // No answer: left closed, still remembered.
      expect(_artifactOf(w, 'c1'), isNull);
      expect(
        _store(w).recall('c1'),
        const BesideState(
          artifact: (id: _artifact, version: null),
          front: BesideKind.artifact,
        ),
      );
      // Nothing listens for the summary any more: a cleared loader and a
      // session change ask nothing.
      final session = ArtifactSession.of(w);
      session.summaries.clear();
      session.debugSetEnabled(true);
      await frames(t, 4);
      expect(_summaryPosts(api), 1);
    },
  );

  for (final leave in ['another conversation', 'another server']) {
    testWidgets('leaving for $leave stops the check: nothing more is asked, '
        'no timer is left', (t) async {
      final (w, api) = await _mount(
        t,
        check: null,
        routes: (api) =>
            api.routes['POST /objects/summaries'] = (_) =>
                Completer<Object?>().future,
        seed: (w) {
          ArtifactSession.of(w).debugSetEnabled(true);
          _store(w).remember(
            'c1',
            const BesideState(artifact: (id: _artifact, version: 1)),
          );
        },
      );
      expect(_summaryPosts(api), 1);
      if (leave == 'another conversation') {
        await _open(t, w, _c2);
      } else {
        w.server = RaftRecord({
          'id': 's2',
          'slug': 'other',
          'name': 'Bravo',
          'role': 'owner',
        });
        w.notifyListeners();
        await frames(t, 4);
      }
      final session = ArtifactSession.of(w);
      session.summaries.clear();
      session.debugSetEnabled(true);
      await frames(t, 4);
      // The old conversation's Artifact is not asked again (of the new
      // server either).
      expect(_summaryPosts(api), 1);
      expect(_artifactOf(w, 'c1'), isNull);
      // The test ends well before 4 s: a timer still running fails it.
    });
  }

  testWidgets('looking for a kept summary asks nothing', (t) async {
    final (w, api) = await _mount(
      t,
      check: null,
      seed: (w) => ArtifactSession.of(w).debugSetEnabled(true),
    );
    final before = _summaryPosts(api);
    expect(
      peekBesideVisibility(
        w,
        const BesideState(artifact: (id: _artifact, version: null)),
      ),
      isNull,
    );
    await frames(t, 2);
    expect(_summaryPosts(api), before);
  });

  testWidgets(
    'a tab picked in the agent panel is in the address and remembered; '
    'the default tab clears it',
    (t) async {
      final (w, _) = await _mount(t);
      w.openProfile(RaftProfileKind.agent, 'a1');
      await frames(t);
      final entries = w.navigation.entries.length;
      final tabs = find.byType(RaftPanelTabBar<AgentDetailTab>);
      await t.tap(
        find.descendant(of: tabs, matching: find.text('Activity')).first,
      );
      await frames(t);
      expect(w.location.agentTab, 'activity');
      expect(w.navigation.entries.length, entries, reason: 'replaced');
      expect(_store(w).recall('c1')?.agentTab, 'activity');

      await _open(t, w, _c2);
      await _open(t, w, w.channels.first);
      expect(w.location.agentTab, 'activity');
      expect(
        t.widget<RaftPanelTabBar<AgentDetailTab>>(tabs).value,
        AgentDetailTab.activity,
      );

      await t.tap(
        find.descendant(of: tabs, matching: find.text('Profile')).first,
      );
      await frames(t);
      expect(w.location.agentTab, isNull);
      expect(
        _store(w).recall('c1'),
        const BesideState(profile: 'agent:a1', front: BesideKind.profile),
      );
    },
  );

  testWidgets(
    'a version picked in the viewer is remembered, without a remount or a '
    'second read',
    (t) async {
      FakeArtifactWebView.reset();
      WebViewPlatform.instance = FakeArtifactWebView();
      final (w, api) = await _mount(
        t,
        seed: (w) => ArtifactSession.of(w).debugSetEnabled(true),
        routes: (api) {
          api.routes['GET /artifacts/$artifactId'] = (_) => artifactViewerJson(
            card: artifactCardJson(version: 2, latest: 2),
            versions: [1, 2],
          );
          api.routes['GET /artifacts/$artifactId?version=1'] = (_) =>
              artifactViewerJson(
                card: artifactCardJson(version: 1, latest: 2, pinned: true),
                versions: [1, 2],
              );
        },
      );
      ChannelArtifactPlace.of(
        w,
      ).show('c1', const ArtifactLinkTarget(artifactId, 1), returnFocus: () {});
      await frames(t);
      expect(_store(w).recall('c1')?.artifact, (id: artifactId, version: 1));
      final viewer = t.state(find.byType(ArtifactWorkspaceViewer));
      int latestReads() => api.calls
          .where((c) => c.method == 'GET' && c.path == '/artifacts/$artifactId')
          .length;
      expect(latestReads(), 0);

      await t.tap(find.byKey(const ValueKey('artifact-viewer-back-to-latest')));
      await frames(t);
      expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(artifactId));
      expect(_store(w).recall('c1')?.artifact, (id: artifactId, version: null));
      expect(t.state(find.byType(ArtifactWorkspaceViewer)), same(viewer));
      expect(latestReads(), 1);
    },
  );

  testWidgets(
    'a version pick that fails keeps the shown version pinned, so a link to '
    'the picked version still loads it',
    (t) async {
      FakeArtifactWebView.reset();
      WebViewPlatform.instance = FakeArtifactWebView();
      var latestFails = true;
      final (w, api) = await _mount(
        t,
        seed: (w) => ArtifactSession.of(w).debugSetEnabled(true),
        routes: (api) {
          api.routes['GET /artifacts/$artifactId'] = (_) => latestFails
              ? (500, {'error': 'boom'})
              : artifactViewerJson(
                  card: artifactCardJson(version: 2, latest: 2),
                  versions: [1, 2],
                );
          api.routes['GET /artifacts/$artifactId?version=1'] = (_) =>
              artifactViewerJson(
                card: artifactCardJson(version: 1, latest: 2, pinned: true),
                versions: [1, 2],
              );
        },
      );
      ChannelArtifactPlace.of(
        w,
      ).show('c1', const ArtifactLinkTarget(artifactId, 1), returnFocus: () {});
      await frames(t);
      int latestReads() => api.calls
          .where((c) => c.method == 'GET' && c.path == '/artifacts/$artifactId')
          .length;

      await t.tap(find.byKey(const ValueKey('artifact-viewer-back-to-latest')));
      await frames(t);
      expect(latestReads(), 1);
      expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(artifactId, 1));

      latestFails = false;
      ChannelArtifactPlace.of(w)
          .show('c1', const ArtifactLinkTarget(artifactId), returnFocus: () {});
      await frames(t);
      expect(latestReads(), 2);
    },
  );

  testWidgets('Back and Forward neither restore nor forget; a new visit '
      'restores', (t) async {
    final (w, _) = await _mount(t);
    await _open(t, w, _c2);
    const remembered = BesideState(
      profile: 'agent:a1',
      front: BesideKind.profile,
    );
    _store(w).remember('c1', remembered);

    Future<void> traverse(bool Function() move) async {
      final previous = w.location;
      move();
      await t.runAsync(() => followHistoryEntry(w, previous));
      await frames(t, 25);
    }

    await traverse(() {
      w.navigation.back();
      return true;
    });
    expect(w.location.entityId, 'c1');
    expect(w.location.profile, isNull);
    expect(_store(w).recall('c1'), remembered);
    await traverse(w.navigation.forward);
    expect(w.location.entityId, 'c2');
    expect(_store(w).recall('c1'), remembered);

    await _open(t, w, w.channels.first);
    expect(w.location.profile?.id, 'a1');
  });

  for (final (listed, machines, opens, kept) in [
    (
      'listed',
      {
        'machines': [
          {'id': 'm1', 'name': 'box', 'status': 'online'},
        ],
      },
      true,
      true,
    ),
    ('not listed', {'machines': <Object>[]}, false, false),
    ('not loaded', (500, {'error': 'boom'}), false, true),
  ]) {
    testWidgets('a Computer profile, $listed', (t) async {
      final (w, _) = await _mount(
        t,
        check: null,
        routes: (api) =>
            api.routes['GET /servers/s1/machines'] = (_) => machines,
        seed: (w) =>
            _store(w).remember('c1', const BesideState(profile: 'computer:m1')),
      );
      await frames(t, 4);
      expect(
        w.location.profile?.kind,
        opens ? RaftProfileKind.computer : isNull,
      );
      expect(_store(w).recall('c1')?.profile, kept ? 'computer:m1' : isNull);
    });
  }

  testWidgets('a thread the address names stays on top of what comes back', (
    t,
  ) async {
    // Wide enough that the thread docks in the side row beside the Artifact
    // (narrower, it folds into the conversation and never competes).
    final (w, _) = await _mount(t, size: const Size(1920, 1000));
    await t.runAsync(
      () => w.messageDomain.threads.openThread(
        RaftMessage(closeRows().firstWhere((r) => r['id'] == 'mt')),
      ),
    );
    await frames(t, 25);
    final withThread = w.location;
    expect(withThread.thread, isNotNull);
    await _open(t, w, _c2);
    _store(w).remember(
      'c1',
      const BesideState(
        artifact: (id: _artifact, version: null),
        front: BesideKind.artifact,
      ),
    );

    final previous = w.location;
    w.navigation.navigate(withThread);
    await t.runAsync(() => followHistoryEntry(w, previous));
    await frames(t, 25);
    expect(w.location.query('thread'), withThread.query('thread'));
    expect(_artifactOf(w, 'c1'), const ArtifactLinkTarget(_artifact));
    final opened = t
        .state<ChannelSideAreaState>(find.byType(ChannelSideArea).first)
        .openStack!
        .openedAt;
    expect(
      opened[ChannelSideSection.thread],
      greaterThan(opened[ChannelSideSection.artifact]!),
    );
  });
}

int _summaryPosts(MessageAdapter api) => api.calls
    .where((c) => c.method == 'POST' && c.path == '/objects/summaries')
    .length;
