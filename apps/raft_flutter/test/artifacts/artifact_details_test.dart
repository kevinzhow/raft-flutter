import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_recent.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/server_rollout_flags.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../support/artifact_fake_client.dart';
import '../support/fake_artifact_webview.dart';

// The Artifact's Details (#334, Web `ArtifactDetailsTitle.tsx`,
// `ArtifactSettledParts.tsx`): a surface of its own, opened from the viewer's
// head — a sheet below 768, a dialog card from 768 — whose first section is
// Status. The rules it keeps:
//
//  - R1 closing the Details never closes the viewer behind it;
//  - R2 a section with nothing to say is absent, with no heading of its own:
//    a card that says nothing of Settled has no Status, and then nothing
//    offers the surface at all;
//  - R3 only a reader who may comment gets a pressable pill; everyone else
//    sees the same pill as a plain label;
//  - R6 while a settle is in flight the pill is disabled, so a second press
//    starts nothing.
//
// The head's count is everyone here, the reader among them, and it is drawn
// only while somebody else is. Losing the comment session is not losing the
// Details: the surface stays and only its pill's authority goes.
//
// What the pill says, and the line under it: Settled with who settled it,
// when and at which version; Working again since vN where a new version took
// a settled Artifact back to Working; nothing at all for plain Working.

void main() {
  const settleRoute = 'POST /artifacts/$artifactId/settle';
  const viewerRoute = 'GET /artifacts/$artifactId';
  const presenceRoute = 'GET /artifacts/$artifactId/presence';
  const backlinksRoute = 'GET /artifacts/$artifactId/backlinks';
  const otherArtifact = 'pt_1f0c2a6e-5f2f-4d0a-9b3a-2c7c1d8e4f55';
  late ArtifactFakeClient client;
  late WorkspaceController w;

  setUp(() {
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
  });

  tearDown(() => w.dispose());

  /// Web `ArtifactSettled`: who settled it, when, at which version.
  Map<String, Object?> settled({
    int version = 2,
    String name = 'Developer',
    String id = 'u1',
  }) => {
    'by': {...artifactActor(name), 'id': id},
    'at': '2026-11-20T09:30:00.000Z',
    'version': version,
  };

  /// The reader's locale's "Nov 20, 9:30 AM" for Web's `shortDateTime`.
  String shownTime() =>
      DateFormat.MMMd('en')
          .add_jm()
          .format(DateTime.parse('2026-11-20T09:30:00.000Z').toLocal());

  void reads(
    Map<String, Object?>? state, {
    Map<String, Object?>? reopened,
    bool comment = true,
    bool says = true,
    List<int> versions = const [1],
  }) {
    client.answers[viewerRoute] = (_) => {
      ...artifactViewerJson(versions: versions),
      'card': {
        ...artifactCardJson(version: 2, latest: 2),
        if (says) 'settled': state,
        if (says && reopened != null) 'reopened': reopened,
      },
      'capabilities': {
        'publish': true,
        'comment': comment,
        'changeHome': true,
        'unpublish': false,
        'narrowHome': false,
        'delete': true,
      },
    };
  }

  /// One actor of the presence answer.
  Map<String, Object?> who(String id, {String type = 'user', String? gone}) => {
    'type': type,
    'id': id,
    'name': id,
    'displayName': id.toUpperCase(),
    'avatarUrl': null,
    'gone': ?gone,
  };

  /// What `GET /artifacts/<id>/presence` answers. No call to this leaves the
  /// route unanswered, which the fake client fails with a 404.
  void readsPresence({
    List<(Map<String, Object?>, String)> viewing = const [],
    List<(Map<String, Object?>, String)> readCurrent = const [],
    List<(Map<String, Object?>, String)> readOther = const [],
    int? ownReadVersion,
  }) {
    client.answers[presenceRoute] = (_) => {
      'viewing': [
        for (final (actor, state) in viewing)
          {
            'actor': actor,
            'state': state,
            'path': null,
            'since': '2026-11-20T09:00:00.000Z',
          },
      ],
      'readCurrentVersion': [
        for (final (actor, at) in readCurrent) {'actor': actor, 'at': at},
      ],
      'readOtherVersion': [
        for (final (actor, at) in readOther)
          {'actor': actor, 'at': at, 'version': 1},
      ],
      'ownRead': ownReadVersion == null
          ? null
          : {'version': ownReadVersion, 'at': '2026-11-20T09:00:00.000Z'},
    };
  }

  /// One message of the backlinks answer's `discussions`.
  Map<String, Object?> links(
    String id, {
    String conversation = 'c1',
    String? threadRootId,
    String? threadRoot,
    String excerpt = 'see this',
    bool? isOrigin,
    String createdAt = '2026-11-20T09:00:00.000Z',
  }) => {
    'messageId': id,
    'conversationId': conversation,
    'threadRootId': ?threadRootId,
    'threadRoot': threadRoot == null ? null : {'excerpt': threadRoot},
    'author': {...artifactActor('Remy'), 'id': 'u2'},
    'createdAt': createdAt,
    'excerpt': excerpt,
    'isOrigin': ?isOrigin,
  };

  /// What `GET /artifacts/<id>/backlinks` answers. No call to this leaves the
  /// route unanswered, which the fake client fails with a 404.
  void readsBacklinks({
    List<Map<String, Object?>> discussions = const [],
    int? discussionTotal,
    List<Map<String, Object?>> documents = const [],
    int? documentTotal,
  }) {
    client.answers[backlinksRoute] = (_) => {
      'documents': {
        'items': documents,
        'total': documentTotal ?? documents.length,
        'capped': false,
      },
      'discussions': {
        'items': discussions,
        'total': discussionTotal ?? discussions.length,
        'capped': false,
      },
    };
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: RaftToastHost(
          child: Scaffold(
            body: ArtifactWorkspaceViewer(
              session: ArtifactSession.of(w),
              target: const ArtifactLinkTarget(artifactId),
              page: false,
              onClose: () {},
              operatingSystem: 'linux',
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  final viewer = find.byKey(const ValueKey('artifact-workspace-viewer'));
  final trigger = find.byKey(const ValueKey('artifact-details-trigger'));
  final section = find.byKey(const ValueKey('artifact-details-status'));
  final pill = find.byKey(const ValueKey('artifact-details-settle'));
  final reopenedLine = find.byKey(const ValueKey('artifact-details-reopened'));
  final presence = find.byKey(const ValueKey('artifact-details-presence'));
  final backlinks = find.byKey(const ValueKey('artifact-details-backlinks'));
  final hereCount = find.byKey(
    const ValueKey('artifact-details-presence-count'),
  );

  /// Opens the Details from the head, through ⋯ where the head folded it.
  Future<void> openDetails(WidgetTester tester) async {
    if (trigger.evaluate().isEmpty) {
      await tester.tap(
        find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
    } else {
      await tester.tap(trigger);
    }
    await tester.pumpAndSettle();
  }

  String statusWords(WidgetTester tester) => tester
      .widget<RaftBadge>(find.descendant(of: section, matching: pill))
      .label;

  /// The section's own heading (Web's `<section aria-label>` eyebrow).
  Finder heading(String label) => find.descendant(
    of: section,
    matching: find.byWidgetPredicate(
      (w) => w is RaftSectionEyebrow && w.label == label,
    ),
  );

  testWidgets('R1: closing the Details leaves the viewer open behind it', (
    tester,
  ) async {
    reads(null);
    await open(tester);
    await openDetails(tester);
    expect(section, findsOneWidget);
    expect(heading('Status'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(section, findsNothing);
    expect(viewer, findsOneWidget, reason: 'only the Details closed');
    expect(trigger, findsOneWidget, reason: 'and it can be opened again');
  });

  testWidgets('the viewer going away takes the Details with it', (
    tester,
  ) async {
    reads(settled());
    await open(tester);
    await openDetails(tester);
    expect(section, findsOneWidget);

    // The host drops the viewer while the surface is still open (its column
    // closed, the collection moved on). The surface's pill presses the
    // viewer's state, so a surface that outlives it presses a disposed one.
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: const Scaffold(body: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();

    expect(viewer, findsNothing);
    expect(section, findsNothing, reason: 'the Details goes with its viewer');
    expect(tester.takeException(), isNull);
  });

  /// A bounded run of frames: while a version read is out the viewer draws an
  /// indeterminate progress bar, so [WidgetTester.pumpAndSettle] never
  /// returns.
  Future<void> frames(WidgetTester tester, [int count = 12]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('a version that lands while the Details is open changes what '
      'the Status says', (tester) async {
    // The reader asks for v1, which was settled, while the latest (v2) is
    // Working; the answer lands while the Details is already open.
    reads(null, versions: const [1, 2]);
    final arrives = Completer<Object?>();
    client.answers['$viewerRoute?version=1'] = (_) => arrives.future;
    await open(tester);

    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await frames(tester);
    await tester.tap(find.text('Version history'));
    await frames(tester);
    await tester.tap(find.byKey(const ValueKey('artifact-version-row-1')));
    await frames(tester);
    expect(client.requests, contains('$viewerRoute?version=1'));

    await tester.tap(trigger);
    await frames(tester);
    expect(statusWords(tester), 'Working', reason: 'the read is still out');

    arrives.complete({
      ...artifactViewerJson(versions: const [1, 2]),
      'card': {
        ...artifactCardJson(version: 1, latest: 2, pinned: true),
        'settled': settled(version: 1),
      },
    });
    await frames(tester);

    expect(
      statusWords(tester),
      'Settled',
      reason: 'the open surface says what the viewer shows now',
    );
    expect(find.text('You settled it on ${shownTime()} (v1)'), findsOneWidget);
  });

  testWidgets('R3: a reader who may comment presses the pill to settle it', (
    tester,
  ) async {
    reads(null);
    await open(tester);
    await openDetails(tester);
    expect(statusWords(tester), 'Working');

    client.answers[settleRoute] = (_) => {
      'settled': settled(),
      'changed': false,
    };
    await tester.tap(pill);
    await tester.pumpAndSettle();

    expect(client.requests, contains(settleRoute));
    expect(statusWords(tester), 'Settled', reason: 'the answer is shown here');
    expect(
      find.text('You settled it on ${shownTime()} (v2)'),
      findsOneWidget,
      reason: 'and who settled it, when and at which version',
    );
  });

  testWidgets('R3: a reader who may not comment sees the pill as a label', (
    tester,
  ) async {
    reads(settled(), comment: false);
    await open(tester);
    await openDetails(tester);

    expect(pill, findsNothing, reason: 'nothing to press');
    final label = find.descendant(
      of: section,
      matching: find.byType(RaftBadge),
    );
    expect(tester.widget<RaftBadge>(label).onPressed, isNull);
    expect(
      find.descendant(of: section, matching: find.text('Settled')),
      findsOneWidget,
      reason: 'the same words, as a plain label',
    );

    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(client.requests, isNot(contains(settleRoute)));
  });

  testWidgets('R6: a second press while the first is unanswered starts '
      'nothing', (tester) async {
    reads(null);
    await open(tester);
    await openDetails(tester);

    final answer = Completer<Object?>();
    client.answers[settleRoute] = (_) => answer.future;
    await tester.tap(pill);
    await tester.pump();
    expect(
      tester.widget<RaftBadge>(find.descendant(of: section, matching: pill)),
      isA<RaftBadge>().having((b) => b.disabled, 'disabled', isTrue),
    );

    await tester.tap(pill);
    await tester.pump();
    expect(
      client.requests.where((r) => r == settleRoute).length,
      1,
      reason: 'the pill waits for the answer',
    );

    answer.complete({'settled': settled(), 'changed': false});
    await tester.pumpAndSettle();
    expect(statusWords(tester), 'Settled');
  });

  testWidgets('a new version since it was settled reads as Working again', (
    tester,
  ) async {
    reads(
      null,
      reopened: {
        'version': 13,
        'was': settled(name: 'Remy', id: 'u2'),
      },
    );
    await open(tester);
    await openDetails(tester);

    expect(statusWords(tester), 'Working');
    expect(
      tester.widget<Text>(reopenedLine).data,
      'Working again since v13, a new version since it was settled. '
      'Before that, Remy settled it on ${shownTime()} (v2).',
    );
  });

  testWidgets('a settled Artifact says who settled it, not Working again', (
    tester,
  ) async {
    reads(settled(), reopened: {'version': 13, 'was': settled()});
    await open(tester);
    await openDetails(tester);

    expect(statusWords(tester), 'Settled');
    expect(reopenedLine, findsNothing);
    expect(find.text('You settled it on ${shownTime()} (v2)'), findsOneWidget);
  });

  testWidgets('plain Working says nothing under the pill', (tester) async {
    reads(null);
    await open(tester);
    await openDetails(tester);

    expect(statusWords(tester), 'Working');
    expect(reopenedLine, findsNothing);
    expect(
      find.descendant(of: section, matching: find.textContaining('settled')),
      findsNothing,
      reason: 'the pill alone: no filler copy',
    );
  });

  testWidgets('R2: a card that says nothing of Settled has no Status, and '
      'nothing offers the Details', (tester) async {
    reads(null, says: false);
    await open(tester);

    expect(trigger, findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsNothing);
    expect(section, findsNothing);
    expect(
      client.requests,
      isNot(contains(presenceRoute)),
      reason:
          'R7: a read can never be the reason the trigger is there, so an '
          'Artifact of another server is asked nothing',
    );
  });

  testWidgets('who is here and who has read it, and the head counts them', (
    tester,
  ) async {
    reads(settled());
    readsPresence(
      viewing: [
        (who('u2'), 'viewing'),
        (who('a1', type: 'agent'), 'writing'),
      ],
      readCurrent: [(who('u3'), '2026-11-20T09:00:00.000Z')],
      readOther: [(who('u4'), '2026-11-18T09:00:00.000Z')],
    );
    await open(tester);
    expect(
      hereCount,
      findsNothing,
      reason: 'nothing is read until the surface is opened',
    );

    await openDetails(tester);
    expect(presence, findsOneWidget);
    expect(
      find.descendant(
        of: presence,
        matching: find.byWidgetPredicate(
          (w) => w is RaftSectionEyebrow && w.label == "Who's seen it",
        ),
      ),
      findsOneWidget,
    );
    // Here now first (the reader last of those), then who has read it, the
    // most recent first.
    expect(
      tester
          .widgetList<RaftListRowTitle>(
            find.descendant(
              of: presence,
              matching: find.byType(RaftListRowTitle),
            ),
          )
          .map((row) => row.text),
      ['U2', 'A1', 'You', 'U3', 'U4'],
    );
    expect(
      find.descendant(of: presence, matching: find.text('Writing…')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: presence,
        matching: find.textContaining('Updated since'),
      ),
      findsOneWidget,
      reason: 'U4 stopped before the latest version',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(hereCount).data,
      '3',
      reason: 'U2, A1 and the reader: everyone here, as Web counts them',
    );
    expect(
      tester.widget<RaftButton>(trigger).semanticLabel,
      '3 viewing · Details · 2 have seen the latest · 1 hasn\'t seen v2',
      reason: 'the words it shows first, then what it opens, then the counts',
    );
  });

  testWidgets('somebody who has only read it is nobody here: the section is '
      'there and the head says no number', (tester) async {
    reads(settled());
    readsPresence(readCurrent: [(who('u3'), '2026-11-20T09:00:00.000Z')]);
    await open(tester);
    await openDetails(tester);

    expect(presence, findsOneWidget, reason: 'U3 has read it');
    expect(
      tester
          .widgetList<RaftListRowTitle>(
            find.descendant(
              of: presence,
              matching: find.byType(RaftListRowTitle),
            ),
          )
          .map((row) => row.text),
      ['You', 'U3'],
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      hereCount,
      findsNothing,
      reason: 'the reader alone is here, so there is no count to show',
    );
    expect(
      tester.widget<RaftButton>(trigger).semanticLabel,
      startsWith('Details'),
    );
  });

  testWidgets('losing the comment session leaves the Details standing, with '
      'the pill as a plain label', (tester) async {
    reads(settled());
    readsPresence(
      viewing: [(who('u2'), 'viewing')],
      readCurrent: [(who('u3'), '2026-11-20T09:00:00.000Z')],
    );
    await open(tester);
    await openDetails(tester);
    expect(pill, findsOneWidget);
    Iterable<String> rowNames() => tester
        .widgetList<RaftListRowTitle>(
          find.descendant(
            of: presence,
            matching: find.byType(RaftListRowTitle),
          ),
        )
        .map((row) => row.text);
    expect(rowNames(), ['U2', 'You', 'U3']);

    // The session's flag goes off under the open surface. The comment
    // composer's sheet goes with it; the Details does not.
    ArtifactSession.of(w).debugSetEnabled(false);
    await tester.pumpAndSettle();

    expect(section, findsOneWidget, reason: 'the Status prose is still true');
    expect(presence, findsOneWidget);
    expect(rowNames(), ['U2', 'You', 'U3'], reason: 'and so are the rows');
    expect(pill, findsNothing, reason: 'nothing to press without a session');
    final label = find.descendant(
      of: section,
      matching: find.byType(RaftBadge),
    );
    expect(tester.widget<RaftBadge>(label).onPressed, isNull);
    expect(
      find.descendant(of: section, matching: find.text('Settled')),
      findsOneWidget,
      reason: 'the same words, as a plain label',
    );

    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(client.requests, isNot(contains(settleRoute)));
  });

  testWidgets('R4: the reader alone gets no "Who\'s seen it" at all', (
    tester,
  ) async {
    reads(settled());
    readsPresence(viewing: [(who('u1'), 'viewing')], ownReadVersion: 2);
    await open(tester);
    await openDetails(tester);

    expect(section, findsOneWidget, reason: 'Status is still there');
    expect(presence, findsNothing);
    expect(find.text("Who's seen it"), findsNothing);
    expect(hereCount, findsNothing);
  });

  testWidgets('R2: a presence read that fails leaves the section out, with '
      'no heading and no error row', (tester) async {
    reads(settled());
    client.answers[presenceRoute] = (_) =>
        RaftApiException.response('No', status: 403, body: const {});
    await open(tester);
    await openDetails(tester);

    expect(client.requests, contains(presenceRoute));
    expect(section, findsOneWidget);
    expect(presence, findsNothing);
    expect(find.text("Who's seen it"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a row opens that person and closes the surface; nobody behind '
      'it leaves the row plain text', (tester) async {
    reads(settled());
    readsPresence(
      viewing: [
        (who('u2'), 'viewing'),
        (who('u5', gone: 'deleted'), 'viewing'),
      ],
    );
    await open(tester);
    await openDetails(tester);
    expect(
      find.descendant(of: presence, matching: find.text('Deleted user')),
      findsOneWidget,
    );

    await tester.tap(find.text('Deleted user'));
    await tester.pumpAndSettle();
    expect(presence, findsOneWidget, reason: 'nothing to open, nothing opened');
    expect(w.location.profile, isNull);

    await tester.tap(find.descendant(of: presence, matching: find.text('U2')));
    await tester.pumpAndSettle();
    expect(w.location.profile?.id, 'u2');
    expect(presence, findsNothing, reason: 'and the surface closed behind it');
    expect(viewer, findsOneWidget);
  });

  for (final (size, sheet) in [
    (const Size(390, 844), true),
    (const Size(1280, 900), false),
  ]) {
    testWidgets(
      'the Details is a ${sheet ? 'sheet' : 'dialog card'} at $size',
      (tester) async {
        reads(settled());
        await open(tester, size: size);
        await openDetails(tester);

        expect(section, findsOneWidget);
        expect(find.byType(RaftSheet), sheet ? findsOneWidget : findsNothing);
      },
    );
  }

  /// The reader's own channel list: what names a discussion's conversation,
  /// and so what is listed and counted.
  void namesChannels() => w.channels = [
    RaftChannel({'id': 'c1', 'name': 'design', 'joined': true}),
  ];

  testWidgets('what links to this Artifact, in Web\'s order: the original '
      'message, then Documents, then Discussions', (tester) async {
    reads(settled());
    namesChannels();
    readsBacklinks(
      documents: [artifactCardJson(id: otherArtifact, title: 'the brief')],
      discussions: [
        links('m1', excerpt: 'saved it here', isOrigin: true),
        links('m2', excerpt: 'linked it again'),
      ],
    );
    await open(tester);
    await openDetails(tester);

    expect(backlinks, findsOneWidget);
    expect(
      find.descendant(
        of: backlinks,
        matching: find.byWidgetPredicate(
          (w) => w is RaftSectionEyebrow && w.label == 'Linked from 3',
        ),
      ),
      findsOneWidget,
      reason: 'one document and two discussions',
    );
    final origin = find.byKey(const ValueKey('artifact-backlinks-origin'));
    final documents = find.byKey(
      const ValueKey('artifact-backlinks-documents'),
    );
    final discussions = find.byKey(
      const ValueKey('artifact-backlinks-discussions'),
    );
    expect(
      tester.getTopLeft(origin).dy,
      lessThan(tester.getTopLeft(documents).dy),
    );
    expect(
      tester.getTopLeft(documents).dy,
      lessThan(tester.getTopLeft(discussions).dy),
    );
    expect(find.text('Original message'), findsOneWidget);
    expect(find.text('the brief'), findsOneWidget);
    expect(find.text('linked it again'), findsOneWidget);
  });

  testWidgets('R2: nothing links it, a refused read, and a page the reader\'s '
      'own channel list cannot name all leave the section out', (tester) async {
    reads(settled());
    readsBacklinks();
    await open(tester);
    await openDetails(tester);
    expect(client.requests, contains(backlinksRoute));
    expect(section, findsOneWidget, reason: 'Status is still there');
    expect(backlinks, findsNothing);
    expect(find.textContaining('Linked from'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    client.answers[backlinksRoute] = (_) =>
        RaftApiException.response('No', status: 403, body: const {});
    await openDetails(tester);
    expect(backlinks, findsNothing, reason: 'a refusal says nothing');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    // The page holds discussions, and the reader's list names none of them.
    readsBacklinks(
      discussions: [links('m1', conversation: 'c9')],
      discussionTotal: 12,
    );
    await openDetails(tester);
    expect(
      backlinks,
      findsNothing,
      reason: 'never an id, and never a count of what the list cannot show',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a document row opens that Artifact, and the Details is gone '
      'before it does', (tester) async {
    reads(settled());
    readsBacklinks(
      documents: [artifactCardJson(id: otherArtifact, title: 'the brief')],
    );
    await open(tester);
    await openDetails(tester);
    expect(backlinks, findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('artifact-backlinks-document-$otherArtifact')),
    );
    await tester.pumpAndSettle();

    expect(
      backlinks,
      findsNothing,
      reason: 'the surface closes before the Artifact opens (§4.C step 4)',
    );
    expect(client.requests, contains('GET /artifacts/$otherArtifact'));
  });

  testWidgets('a discussion row opens its message, and the Details is gone '
      'before it does', (tester) async {
    reads(settled());
    namesChannels();
    readsBacklinks(discussions: [links('m1')]);
    await open(tester);
    await openDetails(tester);
    final row = find.byKey(
      const ValueKey('artifact-backlinks-discussion-c1:m1'),
    );
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.textContaining('#design')),
      findsOneWidget,
      reason: 'where it is, as the reader\'s own channel list names it',
    );

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(
      backlinks,
      findsNothing,
      reason: 'the Details never stays over the conversation it jumped to',
    );
    expect(viewer, findsOneWidget);
  });

  // The Artifacts opened lately beside this conversation (Web
  // `ArtifactRecentRows`, `artifactRecentStore`): the Artifact in front is one
  // of the rows, marked and inert, which is why R5's threshold is two — with
  // one row there is nothing to switch to. Beside no conversation nothing is
  // remembered and there is no section. The list widens R7's gate: an Artifact
  // of another server says nothing of Settled and its two reads answer
  // nothing, so until there is something recent to switch to nothing offers
  // the surface at all.

  const thirdArtifact = 'pt_2a7b3c4d-5e6f-4071-8293-a4b5c6d7e8f9';
  final recentSection = find.byKey(const ValueKey('artifact-details-recent'));
  final recentAll = find.byKey(const ValueKey('artifact-recent-all'));
  Finder recentRow(String id) =>
      find.byKey(ValueKey('artifact-recent-row-${artifactLinkId(id)}'));
  Finder eyebrow(String label) => find.byWidgetPredicate(
    (widget) => widget is RaftSectionEyebrow && widget.label == label,
  );

  /// A device store the viewer can remember Artifacts in.
  Future<void> deviceStore() async {
    SharedPreferences.setMockInitialValues(const {});
    addTearDown(DevicePreferences.reset);
    await DevicePreferences.load();
  }

  /// The viewer stands beside a conversation, so what is opened here is
  /// remembered beside it. [cards] remembers the Task v2 flag the
  /// conversation's Files card needs, which is Web's `supportsSideCards`.
  Future<void> beside({String? name = 'design', bool cards = false}) async {
    await deviceStore();
    if (cards) {
      FeatureFlagMemory.write(serverRolloutMemoryScope(w), {
        ChannelSideFlags.taskV2Key: true,
      });
    }
    w
      ..channel = RaftChannel({
        'id': 'c1',
        'name': ?name,
        'type': 'channel',
        'joined': true,
      })
      ..section = 'chat';
  }

  final opening = DateTime.now().millisecondsSinceEpoch;

  /// An Artifact this person opened here [ago]. The one in front records
  /// itself, when the viewer's data lands.
  void openedHere(
    String id, {
    String title = 'the brief',
    int version = 1,
    required Duration ago,
  }) => rememberArtifactRecent(
    w,
    'c1',
    ArtifactRecentEntry(
      // The short id, as the viewer and Web's `ArtifactRecentTitle` write it.
      id: artifactLinkId(id),
      title: title,
      version: version,
      openedAt: opening - ago.inMilliseconds,
    ),
  );

  testWidgets('R5: the Artifact in front is alone in the list, so there is '
      'nothing to switch to and no section', (tester) async {
    reads(settled());
    await beside();
    await open(tester);
    await openDetails(tester);

    expect(section, findsOneWidget);
    expect(recentSection, findsNothing);
    expect(eyebrow('Recent Artifacts in #design'), findsNothing);
    expect(recallArtifactRecent(w, 'c1').map((item) => item.id), [
      artifactLinkId(artifactId),
    ], reason: 'it was remembered all the same, as Web records it');
  });

  testWidgets('R5: beside no conversation nothing is remembered and there is '
      'no section', (tester) async {
    reads(settled());
    await deviceStore();
    await open(tester);
    await openDetails(tester);

    expect(section, findsOneWidget);
    expect(recentSection, findsNothing);
    expect(
      DevicePreferences.current!.getKeys().where(
        (key) => key.startsWith(artifactRecentStoragePrefix),
      ),
      isEmpty,
      reason: 'Web remembers only where there is a conversation',
    );
  });

  testWidgets('the Artifacts opened lately here, newest first, with the one '
      'in front among them, marked and opening nothing', (tester) async {
    reads(settled());
    await beside();
    openedHere(otherArtifact, version: 3, ago: const Duration(hours: 1));
    openedHere(thirdArtifact, title: 'the plan', ago: const Duration(days: 2));
    await open(tester);
    await openDetails(tester);

    expect(recentSection, findsOneWidget);
    expect(eyebrow('Recent Artifacts in #design'), findsOneWidget);
    expect(
      tester
          .widgetList<RaftListRowTitle>(
            find.descendant(
              of: recentSection,
              matching: find.byType(RaftListRowTitle),
            ),
          )
          .map((row) => row.text),
      ['probe', 'the brief', 'the plan'],
      reason: 'most recently opened first; the viewer just opened this one',
    );
    expect(
      find.descendant(of: recentSection, matching: find.text('v3 · 1h ago')),
      findsOneWidget,
      reason: 'the version and how long ago, as the home rows say it',
    );
    expect(
      find.descendant(of: recentSection, matching: find.text('v1 · 2d ago')),
      findsOneWidget,
    );

    final current = tester.widget<RaftListRow>(recentRow(artifactId));
    expect(current.selected, isTrue, reason: 'Web marks it `aria-current`');
    expect(current.onPressed, isNull);
    await tester.tap(recentRow(artifactId));
    await tester.pumpAndSettle();
    expect(
      recentSection,
      findsOneWidget,
      reason: 'the Artifact in front opens nothing and closes nothing',
    );
  });

  testWidgets('a row opens that Artifact, and the Details is gone before it '
      'does', (tester) async {
    reads(settled());
    await beside();
    openedHere(otherArtifact, ago: const Duration(hours: 1));
    await open(tester);
    await openDetails(tester);

    await tester.tap(recentRow(otherArtifact));
    await tester.pumpAndSettle();

    expect(
      recentSection,
      findsNothing,
      reason: 'the surface closes before the Artifact opens (§4.C step 4)',
    );
    expect(client.requests, contains('GET /artifacts/$otherArtifact'));
  });

  testWidgets('R7: an Artifact of another server with nothing recent beside '
      'it is offered no Details at all', (tester) async {
    reads(null, says: false);
    await beside();
    await open(tester);

    expect(trigger, findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsNothing);
    expect(client.requests, isNot(contains(presenceRoute)));
  });

  testWidgets('R7: an Artifact of another server reaches the Details once '
      'two rows make the list a switcher', (tester) async {
    reads(null, says: false);
    await beside();
    openedHere(otherArtifact, ago: const Duration(hours: 1));
    await open(tester);

    expect(trigger, findsOneWidget);
    await openDetails(tester);

    expect(recentSection, findsOneWidget);
    expect(
      section,
      findsNothing,
      reason: 'its card says nothing of Settled, so Status is absent (R2)',
    );
    expect(presence, findsNothing);
    expect(backlinks, findsNothing);
  });

  testWidgets('the list ends with the conversation\'s Files card, where all '
      'its Artifacts are', (tester) async {
    reads(settled());
    await beside(cards: true);
    openedHere(otherArtifact, ago: const Duration(hours: 1));
    await open(tester);
    await openDetails(tester);

    expect(
      find.descendant(
        of: recentSection,
        matching: find.text('All Artifacts in #design'),
      ),
      findsOneWidget,
    );
    await tester.tap(recentAll);
    await tester.pumpAndSettle();

    expect(recentSection, findsNothing, reason: 'the surface closes first');
    expect(
      ChannelSideStore.of(w)
          .cardOpen(ChannelSideCard.files, conversationId: 'c1'),
      isTrue,
    );
  });

  testWidgets('no cards beside this conversation, no "All Artifacts" row', (
    tester,
  ) async {
    reads(settled());
    await beside();
    openedHere(otherArtifact, ago: const Duration(hours: 1));
    await open(tester);
    await openDetails(tester);

    expect(recentSection, findsOneWidget);
    expect(
      recentAll,
      findsNothing,
      reason: 'nothing would open, as Web leaves the row out without one',
    );
  });

  testWidgets('a conversation this page cannot name gets Web\'s plain '
      'heading', (tester) async {
    reads(settled());
    await beside(name: null, cards: true);
    openedHere(otherArtifact, ago: const Duration(hours: 1));
    await open(tester);
    await openDetails(tester);

    expect(eyebrow('Recent Artifacts'), findsOneWidget);
    expect(recentAll, findsNothing, reason: 'the row has no name to say');
  });

  testWidgets('a long name gives way and when they read it survives whole', (
    tester,
  ) async {
    // Web puts `min-w-0 truncate` on the name and `shrink-0` on the meta
    // (`ArtifactPresence.tsx:212-219`): the row loses the name, never when
    // they read it.
    const longName = 'Alexandrina Konstantinopoulos-Wintersmith the Third';
    reads(settled());
    readsPresence(
      viewing: [(who('u2'), 'viewing')],
      readCurrent: [
        ({...who('u3'), 'displayName': longName}, '2026-11-18T09:00:00.000Z'),
      ],
    );
    await open(tester, size: const Size(390, 844));
    await openDetails(tester);

    expect(
      tester
          .renderObject<RenderParagraph>(
            find.byKey(const ValueKey('artifact-presence-when-user:u3')),
          )
          .didExceedMaxLines,
      isFalse,
      reason: 'when they read it is laid out at its own width',
    );
    expect(
      tester
          .renderObject<RenderParagraph>(
            find.descendant(of: presence, matching: find.text(longName)),
          )
          .didExceedMaxLines,
      isTrue,
      reason: 'the name is the half that gives way',
    );
  });
}
