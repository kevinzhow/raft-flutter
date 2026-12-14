import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/artifacts/artifact_comment_marks.dart';
import 'package:raft_flutter/features/artifacts/artifact_frame_view.dart';
import 'package:raft_flutter/features/artifacts/artifact_selection_comments.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../support/fake_artifact_webview.dart';

// #406: what the frame tells the page about the comments on it, and what it
// hears back. The page draws the marks itself (Porthole 0.23.0
// `annotations.show` / `focus`); Dart only says which ones.

void main() {
  const id = 'pt_db491d86-6156-4fe1-a742-01890ddbfffe';
  const domain = 'artifacts.localhost:18787';
  const content =
      'http://w-db491d86-6156-4fe1-a742-01890ddbfffe.artifacts.localhost:18787';
  final app = Uri.parse('http://localhost:15194');
  Map<String, Object?> location() => {
    'url': '$content/__porthole/f/x/?ticket=a',
    'origin': content,
    'door': {'url': '$content/__porthole/door?ticket=a'},
  };

  Map<String, Object?> anchor(String quote) => {
    'kind': 'text',
    'label': quote,
    'selectors': [
      {'type': 'TextQuoteSelector', 'exact': quote},
    ],
  };

  ArtifactCommentMark mark(String id, {int? count = 1, bool draft = false}) =>
      ArtifactCommentMark(
        id: id,
        anchor: anchor('passage $id'),
        count: draft ? null : count,
        draft: draft,
      );

  late ArtifactFrameController frame;
  late List<ArtifactAnnotationReport> selections;
  late List<ArtifactMarkReport> fromPage;

  setUp(() {
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    frame = ArtifactFrameController();
    selections = [];
    fromPage = [];
  });

  Widget view({
    Key? key,
    List<ArtifactCommentMark> marks = const [],
    ({String id, int key})? focused,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: ArtifactFrameView(
      key: key,
      artifactId: id,
      version: 1,
      title: 'probe',
      appOrigin: app,
      contentDomain: domain,
      allowLoopback: true,
      firstLocation: location(),
      locate: () async => location(),
      host: ArtifactFrameHost(
        openLink: (_) async => true,
        copyText: (_) async => true,
        comments: (_) async => false,
        confirm: (_, _, _) async => true,
      ),
      hostScript: () async => '/* host */',
      controller: frame,
      marks: marks,
      focusedMark: focused,
      onAnnotation: selections.add,
      onMarkReport: fromPage.add,
    ),
  );

  String nonce() =>
      RegExp(r'data-bridge-nonce="([^"]+)"')
          .firstMatch(FakeArtifactWebView.html!)!
          .group(1)!;

  void send(String type, Object? detail) => FakeArtifactWebView.post(
    jsonEncode({'nonce': nonce(), 'type': type, 'detail': detail}),
  );

  Future<void> mount(
    WidgetTester tester, {
    Key? key,
    List<ArtifactCommentMark> marks = const [],
    ({String id, int key})? focused,
  }) async {
    await tester.pumpWidget(view(key: key, marks: marks, focused: focused));
    await tester.pump();
    await tester.pump();
  }

  Future<void> ready(WidgetTester tester) async {
    send('ready', {});
    await tester.pump();
    send('initialized', null);
    send('outcome', {'state': 'loaded'});
    await tester.pump();
    await tester.pump();
  }

  List<String> calls() => FakeArtifactWebView.scripts
      .where((script) => script.startsWith('RaftArtifactHost.annotations('))
      .toList();

  const noFocus = <String>[];

  testWidgets('the page is shown the marks once its display is mounted, not '
      'before', (tester) async {
    await mount(tester, marks: [mark('c1', count: 2)]);
    expect(calls(), isEmpty, reason: 'nothing is mounted yet');
    await ready(tester);
    expect(calls(), [
      'RaftArtifactHost.annotations("show", '
          '[{"id":"c1","anchor":{"kind":"text","label":"passage c1",'
          '"selectors":[{"type":"TextQuoteSelector","exact":"passage c1"}]},'
          '"count":2}])',
    ]);
  });

  testWidgets('a page with no comments is told nothing', (tester) async {
    await mount(tester);
    await ready(tester);
    expect(calls(), isEmpty);
  });

  testWidgets('a comment added, deleted, resolved or reopened while the page '
      'is open changes the marks; an unchanged set is not sent again', (
    tester,
  ) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    expect(calls().length, 1);

    // The same marks again (a refresh that changed nothing).
    await tester.pumpWidget(view(marks: [mark('c1')]));
    await tester.pump();
    expect(calls().length, 1, reason: 'nothing changed');

    // A comment was added to the thread, and another thread came in.
    await tester.pumpWidget(view(marks: [mark('c1', count: 2), mark('c2')]));
    await tester.pump();
    expect(calls().length, 2);
    expect(calls().last, allOf(contains('"count":2'), contains('"id":"c2"')));

    // Both resolved, or deleted: the page is told to draw none.
    await tester.pumpWidget(view());
    await tester.pump();
    expect(calls().last, 'RaftArtifactHost.annotations("show", [])');
  });

  testWidgets("a new run of the frame is given the marks again: Porthole's "
      'page forgot them', (tester) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    expect(calls().length, 1);
    send('initialized', null);
    await tester.pump();
    await tester.pump();
    expect(calls().length, 2, reason: 'the reloaded page is marked again');
    expect(calls().last, contains('"id":"c1"'));
  });

  testWidgets('the comment the reader chose in the list is focused, after the '
      'marks it belongs to', (tester) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    await tester.pumpWidget(
      view(marks: [mark('c1')], focused: (id: 'c1', key: 1)),
    );
    await tester.pump();
    expect(calls().last, 'RaftArtifactHost.annotations("focus", "c1")');
    expect(
      calls().length,
      2,
      reason: 'the marks were already shown, so only the focus goes',
    );
  });

  testWidgets('a comment with no mark on this page is never focused: Porthole '
      'refuses an id it was not shown', (tester) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    await tester.pumpWidget(
      view(marks: [mark('c1')], focused: (id: 'elsewhere', key: 1)),
    );
    await tester.pump();
    expect(calls().where((call) => call.contains('"focus"')), noFocus);
  });

  testWidgets('the same comment chosen again jumps to it again', (
    tester,
  ) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    await tester.pumpWidget(
      view(marks: [mark('c1')], focused: (id: 'c1', key: 1)),
    );
    await tester.pump();
    await tester.pumpWidget(
      view(marks: [mark('c1')], focused: (id: 'c1', key: 1)),
    );
    await tester.pump();
    expect(calls().where((call) => call.contains('"focus"')).length, 1);
    await tester.pumpWidget(
      view(marks: [mark('c1')], focused: (id: 'c1', key: 2)),
    );
    await tester.pump();
    expect(calls().where((call) => call.contains('"focus"')).length, 2);
  });

  testWidgets('a new run of the frame is focused again on the comment the '
      'reader chose: the reloaded page is at the top', (tester) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    await tester.pumpWidget(
      view(marks: [mark('c1')], focused: (id: 'c1', key: 1)),
    );
    await tester.pump();
    expect(calls().where((call) => call.contains('"focus"')).length, 1);

    // The page ran again (a retry, a reload for an expired view): it draws neither
    // the marks nor the reader's place, so both go again. #403's `frameGone` drops
    // the selection on the same report.
    send('initialized', null);
    await tester.pump();
    await tester.pump();
    expect(calls().where((call) => call.contains('"show"')).length, 2);
    expect(
      calls().where((call) => call.contains('"focus"')).length,
      2,
      reason:
          'the chosen comment is still chosen, and the new page is at the top',
    );
    expect(calls().last, 'RaftArtifactHost.annotations("focus", "c1")');
  });

  testWidgets('a frame mounted again on the controller the viewer keeps '
      'tells its page nothing before that page runs', (tester) async {
    const v2 = ValueKey('v2'), v1 = ValueKey('v1');
    await mount(tester, key: v2, marks: [mark('c1')]);
    await ready(tester);
    expect(calls(), hasLength(1));

    // Another version (or file, or a retry): a new frame on the same
    // controller, which counted the last frame's run. The viewer rebuilds it
    // on each status the frame reports, before the new page has run.
    const chosen = (id: 'c1', key: 1);
    await mount(tester, key: v1, marks: [mark('c1')], focused: chosen);
    await tester.pumpWidget(
      view(key: v1, marks: [mark('c1')], focused: chosen),
    );
    await tester.pump();
    expect(calls(), hasLength(1), reason: 'the new page has not run yet');

    await ready(tester);
    expect(calls().skip(1), [
      startsWith('RaftArtifactHost.annotations("show", [{"id":"c1"'),
      'RaftArtifactHost.annotations("focus", "c1")',
    ]);
  });

  testWidgets('a mark clicked in the page, and where the page found them, '
      'come back; a selection still goes to the selection', (tester) async {
    await mount(tester, marks: [mark('c1')]);
    await ready(tester);
    send('annotation', {
      'type': 'activated',
      'id': 'c1',
      'rect': {'x': 220.3, 'y': 78.3, 'width': 32.3, 'height': 18},
    });
    send('annotation', {
      'type': 'anchored',
      'results': [
        {
          'id': 'c1',
          'state': 'attached',
          'rect': {'x': 8, 'y': 78, 'width': 206, 'height': 17},
        },
        {'id': 'c-gone', 'state': 'orphaned'},
      ],
      'scroll': {'x': 0, 'y': 0},
    });
    await tester.pump();
    expect(fromPage.map((report) => report.runtimeType.toString()), [
      'ArtifactMarkActivated',
      'ArtifactMarkPlaces',
    ]);
    expect((fromPage.first as ArtifactMarkActivated).id, 'c1');
    expect((fromPage.last as ArtifactMarkPlaces).found, {
      'c1': true,
      'c-gone': false,
    });
    expect(selections, isEmpty, reason: 'neither is a selection report');

    send('annotation', {'type': 'unselected'});
    await tester.pump();
    expect(selections.single, isA<ArtifactUnselectedReport>());
    expect(fromPage.length, 2, reason: 'a selection is no mark report');
  });
}
