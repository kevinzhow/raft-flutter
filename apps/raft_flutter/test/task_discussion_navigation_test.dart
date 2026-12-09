import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_flutter/platform/desktop_title_bar.dart';
import 'package:raft_ui/raft_ui.dart';

import 'activity_object_row_test.dart' show objectRow;
import 'activity_open_clears_new_test.dart' show activityRow;
import 'app_global_server_selector_test.dart' show RootFixture;
import 'message_context_transition_test.dart' show row;
import 'support/artifact_fake_client.dart'
    show artifactCardJson, artifactId, artifactShort, artifactViewerJson;
import 'task_content_slot_test.dart' show v2Task;

const _destination = 'abcd1234';
const _exactId = 'fedc1234';
const _exactText = 'Exact destination message body';
const _link =
    'https://app.slock.ai/s/alpha/channel/$_destination?msg=$_exactId';
const _discussion = 'task-conv';
const _thread = 'activity-target-thread';
const _threadParent = 'a54321dd';
const _threadReply = 'a54321ee';
const _threadText = 'Exact reply in the channel thread';
const _threadLink =
    'https://app.slock.ai/s/alpha/channel/ca?thread=ca:$_threadParent&msg=$_threadReply';
const _human = {'userId': 'bob', 'name': 'bob', 'displayName': 'Bob'};
const _agent = {
  'id': 'a1',
  'name': 'cindy',
  'displayName': 'Cindy',
  'status': 'active',
  'runtime': 'claude',
  'model': 'sonnet',
};
const _senders = [
  (
    messageId: 'human-reply',
    kind: 'human',
    senderType: 'user',
    id: 'bob',
    name: 'Bob',
  ),
  (
    messageId: 'agent-reply',
    kind: 'agent',
    senderType: 'agent',
    id: 'a1',
    name: 'Cindy',
  ),
];

RootFixture _fixture({
  String? replyContent,
  String? firstReplyId,
  Map<String, dynamic>? replyForward,
  bool lounge = false,
  bool readOnly = false,
}) {
  final f = RootFixture();
  final channelName = lounge ? '_lounge-old-handle-0001' : 'general-a';
  final task = {
    ...v2Task,
    'channelId': 'ca',
    if (lounge) 'channelName': channelName,
    'conversationReplyCount': _senders.length,
    if (readOnly) 'readOnlyReason': 'historical_joint_task',
  };
  final replies = [
    for (final (index, reply) in _senders.indexed)
      {
        ...row(
          index == 0 ? firstReplyId ?? reply.messageId : reply.messageId,
          _discussion,
          14 + index,
        ),
        'seq': 14 + index,
        'content': index == 0 && replyContent != null
            ? replyContent
            : '${reply.name} task discussion reply',
        if (index == 0 && replyForward != null) 'actionMetadata': replyForward,
        'senderId': reply.id,
        'senderType': reply.senderType,
        'senderName': reply.name,
        'createdAt': '2026-11-18T12:00:${14 + index}Z',
        'conversationContext': {
          'channelType': 'task',
          'taskId': 'task-1',
          'parentChannelId': 'ca',
        },
      },
  ];
  f.overrides.addAll({
    'GET /channels/inbox': (_) => {
      'items': [
        {
          'kind': 'task',
          'threadChannelId': _discussion,
          'parentChannelId': 'ca',
          'parentChannelName': channelName,
          'parentChannelType': 'channel',
          'parentMessageId': null,
          'taskId': 'task-1',
          'taskTitle': task['title'],
          'taskNumber': 8,
          'taskStatus': 'todo',
          'latestActivityPreview': 'Task row preview',
          'latestActivityMessageId': replies.last['id'],
          'latestActivitySeq': '${replies.last['seq']}',
          'lastActivityAt': replies.last['createdAt'],
          'replyCount': replies.length,
          'unreadCount': 0,
          'isFollowing': true,
        },
      ],
      'totalCount': 1,
      'totalUnreadCount': 0,
      'hasMore': false,
    },
    'GET /tasks/task-1': (_) => {'task': task},
    'GET /tasks/channel/ca': (_) => {
      'tasks': [task],
    },
    'GET /tasks/channel/ca/number/8': (_) => {'task': task},
    'GET /tasks/task-1/history': (_) => {'events': []},
    'GET /channels': (_) => [
      {..._channel('ca', channelName), if (lounge) 'loungeAgentId': 'a1'},
      _channel(_destination, 'destination'),
    ],
    'GET /messages/channel/$_destination': (_) => {
      'messages': [
        {...row('latest', _destination, 3), 'content': 'Destination tail'},
      ],
      'hasMore': false,
    },
    'GET /messages/context/$_exactId': (_) => {
      'channelId': _destination,
      'targetMessageId': _exactId,
      'messages': [
        {...row(_exactId, _destination, 1), 'content': _exactText},
      ],
      'hasMore': false,
      'hasNewer': true,
    },
    'GET /channels/ca/threads/$_threadParent': (_) => {
      'threadChannelId': _thread,
    },
    'GET /messages/context/$_threadParent': (_) => {
      'messages': [row(_threadParent, 'ca', 2)],
    },
    'GET /messages/context/$_threadReply': (_) => {
      'channelId': _thread,
      'targetMessageId': _threadReply,
      'messages': [
        {...row(_threadReply, _thread, 3), 'content': _threadText},
      ],
    },
    'POST /channels/$_thread/read': (_) => {},
    'POST /channels/$_destination/read': (_) => {},
    'GET /channels/$_destination/members': (_) => {
      'humans': [],
      'agents': [],
      'externalMembers': [],
    },
    'GET /channels/ca': (_) => {
      'id': 'ca',
      'name': channelName,
      'type': 'channel',
      'serverId': 'a',
      'joined': true,
      'latestSeq': '1',
      if (lounge) 'loungeAgentId': 'a1',
    },
    'GET /channels/$_discussion': (_) => {
      'id': _discussion,
      'type': 'task',
      'serverId': 'a',
      'taskId': 'task-1',
      'parentChannelId': 'ca',
    },
    'GET /messages/channel/$_discussion': (_) => {
      'messages': replies,
      'hasMore': false,
      'hasNewer': false,
    },
    'GET /messages/sync': (_) => [],
    'POST /channels/$_discussion/read': (_) => {},
    'POST /channels/$_discussion/read-all': (_) => {},
    'POST /feature-flags/evaluate': (_) => {'evaluations': []},
    'GET /announcements/active': (_) => {'announcements': []},
    'GET /agents': (_) => [_agent],
    'GET /agents/a1': (_) => _agent,
    'GET /agents/a1/skills': (_) => {'global': [], 'workspace': []},
    'GET /servers/a/machines': (_) => {'machines': []},
    'GET /servers/a/members': (_) => [_human],
    'GET /servers/a/members/bob/profile': (_) => _human,
  });
  return f;
}

Map<String, dynamic> _channel(String id, String name) => {
  'id': id,
  'name': name,
  'type': 'channel',
  'serverId': 'a',
  'joined': true,
  'latestSeq': '3',
};

final _task = find.byType(SourceTaskSurface);
final _timeline = _in(_task, find.byType(RaftChatView));
final _panel = find.byKey(const Key('profile-panel'));
Finder _in(Finder parent, Finder child) =>
    find.descendant(of: parent, matching: child);
Finder _text(String text) => find.text(text, findRichText: true);

Future<void> _openActivityTask(
  WidgetTester t,
  RootFixture f, {
  Size viewport = const Size(1440, 900),
}) async {
  await f.mount(
    t,
    'light',
    viewport.width,
    uri: Uri.parse('/s/alpha/activity'),
  );
  if (t.view.physicalSize != viewport) {
    t.view.physicalSize = viewport;
    await f.flush(t);
  }
  await _tap(t, f, find.byKey(const Key('activity-thread-$_discussion')));
}

Future<void> _tap(WidgetTester t, RootFixture f, Finder target) async {
  expect(target.hitTestable(), findsOneWidget);
  await t.tap(
    target.hitTestable(),
    kind: defaultTargetPlatform == TargetPlatform.linux
        ? PointerDeviceKind.mouse
        : PointerDeviceKind.touch,
  );
  await f.flush(t);
}

Future<void> _openReplyMenu(WidgetTester t, RootFixture f, String body) async {
  final reply = _in(_timeline, _text(body));
  expect(reply.hitTestable(), findsOneWidget);
  if (defaultTargetPlatform == TargetPlatform.linux) {
    await t.tapAt(
      t.getCenter(reply),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
  } else {
    final tile = find.ancestor(
      of: reply,
      matching: find.byType(RaftMessageTile),
    );
    final top = t.getTopRight(tile);
    await t.longPressAt(
      top + const Offset(-16, 10),
      kind: PointerDeviceKind.touch,
    );
  }
  await f.flush(t);
  expect(find.byType(RaftMessageContextMenu), findsOneWidget);
}

void main() {
  setUpAll(() {
    // The native title-bar notifier lives for the process, outside each mount.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      final _ = DesktopTitleBarController.platform.state;
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Activity Tasks opens the scoped task and clears back to All', (
    t,
  ) async {
    const preference = 'raft.activity.filter.a';
    const targetKey = ValueKey('activity-thread-$_discussion');
    final f = _fixture();
    final activity = f.overrides['GET /channels/inbox']!;
    final queries = <Map<String, dynamic>>[];
    f.overrides['GET /channels/inbox'] = (request) async {
      final query = request.queryParameters;
      queries.add(Map<String, dynamic>.of(query));
      final tasks = query['scope'] == 'tasks';
      final base = Map<String, dynamic>.from(await activity(request) as Map);
      return {
        ...base,
        if (!tasks) ...{
          'items': [
            ...base['items'] as List,
            {...activityRow('channel', unread: 0), 'channelId': 'ca'},
            objectRow(unread: 1),
          ],
          'totalCount': 2,
        },
        'objectCount': tasks ? 0 : 1,
        'objectUnreadCount': 1,
      };
    };
    final taskRow = find.byKey(targetKey);
    final ordinaryRow = find.byKey(const ValueKey('activity-channel-ca'));
    final chip = find.byKey(const ValueKey('inbox-filter-chip'));
    final markAll = find.byKey(const ValueKey('inbox-mark-all-read'));
    try {
      await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
      expect(ordinaryRow, findsOneWidget);
      expect(markAll, findsOneWidget);

      await _tap(t, f, find.byKey(const ValueKey('inbox-filter-button')));
      await _tap(t, f, _text('Tasks'));
      expect(queries.where((query) => query['scope'] == 'tasks'), [
        {
          'filter': 'all',
          'scope': 'tasks',
          'sort': 'desc',
          'limit': 50,
          'offset': 0,
        },
      ]);
      expect(DevicePreferences.current?.getString(preference), 'tasks');
      expect(_in(chip, _text('Tasks')), findsOneWidget);
      expect(ordinaryRow, findsNothing);
      expect(_text('1 in progress · 0 unread'), findsOneWidget);
      expect(markAll, findsNothing);
      expect(_in(taskRow, _text(v2Task['title'] as String)), findsOneWidget);

      await _tap(t, f, taskRow);
      expect(
        _in(_timeline, _text('Bob task discussion reply')),
        findsOneWidget,
      );
      await _tap(t, f, find.byKey(const ValueKey('task-modal-close')));
      expect(_task, findsNothing);
      expect(_in(chip, _text('Tasks')), findsOneWidget);

      final beforeClear = queries.length;
      await _tap(t, f, find.byKey(const ValueKey('inbox-filter-clear')));
      expect(chip, findsNothing);
      expect(ordinaryRow, findsOneWidget);
      expect(markAll, findsOneWidget);
      expect(DevicePreferences.current?.getString(preference), isNull);
      expect(
        queries.skip(beforeClear),
        contains(
          allOf(containsPair('filter', 'all'), isNot(contains('scope'))),
        ),
      );
    } finally {
      await f.close(t);
    }
  });

  for (final (viewport, viaCard, platform) in [
    (const Size(856, 944), true, TargetPlatform.android),
    (const Size(944, 856), false, TargetPlatform.android),
    (const Size(390, 844), false, TargetPlatform.linux),
  ]) {
    testWidgets(
      'Activity task opens Artifact ${viaCard ? 'card' : 'link'} and returns '
      'at ${viewport.width}×${viewport.height}',
      (t) async {
        const reportLink = 'Open the report';
        const reportTitle = 'Launch plan';
        final f = _fixture(
          replyContent:
              '[$reportLink](https://app.raft.build/artifacts/$artifactShort)',
        );
        final summary = artifactCardJson(kind: 'text', title: reportTitle);
        f.overrides.addAll({
          'POST /feature-flags/evaluate': (_) => {
            'evaluations': [
              {'key': 'workspace_artifacts_v0', 'enabled': true},
            ],
          },
          'POST /objects/summaries': (_) => {
            'kind': 'artifact',
            'summaries': [
              {
                'ref': {'id': artifactId},
                'ok': true,
                'summary': summary,
              },
            ],
          },
          'GET /artifacts/$artifactId': (_) => artifactViewerJson(
            card: summary,
            frame: false,
            files: [
              {'path': 'plan.txt', 'kind': 'text', 'entry': true},
            ],
          ),
          'GET /artifacts/$artifactId/files/plan.txt?version=1': (_) =>
              'A concrete launch plan',
        });
        try {
          await _openActivityTask(t, f, viewport: viewport);
          final opener = _in(
            _timeline,
            viaCard
                ? find.byKey(const ValueKey('artifact-card-title'))
                : _text(reportLink),
          );
          final viewer = find.byType(ArtifactWorkspaceViewer);
          final taskLocation = f.router(t).currentConfiguration;
          expect(viewer, findsNothing);
          await _tap(t, f, opener);
          expect(_in(viewer, _text(reportTitle)).hitTestable(), findsOneWidget);
          if (viewport.width >= 768) {
            expect(
              f.router(t).currentConfiguration.queryParameters['artifact'],
              artifactShort,
              reason: 'the shell rendering the viewer owns its address',
            );
          }
          await _tap(
            t,
            f,
            _in(viewer, find.byKey(const ValueKey('artifact-viewer-close'))),
          );
          expect(viewer, findsNothing);
          expect(f.router(t).currentConfiguration, taskLocation);
          expect(opener.hitTestable(), findsOneWidget);
        } finally {
          await f.close(t);
        }
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  for (final (viewport, platform) in [
    (const Size(856, 944), TargetPlatform.android),
    (const Size(944, 856), TargetPlatform.android),
    (const Size(390, 844), TargetPlatform.linux),
  ]) {
    testWidgets(
      'a task reply quotes into the mounted task composer at $viewport',
      (t) async {
        const source = 'Bob task discussion reply';
        const id = 'a6020406-0000-4000-8000-000000000001';
        final f = _fixture(firstReplyId: id);
        final sent = <(String, String)>[];
        f.overrides['POST /v2/messages'] = (request) {
          final body = request.data as Map;
          sent.add((body['channelId'] as String, body['content'] as String));
          return {
            'message': {
              ...row('posted-task-reply', _discussion, 16),
              'content': body['content'],
            },
          };
        };
        try {
          await _openActivityTask(t, f, viewport: viewport);
          final workspace = t.widget<RaftChatView>(_timeline).controller;
          expect(workspace.threadIdentity?.taskId, 'task-1');
          expect(workspace.threadChannelId, _discussion);
          expect(workspace.draftScope(thread: true), 'thread:task:task-1');
          await _openReplyMenu(t, f, source);
          await _tap(t, f, find.byKey(const ValueKey('message-menu-quote')));

          final composer = _in(_timeline, find.byType(RaftComposer));
          final chip = t.widget<RaftComposerQuoteChip>(
            _in(composer, find.byType(RaftComposerQuoteChip)),
          );
          expect((chip.author, chip.excerpt), ('Bob', source));
          const quoted = '> $source\n> msg=a6020406';
          expect(workspace.drafts['thread:task:task-1'], quoted);
          expect(workspace.drafts['ca'], isNull);
          expect(workspace.drafts[_discussion], isNull);

          await t.enterText(
            _in(composer, find.byType(EditableText)).last,
            'Follow-up',
          );
          await f.flush(t);
          await _tap(
            t,
            f,
            _in(composer, find.byKey(const Key('composer-submit'))),
          );
          expect(sent, [(_discussion, '$quoted\n\nFollow-up')]);
          expect(workspace.drafts['thread:task:task-1'] ?? '', isEmpty);
          expect(workspace.drafts['ca'], isNull);
        } finally {
          final menu = find.byType(RaftMessageContextMenu);
          if (menu.evaluate().isNotEmpty) Navigator.of(t.element(menu)).pop();
          await f.close(t);
        }
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  testWidgets('R2 Follow then a live reply enables task quotes before typing', (
    t,
  ) async {
    const taskId = 'task-1';
    const discussion = 'task-conv-live';
    const replyId = 'a6020406-0000-4000-8000-000000000001';
    const source = 'Live reply after Follow';
    const quoted = '> $source\n> msg=a6020406';
    final f = _fixture();
    final task = {...v2Task, 'channelId': 'ca', 'conversationChannelId': null};
    var ensures = 0;
    final followed = <String>[];
    final sent = <(String, String)>[];
    f.overrides.addAll({
      'GET /tasks/$taskId': (_) => {'task': task},
      'GET /tasks/channel/ca': (_) => {
        'tasks': [task],
      },
      'GET /tasks/channel/ca/number/8': (_) => {'task': task},
      'POST /tasks/$taskId/conversation': (_) {
        ensures++;
        return {'conversationChannelId': discussion};
      },
      'POST /channels/threads/follow': (request) {
        followed.add((request.data as Map)['threadChannelId'] as String);
        return {};
      },
      'GET /messages/channel/$discussion': (_) => {'messages': []},
      'POST /channels/$discussion/read': (_) => {},
      'POST /channels/$discussion/read-all': (_) => {},
      'POST /v2/messages': (request) {
        final body = request.data as Map;
        sent.add((body['channelId'] as String, body['content'] as String));
        return {
          'message': {
            ...row('posted-task-reply', discussion, 2),
            'content': body['content'],
          },
        };
      },
    });
    try {
      await f.mount(
        t,
        'light',
        1440,
        uri: Uri.parse('/s/alpha/channel/ca?task=ca:task:$taskId'),
      );
      final workspace = t.widget<RaftChatView>(_timeline).controller;
      final composer = _in(_timeline, find.byType(RaftComposer));
      final before = workspace.draftRevision(thread: true);
      expect(workspace.threadChannelId, isNull);
      expect(t.widget<RaftComposer>(composer).structuredQuotes, isFalse);
      expect(ensures, 0);

      await _tap(t, f, find.byKey(const ValueKey('task-overflow-trigger')));
      await _tap(t, f, _text('Follow task'));
      expect(workspace.threadChannelId, discussion);
      expect(ensures, 1);
      expect(followed, [discussion]);
      expect(f.client.joinedChannels, contains(discussion));

      f.client.event('message:new', {
        ...row(replyId, discussion, 1),
        'serverId': 'a',
        'content': source,
        'senderId': 'bob',
        'senderType': 'user',
        'senderName': 'Bob',
        'conversationContext': {
          'channelType': 'task',
          'taskId': taskId,
          'parentChannelId': 'ca',
        },
      });
      await f.flush(t);
      expect(workspace.draftRevision(thread: true), before);
      await _openReplyMenu(t, f, source);
      await _tap(t, f, find.byKey(const ValueKey('message-menu-quote')));
      final quoteChip = _in(composer, find.byType(RaftComposerQuoteChip));
      expect(quoteChip, findsOneWidget);
      final chip = t.widget<RaftComposerQuoteChip>(quoteChip);
      expect((chip.author, chip.excerpt), ('Bob', source));
      expect(workspace.drafts['thread:task:$taskId'], quoted);
      expect(workspace.drafts['ca'], isNull);

      await t.enterText(
        _in(composer, find.byType(EditableText)).last,
        'Follow-up',
      );
      await f.flush(t);
      await _tap(t, f, _in(composer, find.byKey(const Key('composer-submit'))));
      expect(sent, [(discussion, '$quoted\n\nFollow-up')]);
      expect(workspace.drafts['thread:task:$taskId'] ?? '', isEmpty);
    } finally {
      final menu = find.byType(RaftMessageContextMenu);
      if (menu.evaluate().isNotEmpty) Navigator.of(t.element(menu)).pop();
      await f.close(t);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('R2 a read-only task reply offers no quote action', (t) async {
    final f = _fixture(firstReplyId: 'a6020406', readOnly: true);
    try {
      await _openActivityTask(t, f);
      expect(
        find.byKey(const ValueKey('task-conversation-read-only')),
        findsOneWidget,
      );
      await _openReplyMenu(t, f, 'Bob task discussion reply');
      expect(find.byType(RaftMessageContextMenu), findsOneWidget);
      expect(find.byKey(const ValueKey('message-menu-quote')), findsNothing);
      expect(_in(_timeline, find.byType(RaftComposer)), findsNothing);
      final reply = _in(_timeline, _text('Bob task discussion reply'));
      expect(
        RaftSelectionShortcutScope.maybeOf(t.element(reply))?.onQuote,
        isNull,
      );
    } finally {
      final menu = find.byType(RaftMessageContextMenu);
      if (menu.evaluate().isNotEmpty) Navigator.of(t.element(menu)).pop();
      await f.close(t);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  for (final (sender, viewport, platform) in [
    for (final sender in _senders)
      (sender, const Size(1440, 900), TargetPlatform.linux),
    (_senders.last, const Size(856, 944), TargetPlatform.android),
    (_senders.first, const Size(944, 856), TargetPlatform.android),
  ]) {
    testWidgets(
      'Activity task reply opens and closes the ${sender.kind} profile at ${viewport.width}×${viewport.height}',
      (t) async {
        final f = _fixture();
        try {
          await _openActivityTask(t, f, viewport: viewport);
          final reply = _in(
            _timeline,
            _text('${sender.name} task discussion reply'),
          );
          expect(reply, findsOneWidget);
          expect(_panel, findsNothing);
          await _tap(
            t,
            f,
            _in(
              _timeline,
              find.byKey(ValueKey('sender-avatar-${sender.messageId}')),
            ),
          );

          final profile = _in(
            _panel,
            find.byKey(ValueKey('profile-${sender.kind}-${sender.id}')),
          );
          expect(
            _in(profile, find.text(sender.name)).hitTestable(),
            findsWidgets,
          );
          expect(reply, findsOneWidget);
          await _tap(t, f, _in(profile, find.byTooltip('Close Profile')));
          expect(_panel, findsNothing);
          expect(reply.hitTestable(), findsOneWidget);
        } finally {
          await f.close(t);
        }
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  for (final quote in [false, true]) {
    testWidgets(
      'Activity task ${quote ? 'quoted card' : 'permalink'} opens the exact message',
      (t) async {
        final f = _fixture(replyContent: 'See $_link');
        try {
          await _openActivityTask(t, f);
          final card = _in(
            _timeline,
            find.byKey(const Key('quoted-message-card')),
          );
          expect(card, findsOneWidget);
          await _tap(
            t,
            f,
            quote ? card : _in(_timeline, _text('#destination')),
          );
          expect(_task, findsNothing);
          final message = _in(find.byType(RaftChatView), _text(_exactText));
          expect(message.hitTestable(), findsOneWidget);
          expect(
            f.router(t).currentConfiguration.toString(),
            '/s/alpha/channel/$_destination?msg=$_exactId',
          );
        } finally {
          await f.close(t);
        }
      },
    );
  }

  testWidgets('a forwarded source in a task opens in the workspace', (t) async {
    final f = _fixture(
      replyForward: {
        'kind': 'forwarded-bundle',
        'version': 1,
        'forwardedItems': [
          {
            'index': 0,
            'contentSnapshot': 'Forwarded from destination',
            'sourceAuthorSnapshot': {'type': 'user', 'uniqueName': 'Bob'},
            'sourceTargetSnapshot': {
              'id': _destination,
              'type': 'channel',
              'label': '#destination',
              'labelVisibility': 'public',
            },
            'sourceServerId': 'a',
            'sourceTargetId': _destination,
            'sourceMessageId': _exactId,
            'provenanceState': 'available',
            'attachmentPolicy': 'excluded',
          },
        ],
      },
    );
    try {
      await _openActivityTask(t, f);
      await _tap(
        t,
        f,
        _in(_timeline, find.byKey(const Key('forwarded-bundle-source'))),
      );
      expect(_task, findsNothing);
      final message = _in(find.byType(RaftChatView), _text(_exactText));
      expect(message.hitTestable(), findsOneWidget);
    } finally {
      await f.close(t);
    }
  });

  testWidgets('Activity task opens the exact reply in a same-channel thread', (
    t,
  ) async {
    final f = _fixture(replyContent: 'See $_threadLink');
    try {
      await _openActivityTask(t, f);
      await _tap(t, f, _in(_timeline, _text('#general-a')));
      expect(_task, findsNothing);
      final thread = find.byWidgetPredicate(
        (widget) => widget is RaftChatView && widget.thread,
      );
      expect(_in(thread, _text(_threadText)).hitTestable(), findsOneWidget);
    } finally {
      await f.close(t);
    }
  });

  testWidgets(
    'Tasks detail slot opens its reply mention in the workspace profile',
    (t) async {
      final f = _fixture(replyContent: 'Ask @cindy');
      try {
        await f.mount(
          t,
          'light',
          1440,
          uri: Uri.parse('/s/alpha/tasks?open=task:task-1&task=ca:task:task-1'),
        );
        final mention = _in(_timeline, _text('@Cindy'));
        await _tap(t, f, mention);
        final profile = _in(_panel, find.byKey(const Key('profile-agent-a1')));
        expect(_in(profile, find.text('Cindy')).hitTestable(), findsWidgets);
        expect(mention.hitTestable(), findsOneWidget);
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await f.flush(t);
        expect(_panel, findsNothing);
        expect(mention.hitTestable(), findsOneWidget);
      } finally {
        await f.close(t);
      }
    },
  );

  testWidgets('Activity task channel reference opens its channel timeline', (
    t,
  ) async {
    final f = _fixture(replyContent: 'See #destination');
    try {
      await _openActivityTask(t, f);
      await _tap(t, f, _in(_timeline, _text('#destination')));
      expect(_task, findsNothing);
      expect(
        _in(find.byType(RaftChatView), _text('Destination tail')).hitTestable(),
        findsOneWidget,
      );
    } finally {
      await f.close(t);
    }
  });

  testWidgets('Activity opens a Lounge task by the current agent handle', (
    t,
  ) async {
    final f = _fixture(lounge: true);
    try {
      await _openActivityTask(t, f);
      expect(
        t.widget<Text>(find.byKey(const Key('task-modal-bar-ref'))).data,
        'lounge:@cindy:#8',
      );
      expect(_text('#_lounge-old-handle-0001:#8'), findsNothing);
    } finally {
      await f.close(t);
    }
  });

  for (final (width, platform) in [
    (390.0, TargetPlatform.android),
    (390.0, TargetPlatform.linux),
    (1440.0, TargetPlatform.linux),
  ]) {
    final dismiss = width < 768 ? 'Back' : 'Close Profile';
    testWidgets('Task profile $dismiss returns to the discussion at $width', (
      t,
    ) async {
      final f = _fixture();
      try {
        await f.mount(
          t,
          'light',
          width,
          uri: Uri.parse(
            '/s/alpha/channel/ca?task=ca:task:task-1&taskConversation=$_discussion',
          ),
        );
        if (width < 768) {
          t.view.physicalSize = Size(width, 844);
          await f.flush(t);
        }
        final reply = _in(_timeline, _text('Bob task discussion reply'));
        expect(reply, findsOneWidget);
        await _tap(
          t,
          f,
          _in(_timeline, find.byKey(const Key('sender-avatar-human-reply'))),
        );
        final profile = _in(_panel, find.byKey(const Key('profile-human-bob')));
        expect(_in(profile, find.text('Bob')).hitTestable(), findsWidgets);
        await _tap(t, f, _in(profile, find.byTooltip(dismiss)));
        expect(_panel, findsNothing);
        expect(reply.hitTestable(), findsOneWidget);
      } finally {
        await f.close(t);
      }
    }, variant: TargetPlatformVariant.only(platform));
  }
}
