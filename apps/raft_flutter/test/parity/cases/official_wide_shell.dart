// Official Web v1.45 wide-layout cases (mobile #proj-mobile:#195):
//   screens.wide.channel
//   screens.wide.channel-thread
//   screens.wide.settings
//   screens.wide.activity-task
//   screens.wide.tasks-task
//
// React (packages/web/visual-testing/WideShellCases.tsx) mounts the real
// MainLayout at a route of WIDE_SHELL_ROUTES in a 1280x800 touch window, primed
// by primeHomeChannelListStores with no pins, and the playwright stubs
// (packages/visual-testing/tests/react-provider.spec.ts wideShellResponse,
// packages/web/visual-testing/wideShell.ts) serve fixtureData.json
// homeChannelList + wideShell, tasksFixture.json and activityResultsFixture.json.
//
// Flutter mounts the real WorkspaceView on the same shell
// (homeChannelListWorkspace in screens.dart) at the same location, with a
// fixture client answering the same routes from the same fixture files. The
// whole viewport is the capture (`[data-visual-case]` fills the window).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' show addTearDown, find;
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/workspace_history_controls.dart'
    show restoreAcceptedConversation;
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import '../parity_harness.dart';
import 'screens.dart' show homeChannelListWorkspace;
import 'screens/screen_fixture.dart';
import '../../support/app_services_fixture.dart';

/// WideShellCases.tsx WIDE_SHELL_ROUTES for one case id.
String _location(ParityContext ctx) {
  final fx = ctx.fixtureData;
  final slug = fx['server']['slug'] as String;
  final wide = fx['wideShell'] as Map;
  final taskId = wide['taskId'] as String;
  final openTask = {
    'open': 'task:$taskId',
    'task': '${fx['channels']['design']['id']}:task:$taskId',
  };
  final channel = '/s/$slug/channel/${wide['channelId']}';
  final (path, query) = switch (ctx.id) {
    'screens.wide.activity-task' => ('/s/$slug/activity', openTask),
    'screens.wide.channel' => (channel, const <String, String>{}),
    'screens.wide.channel-thread' => (
      channel,
      {'thread': '${wide['channelId']}:${wide['threadRootId']}'},
    ),
    'screens.wide.settings' => (
      '/s/$slug/settings/appearance',
      const <String, String>{},
    ),
    'screens.wide.tasks-task' => ('/s/$slug/tasks', openTask),
    _ => throw ArgumentError.value(ctx.id, 'case', 'Not a wide shell case'),
  };
  return Uri(
    path: path,
    queryParameters: query.isEmpty ? null : query,
  ).toString();
}

/// The wide cases' responses: wideShell.ts plus the react-provider.spec.ts
/// stubs the shell reads on these routes. Null falls through to the
/// homeChannelList shell.
ScreenRoute _routes(ParityContext ctx) {
  final fx = ctx.fixtureData;
  final home = fx['homeChannelList'] as Map;
  final wide = fx['wideShell'] as Map;
  final serverId = fx['server']['id'] as String;
  final createdAt = fx['times']['entityCreatedAtIso'] as String;
  final owner = fx['humans']['owner'] as Map;
  final cindy = fx['agents']['cindy'] as Map;
  final design = fx['channels']['design'] as Map;
  final tasks = ((ctx.fixtures['tasksFixture'] as Map)['tasks'] as List)
      .cast<Map>();
  final summary = tasks.firstWhere((task) => task['id'] == wide['taskId']);
  // wideShellTask: the summary row and its conversation.
  final task = {
    ...summary,
    'conversationChannelId': wide['taskConversationId'],
    'sourceMessageId': null,
    'isLegacy': false,
  };
  Map<String, dynamic> messageRow(Map message, String channelId) => {
    'id': message['id'],
    'seq': message['seq'],
    'channelId': channelId,
    'senderType': message['authorKind'],
    'senderId': message['authorId'],
    'senderName': message['authorName'],
    'senderDisplayName': message['authorName'],
    'messageType': 'chat',
    'content': message['body'],
    'threadId': null,
    'createdAt': message['createdAtIso'],
    'attachments': const <Object>[],
    'reactions': const <Object>[],
  };
  final conversations = {
    wide['channelId']: wide['messages'],
    wide['threadChannelId']: wide['threadMessages'],
    wide['taskConversationId']: wide['taskMessages'],
  };
  final threadMessages = (wide['threadMessages'] as List).cast<Map>();
  // wideShellUnread: the open channel is read, as opening it makes it.
  final unread = {
    for (final row in [
      ...(home['channels'] as List).cast<Map>(),
      ...(home['directMessages'] as List).cast<Map>(),
    ])
      if ((row['unread'] as int) > 0 && row['id'] != wide['channelId'])
        row['id']: row['unread'],
  };
  // primeHomeChannelListStores: each agent DM's agent is visualAgents[0]
  // (Cindy) with the DM's id, name and runtime, so every agent carries
  // Cindy's model.
  final agents = [
    for (final dm in (home['directMessages'] as List).cast<Map>())
      if (dm['peerType'] == 'agent')
        {
          'id': dm['peerId'],
          'serverId': serverId,
          'name': dm['name'],
          'displayName': dm['name'],
          'avatarUrl': null,
          'description': null,
          'status': 'active',
          'serverRole': 'member',
          'model': cindy['model'],
          'runtime': dm['runtime'],
          'reasoningEffort': 'medium',
          'executionMode': 'byoc',
          'sessionId': 'session-${dm['peerId']}',
          'creatorType': 'user',
          'creatorId': owner['id'],
          'createdAgents': const <Object>[],
          'deletedAt': null,
          'createdAt': createdAt,
          'activity': dm['activity'],
          'activityDetail': dm['activityDetail'],
        },
  ];
  // react-provider.spec.ts /servers/visual-server/members.
  final members = [
    for (final key in const ['owner', 'designer', 'jiacheng'])
      {
        'userId': fx['humans'][key]['id'],
        'serverId': serverId,
        'email': fx['humans'][key]['email'],
        'name': fx['humans'][key]['name'],
        'displayName': fx['humans'][key]['displayName'],
        'description': fx['humans'][key]['description'],
        'avatarUrl': null,
        'role': fx['humans'][key]['role'],
        'joinedAt': fx['times']['memberJoinedAtIso'],
        'membershipStatus': 'active',
      },
  ];
  final counts = <String, int>{};
  for (final row in tasks) {
    counts.update(row['status'] as String, (n) => n + 1, ifAbsent: () => 1);
  }
  final assigned = tasks.where((t) => t['claimedById'] == owner['id']).length;
  final created = tasks.where((t) => t['createdById'] == owner['id']).length;
  final channelRows = {
    for (final row in (home['channels'] as List).cast<Map>())
      row['id']: {
        'id': row['id'],
        'serverId': serverId,
        'name': row['name'],
        'description': row['id'] == wide['channelId']
            ? wide['channelDescription']
            : null,
        'type': row['type'],
        'createdAt': createdAt,
        'joined': true,
        'activityMuted': row['muted'],
        'activityMuteSupported': true,
      },
  };
  final channelPath = RegExp(r'^/channels/([^/]+)$');
  final messagesPath = RegExp(r'^/messages/channel/([^/]+)$');
  final contextPath = RegExp(r'^/messages/context/([^/]+)$');
  return (method, path, query) {
    if (method != 'GET') return null;
    if (path == '/channels') return channelRows.values.toList();
    if (path == '/channels/unread') return unread;
    if (path == '/agents') return agents;
    if (path == '/servers/$serverId/members') return members;
    if (path == '/servers/unread-summary') return const <Object>[];
    if (path == '/channels/inbox') {
      return ctx.fixtures['activityResultsFixture'];
    }
    if (path ==
        '/channels/${wide['channelId']}/threads/${wide['threadRootId']}') {
      return {
        'threadChannelId': wide['threadChannelId'],
        'replyCount': threadMessages.length,
        'lastReplyAt': threadMessages.last['createdAtIso'],
        'participantIds': {
          for (final message in threadMessages) message['authorId'],
        }.toList(),
        'unreadCount': 0,
        'firstUnreadMessageId': null,
      };
    }
    // GET /messages/context/:id (before 0, after 0): the message itself. The
    // thread panel reads its parent here; the server holds the same rows
    // GET /messages/channel/:id serves.
    if (contextPath.firstMatch(path)?[1] case final id?) {
      for (final MapEntry(key: channelId, value: rows)
          in conversations.entries) {
        for (final message in (rows as List).cast<Map>()) {
          if (message['id'] == id) {
            return {
              'messages': [messageRow(message, channelId as String)],
            };
          }
        }
      }
      return null;
    }
    if (messagesPath.firstMatch(path)?[1] case final id?) {
      return {
        'messages': [
          for (final message in (conversations[id] as List? ?? const []))
            messageRow(message as Map, id),
        ],
        'historyLimited': false,
        'threadSummaries': const <String, Object>{},
      };
    }
    if (path == '/tasks/server') return {'tasks': tasks};
    if (path == '/tasks/server/counts') {
      final relations = {
        'assigned_to_me': assigned,
        'created_by_me': created,
        'from_my_message': 0,
      };
      return {
        'counts': counts,
        'relations': relations,
        'mine': {
          'assigned': assigned,
          'created': created,
          'from_my_message': 0,
        },
      };
    }
    if (path ==
        '/tasks/channel/${task['channelId']}/number/${wide['taskNumber']}') {
      return {'task': task};
    }
    if (path == '/tasks/${task['id']}/history') {
      return {'events': const <Object>[]};
    }
    if (RegExp(r'^/tasks/channel/[^/]+$').hasMatch(path)) {
      return {
        'tasks': path.endsWith('/${task['channelId']}') ? [task] : const [],
      };
    }
    if (channelPath.firstMatch(path)?[1] case final id?) {
      if (id == design['id']) {
        return {
          ...design,
          'serverId': serverId,
          'createdAt': createdAt,
          'joined': true,
        };
      }
      return channelRows[id];
    }
    return null;
  };
}

WorkspaceController _workspace(ParityContext ctx) {
  // The React provider pins its clock to the fixture instant.
  final now = DateTime.fromMillisecondsSinceEpoch(
    (ctx.fixtureData['locale']['nowEpochMillis'] as num).toInt(),
  );
  sourceTimeNow = () => now;
  addTearDown(() => sourceTimeNow = DateTime.now);
  final wide = ctx.fixtureData['wideShell'] as Map;
  final w = homeChannelListWorkspace(
    ctx,
    // WideShellCases.tsx primeWideShell: pinned as the stubbed
    // sidebar-order serves it, none.
    pinnedChannelIds: const [],
    readChannelIds: {wide['channelId'] as String},
    routes: _routes(ctx),
    mobileNavigation: false,
    liveActivity: true,
  );
  // wideShellChannels: the open channel carries its description.
  w.channels = [
    for (final c in w.channels)
      c.id == wide['channelId']
          ? RaftChannel({...c.json, 'description': wide['channelDescription']})
          : c,
  ];
  // Binds the navigation to the server before moving it to the case route.
  w.bindNavigation();
  w.navigation.navigate(
    RaftLocation.parse(_location(ctx)),
    kind: RaftNavigationKind.replace,
  );
  return w;
}

final ParityCase _wideShell = ParityCase(
  widgets: const [
    'raft_flutter:WorkspaceView',
    'raft_ui:RaftMessageTimeline',
    'raft_ui:RaftComposer',
  ],
  notes:
      'Real WorkspaceView at the WideShellCases.tsx route in a 1280x800 touch '
      'window, on the homeChannelList shell with no pins; conversations, '
      'task and Activity rows from fixtureData.json wideShell, '
      'tasksFixture.json and activityResultsFixture.json.',
  settle: const Duration(milliseconds: 1200),
  interact: (t, ctx) async {
    final w = t.widget<WorkspaceView>(find.byType(WorkspaceView)).controller;
    // primeHomeChannelListStores seeds agentActivities from the DM rows; the
    // Flutter equivalent is the realtime `agent:activity` frame.
    final client = w.client as ScreenFixtureClient;
    for (final dm
        in (ctx.fixtureData['homeChannelList']['directMessages'] as List)
            .cast<Map>()) {
      if (dm['activity'] == 'working') {
        client.emit(
          RaftEvent('agent:activity', {
            'agentId': dm['peerId'],
            'activity': dm['activity'],
            'detail': dm['activityDetail'],
            'detailKind': 'other',
          }),
        );
      }
    }
    // The case location arrived without a click, like a link or restored
    // history: the app hydrates its conversation, and the `?thread=` beside
    // it, through restoreAcceptedConversation.
    restoreAcceptedConversation(w, w.location, routeChanged: true);
    await t.pump(const Duration(milliseconds: 300));
  },
  build: (ctx) => ScreenWorkspaceHost(
    create: () => _workspace(ctx),
    builder: (context, w) => withAppServices(
      WorkspaceView(
        controller: w,
        appearance: RaftAppearance(
          mode: ctx.dark ? ThemeMode.dark : ThemeMode.light,
        ),
        onAppearance: (_) async {},
        onLogout: () async {},
      ),
    ),
  ),
);

final Map<String, ParityCase> officialWideShellCases = {
  for (final id in const [
    'screens.wide.activity-task',
    'screens.wide.channel',
    'screens.wide.channel-thread',
    'screens.wide.settings',
    'screens.wide.tasks-task',
  ])
    id: _wideShell,
};
