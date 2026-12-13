import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../support/artifact_fake_client.dart';
import '../support/fake_artifact_webview.dart';

// #403: comment on a text selection or a picked block in an HTML, Markdown or PDF Artifact's
// frame, as Web v1.45 does (ArtifactReviewContext, ArtifactSelectionComposer,
// ArtifactPhoneTalkBar's quote strip). The page's reports are Porthole 0.23.0's, as the frame
// host sent them in headless Chromium (tool/artifact-porthole-host/check.mjs).

const _comments = '/artifacts/$artifactId/comments';
const _drafts = '/artifacts/$artifactId/review/drafts';

const _textAnchor = {
  'kind': 'text',
  'selectors': [
    {
      'type': 'TextQuoteSelector',
      'exact': 'Plain words to select',
      'prefix': 'AAAAAAAAAAAAAAOur roadmapPricing',
    },
    {'type': 'TextPositionSelector', 'start': 73, 'end': 94},
    {'type': 'CssSelector', 'value': '#plain'},
  ],
  'label': 'Plain words to select',
  'context': {
    'headings': ['Pricing'],
  },
};

const _selectedText = {
  'type': 'selected',
  'anchor': _textAnchor,
  'rect': {'x': 8, 'y': 134.8125, 'width': 132.875, 'height': 17},
  'lastLineDocumentRect': {
    'x': 8,
    'y': 134.8125,
    'width': 132.875,
    'height': 17,
  },
  'scroll': {'x': 0, 'y': 0},
  'place': {
    'scroll': {'x': 0, 'y': 0},
  },
};

const _blockAnchor = {
  'kind': 'element',
  'selectors': [
    {'type': 'CssSelector', 'value': '#plans'},
  ],
  'label': 'h2#plans Plans',
  'context': {
    'headings': ['Pricing', 'Plans'],
  },
};

const _pickedBlock = {
  'type': 'selected',
  'anchor': _blockAnchor,
  'rect': {'x': 20, 'y': 300, 'width': 400, 'height': 30},
  'pointDocument': {'x': 40, 'y': 310},
  'scroll': {'x': 0, 'y': 0},
  'place': {
    'page': './probe.html',
    'hash': '#plans',
    'scroll': {'x': 0, 'y': 0},
  },
};

Map<String, Object?> _posted(Object? input) => {
  ...input! as Map<String, Object?>,
  'id': 'c-new',
  'author': artifactActor(),
  'createdAt': '2026-12-13T03:00:00Z',
  'editedAt': null,
  'deletedAt': null,
  'resolvedAt': null,
  'resolvedBy': null,
};

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;

  setUp(() {
    FakeArtifactWebView.reset();
    WebViewPlatform.instance = FakeArtifactWebView();
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
    client.answers['GET /artifacts/$artifactId'] = (_) => artifactViewerJson();
    client.answers['GET $_comments'] = (_) => {
      'comments': [],
      'olderCursor': null,
    };
    client.answers['GET $_drafts'] = (_) => {'drafts': []};
    client.answers['POST $_comments'] = (input) => {
      'comment': _posted(input),
      'notified': [],
    };
    client.answers['POST $_drafts'] = (input) => {
      'draft': {..._posted(input), 'id': 'd-new'},
    };
  });

  tearDown(() async {
    w.dispose();
    await client.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    required TargetPlatform platform,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final voiceOver = ValueNotifier(false);
    addTearDown(voiceOver.dispose);
    final phone = size.width < 768;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: platform),
        builder: (context, child) => RaftToastHost(child: child!),
        home: Scaffold(
          body: ArtifactWorkspaceViewer(
            session: ArtifactSession.of(w),
            target: const ArtifactLinkTarget(artifactId),
            page: phone,
            onClose: () {},
            operatingSystem: platform == TargetPlatform.android
                ? 'android'
                : 'macos',
            voiceOver: voiceOver,
            hostScript: () async => '/* host */',
            openExternal: (_) async => true,
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  void send(String type, Object? detail) {
    final nonce = RegExp(r'data-bridge-nonce="([^"]+)"')
        .firstMatch(FakeArtifactWebView.html!)!
        .group(1)!;
    FakeArtifactWebView.post(
      jsonEncode({'nonce': nonce, 'type': type, 'detail': detail}),
    );
  }

  Future<void> load(WidgetTester tester) async {
    send('ready', {});
    await tester.pump();
    send('initialized', null);
    send('outcome', {'state': 'loaded'});
    await tester.pump();
    await tester.pump();
  }

  Future<void> report(WidgetTester tester, Map<String, Object?> detail) async {
    send('annotation', detail);
    await tester.pump();
    await tester.pump();
  }

  Iterable<String> annotationCalls() => FakeArtifactWebView.scripts.where(
    (script) => script.startsWith('RaftArtifactHost.annotations('),
  );

  Map<String, Object?> sentTarget(String key) =>
      (client.bodies[key]! as Map)['target']! as Map<String, Object?>;

  final strip = find.byKey(const ValueKey('artifact-phone-selection-quote'));
  final commentNow = find.byKey(const ValueKey('artifact-review-comment-now'));
  final box = find.byKey(const ValueKey('artifact-review-composer'));
  final input = find.byKey(const ValueKey('artifact-comment-input'));
  final send_ = find.byKey(const ValueKey('artifact-comment-send'));
  final saveDraft = find.byKey(const ValueKey('artifact-comment-save-draft'));
  final clearSelection = 'RaftArtifactHost.annotations("clearSelection", null)';

  group('on a phone', () {
    testWidgets('a settled selection shows in the quote strip; Comment opens '
        'the box with the quote and posts the annotation anchor', (
      tester,
    ) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      expect(annotationCalls(), [
        'RaftArtifactHost.annotations("start", {"elements":false,"text":true})',
      ], reason: 'touch: text only, never a pick');

      await report(tester, _selectedText);
      expect(strip, findsOneWidget);
      expect(
        find.descendant(
          of: strip,
          matching: find.text('Plain words to select'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(strip, findsNothing);
      expect(box, findsOneWidget);
      expect(
        find.descendant(of: box, matching: find.text('Plain words to select')),
        findsOneWidget,
      );

      await tester.enterText(input, 'Is this the final price?');
      await tester.pump();
      await tester.tap(send_);
      await tester.pumpAndSettle();
      expect(sentTarget('POST $_comments'), {
        'scope': 'file',
        'path': 'probe.html',
        'anchor': {'type': 'annotation', 'data': _textAnchor},
      });
      expect(
        (client.bodies['POST $_comments']! as Map).containsKey('place'),
        isFalse,
        reason: 'a scroll alone is no place',
      );
      expect(box, findsNothing);
      expect(annotationCalls(), contains(clearSelection));
    });

    testWidgets('Save draft keeps the anchor on the review draft', (
      tester,
    ) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Later');
      await tester.pump();
      await tester.tap(saveDraft);
      await tester.pumpAndSettle();
      expect(sentTarget('POST $_drafts')['anchor'], {
        'type': 'annotation',
        'data': _textAnchor,
      });
      expect(client.requests, isNot(contains('POST $_comments')));
      expect(box, findsNothing);
    });

    testWidgets('the selection cleared in the page, or ×, takes the strip '
        'away', (tester) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      await report(tester, {'type': 'unselected'});
      expect(strip, findsNothing);
      await report(tester, _selectedText);
      await tester.tap(
        find.descendant(
          of: strip,
          matching: find.byKey(
            const ValueKey('artifact-review-clear-selection'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(strip, findsNothing);
      expect(annotationCalls().last, clearSelection);
    });

    // Android 17, WebView 145: the page's frame moved under a new parent while the long-press
    // that selected was still down, and Flutter's platform view dropped the rest of that touch;
    // the WebView, its selection never ended, took no touch after it.
    final page = find.byKey(const ValueKey('fake-artifact-webview'));

    testWidgets('a selection that comes while a finger is on the page '
        'leaves the page where it is, and the page hears the finger lift', (
      tester,
    ) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      final before = tester.getRect(page);
      final press = await tester.startGesture(tester.getCenter(page));
      await report(tester, _selectedText);
      expect(strip, findsOneWidget);
      expect(tester.getRect(page), before);
      await press.up();
      await tester.pump();
      expect(FakeArtifactWebView.touches, ['down', 'up']);
    });

    testWidgets('the tap that clears the selection leaves the page where it '
        'is, and the page hears it lift', (tester) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      expect(strip, findsOneWidget);
      final before = tester.getRect(page);
      final tap = await tester.startGesture(tester.getCenter(page));
      await report(tester, {'type': 'unselected'});
      expect(strip, findsNothing);
      expect(tester.getRect(page), before);
      await tap.up();
      await tester.pump();
      expect(FakeArtifactWebView.touches, ['down', 'up']);
    });
  });

  group('with a pointer', () {
    const desktop = Size(1280, 900);

    testWidgets('Comment beside the selection opens the card; Escape closes '
        'it and takes the page\'s selection', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await report(tester, _selectedText);
      expect(strip, findsNothing);
      expect(commentNow, findsOneWidget);
      await tester.tap(commentNow);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: box,
          matching: find.text('“Plain words to select”'),
        ),
        findsOneWidget,
      );
      // Web ArtifactComposeCard sits in the popover's p-3: the quote is inset, not on the edge.
      final quote = tester.getRect(
        find.byKey(const ValueKey('artifact-review-quote')),
      );
      expect(quote.left - tester.getRect(box).left, greaterThanOrEqualTo(12));
      expect(quote.top - tester.getRect(box).top, greaterThanOrEqualTo(12));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(annotationCalls().last, clearSelection);
      expect(
        find.byType(ArtifactWorkspaceViewer),
        findsOneWidget,
        reason: 'Escape closed the card, not the viewer',
      );
    });

    testWidgets('comment mode picks a block: its card opens at once and posts '
        'the element anchor with its page place', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await tester.tap(find.byKey(const ValueKey('artifact-review-toggle')));
      await tester.pump();
      expect(
        annotationCalls().last,
        'RaftArtifactHost.annotations("start", {"elements":true,"text":false})',
      );
      await report(tester, _pickedBlock);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: box, matching: find.text('h2#plans Plans')),
        findsOneWidget,
      );
      expect(
        annotationCalls().last,
        'RaftArtifactHost.annotations("stop", null)',
        reason: 'no pick while the box is open',
      );
      await tester.enterText(input, 'Rename this plan');
      await tester.pump();
      await tester.tap(send_);
      await tester.pumpAndSettle();
      expect(sentTarget('POST $_comments')['anchor'], {
        'type': 'annotation',
        'data': _blockAnchor,
      });
      expect((client.bodies['POST $_comments']! as Map)['place'], {
        'page': './probe.html',
        'hash': '#plans',
      });
      expect(
        annotationCalls().last,
        'RaftArtifactHost.annotations("start", {"elements":true,"text":false})',
        reason: 'the box gone, the next block can be picked',
      );
    });
  });

  testWidgets('a reader who may not comment gets no selection and no ask', (
    tester,
  ) async {
    client.answers['GET /artifacts/$artifactId'] = (_) => {
      ...artifactViewerJson(),
      'capabilities': {'comment': false},
    };
    await open(tester, platform: TargetPlatform.android);
    await load(tester);
    await report(tester, _selectedText);
    expect(annotationCalls(), isEmpty);
    expect(strip, findsNothing);
    expect(box, findsNothing);
  });

  testWidgets('Markdown and PDF pages are asked for text with a pointer too', (
    tester,
  ) async {
    for (final kind in ['markdown', 'pdf']) {
      FakeArtifactWebView.reset();
      client.answers['GET /artifacts/$artifactId'] = (_) => artifactViewerJson(
        card: artifactCardJson(kind: kind),
        files: [
          {
            'path': kind == 'pdf' ? 'probe.pdf' : 'probe.md',
            'kind': kind,
            'sizeBytes': 10,
            'entry': true,
          },
        ],
      );
      await open(
        tester,
        platform: TargetPlatform.macOS,
        size: const Size(1280, 900),
      );
      await load(tester);
      expect(annotationCalls(), [
        'RaftArtifactHost.annotations("start", {"elements":false,"text":true})',
      ], reason: kind);
      expect(
        find.byKey(const ValueKey('artifact-review-toggle')),
        findsNothing,
        reason: '$kind has no block to pick',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
