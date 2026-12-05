import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';

import '../parity/parity_harness.dart' show loadParityFonts;
import '../support/artifact_fake_client.dart';

// Web `ArtifactReviewContext.sendDraft` and `DraftCard`'s Send (#421): one
// review draft goes out on its own, and a refusal that names it is shown on
// that draft's own card.

const _comments = '/artifacts/$artifactId/comments';
const _drafts = '/artifacts/$artifactId/review/drafts';
String _sendPath(String id) => '$_drafts/$id/send';

Map<String, Object?> _draft(String id, String text) => {
  'id': id,
  'version': 1,
  'target': {'scope': 'artifact'},
  'replyTo': null,
  'body': [
    {'type': 'text', 'text': text},
  ],
  'images': <Object?>[],
};

Map<String, Object?> _comment(String id, String text) => {
  'id': id,
  'createdAt': '2026-11-19T03:00:00Z',
  'resolvedAt': null,
  'author': artifactActor(),
  'body': [
    {'type': 'text', 'text': text},
  ],
  'target': {'scope': 'artifact'},
  'version': 1,
  'replyTo': null,
};

RaftApiException _refusal(int status, String code, String error) =>
    RaftApiException.response(
      error,
      status: status,
      body: {'error': error, 'code': code},
    );

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController workspace;
  late List<Map<String, Object?>> drafts;

  setUpAll(loadParityFonts);

  setUp(() {
    drafts = [
      _draft('draft-1', 'On the milestones'),
      _draft('draft-2', 'Typo'),
    ];
    client = ArtifactFakeClient();
    workspace = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner'});
    client.answers['GET /artifacts/$artifactId'] = (_) => {
      ...artifactViewerJson(),
      'capabilities': {'comment': true, 'delete': true},
    };
    client.answers['GET $_comments'] = (_) => {
      'comments': <Object?>[],
      'olderCursor': null,
    };
    client.answers['GET $_drafts'] = (_) => {'drafts': drafts};
  });

  tearDown(() async {
    workspace.dispose();
    await client.dispose();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        builder: (context, child) => RaftTextScaling(child: child!),
        home: Scaffold(
          body: ArtifactWorkspaceViewer(
            session: ArtifactSession.of(workspace),
            target: const ArtifactLinkTarget(artifactId),
            page: false,
            onClose: () {},
            operatingSystem: 'linux',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('artifact-comments-trigger')));
    await tester.pumpAndSettle();
    expect(find.text('Your drafts'), findsOneWidget);
  }

  Finder sendOne(String id) =>
      find.byKey(ValueKey('artifact-review-draft-send-$id'));
  Finder reason(String id) =>
      find.byKey(ValueKey('artifact-review-draft-reason-$id'));

  testWidgets('sends one draft and leaves the rest of the batch', (
    tester,
  ) async {
    client.answers[_sendRoute('draft-1')] = (_) {
      drafts.removeWhere((row) => row['id'] == 'draft-1');
      return {
        'status': 'ok',
        'comment': _comment('posted-1', 'On the milestones'),
        'told': <Object?>[],
      };
    };
    await open(tester);
    expect(sendOne('draft-1'), findsOneWidget);
    expect(sendOne('draft-2'), findsOneWidget);

    await tester.tap(sendOne('draft-1'));
    await tester.pumpAndSettle();

    expect(client.requests, contains(_sendRoute('draft-1')));
    expect(
      client.requests.where((r) => r.endsWith('/review/submit')),
      isEmpty,
      reason: 'the batch was not submitted',
    );
    expect(find.text('On the milestones'), findsOneWidget);
    expect(sendOne('draft-1'), findsNothing);
    expect(sendOne('draft-2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a refused draft says why on its own card, and editing clears it',
    (tester) async {
      client.answers[_sendRoute('draft-1')] = (_) => _refusal(
        422,
        'FIELD_TOO_LONG',
        'This draft is too long: keep it to 4000 characters.',
      );
      client.answers['PATCH $_drafts/draft-1'] = (_) => {
        'draft': _draft('draft-1', 'Shorter'),
      };
      await open(tester);
      await tester.tap(sendOne('draft-1'));
      await tester.pumpAndSettle();

      expect(
        find.text('This draft is too long: keep it to 4000 characters.'),
        findsOneWidget,
      );
      expect(reason('draft-1'), findsOneWidget);
      expect(reason('draft-2'), findsNothing);
      expect(
        find.text(
          'Nothing was sent. Fix or delete the marked draft, then send again.',
        ),
        findsOneWidget,
      );
      expect(sendOne('draft-1'), findsOneWidget, reason: 'the draft is kept');

      // Web: editing the marked draft clears both its reason and the banner.
      final card = find.byKey(const ValueKey('draft-1'));
      Finder inCard(Finder matching) =>
          find.descendant(of: card, matching: matching);
      await tester.tap(inCard(find.text('Edit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        inCard(find.byKey(const ValueKey('artifact-comment-input'))),
        'Shorter',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        inCard(find.byKey(const ValueKey('artifact-comment-send'))),
      );
      await tester.pumpAndSettle();
      expect(reason('draft-1'), findsNothing);
      expect(
        find.text(
          'Nothing was sent. Fix or delete the marked draft, then send again.',
        ),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a draft that is already gone is loaded again and said so', (
    tester,
  ) async {
    client.answers[_sendRoute('draft-1')] = (_) {
      drafts.removeWhere((row) => row['id'] == 'draft-1');
      return _refusal(404, 'DRAFT_NOT_FOUND', 'Draft not found.');
    };
    await open(tester);
    await tester.tap(sendOne('draft-1'));
    await tester.pumpAndSettle();

    expect(
      find.text('No drafts to send: they were sent or discarded.'),
      findsOneWidget,
    );
    expect(sendOne('draft-1'), findsNothing);
    expect(sendOne('draft-2'), findsOneWidget);
    expect(
      client.requests.where((r) => r == 'GET $_drafts'),
      hasLength(greaterThan(1)),
      reason: 'the drafts were read again',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('drafts changed under the send keeps every draft', (
    tester,
  ) async {
    client.answers[_sendRoute('draft-1')] = (_) =>
        _refusal(409, 'DRAFTS_CHANGED', 'Your review drafts changed.');
    await open(tester);
    await tester.tap(sendOne('draft-1'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Your drafts changed while this was being sent, so nothing was sent. "
        "They're up to date now: check them and send again.",
      ),
      findsOneWidget,
    );
    expect(sendOne('draft-1'), findsOneWidget);
    expect(reason('draft-1'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('a server fault keeps the draft and offers another try', (
    tester,
  ) async {
    client.answers[_sendRoute('draft-1')] = (_) =>
        _refusal(500, 'INTERNAL', 'Something went wrong.');
    await open(tester);
    await tester.tap(sendOne('draft-1'));
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't send. Your drafts are kept; try again."),
      findsOneWidget,
    );
    expect(sendOne('draft-1'), findsOneWidget);
    expect(reason('draft-1'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

String _sendRoute(String id) => 'POST ${_sendPath(id)}';
