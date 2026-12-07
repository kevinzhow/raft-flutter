// W45-11-10: the phone's comment status line (Web v1.45
// artifactPhoneStatusModel.ts `resolvePhoneStatusLine`, ArtifactPhoneTalkBar.tsx
// `ArtifactPhoneTalkProvider`, `ArtifactPhoneStatusLine`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_phone_status.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

ArtifactPhoneStatusLine? _resolve({
  bool agent = true,
  bool loadFailed = false,
  bool sendFailed = false,
  bool working = false,
  ArtifactPhonePublished? published,
  String? replied,
  int drafts = 0,
  String? sent,
}) => resolveArtifactPhoneStatus(
  authorIsAgent: agent,
  draftsFailed: loadFailed,
  draftsSendFailed: sendFailed,
  agentWorking: working,
  agentPublished: published,
  agentReplied: replied,
  draftCount: drafts,
  sentCommentId: sent,
);

void main() {
  group('resolveArtifactPhoneStatus', () {
    const published = (version: 3, note: 'Bigger logo', replyCommentId: 'r1');

    test('one sentence, the first of seven that holds', () {
      // Everything at once, then each taken away in turn: the order is
      // load failed, send failed, working, published, replied, drafts, sent.
      final steps = <ArtifactPhoneStatusLine?>[
        _resolve(
          loadFailed: true,
          sendFailed: true,
          working: true,
          published: published,
          replied: 'r2',
          drafts: 2,
          sent: 's1',
        ),
        _resolve(
          sendFailed: true,
          working: true,
          published: published,
          replied: 'r2',
          drafts: 2,
          sent: 's1',
        ),
        _resolve(
          working: true,
          published: published,
          replied: 'r2',
          drafts: 2,
          sent: 's1',
        ),
        _resolve(published: published, replied: 'r2', drafts: 2, sent: 's1'),
        _resolve(replied: 'r2', drafts: 2, sent: 's1'),
        _resolve(drafts: 2, sent: 's1'),
        _resolve(sent: 's1'),
        _resolve(),
      ];
      expect(steps, [
        const ArtifactPhoneStatusLine(ArtifactPhoneStatusKind.draftsLoadFailed),
        const ArtifactPhoneStatusLine(ArtifactPhoneStatusKind.draftsSendFailed),
        const ArtifactPhoneStatusLine(
          ArtifactPhoneStatusKind.agentWorking,
          commentId: 's1',
        ),
        const ArtifactPhoneStatusLine(
          ArtifactPhoneStatusKind.agentPublished,
          version: 3,
          note: 'Bigger logo',
          commentId: 'r1',
        ),
        const ArtifactPhoneStatusLine(
          ArtifactPhoneStatusKind.agentReplied,
          commentId: 'r2',
        ),
        const ArtifactPhoneStatusLine(ArtifactPhoneStatusKind.drafts, count: 2),
        const ArtifactPhoneStatusLine(
          ArtifactPhoneStatusKind.sent,
          commentId: 's1',
        ),
        null,
      ]);
    });

    test('unsent drafts sit under the agent, above Sent', () {
      expect(
        _resolve(working: true, drafts: 1)?.kind,
        ArtifactPhoneStatusKind.agentWorking,
      );
      expect(
        _resolve(drafts: 1, sent: 's1')?.kind,
        ArtifactPhoneStatusKind.drafts,
      );
    });

    test("a person's Artifact has no agent sentences", () {
      expect(
        _resolve(
          agent: false,
          working: true,
          published: published,
          replied: 'r2',
          sent: 's1',
        ),
        isNull,
      );
      expect(
        _resolve(agent: false, drafts: 1, sent: 's1')?.kind,
        ArtifactPhoneStatusKind.drafts,
      );
      expect(
        _resolve(agent: false, loadFailed: true)?.kind,
        ArtifactPhoneStatusKind.draftsLoadFailed,
      );
    });
  });

  group('the opening', () {
    final agent = {
      'type': 'agent',
      'id': 'a1',
      'name': 'builder',
      'displayName': 'Builder',
    };
    ArtifactComment row(String id, Map<String, Object?> by, String at) =>
        ArtifactComment.fromJson({
          ..._comment(id, 'x', by: by),
          'createdAt': at,
        });

    test("news is what came after the opening: own last, agent's last", () {
      final rows = [
        row('old', agent, '2026-11-19T03:00:00Z'),
        row('mine1', artifactActor(), '2026-11-19T03:01:00Z'),
        row('agent1', agent, '2026-11-19T03:02:00Z'),
        row('mine2', artifactActor(), '2026-11-19T03:03:00Z'),
        row('other', {
          ...artifactActor('Other'),
          'id': 'u9',
        }, '2026-11-19T03:04:00Z'),
      ];
      final author = ArtifactActor.fromJson(agent);
      expect(
        artifactPhoneNews(
          rows,
          opening: {'old'},
          viewer: (type: 'user', id: 'u1'),
          author: author,
        ),
        (sent: 'mine2', agentReply: 'agent1'),
      );
      // Before the comments first came, nothing is new.
      expect(
        artifactPhoneNews(
          rows,
          opening: null,
          viewer: (type: 'user', id: 'u1'),
          author: author,
        ),
        (sent: null, agentReply: null),
      );
    });

    test('published: the author agent, a later and the latest version', () {
      ArtifactViewerData data({
        int version = 2,
        int latest = 2,
        Map<String, Object?>? publisher,
        String? note = '  Bigger logo ',
      }) => ArtifactViewerData.fromJson({
        ...artifactViewerJson(
          card: {
            ...artifactCardJson(version: version, latest: latest),
            'author': agent,
          },
        ),
        'versions': [
          for (final n in [2, 1])
            {
              'number': n,
              'publisher': publisher ?? agent,
              'createdAt': '2026-11-13T14:01:48.016Z',
              'note': n == 2 ? note : null,
              'changedPaths': ['probe.html'],
            },
        ],
      })!;
      ArtifactPhonePublished? published(
        ArtifactViewerData data, {
        int? opened = 1,
        int? dismissed,
      }) => artifactPhonePublished(
        data,
        openedVersion: opened,
        dismissedVersion: dismissed,
        reply: 'r1',
      );
      expect(published(data()), (
        version: 2,
        note: 'Bigger logo',
        replyCommentId: 'r1',
      ));
      expect(published(data(note: '  '))?.note, isNull);
      expect(published(data(), opened: 2), isNull);
      expect(published(data(), dismissed: 2), isNull);
      expect(published(data(latest: 3)), isNull);
      expect(published(data(publisher: artifactActor())), isNull);
    });
  });

  group('on a phone', () {
    late _Client client;
    late WorkspaceController workspace;
    late List<Map<String, Object?>> comments;
    late Object? Function(Object?) presence;
    Map<String, Object?> author = _agent;

    final line = find.byKey(const ValueKey('artifact-phone-status-line'));
    // The sentence, without the avatar's initial.
    Finder says(String sentence) => find.descendant(
      of: line,
      matching: find.text(sentence, findRichText: true),
    );
    Iterable<Object?> emitted(String event) =>
        client.emitted.where((emit) => emit.$1 == event).map((emit) => emit.$2);
    const watched = {'kind': 'artifact', 'id': artifactId};

    setUp(() {
      author = _agent;
      comments = [_comment('root', 'Make the logo bigger', by: _agent)];
      presence = (_) => {'viewing': [], 'readCurrentVersion': []};
      client = _Client();
      workspace = WorkspaceController(client)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'});
      client.answers['GET /artifacts/$artifactId'] = (_) =>
          artifactViewerJson(card: {...artifactCardJson(), 'author': author});
      client.answers['GET $_path'] = (_) => {
        'comments': comments,
        'olderCursor': null,
      };
      client.answers['GET $_drafts'] = (_) => {'drafts': []};
      client.answers['GET /artifacts/$artifactId/presence'] = (data) =>
          presence(data);
    });

    tearDown(() async {
      workspace.dispose();
      await client.dispose();
    });

    Future<void> open(WidgetTester tester, {Size size = _phone}) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          builder: (context, child) => RaftToastHost(child: child!),
          home: Scaffold(
            body: ArtifactWorkspaceViewer(
              session: ArtifactSession.of(workspace),
              target: const ArtifactLinkTarget(artifactId),
              page: size.width < 768,
              onClose: () {},
              operatingSystem: 'linux',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // The drafts were read: whether there is a line is decided.
      expect(client.requests, contains('GET $_drafts'));
    }

    testWidgets('unsent drafts: the line counts them and sends them', (
      tester,
    ) async {
      client.answers['GET $_drafts'] = (_) => {
        'drafts': [
          {..._comment('d1', 'First'), 'id': 'd1'},
          {..._comment('d2', 'Second'), 'id': 'd2'},
        ],
      };
      client.answers['POST /artifacts/$artifactId/review/submit'] = (_) => {
        'status': 'ok',
        'comments': [
          {..._comment('sent1', 'First'), 'createdAt': '2026-11-19T04:00:00Z'},
          {..._comment('sent2', 'Second'), 'createdAt': '2026-11-19T04:00:01Z'},
        ],
      };
      await open(tester);
      expect(line, findsOneWidget);
      expect(
        find.descendant(of: line, matching: find.text('2 unsent drafts')),
        findsOneWidget,
      );
      await tester.tap(find.descendant(of: line, matching: find.text('Send')));
      await tester.pumpAndSettle();
      expect(
        client.requests,
        contains('POST /artifacts/$artifactId/review/submit'),
      );
      // Sent: the agent got them.
      expect(says('Sent to Builder'), findsOneWidget);
    });

    testWidgets("a person's Artifact, or a wide screen, has no line", (
      tester,
    ) async {
      author = artifactActor('Owner');
      await open(tester);
      expect(line, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());

      author = _agent;
      client.answers['GET $_drafts'] = (_) => {
        'drafts': [
          {..._comment('d1', 'First'), 'id': 'd1'},
        ],
      };
      await open(tester, size: const Size(1280, 900));
      expect(line, findsNothing);
    });

    testWidgets('drafts that would not load say so, and load again', (
      tester,
    ) async {
      var fail = true;
      client.answers['GET $_drafts'] = (_) => fail
          ? RaftApiException.response('Nope', status: 500)
          : {'drafts': []};
      await open(tester);
      expect(
        find.descendant(of: line, matching: find.text("Couldn't load drafts")),
        findsOneWidget,
      );
      fail = false;
      await tester.tap(
        find.descendant(of: line, matching: find.text('Try again')),
      );
      await tester.pumpAndSettle();
      expect(line, findsNothing);
    });

    testWidgets('the agent works on it, then replies', (tester) async {
      final until = DateTime.now().toUtc().add(const Duration(minutes: 10));
      presence = (_) => {
        'viewing': [],
        'readCurrentVersion': [],
        'agentWorking': {
          'since': DateTime.now().toUtc().toIso8601String(),
          'expiresAt': until.toIso8601String(),
        },
      };
      await open(tester);
      expect(emitted('object:watch'), [watched]);
      expect(says('Builder is working on it'), findsOneWidget);

      // It stopped and replied: the ping re-reads the presence, the
      // comments come again.
      presence = (_) => {'viewing': [], 'readCurrentVersion': []};
      comments = [
        ...comments,
        {
          ..._comment('reply', 'Done, bigger now', by: _agent),
          'createdAt': '2026-11-19T05:00:00Z',
          'replyTo': 'root',
        },
      ];
      client.ingress.add(
        const RaftEvent('object:changed', {
          'kind': 'artifact',
          'id': artifactId,
          'part': 'working',
        }),
      );
      client.ingress.add(const RaftEvent('activity:changed', {}));
      await tester.pumpAndSettle();
      expect(says('Builder replied'), findsOneWidget);

      // Opening it opens the comments on the reply's thread, and the line
      // has said it.
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(line, findsNothing);
      final active = tester
          .widgetList<RaftCommentCard>(find.byType(RaftCommentCard))
          .where((card) => card.active);
      expect(active, hasLength(1));
      expect(
        find.descendant(
          of: find.byWidget(active.single),
          matching: find.text('Done, bigger now'),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(emitted('object:unwatch'), [watched]);
    });

    final panel = find.byKey(const Key('artifact-comments-panel'));

    testWidgets(
      'working with no comment of this opening still opens the comments',
      (tester) async {
        // Web ArtifactPhoneTalkBar.tsx:329-333: the comments open whether
        // or not a comment of this opening is there to land on.
        presence = (_) => {
          'viewing': [],
          'readCurrentVersion': [],
          'agentWorking': {
            'since': DateTime.now().toUtc().toIso8601String(),
            'expiresAt': DateTime.now()
                .toUtc()
                .add(const Duration(minutes: 10))
                .toIso8601String(),
          },
        };
        await open(tester);
        expect(says('Builder is working on it'), findsOneWidget);
        expect(panel, findsNothing);
        await tester.tap(line);
        await tester.pumpAndSettle();
        expect(panel.hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    for (final (code, said) in [
      ('NO_DRAFTS', 'No drafts to send: they were sent or discarded.'),
      ('CLIENT_KEY_REUSED', 'These drafts were already sent.'),
    ]) {
      testWidgets('$code: the drafts are gone, said once, no stuck retry', (
        tester,
      ) async {
        var drafts = <Map<String, Object?>>[
          {..._comment('d1', 'First'), 'id': 'd1'},
        ];
        client.answers['GET $_drafts'] = (_) => {'drafts': drafts};
        client.answers['POST /artifacts/$artifactId/review/submit'] = (_) {
          // Sent or discarded elsewhere meanwhile.
          drafts = [];
          return RaftApiException.response(
            'Gone',
            status: 409,
            body: {'error': 'Gone', 'code': code},
          );
        };
        await open(tester);
        await tester.tap(
          find.descendant(of: line, matching: find.text('Send')),
        );
        await tester.pumpAndSettle();
        // Web ArtifactReviewContext.tsx:367-374: no problem stays, an info
        // toast says what happened, and the line has nothing left to say.
        expect(
          find.descendant(
            of: line,
            matching: find.text("Couldn't send drafts"),
          ),
          findsNothing,
        );
        expect(line, findsNothing);
        expect(find.text(said), findsOneWidget);
        expect(panel, findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      });
    }

    testWidgets('a refusal that left no drafts offers no Try again', (
      tester,
    ) async {
      var drafts = <Map<String, Object?>>[
        {..._comment('d1', 'First'), 'id': 'd1'},
      ];
      client.answers['GET $_drafts'] = (_) => {'drafts': drafts};
      client.answers['POST /artifacts/$artifactId/review/submit'] = (_) {
        // Deleted elsewhere while this was sent.
        drafts = [];
        return RaftApiException.response(
          'Changed',
          status: 409,
          body: {'error': 'Changed', 'code': 'DRAFTS_CHANGED'},
        );
      };
      await open(tester);
      await tester.tap(find.descendant(of: line, matching: find.text('Send')));
      await tester.pumpAndSettle();
      // Web ArtifactPhoneTalkBar.tsx:200-203: no drafts, nothing to send
      // again. The refusal itself is said with the drafts (Web
      // `openReview()`).
      expect(line, findsNothing);
      expect(panel.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: panel,
          matching: find.textContaining('Your drafts changed'),
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets('a refused batch opens the comments to fix the draft', (
      tester,
    ) async {
      client.answers['GET $_drafts'] = (_) => {
        'drafts': [
          {..._comment('d1', 'Hi @someone'), 'id': 'd1'},
        ],
      };
      var submits = 0;
      client.answers['POST /artifacts/$artifactId/review/submit'] = (_) {
        submits++;
        return RaftApiException.response(
          'Not visible',
          status: 422,
          body: {'error': 'Not visible', 'code': 'MENTION_NOT_VISIBLE'},
        );
      };
      await open(tester);
      await tester.tap(find.descendant(of: line, matching: find.text('Send')));
      await tester.pumpAndSettle();
      expect(submits, 1);
      // Web ArtifactReviewContext.tsx:375-383 `openReview()`: the drafts and
      // why it was refused, where the draft can be edited or deleted.
      expect(panel.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: panel,
          matching: find.text(
            "Someone this draft mentions can't see this Artifact. Remove the mention or delete the draft.",
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Hi @someone')),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  });
}

const _phone = Size(390, 844);
const _path = '/artifacts/$artifactId/comments';
const _drafts = '/artifacts/$artifactId/review/drafts';
const _agent = <String, Object?>{
  'type': 'agent',
  'id': 'a1',
  'name': 'builder',
  'displayName': 'Builder',
  'avatarUrl': null,
};

Map<String, Object?> _comment(
  String id,
  String text, {
  Map<String, Object?>? by,
}) => {
  'id': id,
  'createdAt': '2026-11-19T03:00:00Z',
  'resolvedAt': null,
  'author': by ?? artifactActor(),
  'body': [
    {'type': 'text', 'text': text},
  ],
  'target': {'scope': 'artifact'},
  'version': 1,
  'replyTo': null,
};

/// Keeps what the viewer asks of the socket.
class _Client extends ArtifactFakeClient {
  final emitted = <(String, Object?)>[];

  @override
  bool emitSocketEvent(String event, [Object? payload]) {
    emitted.add((event, payload));
    return true;
  }
}
