// Raft Web v1.24's Artifact frame (Porthole: door first, then the content on
// `w-<uuid>.<content domain>`) in the platform WebView, with the host's
// capabilities answered in Dart.
//
// Source: packages/web/src/apps/artifacts/ArtifactFrame.tsx at
// v1.24.0-source.1 (locating, the one automatic reload of an expired view,
// the error codes and fallbacks); Porthole 0.23.0's `createHost` runs in the
// wrapper page (tool/artifact-porthole-host). WP-ART0 (draft #593) proved the
// approach on Android, iOS and macOS.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'artifact_comment_marks.dart';
import 'artifact_frame_bridge.dart';
import 'artifact_link_labels.dart';
import 'artifact_selection_comments.dart';

/// Asks the frame route (`POST /api/artifacts/:id/frame`) for a new location:
/// every later mount and every Porthole run, since both tickets open once.
typedef ArtifactFrameLocator = Future<Object?> Function();

/// Asks for the shown version's links to other Artifacts (`ArtifactWebLinks`): the signed-in
/// links route, or the public one for a signed-out page (Web `ArtifactLinksLoader`).
typedef ArtifactFrameLinks = Future<Object?> Function();

/// What the host asks of the app: Raft's own dialogs and actions, never the page's.
class ArtifactFrameHost {
  const ArtifactFrameHost({
    required this.openLink,
    required this.copyText,
    required this.comments,
    required this.confirm,
  });

  /// Opens a checked http(s) link outside the app (Web: a new tab, noopener).
  final Future<bool> Function(Uri uri) openLink;

  /// Copies the page's text and says so (Web: a toast).
  final Future<bool> Function(String text) copyText;

  /// The page's Comment button (Porthole's runtime `comments.open`). ART2
  /// opens the composer; until then the request is declined.
  final Future<bool> Function(Map<String, Object?> request) comments;

  /// A gated call's yes (`openLink`): Raft's own dialog.
  final Future<bool> Function(String capability, Object? args, String title)
  confirm;
}

/// How the frame stands, for the surface around it (Web ArtifactFrame
/// `ViewState`).
enum ArtifactFrameStatus { locating, starting, loaded, fallback, error }

/// Porthole's fallback for an outcome (`frameFallback(...).kind`).
enum ArtifactFrameFallback { needsTab, denied, expired, failed }

/// One find answer (Porthole `FindResult`).
class ArtifactFindAnswer {
  const ArtifactFindAnswer({
    required this.active,
    required this.total,
    this.capped = false,
  });

  static ArtifactFindAnswer? parse(Object? value) {
    if (value is! Map) return null;
    final total = value['total'], active = value['active'];
    if (total is! num || active is! num) return null;
    return ArtifactFindAnswer(
      active: active.toInt(),
      total: total.toInt(),
      capped: value['capped'] == true,
    );
  }

  final int active, total;
  final bool capped;
}

/// Drives a mounted frame from outside: find, theme, reload; and tells the
/// surface how the frame stands.
class ArtifactFrameController extends ChangeNotifier {
  WebViewController? _web;
  ArtifactFrameStatus status = ArtifactFrameStatus.locating;
  ArtifactFrameFallback? fallback;

  /// The route's error code (Web `artifactErrorCode`), when [status] is
  /// [ArtifactFrameStatus.error].
  String? errorCode;

  ArtifactBridgeGate? _gate;

  /// Messages the bridge refused (no nonce, a wrong one, malformed).
  int get refused => _gate?.refused ?? 0;

  /// The last find answer (null: none yet, or the query was cleared).
  ArtifactFindAnswer? findAnswer;

  /// Bumped when the page asks for the find bar (Cmd/Ctrl+F in the frame).
  int findRequests = 0;

  /// Runs of the frame so far (Porthole `initialized`: a reload, a restart): a new run has no
  /// selection of the last one's.
  int get runs => _runs;
  int _runs = 0;

  bool get ready => status == ArtifactFrameStatus.loaded;

  Future<void> _run(String source) async {
    try {
      await _web?.runJavaScript(source);
    } on Object catch (error) {
      if (kDebugMode) debugPrint('[artifact-frame] call failed: $error');
    }
  }

  Future<void> find(String query, {String? direction}) =>
      _run(ArtifactHostCalls.find(query, direction: direction));
  Future<void> clearFind() {
    findAnswer = null;
    notifyListeners();
    return _run(ArtifactHostCalls.clearFind);
  }

  Future<void> setScheme({required bool dark, Map<String, String>? theme}) =>
      _run(ArtifactHostCalls.setScheme(dark: dark, theme: theme));

  /// Takes the page's text selection away once Raft has used it (Porthole
  /// `annotations.clearSelection`, Web `takeSelection`).
  Future<void> clearSelection() =>
      _run(ArtifactHostCalls.annotations('clearSelection'));

  void _found(ArtifactFindAnswer? answer) {
    findAnswer = answer;
    notifyListeners();
  }

  void _findRequested() {
    findRequests++;
    notifyListeners();
  }

  /// Another run of the frame began (Porthole `initialized`: a reload, a restart). The surface
  /// hears it: nothing the last run reported is the new page's.
  void _runStarted() {
    _runs++;
    notifyListeners();
  }

  void _set(
    ArtifactFrameStatus next, {
    ArtifactFrameFallback? fallback,
    String? code,
  }) {
    status = next;
    this.fallback = fallback;
    errorCode = code;
    notifyListeners();
  }
}

/// The platform WebView for [controller]. Tests replace it.
typedef ArtifactFrameWebViewBuilder = Widget Function(
  BuildContext context,
  WebViewController controller,
);

Widget _platformWebView(BuildContext context, WebViewController controller) =>
    WebViewWidget(controller: controller);

class ArtifactFrameView extends StatefulWidget {
  const ArtifactFrameView({
    super.key,
    required this.artifactId,
    required this.version,
    required this.title,
    required this.appOrigin,
    required this.contentDomain,
    required this.locate,
    required this.host,
    required this.hostScript,
    required this.controller,
    this.firstLocation,
    this.dark = false,
    this.theme = const {},
    this.allowLoopback = kDebugMode,
    this.webViewBuilder,
    this.links,
    this.annotating,
    this.onAnnotation,
    this.marks = const [],
    this.focusedMark,
    this.onMarkReport,
  });

  final String artifactId;
  final int version;
  final String title;

  /// The wrapper page's origin: the Web app origin the content Worker lets
  /// frame pages (APP_ORIGIN). Loaded as the base URL, never fetched.
  final Uri appOrigin;

  /// The build's content domain (`host[:port]`), never learned from the route.
  final String contentDomain;
  final ArtifactFrameLocator locate;

  /// The viewer route's own `frame` for the first mount (Web
  /// `takeViewerFrame`): its tickets open once, so only this mount uses it.
  final Object? firstLocation;
  final ArtifactFrameHost host;
  final Future<String> Function() hostScript;
  final ArtifactFrameController controller;
  final bool dark;

  /// The page's Raft colours for [dark]: only a Markdown page gets them
  /// (Web `useArtifactPageTheme(kind === "markdown")`).
  final Map<String, String> theme;
  final bool allowLoopback;
  final ArtifactFrameWebViewBuilder? webViewBuilder;

  /// The version's links, for their titles (Web `useArtifactLinkLabels`): asked once by this
  /// mount. Null (a PDF, which has no links to label): nothing is asked.
  final ArtifactFrameLinks? links;

  /// What the page is asked to report (Porthole `annotations.start`; null: `stop`), as Web's
  /// frame takes its `annotating` prop: sent once the display is mounted, then on each change.
  final ArtifactAnnotateMode? annotating;

  /// The page's annotation reports, checked (Web `onAnnotation`).
  final ValueChanged<ArtifactAnnotationReport>? onAnnotation;

  /// The comments the page marks on itself (Porthole `annotations.show`, Web's frame
  /// layer `marks`, #406): given once the display is mounted, on each change, and
  /// again for every new run of the frame, which forgets them.
  final List<ArtifactCommentMark> marks;

  /// The mark the page scrolls to and draws active (`annotations.focus`): the thread
  /// the reader chose in the list. [key] rises with each ask, so the same mark can be
  /// asked for again; null asks for none.
  final ({String id, int key})? focusedMark;

  /// What the page said about those marks: one was clicked, or where they are now.
  final ValueChanged<ArtifactMarkReport>? onMarkReport;

  @override
  State<ArtifactFrameView> createState() => _ArtifactFrameViewState();
}

class _ArtifactFrameViewState extends State<ArtifactFrameView> {
  WebViewController? web;
  final gate = ArtifactBridgeGate();
  ArtifactFrameLocation? first;
  bool mounted_ = false, injected = false, initialDocumentAllowed = false;

  /// One automatic reload of an expired view per load (Web
  /// `reloadedSinceLoad`); a second expiry shows "This view has expired".
  bool reloadedSinceLoad = false;

  /// The last locate the route refused: its code is the state shown (Web
  /// `locatorFailed`), not Porthole's `blocked: locate`.
  bool locatorFailed = false;

  /// The version's links as the route answered them; null until then, and for a refusal, a
  /// failure or an answer for another version (the page shows its links as written).
  ArtifactContentLinks? links;

  /// The last labels given to the wrapper page, by value.
  String? labelsGiven;

  /// The mode the page was last asked for: nothing until the display is mounted, and forgotten
  /// when the page ends a pick on its own (a block picked, Escape), so it is asked again.
  ArtifactAnnotateMode? annotatingSent;
  bool annotatingKnown = true;

  /// The marks the page was last given, and whether it was told at all: a new run of
  /// the frame forgot them, so it is told again (#406).
  List<ArtifactCommentMark> marksSent = const [];
  bool marksGiven = false;

  /// The focus the page was last asked for.
  ({String id, int key})? focusSent;

  /// Whether this frame's own page has run (Porthole `initialized`): before
  /// that nothing it would be told is heard. Not the controller's
  /// [ArtifactFrameController.runs], which the viewer keeps across versions,
  /// files and retries and so counts the runs of frames before this one.
  bool pageRan = false;

  ArtifactFrameController get frame => widget.controller;

  @override
  void initState() {
    super.initState();
    frame._gate = gate;
    unawaited(_start());
    if (widget.links case final read?) unawaited(_readLinks(read));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The words for a deleted or forbidden target follow the reader's language.
    _giveLabels();
  }

  Future<void> _readLinks(ArtifactFrameLinks read) async {
    final ArtifactContentLinks? answer;
    try {
      answer = ArtifactContentLinks.parse(await read());
    } catch (_) {
      // No labels: the links stay as the page wrote them.
      return;
    }
    // The public route answers the current version, which a push may have moved.
    if (!mounted || answer == null || answer.version != widget.version) return;
    links = answer;
    _giveLabels();
  }

  /// The labels to the wrapper page once the display is mounted; the page keeps them for every
  /// later run of the frame.
  void _giveLabels() {
    final links = this.links, web = this.web;
    if (!mounted || links == null || web == null || !mounted_) return;
    final script = ArtifactHostCalls.linkLabels(
      artifactLinkLabels(links.links, (
        deleted: raftText(context, 'Deleted'),
        unavailable: raftText(context, 'No access to this'),
      )),
    );
    if (script == labelsGiven) return;
    labelsGiven = script;
    unawaited(web.runJavaScript(script).catchError((_) {}));
  }

  @override
  void didUpdateWidget(ArtifactFrameView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller._web = null;
      widget.controller
        .._gate = gate
        .._web = web;
    }
    if (old.dark != widget.dark || !mapEquals(old.theme, widget.theme)) {
      unawaited(frame.setScheme(dark: widget.dark, theme: widget.theme));
    }
    _ask();
    unawaited(_mark());
  }

  /// Gives the page the comments it marks and the one the reader chose, where either
  /// changed since the last time (#406). The marks go first and are awaited: Porthole
  /// refuses a `focus` for a mark it was not shown.
  Future<void> _mark() async {
    // Only a frame that is running: the marks of a run that has ended are gone, and a
    // run that has not started would never hear them.
    if (web == null || !pageRan) return;
    if (!marksGiven && widget.marks.isNotEmpty ||
        marksGiven && !listEquals(widget.marks, marksSent)) {
      marksSent = widget.marks;
      marksGiven = true;
      await frame._run(
        ArtifactHostCalls.annotations('show', [
          for (final mark in marksSent) mark.toJson(),
        ]),
      );
      if (!mounted) return;
    }
    final focus = widget.focusedMark;
    if (focus == null || focus == focusSent) return;
    // Only a mark the page has: Porthole throws for any other id.
    if (!widget.marks.any((mark) => mark.id == focus.id)) return;
    focusSent = focus;
    await frame._run(ArtifactHostCalls.annotations('focus', focus.id));
  }

  /// Asks the page for [ArtifactFrameView.annotating] where it changed since the last ask.
  void _ask() {
    final web = this.web, wanted = widget.annotating;
    if (web == null || !mounted_) return;
    if (annotatingKnown && wanted == annotatingSent) return;
    annotatingSent = wanted;
    annotatingKnown = true;
    unawaited(
      frame._run(
        wanted == null
            ? ArtifactHostCalls.annotations('stop')
            : ArtifactHostCalls.annotations('start', wanted.toJson()),
      ),
    );
  }

  void _onAnnotation(Map<String, Object?> detail) {
    // What the page says about the marks it was shown (#406) is read on its own, so
    // the selection (#403) and the marks never have to know about each other.
    if (ArtifactMarkReport.parse(detail) case final marks?) {
      widget.onMarkReport?.call(marks);
    }
    final report = ArtifactAnnotationReport.parse(detail);
    if (report == null) return;
    // Porthole ends a pick with its report: the next ask starts it again (Web `pickEnded`).
    final pickEnded = switch (report) {
      ArtifactSelectedReport(:final element) => element,
      ArtifactCancelledReport() => true,
      ArtifactUnselectedReport() => false,
    };
    if (pickEnded && annotatingSent?.elements == true) {
      annotatingKnown = false;
      // After the viewer has heard the report and rebuilt: what it asks now goes.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          if (mounted) _ask();
        })
        // ignore: raft_lints/avoid_unreviewed_idle_work -- One frame after a finished pick; the callback only re-sends start or stop and requests nothing more.
        ..ensureVisualUpdate();
    }
    widget.onAnnotation?.call(report);
  }

  @override
  void dispose() {
    final web = this.web;
    if (web != null) {
      unawaited(
        web.runJavaScript(ArtifactHostCalls.destroy).catchError((_) {}),
      );
    }
    if (frame._web == web) frame._web = null;
    super.dispose();
  }

  /// A located frame, checked as Web checks it (`frameContentSource`); null
  /// when it isn't this Artifact's own label on the build's content domain,
  /// or has no door.
  ArtifactFrameLocation? _checked(Object? answer) {
    final location = ArtifactFrameLocation.parse(answer);
    if (location == null) return null;
    final source = artifactFrameContentSource(
      artifactId: widget.artifactId,
      contentDomain: widget.contentDomain,
      location: location,
      allowLoopback: widget.allowLoopback,
    );
    return source == null ? null : location;
  }

  String? _codeOf(Object error) =>
      error is RaftApiException ? error.code : null;

  Future<void> _start() async {
    ArtifactFrameLocation? location;
    try {
      location = _checked(widget.firstLocation ?? await widget.locate());
    } catch (error) {
      if (!mounted) return;
      frame._set(ArtifactFrameStatus.error, code: _codeOf(error));
      return;
    }
    if (!mounted) return;
    if (location == null) {
      frame._set(ArtifactFrameStatus.error, code: 'CONTENT_UNAVAILABLE');
      return;
    }
    first = location;
    final source = artifactFrameContentSource(
      artifactId: widget.artifactId,
      contentDomain: widget.contentDomain,
      location: location,
      allowLoopback: widget.allowLoopback,
    )!;
    final String script;
    try {
      script = await widget.hostScript();
    } catch (_) {
      if (mounted) frame._set(ArtifactFrameStatus.error);
      return;
    }
    if (!mounted) return;
    final web = WebViewController();
    this.web = web;
    frame._web = web;
    await web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await web.addJavaScriptChannel(
      'RaftArtifactBridge',
      onMessageReceived: (message) => unawaited(_onMessage(message.message)),
    );
    await web.setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (url) {
          // The wrapper page loaded: run the host script in it, once.
          if (injected) return;
          injected = true;
          unawaited(web.runJavaScript(script));
        },
        onNavigationRequest: (request) {
          // The content can't navigate the top (its sandbox has no
          // allow-top-navigation); the wrapper's own first document passes
          // (WebKit asks for loadHtmlString's base URL), anything after it
          // is dropped.
          if (!request.isMainFrame) return NavigationDecision.navigate;
          if (artifactInitialWrapperNavigation(
            request.url,
            appOrigin: widget.appOrigin,
            alreadyAllowed: initialDocumentAllowed,
            injected: injected,
          )) {
            initialDocumentAllowed = true;
            return NavigationDecision.navigate;
          }
          if (kDebugMode) debugPrint('[artifact-frame] navigation refused');
          return NavigationDecision.prevent;
        },
      ),
    );
    if (!mounted) return;
    frame._set(ArtifactFrameStatus.starting);
    setState(() {});
    await web.loadHtmlString(
      artifactWrapperHtml(contentSource: source, gate: gate, dark: widget.dark),
      baseUrl: widget.appOrigin.toString(),
    );
  }

  Future<void> _answer(int id, {required bool ok, Object? value}) async {
    await web?.runJavaScript(
      ArtifactHostCalls.answer(id, ok: ok, value: value),
    );
  }

  Future<void> _onMessage(String raw) async {
    final message = gate.accept(raw);
    if (message == null || !mounted) return;
    final detail = message.detail;
    final id = message.callId;
    switch (message.type) {
      case ArtifactBridgeMessageType.ready:
        final location = first;
        if (location == null || mounted_) return;
        mounted_ = true;
        await web?.runJavaScript(
          ArtifactHostCalls.mount(
            location: location,
            artifactId: widget.artifactId,
            version: widget.version,
            title: widget.title,
            contentDomain: widget.contentDomain,
            dark: widget.dark,
            theme: widget.theme,
          ),
        );
        _giveLabels();
        _ask();
      case ArtifactBridgeMessageType.fallback:
        _onFallback(detail['fallback']);
      case ArtifactBridgeMessageType.outcome:
        final state = detail['state'];
        if (state == 'loaded') {
          reloadedSinceLoad = false;
          frame._set(ArtifactFrameStatus.loaded);
        } else if (state == 'blocked' && detail['reason'] == 'locate') {
          // The locator's own refusal already set the state (its code).
          if (!locatorFailed) {
            frame._set(ArtifactFrameStatus.error, code: 'CONTENT_UNAVAILABLE');
          }
        } else if (state == 'blocked' && detail['reason'] == 'config') {
          frame._set(ArtifactFrameStatus.error);
        }
      case ArtifactBridgeMessageType.locate when id != null:
        try {
          final location = _checked(await widget.locate());
          locatorFailed = false;
          await _answer(
            id,
            ok: location != null,
            value: location?.toJson() ?? {'code': 'CONTENT_UNAVAILABLE'},
          );
        } catch (error) {
          locatorFailed = true;
          if (mounted) {
            frame._set(ArtifactFrameStatus.error, code: _codeOf(error));
          }
          await _answer(id, ok: false, value: {'code': _codeOf(error)});
        }
      case ArtifactBridgeMessageType.openLink when id != null:
        final uri = artifactFrameLink(detail['url']);
        await _answer(
          id,
          ok: true,
          value: uri != null && await widget.host.openLink(uri),
        );
      case ArtifactBridgeMessageType.copyText when id != null:
        final text = detail['text'];
        await _answer(
          id,
          ok: true,
          value: text is String && await widget.host.copyText(text),
        );
      case ArtifactBridgeMessageType.comments when id != null:
        final request = detail['request'];
        await _answer(
          id,
          ok: true,
          value:
              request is Map &&
              await widget.host.comments(request.cast<String, Object?>()),
        );
      case ArtifactBridgeMessageType.confirm when id != null:
        final capability = detail['capability'];
        final yes =
            capability is String &&
            await widget.host.confirm(capability, detail['args'], widget.title);
        await _answer(id, ok: true, value: yes);
      case ArtifactBridgeMessageType.findResult:
        final result = detail['result'];
        frame._found(ArtifactFindAnswer.parse(result));
      case ArtifactBridgeMessageType.findUpdated:
        frame._found(ArtifactFindAnswer.parse(detail));
      case ArtifactBridgeMessageType.findRequested:
        frame._findRequested();
      case ArtifactBridgeMessageType.annotation:
        _onAnnotation(detail);
      case ArtifactBridgeMessageType.initialized:
        pageRan = true;
        frame._runStarted();
        // A new run of the frame draws no mark of the last one, and stands at the
        // top rather than where the reader was: both go again (#406). #403's
        // `frameGone` drops the selection on the same report.
        marksGiven = false;
        focusSent = null;
        unawaited(_mark());
      default:
        break;
    }
  }

  /// Porthole's fallback for the outcome (Web `onOutcome`): an expired view
  /// is reloaded once with new tickets; a timeout reads as failed.
  void _onFallback(Object? fallback) {
    if (fallback is! Map) return;
    final kind = fallback['kind'];
    if (kind == 'expired' && !reloadedSinceLoad) {
      reloadedSinceLoad = true;
      locatorFailed = false;
      unawaited(web?.runJavaScript(ArtifactHostCalls.reload));
      return;
    }
    frame._set(
      ArtifactFrameStatus.fallback,
      fallback: switch (kind) {
        'needs-tab' => ArtifactFrameFallback.needsTab,
        'denied' => ArtifactFrameFallback.denied,
        'expired' => ArtifactFrameFallback.expired,
        _ => ArtifactFrameFallback.failed,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final web = this.web;
    if (web == null) return const SizedBox.expand();
    return (widget.webViewBuilder ?? _platformWebView)(context, web);
  }
}

/// Copies to the system clipboard (Web: copyTextToClipboard).
Future<bool> copyArtifactFrameText(String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  return true;
}

/// The host script (tool/artifact-porthole-host's bundle), read once.
Future<String> artifactHostScript() =>
    _hostScript ??= rootBundle.loadString('assets/artifacts/porthole_host.js');
Future<String>? _hostScript;
