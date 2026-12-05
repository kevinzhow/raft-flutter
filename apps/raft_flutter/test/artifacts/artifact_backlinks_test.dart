import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/artifacts/artifact_backlinks.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_ui/raft_ui.dart';

import '../support/artifact_fake_client.dart';

// The "Linked from" model, rule for rule against Web
// `packages/web/src/apps/artifacts/artifactBacklinksModel.ts`:
//
//  - a discussion is the unit, not a message: a thread counts once, a message
//    outside a thread counts as its own, and a task conversation's message
//    counts by its task;
//  - the count says what the list lists: the discussions the reader's own
//    channel list cannot name are taken off it, and where it names none of
//    the ones on the page, those past the page are not counted either;
//  - "999+" past 999 and where the server stopped counting;
//  - a group lists five rows, then "Show all N", where N is what it shows;
//  - a row is a message where no reply is the Artifact's original message,
//    and a thread where one is — two shapes, with different names and
//    different targets.

void main() {
  RaftChannel channel(String id, {String name = 'design', String? type}) =>
      RaftChannel({'id': id, 'name': name, 'type': type ?? 'channel'});

  final names = {'c1': channel('c1'), 'c2': channel('c2', name: 'build')};
  RaftChannel? nameOf(String id) => names[id];

  Map<String, Object?> message(
    String id, {
    String conversation = 'c1',
    String? threadRootId,
    String? threadRoot,
    String? task,
    int? taskNumber,
    String createdAt = '2026-11-20T09:00:00.000Z',
    String excerpt = 'see this',
    bool? isOrigin,
    String? originVia,
    bool? linksIt,
  }) => {
    'messageId': id,
    'conversationId': conversation,
    'threadRootId': ?threadRootId,
    'threadRoot': threadRoot == null ? null : {'excerpt': threadRoot},
    'task': task == null
        ? null
        : {'taskId': task, 'taskNumber': taskNumber ?? 7},
    'author': {
      'type': 'user',
      'id': 'u2',
      'name': 'remy',
      'displayName': 'Remy',
    },
    'createdAt': createdAt,
    'excerpt': excerpt,
    'isOrigin': ?isOrigin,
    'originVia': ?originVia,
    'linksIt': ?linksIt,
  };

  ArtifactBacklinks? read({
    List<Map<String, Object?>> discussions = const [],
    int? discussionTotal,
    bool discussionsCapped = false,
    List<Map<String, Object?>> documents = const [],
    int? documentTotal,
    bool documentsCapped = false,
  }) => ArtifactBacklinks.fromJson({
    'documents': {
      'items': documents,
      'total': documentTotal ?? documents.length,
      'capped': documentsCapped,
    },
    'discussions': {
      'items': discussions,
      'total': discussionTotal ?? discussions.length,
      'capped': discussionsCapped,
    },
  });

  List<NamedBacklinkMessage> named(ArtifactBacklinks answer) =>
      namedBacklinkMessages(answer.discussions.items, nameOf);

  List<BacklinkDiscussion> grouped(ArtifactBacklinks answer) =>
      groupBacklinkDiscussions(named(answer));

  test('an answer that is not of its shape says nothing at all', () {
    expect(ArtifactBacklinks.fromJson(null), isNull);
    expect(ArtifactBacklinks.fromJson('backlinks'), isNull);
    expect(ArtifactBacklinks.fromJson(const {'documents': {}}), isNull);
    expect(
      ArtifactBacklinks.fromJson(const {
        'documents': {'items': []},
        'discussions': {'items': 'none'},
      }),
      isNull,
      reason: 'both groups must answer a list of items',
    );
    final empty = ArtifactBacklinks.fromJson(const {
      'documents': {'items': []},
      'discussions': {'items': []},
    })!;
    expect(empty.documents.total, 0);
    expect(empty.discussions.capped, isFalse);
    expect(backlinksShown(empty, 0), isFalse);
    expect(backlinksShown(null, 0), isFalse);
  });

  test('a message with no id and no conversation is dropped: it has nothing '
      'to open', () {
    final answer = read(
      discussions: [
        message('m1'),
        {'messageId': 'm2'},
        {'conversationId': 'c1'},
      ],
    )!;
    expect(answer.discussions.items.map((m) => m.messageId), ['m1']);
  });

  test('a thread counts once, a lone message its own, a task by its task', () {
    final answer = read(
      discussions: [
        message('m1'),
        message('m2', threadRootId: 'r1'),
        message('m3', threadRootId: 'r1'),
        message('m4', task: 't1'),
        message('m5', task: 't2'),
      ],
    )!;
    expect(
      countBacklinkDiscussions(answer.discussions.items),
      4,
      reason: 'm1, the r1 thread, and one per task',
    );
  });

  test('the count is of what the list lists, and the reader naming none of '
      'the page stops the count', () {
    // Three discussions on the page, one of them in a conversation the
    // reader's own list cannot name; the server counted 10.
    final answer = read(
      discussions: [
        message('m1'),
        message('m2', conversation: 'c2'),
        message('m3', conversation: 'c9'),
      ],
      discussionTotal: 10,
    )!;
    final count = countBacklinkDiscussions([
      for (final item in named(answer)) item.message,
    ]);
    expect(count, 2);
    expect(
      backlinksTotal(answer, count).count,
      9,
      reason: '10 less the one on the page the reader cannot name',
    );

    final none = read(
      discussions: [message('m1', conversation: 'c9')],
      discussionTotal: 10,
    )!;
    expect(
      backlinksTotal(none, 0).count,
      0,
      reason:
          'the page has discussions and the reader names none, so those past '
          'it are most likely unnamed too',
    );
    expect(backlinksShown(none, 0), isFalse);
  });

  test('the count says the number, or "999+" past 999 and where the server '
      'stopped counting', () {
    expect(backlinksCountText(0, false), '0');
    expect(backlinksCountText(12, false), '12');
    expect(backlinksCountText(999, false), '999');
    expect(backlinksCountText(1000, false), '999+');
    expect(backlinksCountText(12, true), '999+');
  });

  test('a group lists five rows, then "Show all N" says what it shows', () {
    final five = [1, 2, 3, 4, 5];
    expect(backlinksRows(five, false), (rows: five, more: 0));
    final seven = [1, 2, 3, 4, 5, 6, 7];
    final folded = backlinksRows(seven, false);
    expect(folded.rows, [1, 2, 3, 4, 5]);
    expect(folded.more, 7, reason: 'the rows it would show, not the rest');
    expect(backlinksRows(seven, true), (rows: seven, more: 0));
  });

  test('the Artifact\'s original message leads the list, wherever it is in '
      'its discussion', () {
    final answer = read(
      discussions: [
        message('m1'),
        message('m2', conversation: 'c2', isOrigin: true),
        message(
          'm3',
          threadRootId: 'r1',
          threadRoot: 'the thread',
          isOrigin: true,
        ),
      ],
    )!;
    final split = partitionBacklinkDiscussions(grouped(answer));
    expect(split.origin.map((d) => d.key), [
      'c2:m2',
      'c1:r1',
    ], reason: 'the origin message itself, and the thread a reply of it is in');
    expect(split.others.map((d) => d.key), ['c1:m1']);
  });

  test('a row is the message that opened the discussion, and opens it', () {
    final answer = read(discussions: [message('m1')])!;
    final row = resolveBacklinkRow(grouped(answer).single);
    expect(row.opening?.message.messageId, 'm1');
    expect(row.title, '', reason: 'a message row is named by its sender');
    expect(row.target?.message.messageId, 'm1');
  });

  test('a thread whose root does not link the Artifact is a thread row, named '
      'by the root and opening its newest linking reply', () {
    final answer = read(
      discussions: [
        message(
          'm2',
          threadRootId: 'r1',
          threadRoot: 'what about the header',
          createdAt: '2026-11-20T08:00:00.000Z',
        ),
        message(
          'm3',
          threadRootId: 'r1',
          threadRoot: 'what about the header',
          createdAt: '2026-11-20T10:00:00.000Z',
        ),
      ],
    )!;
    final row = resolveBacklinkRow(grouped(answer).single);
    expect(row.opening, isNull, reason: 'no message opened it here');
    expect(row.title, 'what about the header');
    expect(row.target?.message.messageId, 'm3', reason: 'the newest of them');
  });

  test('a thread with no root text at all is a row named "Thread" by the '
      'surface, with nothing of its own to say', () {
    final answer = read(discussions: [message('m2', threadRootId: 'r1')])!;
    final row = resolveBacklinkRow(grouped(answer).single);
    expect(row.opening, isNull);
    expect(row.title, '');
    expect(row.target?.message.messageId, 'm2');
  });

  test('where a reply is the origin, the opening message is the thread\'s '
      'name and never also a row', () {
    final answer = read(
      discussions: [
        message('m1', excerpt: 'saved it here'),
        message(
          'm2',
          threadRootId: 'm1',
          isOrigin: true,
          originVia: 'attachment',
          linksIt: false,
          createdAt: '2026-11-20T08:00:00.000Z',
        ),
        message(
          'm3',
          threadRootId: 'm1',
          createdAt: '2026-11-20T10:00:00.000Z',
        ),
      ],
    )!;
    final row = resolveBacklinkRow(grouped(answer).single);
    expect(row.opening, isNull, reason: 'the title row, never both');
    expect(row.title, 'saved it here');
    expect(
      row.target?.message.messageId,
      'm3',
      reason: 'the newest message of the thread that links the Artifact',
    );
  });

  test('an origin reply that links nothing, with no linking message anywhere, '
      'still opens the newest of them', () {
    final answer = read(
      discussions: [
        message(
          'm1',
          excerpt: '',
          isOrigin: true,
          originVia: 'attachment',
          linksIt: false,
        ),
      ],
    )!;
    final row = resolveBacklinkRow(grouped(answer).single);
    expect(row.opening?.message.messageId, 'm1');
    expect(row.target?.message.messageId, 'm1');
    expect(
      backlinkEmptyFallbackFile(row.opening!.message),
      isTrue,
      reason: 'an attachment origin whose own text does not link it',
    );
    expect(
      backlinkEmptyFallbackFile(
        grouped(read(discussions: [message('m9', excerpt: '')])!)
            .single
            .opening!
            .message,
      ),
      isFalse,
      reason: 'every linking message says it shared the link',
    );
  });

  test('where a discussion is: the channel, a DM\'s peer, a task by its '
      'address', () {
    final answer = read(
      discussions: [
        message('m1'),
        message('m2', conversation: 'c3'),
        message('m3', task: 't1', taskNumber: 42),
      ],
    )!;
    final found = {
      'c3': RaftChannel({
        'id': 'c3',
        'type': 'dm',
        'name': 'dm',
        'peerDisplayName': 'Niko',
      }),
      ...names,
    };
    final discussions = groupBacklinkDiscussions(
      namedBacklinkMessages(answer.discussions.items, (id) => found[id]),
    );
    expect(discussions.map(artifactBacklinkWhere), [
      '#design',
      'Niko',
      '#design:#42',
    ]);
  });

  /// The body on its own, so what it draws is pinned without a viewer.
  Future<void> draw(
    WidgetTester tester, {
    List<ArtifactCard> documents = const [],
    List<Map<String, Object?>> discussions = const [],
    void Function(ArtifactBacklinkMessage message)? onOpenMessage,
  }) async {
    final answer = read(discussions: discussions)!;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        // The Details' dialog card scrolls its child, so the body itself
        // never has to fit.
        home: Scaffold(
          body: SingleChildScrollView(
            child: ArtifactBacklinksBody(
              documents: documents,
              discussions: named(answer),
              onOpenMessage: onOpenMessage,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a thread whose root the answer does not say is named "Thread" '
      'by the surface', (tester) async {
    await draw(
      tester,
      discussions: [message('m2', threadRootId: 'r1')],
      onOpenMessage: (_) {},
    );

    expect(
      find.byKey(const ValueKey('artifact-backlinks-thread-c1:r1')),
      findsOneWidget,
    );
    expect(find.text('Thread'), findsOneWidget);
    expect(
      find.text('see this'),
      findsNothing,
      reason: 'a thread row is a title, not a reference: no sender, no time',
    );
  });

  testWidgets('a host that opens nothing leaves every row plain text', (
    tester,
  ) async {
    await draw(tester, discussions: [message('m1')]);

    final row = tester.widget<RaftListRow>(find.byType(RaftListRow));
    expect(row.onPressed, isNull);
    expect(row.interactive, isFalse);
  });

  testWidgets('"Show all N" shows the rest of the page in place', (
    tester,
  ) async {
    await draw(
      tester,
      discussions: [
        for (var i = 0; i < 7; i++) message('m$i', excerpt: 'link $i'),
      ],
      onOpenMessage: (_) {},
    );
    expect(find.byType(RaftListRow), findsNWidgets(5));

    await tester.tap(
      find.byKey(const ValueKey('artifact-backlinks-discussions-all')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RaftListRow), findsNWidgets(7));
    expect(
      find.byKey(const ValueKey('artifact-backlinks-discussions-all')),
      findsNothing,
      reason: 'nothing is folded any more',
    );
  });

  testWidgets('an empty excerpt says what the message shared, and the origin '
      'row is badged', (tester) async {
    await draw(
      tester,
      discussions: [
        message('m1', excerpt: '', isOrigin: true, originVia: 'attachment'),
        message('m2', conversation: 'c2', excerpt: ''),
      ],
      onOpenMessage: (_) {},
    );

    expect(find.text('Shared a file'), findsOneWidget);
    expect(find.text('Shared the link'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('artifact-backlinks-origin')),
      findsOneWidget,
      reason: 'the original message leads the list, in a group of its own',
    );
    expect(find.text('Original message'), findsOneWidget);
  });

  testWidgets('Documents name the Artifact, where it lives and when', (
    tester,
  ) async {
    final card = ArtifactCard.fromJson(
      artifactCardJson(
        id: 'pt_1f0c2a6e-5f2f-4d0a-9b3a-2c7c1d8e4f55',
        title: 'the brief',
      ),
    );
    await draw(tester, documents: [card!]);

    expect(
      find.byKey(const ValueKey('artifact-backlinks-documents')),
      findsOneWidget,
    );
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('the brief'), findsOneWidget);
  });
}
