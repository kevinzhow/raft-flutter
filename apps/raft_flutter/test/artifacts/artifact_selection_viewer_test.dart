import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_session.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

/// How long what a page's report put on screen takes no press (Web `PAGE_COMMENT_ARM_MS`).
const _arming = Duration(milliseconds: 500);

/// The viewer's own focus node (its `Focus(autofocus: true)` around the whole viewer): where the
/// focus is while the person is reading, and after Raft's own chrome gave it back.
FocusNode viewerFocusNode(WidgetTester tester) => tester
    .widgetList<Focus>(
      find.descendant(
        of: find.byType(CallbackShortcuts),
        matching: find.byType(Focus),
      ),
    )
    .firstWhere((node) => node.autofocus && node.focusNode != null)
    .focusNode!;

/// Every row on screen that does not fit what it was given, named by what built it: Flutter's
/// debug overflow stripes (artifact_dashboard_phone_overflow_test.dart uses the same walk).
List<String> overflowing() {
  final found = <String>[];
  void visit(RenderObject object) {
    if (object is RenderFlex &&
        object.toStringShallow().contains('OVERFLOWING')) {
      final creator = object.debugCreator;
      found.add(
        creator is DebugCreator
            ? creator.element.debugGetCreatorChain(8)
            : '$object',
      );
    }
    object.visitChildren(visit);
  }

  final root = WidgetsBinding.instance.rootElement?.renderObject;
  if (root != null) visit(root);
  return found;
}

/// The page's words as Web's `PageText` shows them (`<bdi dir="auto">`).
String isolated(String text) => '\u2068$text\u2069';

void main() {
  late ArtifactFakeClient client;
  late WorkspaceController w;

  /// How often the viewer was asked to close (`onClose`): Escape on a card never asks.
  var closed = 0;

  setUpAll(() => SharedPreferences.setMockInitialValues({}));

  setUp(() async {
    closed = 0;
    // The box keeps unsent words on this device: the card's × is the one thing that drops them.
    SharedPreferences.setMockInitialValues({});
    DevicePreferences.adopt(await SharedPreferences.getInstance());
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
    DevicePreferences.reset();
    w.dispose();
    await client.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    required TargetPlatform platform,
    Size size = const Size(390, 844),
    bool inline = false,
    List<Widget> headerActions = const [],
    double? panelWidth,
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
          body: Builder(
            builder: (context) {
              final viewer = ArtifactWorkspaceViewer(
                session: ArtifactSession.of(w),
                target: const ArtifactLinkTarget(artifactId),
                conversationId: panelWidth == null ? null : 'c1',
                page: phone && !inline,
                inline: inline,
                onClose: () => closed++,
                operatingSystem: platform == TargetPlatform.android
                    ? 'android'
                    : 'macos',
                voiceOver: voiceOver,
                hostScript: () async => '/* host */',
                openExternal: (_) async => true,
                headerActions: headerActions,
              );
              final width = panelWidth;
              if (width == null) return viewer;
              // A desktop window's side panel, as channel_side_area draws it: the column's
              // width, a frame whose border takes none, the viewer at its edges.
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(child: SizedBox()),
                  SizedBox(
                    width: width,
                    child: RaftSidePanelFrame(
                      placement: RaftSidePanelPlacement.docked,
                      child: RaftPanelHeaderChrome(
                        actions: const [],
                        child: viewer,
                      ),
                    ),
                  ),
                ],
              );
            },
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

  /// A report from the page, its UI armed from the frame it appears in (Web `useArmed`).
  Future<void> armingReport(
    WidgetTester tester,
    Map<String, Object?> detail,
  ) async {
    send('annotation', detail);
    await tester.pump();
    await tester.pump();
  }

  /// A report, and the arming waited out: a person's press lands after it.
  Future<void> report(WidgetTester tester, Map<String, Object?> detail) async {
    await armingReport(tester, detail);
    await tester.pump(_arming);
  }

  /// What the frame asked the page to report, and the selections it took away: the
  /// comments' own marks (#406, `show` and `focus`) are not this feature's.
  Iterable<String> annotationCalls() => FakeArtifactWebView.scripts.where(
    (script) =>
        script.startsWith('RaftArtifactHost.annotations(') &&
        !script.contains('annotations("show"') &&
        !script.contains('annotations("focus"'),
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
          matching: find.text(isolated('Plain words to select')),
        ),
        findsOneWidget,
      );

      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(strip, findsNothing);
      expect(box, findsOneWidget);
      expect(
        find.descendant(
          of: box,
          matching: find.text(isolated('Plain words to select')),
        ),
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

    testWidgets('Escape with the box open closes the box, never the viewer, '
        'and the words stay for the next time it opens (B1)', (tester) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Half a thought');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(closed, 0, reason: 'the key never reached the viewer');
      expect(
        find.byKey(const ValueKey('fake-artifact-webview')),
        findsOneWidget,
      );
      // Web artifactDismissLayer: Raft's own Escape closes the box and keeps its words on this
      // device; only the box's × drops them.
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(find.text('Half a thought'), findsOneWidget);
    });

    testWidgets('\u00d7 drops the words kept for the box: the same words '
        'selected again open an empty one (B2)', (tester) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Cancelled private note');
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('artifact-review-comment-cancel')),
      );
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(box, findsOneWidget);
      expect(find.text('Cancelled private note'), findsNothing);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    });

    testWidgets('a restored draft is the person\'s own words: a new selection '
        'leaves the box where it is (B2)', (tester) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Kept words');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await report(tester, _selectedText);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(find.text('Kept words'), findsOneWidget);
      // The page reports another selection: the box with the person's words stays on the one
      // it was opened for (Web `composerHasOwnText`).
      await report(tester, {
        ..._selectedText,
        'anchor': {..._textAnchor, 'label': 'Something else'},
      });
      expect(box, findsOneWidget);
      expect(find.text('Kept words'), findsOneWidget);
    });

    testWidgets('a new run of the page takes the strip with it, and the same '
        'words selected in the new one are a new selection (B3)', (
      tester,
    ) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await report(tester, _selectedText);
      expect(strip, findsOneWidget);
      send('initialized', null);
      await tester.pump();
      await tester.pump();
      expect(strip, findsNothing, reason: 'the page that reported it is gone');
      await report(tester, _selectedText);
      expect(strip, findsOneWidget);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(box, findsOneWidget, reason: 'the new run\'s selection opens');
    });

    testWidgets('what the page put on screen takes no press for its first '
        '500 ms; the press after it opens the box and the keyboard (B4)', (
      tester,
    ) async {
      await open(tester, platform: TargetPlatform.android);
      await load(tester);
      await armingReport(tester, _selectedText);
      expect(strip, findsOneWidget);
      await tester.tap(
        find.descendant(of: strip, matching: commentNow),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(box, findsNothing, reason: 'armed: the press is absorbed');
      await tester.pump(_arming);
      await tester.tap(find.descendant(of: strip, matching: commentNow));
      await tester.pumpAndSettle();
      expect(box, findsOneWidget);
      expect(
        tester.widget<TextField>(input).focusNode!.hasFocus,
        isTrue,
        reason: 'the person\'s own tap focuses at once (iOS keyboard)',
      );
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
          matching: find.text('“${isolated('Plain words to select')}”'),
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
        find.descendant(
          of: box,
          matching: find.text(isolated('h2#plans Plans')),
        ),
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

  group('with a pointer: Escape, another file, a picked block', () {
    const desktop = Size(1280, 900);

    testWidgets('Escape on the Comment button takes the selection and leaves '
        'the words the page has highlighted (B1)', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await report(tester, _selectedText);
      expect(commentNow, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(commentNow, findsNothing);
      expect(closed, 0);
      expect(
        annotationCalls(),
        isNot(contains(clearSelection)),
        reason: 'Web `clearSelection`: the page keeps its own selection',
      );
    });

    testWidgets('Comment comes after the last line of a selection over '
        'several lines, not at the corner of its box (nit 4)', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      // Three lines of words: the whole box runs to the widest line (x 8..600), the last line
      // ends at x 200, 1136 down the page with 1000 of it scrolled past.
      await report(tester, {
        ..._selectedText,
        'rect': {'x': 8, 'y': 100, 'width': 592, 'height': 54},
        'lastLineDocumentRect': {'x': 8, 'y': 1136, 'width': 192, 'height': 18},
        'scroll': {'x': 0, 'y': 1000},
      });
      final frame = tester.getRect(find.byType(CustomSingleChildLayout));
      expect(commentNow, findsOneWidget);
      // Within the button's own padding of the line's end: the box's end is 400 px further.
      expect(
        tester.getTopRight(commentNow).dx,
        closeTo(frame.left + 200, 8),
        reason:
            'Web `selectionPlace`: the end of the last line, not of the box',
      );
      expect(
        tester.getTopLeft(commentNow).dy,
        closeTo(frame.top + 154 + RaftSpace.x1, 8),
        reason: 'just under that line',
      );
    });

    testWidgets('Escape with the card open and the focus on the viewer closes '
        'the card, never the viewer (B1)', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await report(tester, _selectedText);
      await tester.tap(commentNow);
      await tester.pumpAndSettle();
      expect(box, findsOneWidget);
      // The focus where Raft's own chrome leaves it, not in the card: Web's `escapeTopCard`
      // closes the card on top wherever in the surface the focus is.
      viewerFocusNode(tester).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(closed, 0);
    });

    // The press in the card that took the focus from the input is the real case behind B1: on a
    // desktop a TextField gives the focus up on a press outside it, and the key has to keep
    // finding the viewer's own Escape (Web `escapeTopCard`, artifactDismissLayer 11-18, 61-64).
    for (final inline in [false, true]) {
      testWidgets('a press on the card\'s quote takes the focus from the input; '
          'Escape still closes the card and keeps its words '
          '(${inline ? 'inline' : 'full page'}, B1)', (tester) async {
        await open(
          tester,
          platform: TargetPlatform.macOS,
          size: inline ? const Size(480, 900) : desktop,
          inline: inline,
        );
        await load(tester);
        await report(tester, _selectedText);
        await tester.tap(commentNow);
        await tester.pumpAndSettle();
        expect(box, findsOneWidget);
        await tester.enterText(input, 'Half a thought');
        await tester.pump();
        expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
        await tester.tap(
          find.byKey(const ValueKey('artifact-review-quote')),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(input).focusNode!.hasFocus,
          isFalse,
          reason: 'the press outside the input unfocused it',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(box, findsNothing, reason: 'the card on top went first');
        expect(closed, 0);
        expect(
          find.byKey(const ValueKey('fake-artifact-webview')),
          findsOneWidget,
          reason: 'Escape closed the card, not the viewer',
        );
        // The card took the focus with it and left it on the viewer, so the next Escape is the
        // viewer's own (Web: the dismissal layer hands the surface back).
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(closed, 1);
        // Escape keeps the words on this device: only the card's × drops them.
        await report(tester, _selectedText);
        await tester.tap(commentNow);
        await tester.pumpAndSettle();
        expect(find.text('Half a thought'), findsOneWidget);
      });
    }

    testWidgets('another file takes the selection with it, and the Escape '
        'after it closes the files panel (B3)', (tester) async {
      client.answers['GET /artifacts/$artifactId'] = (_) => artifactViewerJson(
        files: [
          {
            'path': 'probe.html',
            'kind': 'html',
            'sizeBytes': 3780,
            'entry': true,
          },
          {'path': 'notes.md', 'kind': 'markdown', 'sizeBytes': 20},
        ],
      );
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await report(tester, _selectedText);
      expect(commentNow, findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('artifact-viewer-menu-trigger')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();
      final panel = find.byKey(const ValueKey('artifact-files-panel'));
      expect(panel, findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('artifact-files-row-notes.md')),
      );
      await tester.pumpAndSettle();
      expect(commentNow, findsNothing, reason: 'another page, no selection');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        panel,
        findsNothing,
        reason: 'the selection made in the file before it took no Escape',
      );
      expect(closed, 0);
    });

    testWidgets('a picked block\'s card takes no press and no focus for its '
        'first 500 ms, then focuses itself (B4)', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await tester.tap(find.byKey(const ValueKey('artifact-review-toggle')));
      await tester.pump();
      await armingReport(tester, _pickedBlock);
      expect(box, findsOneWidget);
      expect(
        tester.widget<TextField>(input).focusNode!.hasFocus,
        isFalse,
        reason: 'a report may not take the keyboard',
      );
      // The card's ×, enabled: only the arming keeps the press from closing it.
      await tester.tap(
        find.byKey(const ValueKey('artifact-review-comment-cancel')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(box, findsOneWidget, reason: 'the press went to nothing');
      await tester.pump(_arming);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(input).focusNode!.hasFocus,
        isTrue,
        reason: 'armed no longer: the box takes the focus (Web autoFocusKey)',
      );
    });

    testWidgets('while the card is armed, a press on the page away from it '
        'reaches the page (R2 review, B1)', (tester) async {
      await open(tester, platform: TargetPlatform.macOS, size: desktop);
      await load(tester);
      await tester.tap(find.byKey(const ValueKey('artifact-review-toggle')));
      await tester.pump();
      await armingReport(tester, _pickedBlock);
      expect(box, findsOneWidget);
      final card = tester.getRect(box);
      final page = tester.getRect(
        find.byKey(const ValueKey('fake-artifact-webview')),
      );
      final away = Offset(page.right - 40, page.bottom - 40);
      expect(card.contains(away), isFalse);
      FakeArtifactWebView.touches.clear();
      final press = await tester.startGesture(away);
      await press.up();
      await tester.pump();
      expect(FakeArtifactWebView.touches, [
        'down',
        'up',
      ], reason: 'only the card is held for its first 500 ms, not the frame');
      await tester.pump(_arming);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('comment mode is in the \u22ef menu where the head has no room '
      'for its toggle (nit 1)', (tester) async {
    await open(
      tester,
      platform: TargetPlatform.macOS,
      size: const Size(420, 900),
      inline: true,
    );
    await load(tester);
    expect(
      find.byKey(const ValueKey('artifact-review-toggle')),
      findsNothing,
      reason: 'the head folded it away',
    );
    await tester.tap(
      find.byKey(const ValueKey('artifact-viewer-menu-trigger')),
    );
    await tester.pumpAndSettle();
    final entry = find.text('Comment');
    expect(entry, findsOneWidget);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(
      annotationCalls().last,
      'RaftArtifactHost.annotations("start", {"elements":true,"text":false})',
      reason: 'comment mode is on: the page picks a block',
    );
  });

  // The side panel's own width on a desktop, with the host's Expand beside the viewer's own
  // actions: the head there has no room for comment mode's toggle either, and said otherwise it
  // paints Flutter's overflow stripes over the title (CodexMac's macOS check of #403, R4).
  for (final (name, comments) in [('no comments', 0), ('a comment count', 4)]) {
    testWidgets('the 480 px side panel head folds comment mode away and fits, '
        'with $name (nit 1)', (tester) async {
      client.answers['GET $_comments'] = (_) => {
        'comments': [
          for (var i = 0; i < comments; i++)
            {
              'id': 'c$i',
              'createdAt': '2026-12-13T03:00:00Z',
              'resolvedAt': null,
              'author': artifactActor(),
              'body': [
                {'type': 'text', 'text': 'A comment'},
              ],
              'target': {'scope': 'artifact'},
              'version': 1,
              'replyTo': null,
            },
        ],
        'olderCursor': null,
      };
      await open(
        tester,
        platform: TargetPlatform.macOS,
        size: const Size(480, 900),
        inline: true,
        headerActions: [
          raftConversationHeaderToggle(
            key: const ValueKey('inline-artifact-expand'),
            glyph: RaftGlyph.maximize2,
            label: 'Expand',
            pressed: false,
            onPressed: () {},
            desktopBar: true,
          ),
        ],
      );
      await load(tester);
      expect(
        find.byKey(const ValueKey('artifact-review-toggle')),
        findsNothing,
      );
      expect(overflowing(), isEmpty);
      expect(tester.takeException(), isNull);
      // Folded away, not gone: the ⋯ menu has it, and Comments keeps its own button.
      expect(
        find.byKey(const ValueKey('artifact-comments-trigger')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('artifact-viewer-menu-trigger')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Comment'), findsOneWidget);
    });
  }

  testWidgets('a panel wide enough for comment mode has its toggle in the head '
      'and still fits', (tester) async {
    await open(
      tester,
      platform: TargetPlatform.macOS,
      size: const Size(560, 900),
      inline: true,
      headerActions: [
        raftConversationHeaderToggle(
          key: const ValueKey('inline-artifact-expand'),
          glyph: RaftGlyph.maximize2,
          label: 'Expand',
          pressed: false,
          onPressed: () {},
          desktopBar: true,
        ),
      ],
    );
    await load(tester);
    expect(
      find.byKey(const ValueKey('artifact-review-toggle')),
      findsOneWidget,
    );
    expect(overflowing(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  // A desktop side panel whose head has every action CodexMac's Mac showed (#403 R4): the origin
  // link to #general, Details, a comment count and the host's Expand. Between 520 and about
  // 540 px the toggle used to take the title's last room and stripe the scope chip; the head
  // without it fits there. (480 px still overflows by a pixel or so on the base too: the title
  // area's own fit, not comment mode's.)
  for (final (width, toggle) in [(528.0, false), (560.0, true)]) {
    testWidgets(
      'a ${width.toInt()} px desktop side panel with every head action '
      '${toggle ? 'has room for comment mode' : 'folds comment mode away'} and fits',
      (tester) async {
        w.channels = [
          RaftChannel({'id': 'c1', 'type': 'channel', 'name': 'general'}),
        ];
        client.answers['GET /artifacts/$artifactId'] = (_) => {
          ...artifactViewerJson(
            card: {
              ...artifactCardJson(comments: 4),
              // Not Settled: Details is offered and the head has no Settled tag.
              'settled': null,
            },
          ),
          'origin': {'messageId': 'm1', 'conversationId': 'c1', 'via': 'link'},
        };
        client.answers['GET $_comments'] = (_) => {
          'comments': [
            for (var i = 0; i < 4; i++)
              {
                'id': 'c$i',
                'createdAt': '2026-12-13T03:00:00Z',
                'resolvedAt': null,
                'author': artifactActor(),
                'body': [
                  {'type': 'text', 'text': 'A comment'},
                ],
                'target': {'scope': 'artifact'},
                'version': 1,
                'replyTo': null,
              },
          ],
          'olderCursor': null,
        };
        await open(
          tester,
          platform: TargetPlatform.macOS,
          size: const Size(1200, 800),
          inline: true,
          panelWidth: width,
          headerActions: [
            raftConversationHeaderToggle(
              key: const ValueKey('inline-artifact-expand'),
              glyph: RaftGlyph.maximize2,
              label: 'Expand',
              pressed: false,
              onPressed: () {},
              desktopBar: true,
            ),
          ],
        );
        await load(tester);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(RaftPanelHeaderBar),
            matching: find.byType(RaftTextLink),
          ),
          findsOneWidget,
          reason: 'the origin link is in the head',
        );
        expect(
          find.byKey(const ValueKey('artifact-details-trigger')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('artifact-review-toggle')),
          toggle ? findsOneWidget : findsNothing,
        );
        expect(overflowing(), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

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
