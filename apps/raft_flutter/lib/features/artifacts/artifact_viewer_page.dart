// The Artifact viewer: one Artifact's version, its frame or drawn content,
// its menu, versions, files, download and find.
//
// Source: packages/web/src/apps/artifacts/{ArtifactViewer,ArtifactSurface,
// ArtifactContent,ArtifactViewerMenu}.tsx and artifactSource.ts
// (`useArtifactViewer`, `useArtifactNewerVersion`) at v1.24.0-source.1.
// Where it opens: openWorkspaceArtifact (Web's opening rule; docs/parity.md).
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart'
    show RaftChannel, UploadCancellation;
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart' show CssNum;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show WebViewPlatform;

import '../../data/raft_location.dart';
import '../../data/workspace_controller.dart';
import '../../platform/attachment_files.dart';
import '../../platform/macos_voice_over.dart';
import '../../platform/native_sharing.dart';
import '../channel_artifact_place.dart' show ChannelArtifactPlace;
import '../channel_side_cards.dart' show ChannelSideCards;
import '../channel_side_store.dart' show ChannelSideCard, ChannelSideStore;
import '../icu_message.dart';
import '../private_route_guard.dart'
    show channelSearchPageAuthority, workspaceAuthority;
import 'artifact_abuse_report.dart';
import 'artifact_api.dart';
import 'artifact_backlinks.dart';
import 'artifact_comment_composer.dart';
import 'artifact_comment_marks.dart';
import 'artifact_comment_models.dart' show ArtifactCommentPlace;
import 'artifact_comment_reading.dart';
import 'artifact_comment_store.dart';
import 'artifact_comments_panel.dart';
import 'artifact_content.dart';
import 'artifact_details.dart';
import 'artifact_find_bar.dart';
import 'artifact_forward_dialog.dart';
import 'artifact_frame_bridge.dart';
import 'artifact_frame_confirm.dart';
import 'artifact_frame_view.dart';
import 'artifact_manage_dialogs.dart';
import 'artifact_models.dart';
import 'artifact_open_in_browser.dart';
// The viewer re-exports this below; a "Linked from" document row opens where
// the viewer itself is, so the state needs the name in scope as well.
import 'artifact_place.dart' show openWorkspaceArtifact;
import 'artifact_phone_status_line.dart';
import 'artifact_presence.dart';
import 'artifact_recent.dart';
import 'artifact_review_batch_bar.dart';
import 'artifact_review_store.dart';
import 'artifact_scope_chip.dart';
import 'artifact_selection_comment_parts.dart';
import 'artifact_selection_comments.dart';
import 'artifact_session.dart';
import 'artifact_settled.dart';
import 'artifact_share_panel.dart';
import 'artifact_sharing_api.dart';
import 'artifact_text.dart';
import 'artifact_viewer_actions.dart';
import 'artifact_viewer_panels.dart';
import 'artifact_viewer_parts.dart';

export 'artifact_place.dart' show openWorkspaceArtifact;

enum _Panel { none, files, versions, comments }

/// The files / versions panel beside the content on wide windows.
const _sidePanelWidth = 320.0;
const _commentsPanelWidth = 340.0;
const _headerActionsMinWidth = 440;

/// The head keeps comment mode's toggle only this wide (Web `useReviewMenuFold`), and puts it in
/// the ⋯ menu below it. Its own button (34 px and a gap) comes out of the title's room. Measured
/// on a desktop side panel whose head has every action (origin link, Details, a comment count,
/// the host's Expand), the title area stops overflowing at 487 px without the toggle (504 with
/// the test font), so the toggle needs about 525 (542): below that it would add stripes the head
/// does not have without it. 560 keeps a margin for the fonts a platform draws with. The head
/// below 440 folds Comments and Details too, which frees that room again.
const _headerReviewMinWidth = 560;
// Web ArtifactMetaRow reserves the presence row from the first paint.
const _collectionMetaMinHeight = 27.0;

class ArtifactWorkspaceViewer extends StatefulWidget {
  const ArtifactWorkspaceViewer({
    super.key,
    required this.session,
    required this.target,
    this.conversationId,
    this.openSequence = 0,
    this.presented = true,
    required this.page,
    required this.onClose,
    this.seed,
    this.inCollection = false,
    this.inline = false,
    this.collapsed = false,
    this.headerLeading,
    this.wrapHeader,
    this.headerActions = const [],
    this.onShownTitle,
    this.onVersionPicked,
    this.columnMargin,
    this.onDeleted,
    this.webViewBuilder,
    this.files,
    this.openExternal,
    this.operatingSystem,
    this.voiceOver,
    this.hostScript,
    this.commentClock,
    this.sharing,
  });

  final ArtifactSession session;
  final ArtifactLinkTarget target;
  final String? conversationId;

  /// A shell open intent; rebuilding or showing a hidden tab does not replay it.
  final int openSequence;
  final bool presented;

  /// What a card already showed (Web `artifactCardSeed`): the title while
  /// the viewer route answers.
  final ArtifactCard? seed;
  final bool page, inCollection;
  final bool inline, collapsed;
  final Widget? headerLeading;
  final Widget Function(BuildContext, Widget)? wrapHeader;
  final List<Widget> headerActions;
  final ValueChanged<String>? onShownTitle;

  /// The reader picked another version and it is shown: its number when
  /// pinned, null for the latest (Web writes `?version=`). A host that keeps
  /// the target passes it back as [target] without remounting the viewer.
  final ValueChanged<int?>? onVersionPicked;

  /// The host column's header inset, inherited by the Viewer on Web.
  final double? columnMargin;
  final VoidCallback onClose;
  final VoidCallback? onDeleted;

  // Test seams.
  final ArtifactFrameWebViewBuilder? webViewBuilder;
  final AttachmentFiles? files;
  final Future<bool> Function(Uri)? openExternal;
  final String? operatingSystem;
  final ValueListenable<bool>? voiceOver;
  final Future<String> Function()? hostScript;
  final DateTime Function()? commentClock;

  /// The system share sheet for Share's Share to other apps and Send as
  /// file. Tests replace it; null: this device's, made on first use.
  final NativeSharing? sharing;

  @override
  State<ArtifactWorkspaceViewer> createState() =>
      _ArtifactWorkspaceViewerState();
}

class _ArtifactWorkspaceViewerState extends State<ArtifactWorkspaceViewer> {
  WorkspaceController get w => widget.session.w;
  ArtifactApi get api => widget.session.api;
  late final ArtifactSession viewerSession;
  late final int sessionGeneration;
  late final String authority;
  bool get current =>
      mounted &&
      identical(widget.session, viewerSession) &&
      viewerSession.isCurrent(sessionGeneration) &&
      workspaceAuthority(w) == authority;

  final viewerFocus = FocusNode();
  ArtifactViewerData? _data;

  /// The version the viewer shows, and everything the routes read from it.
  ///
  /// Writing it also tells the open Details ([_tellDetails]). The Details is
  /// a route of its own, so [setState] here does not reach it, and a version
  /// read that lands while it is open — the reader picked another version
  /// before opening it — must change what its Status says, as Web's popover
  /// re-renders from the viewer's store.
  ///
  /// It is also what remembers the Artifact beside its conversation
  /// ([_rememberRecent]): Web's `RecentArtifactRecord` is mounted by the
  /// loaded viewer with the title and the version shown, so a version the
  /// reader picks replaces them.
  ArtifactViewerData? get data => _data;
  set data(ArtifactViewerData? value) {
    _data = value;
    _rememberRecent();
    _tellDetails();
    _tellShare();
  }

  bool unavailable = false, switching = false, failedLatest = false;
  int? failedVersion;
  int? pinned;
  int ticket = 0, frameAttempt = 0;
  Object? firstFrame;
  String? shownPath;
  _Panel panel = _Panel.none;
  bool finding = false;
  ArtifactDeployment? deployment;
  final frame = ArtifactFrameController();

  /// Comment mode and the selection in the frame (#403, Web ArtifactReviewContext).
  late final _selection = ArtifactSelectionComments(
    takePageSelection: () => unawaited(frame.clearSelection()),
  )..addListener(_selectionChanged);

  /// Drops the words the open selection card keeps on this device: its × calls it.
  final _selectionDiscard = ArtifactCommentDiscard();

  /// The runs of the frame already seen: another one is another page (`frameGone`).
  int _frameRuns = 0;

  /// Whether the drafts bar is at the page's foot, so the touch toolbar sits above it.
  bool _draftsWaiting = false;
  ({int version, String? publisher})? newer;
  RaftForegroundPeriodic? poll;
  ArtifactCommentStore? discussion;
  ArtifactReviewStore? review;
  final commentsFocus = FocusNode();
  final moreFocus = FocusNode();
  final _reviewComposers = <Object, ArtifactReviewComposerState>{};
  final _reviewComposerState = ValueNotifier<ArtifactReviewComposerState>((
    engaged: false,
    editingDraft: false,
  ));
  final reportArea = GlobalKey();
  ArtifactCommentInsert? report;
  RaftPresentedRoute<void>? reportSheet;
  RaftPresentedRoute<void>? _regularCommentsRoute;
  ({bool fromMore, String? filePath})? _commentsIntent;
  bool confirmingDelete = false;
  bool discussionLanding = false;

  /// The comment the list is opened on, and lands on: the phone status line's
  /// ([_openCommentInList]) or a mark the reader tapped in the page (#406). It goes
  /// when the comments close.
  String? _statusComment;

  /// How many times the list was pointed at a comment ([_openCommentInList]): the
  /// same comment asked for again lands again (#406).
  int _listLandings = 0;

  /// The marks the framed page was last worked out to draw (#406): a change in the
  /// comments the page would not see rebuilds nothing. [_focusedMark] is the one the
  /// page was last asked to scroll to and draw active.
  List<ArtifactCommentMark> _marksShown = const [];
  ({String id, int key})? _focusedMark;
  int _focusKeys = 0;

  /// Asking the server to settle it or take it back to Working: the menu item
  /// waits, so a second press starts nothing (Web `ArtifactSettle.busy`).
  bool settling = false;

  /// The open Details, and what it shows. Held so the viewer can take the
  /// surface away with itself ([_removeDetailsSheet], as [reportSheet] does):
  /// its pill presses this state, and a route that outlived it would call
  /// [setState] after dispose. Both are null exactly while it is closed.
  RaftPresentedRoute<void>? detailsSheet;
  ValueNotifier<ArtifactDetails>? _detailsModel;

  /// The open Share panel and the data it shows, held as [detailsSheet] is.
  RaftPresentedRoute<void>? shareSheet;
  ValueNotifier<ArtifactShareModel>? _shareModel;

  /// This device's share sheet, made on first use, and the private copy
  /// Send as file last handed to it (dropped with the viewer).
  NativeSharing? _ownSharing;
  SharedFileLease? _sharedLease;

  /// Who is here now and who has read this Artifact: the answer of the one
  /// read, made each time the Details opens, and kept after it closes so the
  /// head's count still says how many are here. Null while the first read is
  /// out and where it failed or was refused, and then the section and the
  /// count are both absent (R2).
  ///
  /// Nothing refreshes it on its own. Web re-reads on the Artifact's
  /// `working` / `resync` object-watch pings; this client has no object watch
  /// in any form, and a surface opened on demand does not need a live feed.
  ArtifactPresence? presence;

  /// What links to this Artifact: the answer of the one read, made each time
  /// the Details opens. Null while the first read is out and where it failed,
  /// was refused or was not of its shape, and then the section is absent
  /// (R2). Web asks once per Artifact and not per version shown — what links
  /// to it is the Artifact's, not a version's — and so does this.
  ArtifactBacklinks? backlinks;

  /// The Artifacts this person opened lately beside the conversation the
  /// viewer stands in, this one among them, read back from the device store
  /// each time it is written ([_rememberRecent]). Empty where there is no
  /// conversation to list them beside, and then there is no section (R5).
  List<ArtifactRecentEntry> recent = const [];

  /// When this viewer came up, for an Artifact whose place cannot say when it
  /// was opened (Web's `mountedAt` behind `useArtifactViewerStore.openedAt`).
  final int _cameUp = DateTime.now().millisecondsSinceEpoch;

  /// Whether the comment list was open as this viewer last built.
  bool _listWasOpen = false;

  /// The list closed, whichever way (its close, Esc, another panel in its
  /// place, the report flow): what it had is read (Web
  /// `useArtifactCommentReading`, on `panelOpen` turning false), and the
  /// comment chosen in it is chosen no more, so a new run of the page is not
  /// put back on it (#406; the list's own choice went with it). Moving
  /// between the aside and the phone's sheet keeps it open, and so keeps
  /// its marks.
  void _noteListClosed() {
    final open = panel == _Panel.comments;
    if (_listWasOpen && !open) {
      discussion?.looked();
      _focusedMark = null;
    }
    _listWasOpen = open;
  }

  void _mountDiscussion() {
    final shown = data?.card;
    if (!widget.session.enabled || shown == null || shown.fromAnotherServer) {
      return;
    }
    if (discussion != null) return;
    discussion =
        ArtifactCommentStore(
            w,
            shown.id,
            reviewId: widget.target.reviewId,
            viewer: data!.viewer,
            opener: artifactOpenerUnseen(
              atOpen: data!.unseenAtOpen,
              card: widget.seed?.id == shown.id ? widget.seed?.unseen : null,
              openedOn: widget.target.commentId,
            ),
            openedVersion: shown.version,
          )
          ..addListener(_discussionScopeChanged)
          ..addListener(_commentsChanged);
    if (data!.capabilities.comment) {
      review = ArtifactReviewStore(discussion!)
        ..addListener(_draftsChanged)
        ..addListener(_commentsChanged);
    }
    if (widget.target.commentId != null || widget.target.reviewId != null) {
      panel = _Panel.comments;
      discussionLanding = true;
    }
  }

  void _discussionAvailability() {
    if (!mounted) return;
    setState(() {
      if (widget.session.enabled) {
        _mountDiscussion();
      } else {
        if (panel == _Panel.comments) panel = _Panel.none;
        _commentsIntent = null;
        _focusedMark = null;
        report = null;
        _removeReportSheet();
        review
          ?..removeListener(_draftsChanged)
          ..removeListener(_commentsChanged)
          ..dispose();
        review = null;
        discussion
          ?..removeListener(_discussionScopeChanged)
          ..removeListener(_commentsChanged)
          ..dispose();
        discussion = null;
        // Nothing can be commented on without the discussion: the selection goes and so does
        // comment mode, whose Comment button and picking have nowhere to send a comment.
        _selection
          ..frameGone()
          ..done();
        _draftsWaiting = false;
      }
      // The Details stays: it is not a composer. [reportSheet] is one, so it
      // goes with the session; the Details' Status prose and its presence
      // list are as true without a comment session as with one, and taking
      // the surface out from under the reader would say they are not. What
      // the loss does change is its one authority — settling needs the
      // session — so the open surface is told, and its pill falls back to the
      // plain label form a reader who may not comment already sees (R3).
      _tellDetails();
    });
  }

  void _discussionScopeChanged() {
    if (!mounted ||
        discussion?.current != false ||
        panel != _Panel.comments ||
        report != null) {
      return;
    }
    setState(() {
      panel = _Panel.none;
      discussionLanding = false;
      _commentsIntent = null;
    });
  }

  bool get _regularCommentsOpen =>
      panel == _Panel.comments &&
      report == null &&
      current &&
      discussion?.current == true;

  /// The viewer's own box, from the body's [LayoutBuilder]. The viewer is a
  /// channel side column (`ChannelBrowserPlace`) or a pane of the Artifacts
  /// collection as often as it is the whole window, so the window width says
  /// nothing about the room the discussion has.
  double? _paneWidth;

  /// Web ArtifactSurface `fit`: the discussion is beside the artifact where
  /// both fit; in a narrower pane it is over the artifact, full height
  /// (`measure`); on a phone it is a bottom sheet (`sheet`).
  bool get _commentsBeside =>
      (_paneWidth ?? double.infinity) >= RaftLayoutMetrics.desktopBreakpoint;
  bool get _commentsInSheet =>
      _regularCommentsOpen &&
      !_commentsBeside &&
      widget.page &&
      widget.presented;

  void _syncRegularCommentsRoute() {
    if (!mounted) return;
    if (!_commentsInSheet) {
      _removeRegularCommentsRoute();
    } else if (_regularCommentsRoute == null) {
      unawaited(_presentRegularComments());
    }
  }

  final _commentLandings = ValueNotifier<int>(0);

  void _removeRegularCommentsRoute() {
    final route = _regularCommentsRoute;
    _regularCommentsRoute = null;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  Future<void> _presentRegularComments() async {
    final store = discussion!;
    final route = raftPresentedRoute<void>(
      context,
      policy: const RaftPresentationPolicy(
        compact: RaftSurfaceForm.sheet,
        medium: RaftSurfaceForm.sheet,
        wide: RaftSurfaceForm.sheet,
      ),
      label: raftText(context, 'Comments'),
      sheetFillsHeight: true,
      sheetFixedHeight: (context) =>
          MediaQuery.sizeOf(context).height * .7 +
          RaftSheetMetrics.handleBox(RaftTokens.of(context)),
      dragDismissible: RaftInteraction.of(context).touch,
      content: (context, _) => ValueListenableBuilder<int>(
        valueListenable: _commentLandings,
        builder: (context, _, _) => ListenableBuilder(
          listenable: store,
          builder: (context, _) => current && store.current
              ? RaftSheet.fixed(
                  child: _commentsPanel(
                    data!,
                    onClose: () => Navigator.of(context).maybePop(),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
    _regularCommentsRoute = route;
    await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
    if (!mounted || !identical(_regularCommentsRoute, route)) return;
    _regularCommentsRoute = null;
    _closeComments();
  }

  void _closeComments() {
    final fromMore = _commentsIntent?.fromMore ?? false;
    setState(() {
      discussionLanding = false;
      _statusComment = null;
      panel = _Panel.none;
      _commentsIntent = null;
      report = null;
    });
    _focusCommentsEntry(fromMore: fromMore);
  }

  void _focusCommentsEntry({bool fromMore = false}) {
    if (fromMore || commentsFocus.parent == null) {
      moreFocus.requestFocus();
    } else {
      commentsFocus.requestFocus();
    }
  }

  void _reviewComposerChanged(
    Object owner,
    ArtifactReviewComposerState? state,
  ) {
    if (!mounted) return;
    if (state == null) {
      _reviewComposers.remove(owner);
    } else {
      _reviewComposers[owner] = state;
    }
    final composers = _reviewComposers.values;
    _reviewComposerState.value = (
      engaged: composers.any((composer) => composer.engaged),
      editingDraft: composers.any((composer) => composer.editingDraft),
    );
  }

  /// The marks the framed page draws for the comments on the file shown (#406,
  /// Web `commentMarks`). Empty where nothing is framed: a drawn file, no WebView,
  /// or no comment session.
  List<ArtifactCommentMark> _pageMarks(ArtifactViewerData shown) {
    final store = discussion;
    if (store == null || !store.current || !_webView || !_framed(shown)) {
      return const [];
    }
    return artifactCommentMarks(
      threads: store.threads,
      drafts: review?.drafts ?? const [],
      path: _shownFile(shown)?.path,
    );
  }

  /// The comments or the reader's drafts changed (their own writing, or someone
  /// else's through the activity event the store follows): the page is marked again,
  /// and nothing is rebuilt when what it would draw is the same.
  void _commentsChanged() {
    final shown = data;
    if (!mounted || shown == null) return;
    final marks = _pageMarks(shown);
    if (listEquals(marks, _marksShown)) return;
    setState(() => _marksShown = marks);
    // A mark that is gone (resolved, deleted, another file) says nothing about where
    // its passage is any more.
    _noteFrameLost(const {}, shown);
  }

  /// A comment chosen in the list: the page scrolls to its mark and draws it active
  /// (Web `focusedMark`, P134). A comment with no mark on this page asks the page for
  /// nothing; the list says where it is instead (#404).
  void _showCommentInPage(String id) {
    if (!mounted) return;
    setState(() => _focusedMark = (id: id, key: ++_focusKeys));
  }

  /// What the framed page said about the marks it was given (#406).
  void _onMarkReport(ArtifactMarkReport report, ArtifactViewerData shown) {
    switch (report) {
      case ArtifactMarkActivated(:final id):
        // The page's word: only a thread it was given a mark for, and only a
        // comment, never one of the reader's own draft marks.
        if (!_pageMarks(shown).any((mark) => mark.id == id)) return;
        if (!(discussion?.comments.any((row) => row.id == id) ?? false)) return;
        _openCommentInList(id);
      case ArtifactMarkPlaces(:final found):
        _noteFrameLost(found, shown);
    }
  }

  /// The comments whose passage the page could not find, for the list's "position
  /// not found" (#404 `showFrameLost`).
  void _noteFrameLost(Map<String, bool> found, ArtifactViewerData shown) {
    final store = discussion;
    if (store == null || !store.current) return;
    store.showFrameLost(
      artifactFrameLost(
        was: store.frameLost,
        markIds: [for (final mark in _pageMarks(shown)) mark.id],
        found: found,
      ),
    );
  }

  void _showSentDrafts() {
    if (!current || discussion?.current != true || report != null) return;
    if (!_regularCommentsOpen) _toggleComments();
    if (!_commentsInSheet) _focusCommentsEntry();
  }

  /// Opens the comments on the thread of [id] where there is one: the phone status
  /// line (Web `openStatusTarget`) and a mark tapped in the page (#406, Web
  /// `openThreadFromFrame` with the list open: one list at a time). The comment
  /// chosen in the list before is chosen no more: a mark tapped in the page is
  /// under the finger already, and no jump to come back to (Web `inFrame`).
  void _openCommentInList(String? id) {
    if (!current || discussion?.current != true) return;
    _statusComment = id;
    _listLandings++;
    _commentLandings.value++;
    _focusedMark = null;
    _openComments(fromMore: false);
  }

  /// Another page is shown (another version, another file): the comment chosen
  /// in the page before is chosen no more (Web clears its active thread for
  /// another version, `ArtifactCommentsContext.tsx:409-417`), and where the page
  /// before could not find a passage says nothing of this one, which reports
  /// its own.
  void _anotherPage() {
    _focusedMark = null;
    discussion?.showFrameLost(const {});
  }

  void _toggleComments({bool fromMore = false}) {
    if (panel == _Panel.comments) {
      _closeComments();
      return;
    }
    _openComments(fromMore: fromMore);
  }

  void _openComments({required bool fromMore, String? filePath}) {
    setState(() {
      report = null;
      _commentsIntent = (fromMore: fromMore, filePath: filePath);
      panel = _Panel.comments;
    });
    _syncRegularCommentsRoute();
  }

  ({String path, int version})? _commentableFile(ArtifactViewerData shown) {
    if (switching ||
        !viewerSession.enabled ||
        !_canComment(shown) ||
        shown.card.fromAnotherServer ||
        shown.card.version <= 0) {
      return null;
    }
    final file = _shownFile(shown);
    return file == null ? null : (path: file.path, version: shown.card.version);
  }

  void _openFileComment(({String path, int version}) file) {
    final shown = data;
    if (shown == null || _commentableFile(shown) != file) return;
    discussion!.showAll();
    discussionLanding = false;
    _openComments(fromMore: true, filePath: file.path);
  }

  late final actions = ArtifactViewerActions(
    api: api,
    w: w,
    webOrigin:
        widget.session.deployment?.webOrigin ??
        ArtifactDeployment.resolve(w.client.origin, null).webOrigin,
    current: () => current,
    files: widget.files,
    openExternal: widget.openExternal,
  );

  @override
  void initState() {
    super.initState();
    viewerSession = widget.session;
    sessionGeneration = viewerSession.generation;
    authority = workspaceAuthority(w);
    if (widget.inCollection) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
          viewerFocus.requestFocus();
        }
      });
    }
    pinned = widget.target.version;
    frame.addListener(_frameChanged);
    widget.session.addListener(_discussionAvailability);
    _voiceOver.addListener(_voiceOverChanged);
    deployment = widget.session.deployment;
    if (deployment == null) {
      unawaited(
        widget.session.readDeployment().then((value) {
          if (!mounted) return;
          setState(() => deployment = value);
          _tellShare();
        }),
      );
    }
    unawaited(_load(pinned));
    poll = RaftForegroundPeriodic(
      const Duration(seconds: 60),
      () => unawaited(_checkNewer()),
    );
  }

  @override
  void dispose() {
    _commentLandings.dispose();
    final regular = _regularCommentsRoute;
    _regularCommentsRoute = null;
    if (regular != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (regular.isActive) regular.navigator?.removeRoute(regular);
      });
    }
    _removeReportSheet();
    _removeDetailsSheet();
    _removeShareSheet();
    unawaited(_sharedLease?.dispose());
    unawaited(_ownSharing?.dispose());
    poll?.dispose();
    viewerSession.removeListener(_discussionAvailability);
    review
      ?..removeListener(_draftsChanged)
      ..removeListener(_commentsChanged)
      ..dispose();
    discussion
      ?..removeListener(_discussionScopeChanged)
      ..removeListener(_commentsChanged)
      ..dispose();
    commentsFocus.dispose();
    moreFocus.dispose();
    _reviewComposerState.dispose();
    viewerFocus.dispose();
    _voiceOver.removeListener(_voiceOverChanged);
    frame.removeListener(_frameChanged);
    frame.dispose();
    _selection.dispose();
    super.dispose();
  }

  void _selectionChanged() {
    if (mounted) setState(() {});
  }

  /// The drafts bar comes and goes at the page's foot (ArtifactReviewBatchBar draws itself from
  /// the same store): the touch selection's toolbar sits above it while it is there.
  void _draftsChanged() {
    final waiting = review?.drafts.isNotEmpty == true;
    if (!mounted || waiting == _draftsWaiting) return;
    setState(() => _draftsWaiting = waiting);
  }

  /// Whether the person may comment on what they select in the shown file (Web `canComment`).
  bool _selectionCommentable(ArtifactViewerData data) =>
      _commentableFile(data) != null && _framed(data) && _webView;

  ArtifactKind _frameKind(ArtifactViewerData data) => shownPath == null
      ? data.card.kind
      : (_shownFile(data)?.kind ?? data.card.kind);

  /// The frame a selection belongs to: this version and file, this attempt and run of it.
  String _selectionFrame(ArtifactViewerData data) =>
      '${data.card.id}@${data.card.version}:$shownPath#$frameAttempt/${frame.runs}';

  /// The frame on screen now, or an empty name where there is none: what Escape is about.
  String _selectionFrameNow() {
    final shown = data;
    return shown == null ? '' : _selectionFrame(shown);
  }

  /// Escape on the open comment card (Web `escapeTopCard` on the dismissal layer): it closes,
  /// its words kept on this device, and the page's selection goes with it. True when it did.
  bool _closeSelectionCard() {
    final shown = data;
    final open = shown == null ? null : _openSelection(shown);
    if (open == null || !open.writing) return false;
    _selection.commentSent();
    return true;
  }

  /// The open selection in the shown frame, where the person may comment on it.
  ArtifactPageSelection? _openSelection(ArtifactViewerData data) =>
      _selectionCommentable(data) && frame.ready
      ? _selection.selectionIn(_selectionFrame(data))
      : null;

  Widget _selectionComposer(
    BuildContext context,
    ArtifactViewerData data,
    ArtifactPageSelection selection, {
    required bool armed,
  }) {
    final file = _commentableFile(data);
    final store = discussion;
    if (file == null || store == null) return const SizedBox.shrink();
    final report = selection.report;
    return ArtifactCommentComposer(
      key: ValueKey('artifact-selection-composer-${selection.key}'),
      store: store,
      review: review,
      conversationId: _commentChannel,
      active: () => _commentActive(data),
      version: file.version,
      place: ArtifactCommentPlace(
        artifactPlacedFilePath(data.files, report.place) ?? file.path,
        report.commentAnchor,
      ),
      pagePlace: report.place,
      // Web `autoFocusKey`: the box a report opened (a picked block) takes the focus once its
      // arming is over, never in its first moments; the box the person's own press opened (the
      // selection is no longer armed by then) takes it at once, so a phone raises the keyboard.
      autofocusKey: armed ? null : selection.key,
      discard: _selectionDiscard,
      onOwnText: (own) => _selection.composerHasOwnText = own,
      onDone: (_) => _selection.commentSent(),
      onReviewComposerChanged: _reviewComposerChanged,
    );
  }

  /// The selection card's ×: the words it keeps on this device go first, then it closes (Web
  /// ArtifactComposeCard). Closed any other way (Escape, Back, a press outside), they are kept.
  void _cancelSelectionComposer() {
    _selectionDiscard();
    _selection.commentSent();
  }

  void _frameChanged() {
    if (!mounted) return;
    // A new run of the page (a reload, a restart): what the last run reported is gone with it,
    // strip and all, and the same words selected in the new page are a new selection.
    if (frame.runs != _frameRuns) {
      _frameRuns = frame.runs;
      _selection.frameGone();
    }
    if (frame.findRequests > 0 && !finding && frame.ready) finding = true;
    setState(() {});
  }

  /// VoiceOver turning on while a frame is mounted rebuilds now, so the platform view is gone
  /// before this frame's semantics flush (build runs first): the crash path in
  /// `artifactFrameSupportFor`.
  void _voiceOverChanged() {
    if (mounted) setState(() {});
  }

  /// Reads the viewer for [version] (null: the latest). While another
  /// version is shown, it stays until the answer comes; a failed switch keeps
  /// it with a notice (Web `useArtifactViewer`).
  Future<void> _load(int? version, {bool picked = false}) async {
    final mine = ++ticket;
    if (data != null) {
      if (panel == _Panel.comments && _commentsIntent?.filePath != null) {
        _closeComments();
      }
      setState(() => switching = true);
    }
    try {
      final result = await api.viewer(
        ArtifactLinkTarget(widget.target.id, version),
      );
      if (!current || mine != ticket) return;
      setState(() {
        switching = false;
        failedVersion = null;
        failedLatest = false;
        if (result == null) {
          if (data == null) unavailable = true;
          return;
        }
        data = result;
        _mountDiscussion();
        firstFrame = result.frame;
        frameAttempt++;
        // Another version's page: the selection made in the one before it is gone.
        _selection.frameGone();
        _anotherPage();
        _frameLinksAsked.clear();
        pinned = result.card.pinned ? result.card.version : null;
        shownPath = null;
        _commentsIntent = null;
        report = null;
        if (newer != null && newer!.version <= result.card.latestVersion) {
          newer = null;
        }
      });
      if (result != null) widget.onShownTitle?.call(result.card.title);
      if (result != null && picked) widget.onVersionPicked?.call(pinned);
    } catch (_) {
      if (!current || mine != ticket) return;
      setState(() {
        switching = false;
        final shown = data;
        if (shown == null) {
          unavailable = true;
        } else {
          failedLatest = version == null;
          failedVersion = version;
          // [_pick] and [didUpdateWidget] set [pinned] before the read; the
          // version still on screen is what stays pinned, so a later link to
          // the version that failed still loads it.
          pinned = shown.card.pinned ? shown.card.version : null;
        }
      });
    }
  }

  void _pick(int? version) {
    pinned = version;
    unawaited(_load(version, picked: true));
  }

  @override
  void didUpdateWidget(ArtifactWorkspaceViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The same Artifact retargeted by its host to a version this viewer
    // does not show (a host that echoes [onVersionPicked] back is already
    // there).
    final target = widget.target;
    if (widget.openSequence != oldWidget.openSequence &&
        target.id == oldWidget.target.id &&
        target.commentId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openCommentInList(target.commentId);
      });
    }
    if (target.id == oldWidget.target.id &&
        target.version != oldWidget.target.version &&
        target.version != pinned) {
      pinned = target.version;
      unawaited(_load(target.version));
    }
  }

  /// Whether a newer version is out (Web `useArtifactNewerVersion`: a poll
  /// every 60 s while visible, through the object summaries).
  Future<void> _checkNewer() async {
    final shown = data;
    if (!widget.presented || shown == null || shown.card.fromAnotherServer) {
      return;
    }
    final summaries = widget.session.summaries;
    final target = ArtifactLinkTarget(shown.card.id);
    summaries.invalidate(shown.card.id);
    summaries.stateOf(target);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    for (var i = 0; i < 40 && mounted; i++) {
      final state = summaries.stateOf(target);
      if (state is ArtifactLinkOk) {
        final latest = state.card.latestVersion;
        if (latest > shown.card.latestVersion && mounted) {
          setState(() => newer = (version: latest, publisher: null));
        }
        return;
      }
      if (state is! ArtifactLinkLoading) return;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  late final ValueListenable<bool> _voiceOver =
      widget.voiceOver ?? MacosVoiceOver.instance;

  String get _os => widget.operatingSystem ?? Platform.operatingSystem;

  bool get _webView =>
      artifactFrameSupportFor(_os, voiceOver: _voiceOver.value) ==
          ArtifactFrameSupport.webView &&
      (widget.webViewBuilder != null || WebViewPlatform.instance != null) &&
      deployment?.contentDomain != null;

  ArtifactFile? _shownFile(ArtifactViewerData data) {
    final path = shownPath;
    if (path == null) return data.entry;
    return data.files.where((f) => f.path == path).firstOrNull ?? data.entry;
  }

  bool _framed(ArtifactViewerData data) {
    if (shownPath == null) return data.card.kind.framed;
    return _shownFile(data)?.kind.framed ?? false;
  }

  bool get _readsInOwnServer => data?.card.fromAnotherServer != true;

  bool _canDelete(ArtifactViewerData? shown) =>
      current &&
      viewerSession.enabled &&
      shown != null &&
      !shown.card.fromAnotherServer &&
      shown.capabilities.delete;

  bool _canComment(ArtifactViewerData shown) =>
      current && shown.capabilities.comment && discussion?.current == true;

  bool _reportInCommentsMenu(ArtifactViewerData shown) =>
      _canComment(shown) &&
      shown.card.kind.framed &&
      _shownFile(shown) != null &&
      _webView;

  RaftMenuEntry _reportEntry(BuildContext context) => RaftMenuEntry(
    label: raftText(context, "Doesn't display well here"),
    glyph: RaftGlyph.monitorSmartphone,
    onPressed: _reportDisplay,
  );

  void _removeReportSheet() {
    final route = reportSheet;
    if (route == null) return;
    reportSheet = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  void _reportDisplay() {
    final shown = data;
    if (shown == null || !_canComment(shown)) return;
    final box = reportArea.currentContext?.findRenderObject();
    final area = box is RenderBox && box.hasSize && !box.size.isEmpty
        ? '${box.size.width.round()}x${box.size.height.round()} CSS px'
        : null;
    final ratio = (View.of(context).devicePixelRatio * 100).round() / 100;
    final ratioText = ratio == ratio.round() ? '${ratio.round()}' : '$ratio';
    final file = shown.files.length > 1 ? _shownFile(shown)?.path : null;
    final os = switch (_os) {
      'android' => 'Android',
      'ios' => 'iOS',
      'linux' => 'Linux',
      'macos' => 'macOS',
      'windows' => 'Windows',
      _ => null,
    };
    final text = [
      "Display report from Raft's viewer:",
      'Version: v${shown.card.version}',
      if (file != null) 'Shown file: $file',
      '${area == null ? '' : 'Page area: $area · '}Pixel ratio: ${ratioText}x',
      if (os != null) 'Browser: $os',
      '',
      '',
    ].join('\n');
    final insert = ArtifactCommentInsert(text);
    discussion!.showAll();
    if (widget.page) {
      setState(() {
        report = null;
        _commentsIntent = null;
        discussionLanding = false;
        panel = _Panel.none;
      });
      unawaited(_openReportSheet(shown, insert));
      return;
    }
    setState(() {
      report = insert;
      _commentsIntent = null;
      discussionLanding = false;
      panel = _Panel.comments;
    });
  }

  Future<void> _openReportSheet(
    ArtifactViewerData shown,
    ArtifactCommentInsert insert,
  ) async {
    final store = discussion!;
    final review = this.review;
    final handle = RaftSheetMetrics.handleBox(RaftTokens.of(context));
    final height = MediaQuery.sizeOf(context).height;
    final route = raftPresentedRoute<void>(
      context,
      policy: const RaftPresentationPolicy(
        compact: RaftSurfaceForm.sheet,
        medium: RaftSurfaceForm.sheet,
        wide: RaftSurfaceForm.sheet,
      ),
      label: raftText(context, 'Comments'),
      sheetInitialSize: (.7 + handle / height).clamp(
        .7,
        RaftSheetMetrics.largeDetent,
      ),
      dragDismissible: RaftInteraction.of(context).touch,
      content: (context, _) => RaftSheet.fixed(
        child: ArtifactCommentsPanel(
          store: store,
          review: review,
          data: shown,
          conversationId: _commentChannel,
          active: () => _commentActive(shown) && reportSheet != null,
          insert: insert,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    );
    reportSheet = route;
    await Navigator.of(context, rootNavigator: true).push(route);
    if (identical(reportSheet, route)) reportSheet = null;
    if (identical(discussion, store)) store.looked();
  }

  Future<void> _deleteArtifact() async {
    final shown = data;
    if (shown == null || !_canDelete(shown) || confirmingDelete) return;
    final id = shown.card.id;
    final target = widget.target;
    final versionTicket = ticket;
    final route = ModalRoute.of(context);
    bool stillShown() =>
        current &&
        widget.target == target &&
        ticket == versionTicket &&
        data?.card.id == id &&
        (route?.isActive ?? true);
    Future<void>? pending;
    var deleted = false;
    Future<void> confirm() async {
      if (deleted || !stillShown() || !_canDelete(data)) return;
      try {
        await viewerSession.deleteArtifact(id, sessionGeneration);
        deleted = true;
      } catch (_) {
        if (stillShown() && viewerSession.enabled) rethrow;
      }
    }

    confirmingDelete = true;
    try {
      final accepted = await RaftConfirmDialog.show(
        context,
        RaftConfirmDialog(
          title: raftText(context, 'Delete this Artifact?'),
          cssTitle: true,
          message: raftFormat(
            context,
            'Everyone loses access to “{title}” and all of its versions.',
            {'title': shown.card.title},
          ),
          confirmLabel: raftText(context, 'Delete Artifact'),
          loadingLabel: raftText(context, 'Processing…'),
          surfaceKey: const ValueKey('artifact-delete-dialog'),
          confirmKey: const ValueKey('artifact-delete-confirm'),
          onConfirm: () =>
              pending ??= confirm().whenComplete(() => pending = null),
        ),
        overModal: !widget.inCollection && !widget.page && !widget.inline,
      );
      if (accepted == true &&
          deleted &&
          stillShown() &&
          (route?.isCurrent ?? true)) {
        (widget.onDeleted ?? widget.onClose)();
      }
    } finally {
      confirmingDelete = false;
    }
  }

  Future<void> _download() async {
    final shown = data;
    if (shown != null) await actions.download(context, shown);
  }

  Future<void> _downloadShownFile() async {
    final shown = data;
    final file = shown == null ? null : _shownFile(shown);
    if (shown != null && file != null) {
      await actions.downloadFile(context, shown.card, file);
    }
  }

  /// Web `useArtifactSettle`: Settle it, or take it back to Working. The
  /// answer goes on the data shown at once (the head's tag and the menu follow
  /// it), so a read of new data takes the server's word again. A settle that
  /// changed something has the follow state read again: the server follows
  /// whoever never unfollowed it, and the menu says Unfollow then.
  Future<void> _toggleSettled() async {
    final shown = data;
    final settlement = shown?.card.settlement;
    if (shown == null || settlement == null || settling) return;
    setState(() => settling = true);
    _tellDetails();
    try {
      final answer = await actions.setSettled(
        context,
        shown.card,
        settled: settlement.settled == null,
      );
      if (answer != null) {
        _reportOwn(ArtifactOwnSettle(shown.card.id, settled: answer.settled));
      }
      // Kept on the data it was made on: a read that landed meanwhile has the
      // server's own word, which is the later one.
      if (answer == null || !current || !identical(data, shown)) return;
      final answered = shown.copyWith(
        card: shown.card.withSettled(answer.settled),
      );
      setState(() => data = answered);
      if (answer.settled == null || !answer.changed) return;
      // Whether it follows now is the server's to say (not if the reader once
      // unfollowed it), and a failed read just leaves the label as it was.
      try {
        final fresh = await api.viewer(ArtifactLinkTarget(shown.card.id));
        if (fresh != null) {
          _reportOwn(
            ArtifactOwnFollow(shown.card.id, following: fresh.following),
          );
        }
        if (fresh == null || !current || !identical(data, answered)) return;
        setState(() => data = answered.copyWith(following: fresh.following));
      } catch (_) {}
    } finally {
      if (mounted) setState(() => settling = false);
      _tellDetails();
    }
  }

  /// R7: the head offers the Details only where the surface is certain to
  /// hold a section — Status is there, or there are Artifacts opened lately
  /// here to switch between. Presence and backlinks are reads, so they can
  /// never be the reason the trigger is shown, only add a section to a
  /// surface that already had one.
  ///
  /// The recent list widens it to the one case Status cannot reach: an
  /// Artifact of another server carries no `settled`, and its presence and
  /// backlinks reads answer nothing, so until this it could never be opened
  /// at all.
  bool get _detailsOffered =>
      data != null &&
      (data!.card.settlement != null || ArtifactRecentShown.switchable(recent));

  /// The signed-in reader as one actor of the presence list.
  ///
  /// Web's `presenceViewer` hands `data.viewer` straight to the model because
  /// its viewer data carries a whole actor. Here it is only a type and an id
  /// (`ArtifactViewerActor`), which is what the list must count the reader
  /// by, so the identity comes from it and the name, handle and picture from
  /// the signed-in person. §3c of the design says to take the id from
  /// `w.client.user` too; the viewer answer's is the server's own word for
  /// the same reader, it is never empty where the answer has one, and it is
  /// the only one that can be an agent, so it wins. The row says "You"
  /// either way.
  ArtifactActor? _reader(ArtifactViewerData shown) {
    final viewer = shown.viewer;
    if (viewer == null) return null;
    final user = w.client.user;
    return ArtifactActor(
      type: viewer.type,
      id: viewer.id,
      name: user?.string('name') ?? '',
      displayName: user?.string('displayName') ?? '',
      avatarUrl: user?.string('avatarUrl'),
    );
  }

  /// Who is here now and who has read it, or null where there is no section
  /// at all: the read is out, it failed or was refused (R2), or the reader is
  /// alone (R4, Web `someoneElse`).
  ArtifactPresenceModel? _presence(ArtifactViewerData? shown) {
    final answer = presence;
    if (answer == null || shown == null) return null;
    final model = artifactPresenceModel(
      answer,
      viewer: _reader(shown),
      shownVersion: shown.card.version,
      latestVersion: shown.card.latestVersion,
    );
    return model.someoneElse ? model : null;
  }

  /// The conversation this Artifact is open beside, or null everywhere else
  /// (the Artifacts home, a `thread` channel, a conversation this reader has
  /// lost): then nothing is remembered and there is no section (R5, Web's
  /// `ArtifactConversationContext` of null).
  ///
  /// **A deliberate divergence from Web, not a port of it.** Web's place is a
  /// React context `ChatPanel` provides around the conversation's side card,
  /// so an Artifact opened over a dialog renders outside that provider and is
  /// remembered nowhere: "Absent everywhere else (the shell's card, over a
  /// dialog, the Artifacts home): the title is plain there"
  /// (`artifactRecentConversation.ts:21-22`). Here the judgement is the
  /// **route's**, and a dialog over #design is still on #design, so an
  /// Artifact opened there goes into #design's list and Web's never would.
  /// Kept that way on purpose: it was opened beside that conversation and a
  /// reader looking for it will look there. It changes what is stored, not
  /// only what is drawn, and is recorded in `docs/state-parity.json` under
  /// `artifact.details`.
  ///
  /// (`insideChannelSideArea` is what would narrow this to Web's rule, as
  /// `_channelColumn` pairs the two at `artifact_place.dart:80-83`.)
  RaftChannel? get _recentPlace => ChannelSideCards.conversation(w);

  /// Keeps this Artifact in its conversation's list and reads the list back,
  /// so the head's gate (R7) and the section see the same rows the store
  /// holds. Beside no conversation nothing is written and the list is empty.
  void _rememberRecent() {
    final shown = data;
    final place = _recentPlace;
    if (shown == null || place == null) {
      recent = const [];
      return;
    }
    // Web's `openedAt`: when the Artifact's place was opened, which this app
    // already stamps in epoch milliseconds (`DesktopBrowserTabs.nextPlacement`).
    final opened =
        ChannelArtifactPlace.of(w).forConversation(place.id)?.openedAt ?? 0;
    rememberArtifactRecent(
      w,
      place.id,
      ArtifactRecentEntry(
        id: artifactLinkId(shown.card.id),
        title: shown.card.title,
        version: shown.card.version,
        openedAt: opened > 0 ? opened : _cameUp,
      ),
    );
    recent = recallArtifactRecent(w, place.id);
  }

  /// The Artifacts opened lately here, or null where there is no section:
  /// beside no conversation, or fewer than two entries — one is the Artifact
  /// in front and there is nothing to switch to (R5).
  ArtifactRecentShown? _recent(ArtifactViewerData? shown) {
    final place = _recentPlace;
    if (shown == null ||
        place == null ||
        !ArtifactRecentShown.switchable(recent)) {
      return null;
    }
    return ArtifactRecentShown(
      items: recent,
      current: artifactLinkId(shown.card.id),
      where: artifactRecentWhere(place),
    );
  }

  /// Everything the Details shows of [shown] now.
  ArtifactDetails _details(ArtifactViewerData? shown) {
    final settlement = shown?.card.settlement;
    return ArtifactDetails(
      status: settlement == null
          ? null
          : ArtifactStatus(
              settlement: settlement,
              readerId: shown!.viewer?.id,
              busy: settling,
              // Only a reader who may comment may settle it, as in ⋯, and
              // only while this presentation has Artifacts at all: losing the
              // session loses the settle route with it, so the pill goes back
              // to being a plain label rather than a button that would fail.
              onToggle: shown.capabilities.comment && widget.session.enabled
                  ? () => unawaited(_toggleSettled())
                  : null,
            ),
      presence: _presence(shown),
      backlinks: shown == null
          ? null
          : ArtifactBacklinksShown.of(backlinks, w.channelById),
      recent: _recent(shown),
    );
  }

  /// Tells the open Details what it shows now. The [data] setter calls this,
  /// and so does every write of [settling], of [presence], of [backlinks] and
  /// of [recent]: those are everything the surface reads, and it cannot see a
  /// [setState] of its own host.
  void _tellDetails() => _detailsModel?.value = _details(data);

  /// Reads who is here, once, for a Details that is opening. A failure or a
  /// refusal answers null and leaves the last answer as it was; with none,
  /// the section is simply absent.
  Future<void> _readPresence(String id) async {
    final answer = await api.presence(id);
    if (answer == null || !current || data?.card.id != id) return;
    setState(() => presence = answer);
    _tellDetails();
  }

  /// Reads what links to the Artifact, once, for a Details that is opening.
  /// A failure, a refusal or an answer not of its shape answers null and
  /// leaves the last answer as it was; with none, the section is absent.
  Future<void> _readBacklinks(String id) async {
    final answer = await api.backlinks(id);
    if (answer == null || !current || data?.card.id != id) return;
    setState(() => backlinks = answer);
    _tellDetails();
  }

  /// The Details trigger's accessible name: the words it shows first (WCAG
  /// 2.5.3), then what it opens, then who is here and who has seen the
  /// latest. Web splits those over two triggers — the title's details trigger
  /// names how many are here, the readers' face stack names who has seen the
  /// latest — and this head has one trigger for both.
  String _detailsName(BuildContext context, ArtifactPresenceModel? here) {
    final latest = data?.card.latestVersion;
    return [
      ?_hereCount(context, here),
      raftText(context, 'Details'),
      if (here != null && here.seenLatest > 0)
        icuText(
          context,
          '{count, plural, one {# has seen the latest} '
          'other {# have seen the latest}}',
          {'count': here.seenLatest},
        ),
      if (here != null && here.notSeenLatest > 0 && latest != null)
        icuText(
          context,
          "{count, plural, one {# hasn't seen v{latest}} "
          "other {# haven't seen v{latest}}}",
          {'count': here.notSeenLatest, 'latest': latest},
        ),
      // Web `artifacts.presence.summarySeparator`, the same string in every
      // catalog.
    ].join(' · ');
  }

  /// "2 viewing" (Web `artifacts.presence.metaCount`), or null where nobody
  /// else is here now.
  ///
  /// The number is everyone here, the reader among them; what it is drawn at
  /// all for is somebody *else* being here. Those are two different counts in
  /// Web too: `othersHereNow` decides (`ArtifactDetailsTitle.tsx:97,104`) and
  /// `here.length` is the number both of its triggers format (`:104`,
  /// `ArtifactPresence.tsx:150,170`). So with you
  /// and one other person in it, the head says "2 viewing", and alone you see
  /// no count at all.
  String? _hereCount(BuildContext context, ArtifactPresenceModel? here) =>
      here == null || here.othersHereNow <= 0
      ? null
      : raftFormat(context, '{count} viewing', {'count': here.here.length});

  /// Takes the open Details off the screen, for a row that opened something
  /// (Web's `onOpened`). The `await` in [_openDetails] then returns and clears
  /// the state. Not [_removeDetailsSheet], which is for the other direction —
  /// the viewer going away under the surface — and disposes the notifier a
  /// still-mounted route would read.
  ///
  /// Every row that navigates closes the surface first, and not only because
  /// a card left standing over what it jumped to looks wrong: [_openOrigin]
  /// replaces the history entry the viewer stands on, and while the Details
  /// is on top of it, that entry is the Details'.
  void _closeDetails() {
    final route = detailsSheet;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  /// Opens that person or agent, and closes the Details first.
  void _openActor(ArtifactActor actor) {
    final id = actor.id;
    if (id == null || id.isEmpty) return;
    _closeDetails();
    w.openProfile(
      actor.type == 'agent' ? RaftProfileKind.agent : RaftProfileKind.human,
      id,
    );
  }

  /// Opens the Artifact a "Linked from" document row names, where this viewer
  /// itself is (`openWorkspaceArtifact`, as the dashboard's rows do), with the
  /// row's own card as the viewer's head while its data loads.
  void _openBacklinkDocument(ArtifactCard card) {
    _closeDetails();
    unawaited(
      openWorkspaceArtifact(
        context,
        w,
        ArtifactLinkTarget(card.id),
        seed: card,
      ),
    );
  }

  /// Opens the message a "Linked from" discussion row stands for, through the
  /// same jump the head's origin link uses.
  ///
  /// Web opens a reply in its thread (`openMessage` takes the thread root);
  /// `jumpToMessage` takes a conversation and a message, so a reply opens in
  /// its conversation at that message instead. The row carries the root it
  /// hangs off all the same, because that is what the message is, and the
  /// head's own origin link already lands the same way.
  void _openBacklinkMessage(ArtifactBacklinkMessage message) {
    _closeDetails();
    unawaited(
      _openOrigin(
        ArtifactOrigin(
          messageId: message.messageId,
          conversationId: message.conversationId,
          threadRootId: message.threadRootId,
        ),
      ),
    );
  }

  /// Opens another Artifact the recent list names, where this viewer itself
  /// is, and closes the Details first (§4.C step 4). The Artifact in front is
  /// not pressable, so nothing here opens what is already open.
  void _openRecent(String linkId) {
    final id = parseArtifactId(linkId);
    if (id == null) return;
    _closeDetails();
    unawaited(openWorkspaceArtifact(context, w, ArtifactLinkTarget(id)));
  }

  /// Web's "All Artifacts in …": the conversation's Files card, where all of
  /// its Artifacts are (`ChatPanel.tsx:1109 showFilesCard`). Not the
  /// Artifacts home, which §3e expected and which this app cannot open
  /// filtered to one conversation anyway (its "By conversation" filter is the
  /// dashboard's own state, `artifact_dashboard.dart:49`, not an address).
  void _openAllArtifacts() {
    final place = _recentPlace;
    if (place == null) return;
    _closeDetails();
    // Web opens the card and leaves it where it is in the stack; already
    // open, this focuses it.
    ChannelSideStore.of(w)
        .setCardOpen(ChannelSideCard.files, true, conversationId: place.id);
  }

  /// The Details' sections, in Web's order (`ArtifactDetailsTitle`'s
  /// `sections`), built with the surface's own context.
  List<ArtifactDetailsSection> _detailsSections(
    BuildContext context,
    ArtifactDetails details,
  ) => [
    if (details.status case final status?)
      ArtifactDetailsSection(
        id: 'status',
        title: raftText(context, 'Status'),
        body: ArtifactStatusSection(status: status),
      ),
    if (details.backlinks case final links?)
      ArtifactDetailsSection(
        id: 'backlinks',
        title: raftFormat(context, 'Linked from {count}', {
          'count': links.countText,
        }),
        body: ArtifactBacklinksBody(
          documents: links.documents,
          discussions: links.discussions,
          onOpenDocument: _openBacklinkDocument,
          onOpenMessage: _openBacklinkMessage,
        ),
      ),
    if (details.presence case final here?)
      ArtifactDetailsSection(
        id: 'presence',
        title: raftText(context, "Who's seen it"),
        body: ArtifactPresenceRows(rows: here.rows, onOpen: _openActor),
      ),
    if (details.recent case final recent?)
      ArtifactDetailsSection(
        id: 'recent',
        // Web's own two labels (`artifacts.viewer.recent.menuLabel` and
        // `…menuLabelPlain`), never an invented heading.
        title: recent.where.isEmpty
            ? raftText(context, 'Recent Artifacts')
            : raftFormat(context, 'Recent Artifacts in {conversation}', {
                'conversation': recent.where,
              }),
        body: ArtifactRecentRows(
          shown: recent,
          onOpen: _openRecent,
          onShowAll: _openAllArtifacts,
        ),
      ),
  ];

  /// Takes the open Details away: with the viewer, or with the authority it
  /// was read under ([reportSheet] does the same). The notifier lives exactly
  /// as long as the route.
  void _removeDetailsSheet() {
    final route = detailsSheet;
    detailsSheet = null;
    _detailsModel?.dispose();
    _detailsModel = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  Future<void> _openDetails() async {
    // One surface at a time: the head's trigger and ⋯'s entry are never both
    // there, but a second press must not orphan the first route.
    if (!_detailsOffered || detailsSheet != null) return;
    final model = ValueNotifier(_details(data));
    final route = artifactDetailsRoute(
      context,
      details: model,
      sections: _detailsSections,
    );
    _detailsModel = model;
    detailsSheet = route;
    // The reads of its own, every time the surface opens (§1: Web's live feed
    // hangs off an object watch this client does not have). Either can answer
    // nothing, and then its section is simply not there.
    final id = data!.card.id;
    unawaited(_readPresence(id));
    unawaited(_readBacklinks(id));
    await Navigator.of(context, rootNavigator: true).push(route);
    if (identical(detailsSheet, route)) _removeDetailsSheet();
  }

  /// The reader's own answer, for the home under the viewer (Web
  /// `reportOwnFollow`, `reportOwnSettle`): told even when the viewer has
  /// closed meanwhile, never once the server or account changed.
  void _reportOwn(ArtifactOwnAnswer answer) {
    if (viewerSession.isCurrent(sessionGeneration)) {
      viewerSession.ownAnswers.report(answer);
    }
  }

  Future<void> _toggleFollow() async {
    final shown = data;
    if (shown == null) return;
    final answer = await actions.setFollowing(shown.card, !shown.following);
    if (answer != null) {
      _reportOwn(ArtifactOwnFollow(shown.card.id, following: answer));
    }
    if (answer != null && current && data?.card.id == shown.card.id) {
      setState(() => data = data!.copyWith(following: answer));
    }
  }

  void _retryFrame() => setState(() {
    firstFrame = null;
    frameAttempt++;
    // Another attempt is another page: nothing the failed one reported stands.
    _selection.frameGone();
  });

  ArtifactFrameHost get _host => ArtifactFrameHost(
    openLink: (uri) => actions.openExternal(uri),
    copyText: (text) async {
      try {
        await copyArtifactFrameText(text);
        if (mounted) {
          showRaftToast(
            context,
            raftText(context, 'Copied'),
            tone: RaftToastRecipeTone.success,
          );
        }
        return true;
      } catch (_) {
        if (mounted) {
          showRaftToast(context, raftText(context, 'Couldn\'t copy'));
        }
        return false;
      }
    },
    // ART2 opens the comment composer here; until then a page's Comment
    // button is declined (the page is told no).
    comments: (_) async => false,
    confirm: (capability, args, title) async =>
        mounted &&
        await confirmArtifactFrameRequest(
          context,
          capability: capability,
          args: args,
          pageTitle: title,
        ),
  );

  /// The links route's answer for each version framed: a retry or another file of the version
  /// reuses it; each version the viewer loads asks again (Web remounts its frame), and a failed
  /// ask is forgotten, so the next frame asks again (503 CONTENT_UNAVAILABLE is "ask later").
  /// Null whenever the viewer is no longer on the session and workspace authority it opened
  /// under: an answer read under one is never given to a frame under another, cached or late.
  final _frameLinksAsked = <String, Future<Object?>>{};

  Future<Object?> _frameLinks(String id, int version) async {
    if (!current) return null;
    final key = '$id@$version';
    final asked = _frameLinksAsked[key] ??= api.links(id, version);
    try {
      final answer = await asked;
      return current ? answer : null;
    } catch (_) {
      if (identical(_frameLinksAsked[key], asked)) _frameLinksAsked.remove(key);
      rethrow;
    }
  }

  Widget _frame(BuildContext context, ArtifactViewerData data) {
    final card = data.card;
    final file = _shownFile(data);
    final kind = shownPath == null ? card.kind : (file?.kind ?? card.kind);
    final pageUrl = actions.addressOf(card);
    if (!_webView) {
      return ArtifactOpenInBrowser(
        title: card.title,
        pageUrl: pageUrl,
        open: actions.openExternal,
      );
    }
    final t = RaftTokens.of(context);
    final dark = t.dark;
    final use = shownPath == null ? firstFrame : null;
    final path = shownPath;
    final selecting = _selectionCommentable(data);
    final selectionFrame = _selectionFrame(data);
    final touch = RaftInteraction.of(context).touch;
    final view = ArtifactFrameView(
      key: ValueKey(
        'artifact-frame-${card.id}@${card.version}:$path#$frameAttempt',
      ),
      artifactId: card.id,
      version: card.version,
      title: path ?? card.title,
      appOrigin: deployment!.webOrigin,
      contentDomain: deployment!.contentDomain!,
      firstLocation: use,
      locate: () {
        firstFrame = null;
        return api.frame(card.id, version: card.version, path: path);
      },
      host: _host,
      hostScript: widget.hostScript ?? artifactHostScript,
      links: kind == ArtifactKind.pdf
          ? null
          : () => _frameLinks(card.id, card.version),
      controller: frame,
      dark: dark,
      theme: kind == ArtifactKind.markdown
          ? artifactPageTheme(t.colors)
          : const {},
      webViewBuilder: widget.webViewBuilder,
      annotating: _selection.annotating(
        canComment: selecting,
        kind: kind,
        touch: touch,
        frame: selectionFrame,
      ),
      marks: _pageMarks(data),
      focusedMark: _focusedMark,
      onMarkReport: (report) => _onMarkReport(report, data),
      // Read as the report comes: a new run of the frame may have started since this build.
      onAnnotation: (report) => _selection.report(
        report,
        frame: _selectionFrame(data),
        canComment: _selectionCommentable(data),
      ),
    );
    final selection = touch ? null : _openSelection(data);
    // The viewer route's ticket is spent by this mount.
    firstFrame = null;
    final failed =
        frame.status == ArtifactFrameStatus.fallback ||
        frame.status == ArtifactFrameStatus.error;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: failed, child: view),
        if (failed)
          ColoredBox(
            color: t.panel,
            child: artifactFrameStateView(
              context,
              frame,
              onRetry: _retryFrame,
              onOpenInBrowser: () => unawaited(actions.openExternal(pageUrl)),
              onDownload: _readsInOwnServer ? _downloadShownFile : null,
            ),
          )
        else if (!frame.ready)
          ArtifactLoadingSplash(
            kind: kind,
            starting: frame.status == ArtifactFrameStatus.starting,
          )
        else if (selection != null)
          CallbackShortcuts(
            bindings: {
              // Web ArtifactSelectionComposer `close`: the box goes, its words kept on this
              // device (only its × drops them) and the page's selection taken with it; the
              // Comment button alone goes as the selection it is for, the page keeping the
              // words it has highlighted (`clearSelection`).
              const SingleActivator(
                LogicalKeyboardKey.escape,
              ): selection.writing
                  ? _selection.commentSent
                  : _selection.clearSelection,
            },
            child: ArtifactSelectionPointerLayer(
              comments: _selection,
              selection: selection,
              onCancel: _cancelSelectionComposer,
              composer: (context, selection, {required armed}) =>
                  _selectionComposer(context, data, selection, armed: armed),
            ),
          ),
      ],
    );
  }

  Widget _content(BuildContext context, ArtifactViewerData data) {
    final card = data.card;
    final activityAddress = discussion?.current != true && shownPath == null
        ? _activityBrowserAddress(card)
        : null;
    if (activityAddress != null) {
      return ArtifactOpenInBrowser(
        title: card.title,
        pageUrl: activityAddress,
        open: actions.openExternal,
      );
    }
    final file = _shownFile(data);
    final kind = shownPath == null ? card.kind : (file?.kind ?? card.kind);
    final download = _readsInOwnServer && file != null
        ? () => unawaited(_downloadShownFile())
        : null;
    final nativeMarkdown =
        widget.inCollection &&
        !_webView &&
        kind == ArtifactKind.markdown &&
        file != null &&
        _readsInOwnServer;
    if (_framed(data) && !nativeMarkdown) return _frame(context, data);
    if (file != null && (artifactDrawnKind(kind) || nativeMarkdown)) {
      return ArtifactDrawnContent(
        key: ValueKey('artifact-drawn-${card.id}@${card.version}:${file.path}'),
        kind: kind,
        path: file.path,
        read: artifactDrawnKind(kind)
            ? () => widget.session.drawnFileBytes(
                card.id,
                file.path,
                card.version,
              )
            : () => api.fileBytes(card.id, file.path, card.version),
        onDownload: download,
        onUnits: (units) =>
            discussion?.showShellUnits(card.version, file.path, units),
      );
    }
    return ArtifactNoPreview(onDownload: download);
  }

  Uri? _activityBrowserAddress(ArtifactCard card) {
    final target = widget.target;
    if (card.version != (target.version ?? card.latestVersion)) return null;
    final review = target.reviewId;
    final slug = w.server?.string('slug');
    if (review != null && slug != null && slug.isNotEmpty) {
      final location = RaftLocation.at(
        serverSlug: slug,
        route: RaftRoute.activity,
        query: {
          'artifact': artifactLinkId(target.id),
          if (target.version case final version?) 'version': '$version',
          'review': review,
        },
      );
      return actions.webOrigin.resolveUri(location.uri);
    }
    final comment = target.commentId;
    if (comment == null) return null;
    return artifactUrl(
      actions.webOrigin,
      target.id,
      target.version,
    ).replace(queryParameters: {'panel': 'comments', 'comment': comment});
  }

  List<RaftMenuEntry> _menu(
    BuildContext context,
    ArtifactViewerData data, {
    RaftMenuEntry? menuReview,
    RaftMenuEntry? menuComments,
    RaftMenuEntry? menuDetails,
    bool openActionInHeader = false,
  }) {
    String tr(String s) => raftText(context, s);
    final card = data.card;
    final own = _readsInOwnServer;
    final collectionCard = widget.inCollection && !widget.page;
    final rename = data.capabilities.publish
        ? RaftMenuEntry(
            label: tr(widget.inCollection ? 'Rename' : 'Rename Artifact'),
            glyph: RaftGlyph.pencil,
            onPressed: () => unawaited(_manage(ArtifactManageAction.rename)),
          )
        : null;
    final itself = [
      if (widget.inCollection) ?rename,
      if (own && data.versions.isNotEmpty)
        RaftMenuEntry(
          label: tr('Version history'),
          glyph: collectionCard ? RaftGlyph.history : RaftGlyph.clock,
          onPressed: collectionCard
              ? null
              : () => setState(() => panel = _Panel.versions),
          submenu: collectionCard ? _versionChoices(context, data) : const [],
          submenuSide: RaftDropdownSide.left,
          openSubmenuOnHover: collectionCard,
        ),
      if (data.files.isNotEmpty)
        RaftMenuEntry(
          label: tr('Files'),
          glyph: collectionCard ? RaftGlyph.files : RaftGlyph.folderOpen,
          onPressed: () => setState(() => panel = _Panel.files),
        ),
      if (own && data.entry != null)
        RaftMenuEntry(
          label: tr(data.files.length > 1 ? 'Download all' : 'Download'),
          glyph: collectionCard && data.files.length > 1
              ? RaftGlyph.folderDown
              : RaftGlyph.download,
          onPressed: () => unawaited(_download()),
        ),
    ];
    // Web ArtifactViewerMenu's change group: Settle or Unsettle (#334), for
    // whoever may comment on it where the card says Settled at all, then
    // Delete. (Rename is a line above in this app, beside who can see it.)
    final settlement = card.settlement;
    final change = [
      if (settlement != null && data.capabilities.comment)
        RaftMenuEntry(
          label: tr(settlement.settled == null ? 'Settle' : 'Unsettle'),
          glyph: settlement.settled == null
              ? RaftGlyph.circleCheck
              : RaftGlyph.undo2,
          onPressed: settling ? null : () => unawaited(_toggleSettled()),
        ),
      if (_canDelete(data))
        RaftMenuEntry(
          label: tr('Delete'),
          glyph: RaftGlyph.trash2,
          onPressed: () => unawaited(_deleteArtifact()),
        ),
    ];
    return [
      if ((!widget.inCollection || widget.page) && !openActionInHeader)
        RaftMenuEntry(
          label: tr('Open in browser'),
          glyph: RaftGlyph.arrowUpRight,
          onPressed: () {
            final address = _activityBrowserAddress(card);
            unawaited(
              address == null
                  ? actions.openInBrowser(card)
                  : actions.openExternal(address),
            );
          },
        ),
      ?menuReview,
      ?menuComments,
      ?menuDetails,
      if (_commentableFile(data) case final file?)
        RaftMenuEntry(
          label: tr('Comment on this file'),
          glyph: RaftGlyph.messageSquare,
          onPressed: () => _openFileComment(file),
        ),
      if ((!widget.inCollection || widget.page) &&
          _framed(data) &&
          _webView &&
          frame.ready)
        RaftMenuEntry(
          label: tr('Find in page'),
          glyph: RaftGlyph.search,
          onPressed: () => setState(() => finding = true),
        ),
      if (!widget.inCollection ||
          widget.page ||
          menuReview != null ||
          menuComments != null ||
          menuDetails != null)
        const RaftMenuEntry.separator(),
      // Web ArtifactViewerMenu's share group: Share (who can open it, Send to
      // conversation and the rest), then Copy link.
      RaftMenuEntry(
        label: tr('Share'),
        glyph: RaftGlyph.share,
        onPressed: () => unawaited(_openShare()),
      ),
      RaftMenuEntry(
        label: tr('Copy link'),
        glyph: RaftGlyph.link,
        onPressed: () => unawaited(actions.copyLink(context, card)),
      ),
      if (!widget.inCollection)
        ?rename
      else if (_visibilityChoices(context, data) case final choices
          when choices.isNotEmpty)
        RaftMenuEntry(
          label: tr('Who can see'),
          glyph: RaftGlyph.users,
          submenu: choices,
          submenuSide: RaftDropdownSide.left,
          openSubmenuOnHover: collectionCard,
        ),
      if (itself.isNotEmpty) ...[const RaftMenuEntry.separator(), ...itself],
      if (own) ...[
        const RaftMenuEntry.separator(),
        RaftMenuEntry(
          label: tr(data.following ? 'Unfollow' : 'Follow'),
          glyph: collectionCard
              ? (data.following
                    ? RaftGlyph.unfollowArtifact
                    : RaftGlyph.followArtifact)
              : (data.following ? RaftGlyph.bellOff : RaftGlyph.bell),
          onPressed: () => unawaited(_toggleFollow()),
        ),
        if (_canComment(data) && !_reportInCommentsMenu(data))
          _reportEntry(context),
      ],
      if (change.isNotEmpty) ...[const RaftMenuEntry.separator(), ...change],
      // Web ArtifactViewerMenu: another server's reader of a public Artifact,
      // last and apart, as on the public page. They have none of this
      // Artifact's server's people to tell. A mail naming the link.
      if (artifactReadsAsOutsider(card)) ...[
        const RaftMenuEntry.separator(),
        RaftMenuEntry(
          label: tr('Report abuse'),
          glyph: RaftGlyph.flag,
          onPressed: () => unawaited(
            actions.openExternal(
              artifactAbuseMail(
                artifactUrl(actions.webOrigin, card.id),
                tr('Report an Artifact'),
              ),
            ),
          ),
        ),
      ],
    ];
  }

  List<RaftMenuEntry> _versionChoices(
    BuildContext context,
    ArtifactViewerData data,
  ) {
    final card = data.card;
    return [
      for (final version in data.versions)
        RaftMenuEntry(
          label: version.number == card.latestVersion
              ? '${artifactVersionLabel(context, version.number)} · ${raftText(context, 'Latest')}'
              : artifactVersionLabel(context, version.number),
          description: raftFormat(context, '{name} · {time}', {
            'name': artifactActorName(context, version.publisher),
            'time': artifactRelativeTime(context, version.createdAt),
          }),
          checked: version.number == card.version,
          onPressed: () {
            if (version.number != card.version) {
              _pick(artifactPinnedFor(version.number, card.latestVersion));
            }
          },
        ),
    ];
  }

  List<RaftMenuEntry> _visibilityChoices(
    BuildContext context,
    ArtifactViewerData shown,
  ) {
    final home = shown.card.home;
    final caps = shown.capabilities;
    final original = shown.originalConversationId;
    final server = w.server?.name;
    final canMoveToConversation = caps.narrowHome && original != null;
    final canMoveToServer =
        home.kind == 'conversation' && caps.changeHome ||
        home.kind == 'public' && (caps.narrowHome || caps.unpublish);
    final canPublish = caps.changeHome && home.kind != 'public';
    if (!canMoveToConversation && !canMoveToServer && !canPublish) return [];
    final originalHome = _originalHome(shown);
    return [
      if (home.kind == 'conversation' || canMoveToConversation)
        RaftMenuEntry(
          label: home.kind == 'conversation'
              ? artifactAudience(context, home, server)
              : originalHome == null
              ? raftText(context, 'A conversation')
              : artifactAudience(context, originalHome, server),
          checked: home.kind == 'conversation',
          onPressed: () {
            if (home.kind != 'conversation' && original != null) {
              unawaited(
                _changeVisibility(ArtifactHomeTarget.conversation(original)),
              );
            }
          },
        ),
      if (home.kind == 'server' || canMoveToServer)
        RaftMenuEntry(
          label: artifactScopeLabel(
            context,
            const ArtifactHome.server(),
            serverName: server,
          ),
          checked: home.kind == 'server',
          onPressed: () {
            if (canMoveToServer) {
              unawaited(_changeVisibility(const ArtifactHomeTarget.server()));
            }
          },
        ),
      if (home.kind == 'public' || canPublish)
        RaftMenuEntry(
          label: raftText(context, 'Anyone with the link'),
          checked: home.kind == 'public',
          onPressed: () {
            if (canPublish) {
              unawaited(_changeVisibility(const ArtifactHomeTarget.public()));
            }
          },
        ),
    ];
  }

  /// A move without a dialog is on its way to the server. Until it answers,
  /// another choice from the Share panel's select is ignored: a second
  /// POST, or a later answer landing after a newer one, would show a home
  /// the Artifact no longer has.
  bool _movingHome = false;

  Future<void> _changeVisibility(ArtifactHomeTarget target) async {
    final shown = data;
    if (shown == null || !current || _movingHome) return;
    if (shown.card.home.kind == 'conversation' && target.kind == 'server') {
      _movingHome = true;
      try {
        final result = await ArtifactSharingApi(w.client)
            .move(shown.card.id, target);
        _applyManageResult(result);
      } catch (failure) {
        if (!mounted || !current) return;
        final code = artifactErrorCode(failure);
        showRaftToast(
          context,
          raftText(
            context,
            artifactHomeRefusal(code) ??
                "Couldn't change who can see it. Try again.",
          ),
        );
        // Web `isStaleHomeRefusal`: what the reader chose from is out of
        // date, so show where it lives now.
        if (artifactStaleHomeRefusal(code)) {
          unawaited(_readHomeAgain(shown.card.id));
        }
      } finally {
        _movingHome = false;
      }
      return;
    }
    await _manage(ArtifactManageAction.visibility, initialTarget: target);
  }

  /// Where it lives and what this reader may do there, read again after a
  /// refusal that says the shown home is out of date (Web `readHomeAgain`).
  Future<void> _readHomeAgain(String id) async {
    try {
      final fresh = await api.viewer(ArtifactLinkTarget(id));
      if (fresh == null || !current || data?.card.id != id) return;
      _applyManageResult(fresh);
    } catch (_) {}
  }

  /// The rename or move dialog; what the server answered once saved, shown
  /// here already, else null.
  Future<ArtifactViewerData?> _manage(
    ArtifactManageAction action, {
    ArtifactHomeTarget? initialTarget,
    bool embed = false,
  }) async {
    final before = data;
    if (before == null) return null;
    final original = before.originalConversationId;
    final result = await showArtifactManageDialog(
      context,
      api: ArtifactSharingApi(w.client),
      data: before,
      action: action,
      initialTarget: initialTarget,
      opaqueHost: widget.inCollection,
      current: () => current,
      serverName: w.server?.name,
      conversationName: original == null ? null : w.channelById(original)?.name,
      embed: embed,
    );
    if (result != null) _applyManageResult(result);
    return result;
  }

  void _applyManageResult(ArtifactViewerData result) {
    final shown = data;
    if (!current || shown == null) return;
    setState(() {
      data = shown.copyWith(
        card: shown.card.copyWith(
          title: result.card.title,
          home: result.card.home,
        ),
        changed: result,
      );
    });
    widget.onShownTitle?.call(result.card.title);
    widget.session.summaries.invalidate(result.card.id);
  }

  Future<void> _forward(ArtifactCard card) async {
    if (!current) return;
    final result = await showArtifactForwardDialog(
      context,
      workspace: w,
      card: card,
      current: () => current,
    );
    if (!mounted || result == null || workspaceAuthority(w) != authority) {
      return;
    }
    if (result.home case final home?) {
      final shown = data;
      if (shown != null) {
        setState(
          () => data = shown.copyWith(card: shown.card.copyWith(home: home)),
        );
        widget.session.summaries.invalidate(card.id);
      }
    }
    showRaftToast(
      context,
      raftText(context, 'Sent'),
      tone: RaftToastRecipeTone.success,
    );
  }

  /// Share's system rows are offered where the share sheet is.
  bool get _systemSharing =>
      widget.sharing?.supported ?? NativeSharing.platformSupported;
  NativeSharing get _sharing =>
      widget.sharing ?? (_ownSharing ??= NativeSharing());

  /// Web ArtifactShareMenu: one panel for who can open it and every way of
  /// passing it on, opened from ⋯.
  Future<void> _openShare() async {
    final shown = data;
    if (shown == null || shareSheet != null) return;
    final model = ValueNotifier<ArtifactShareModel>((
      data: shown,
      embedOrigin: deployment?.embedOrigin,
    ));
    final route = artifactShareRoute(
      context,
      model: model,
      panel: (model) => ArtifactSharePanel(
        data: model.data,
        serverName: w.server?.name,
        originalConversationHome: _originalHome(model.data),
        embedOrigin: model.embedOrigin,
        systemSharing: _systemSharing,
        onCopyLink: () =>
            _copyText(actions.addressOf(model.data.card).toString()),
        onSend: () {
          if (!current) return;
          // Web closes Share, then opens the send dialog.
          _closeShare();
          unawaited(_forward(model.data.card));
        },
        onMove: (target) => unawaited(_changeVisibility(target)),
        onCopyEmbed: _copyEmbed,
        onShareLink: () => _shareLink(model.data.card),
        onSendFile: _sendFile,
      ),
    );
    _shareModel = model;
    shareSheet = route;
    await Navigator.of(context, rootNavigator: true).push(route);
    if (identical(shareSheet, route)) _removeShareSheet();
  }

  /// What the open Share panel shows, told again (as [_tellDetails]).
  void _tellShare() {
    final shown = data;
    if (shown == null) return;
    _shareModel?.value = (data: shown, embedOrigin: deployment?.embedOrigin);
  }

  /// The conversation it came from as a home of its own (Web `describe` of
  /// the host conversation), so it reads and draws as that home would: a DM
  /// by its peer, a private channel with a lock, a joint without a `#`.
  /// Null while this reader's lists don't have it.
  ArtifactHome? _originalHome(ArtifactViewerData shown) {
    final id = shown.originalConversationId;
    final channel = id == null ? null : w.channelById(id);
    if (channel == null) return null;
    final type = channel.type;
    return ArtifactHome.conversation(
      id: channel.id,
      name: type == 'dm' ? channel.peerLabel : channel.name,
      type: switch (type) {
        'dm' || 'private' || 'joint' => type,
        _ => 'channel',
      },
    );
  }

  /// Takes the Share panel off the screen for a row that opens something
  /// else, as [_closeDetails] does the Details: the `await` in [_openShare]
  /// then returns and disposes its notifier after the route is gone.
  void _closeShare() {
    final route = shareSheet;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  /// Takes the Share panel away with the viewer, as [_removeDetailsSheet]
  /// does the Details.
  void _removeShareSheet() {
    final route = shareSheet;
    shareSheet = null;
    _shareModel?.dispose();
    _shareModel = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  /// Copies [text] for a row that then says Copied; a copy the system
  /// refused says so (Web `copyFailed`).
  Future<bool> _copyText(String text) async {
    if (!current) return false;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } catch (_) {
      if (mounted) showRaftToast(context, raftText(context, "Couldn't copy"));
      return false;
    }
  }

  /// Web `embedInPanel`: a public Artifact's code is copied at once. Any other
  /// asks to turn link sharing on, and the code is copied only once the
  /// server answered that it is on, for the Artifact still shown here, named
  /// by the title the server answered.
  Future<bool> _copyEmbed(ArtifactEmbedOffer offer, String code) async {
    if (offer == ArtifactEmbedOffer.copy) return _copyText(code);
    final id = data?.card.id;
    final origin = deployment?.embedOrigin;
    if (id == null || origin == null || !current) return false;
    final moved = await _manage(
      ArtifactManageAction.visibility,
      initialTarget: const ArtifactHomeTarget.public(),
      embed: true,
    );
    if (moved == null ||
        moved.card.home.kind != 'public' ||
        !current ||
        data?.card.id != id) {
      return false;
    }
    final answered = artifactEmbedCode(origin, moved.card.id, moved.card.title);
    if (answered == null || !await _copyText(answered) || !mounted) {
      return false;
    }
    showRaftToast(
      context,
      raftText(context, 'Embed code copied.'),
      tone: RaftToastRecipeTone.success,
    );
    return false;
  }

  /// A share sheet is open already (Android's bridge allows one at a time):
  /// that one stands, and nothing failed.
  static bool _shareSheetBusy(Object failure) =>
      failure is PlatformException && failure.code == 'busy';

  /// Share to other apps: the address, as Copy link copies it, to the
  /// system share sheet (Web `navigator.share({title, url})`).
  Future<void> _shareLink(ArtifactCard card) async {
    if (!current) return;
    try {
      await _sharing.shareText(
        actions.addressOf(card).toString(),
        title: card.title,
      );
    } catch (failure) {
      if (!_shareSheetBusy(failure) && mounted && current) {
        showRaftToast(context, raftText(context, 'Share failed'));
      }
    }
  }

  /// Send as file: the version's one file read now, on the press, then a
  /// private copy of it to the system share sheet. Everything stops where
  /// the panel went ([cancel]), the account, server or session changed, or
  /// another version or Artifact is shown.
  Future<void> _sendFile(ArtifactFile file, UploadCancellation cancel) async {
    final card = data?.card;
    if (card == null || !current) return;
    final authority = workspaceAuthority(w);
    bool still() =>
        current &&
        !cancel.cancelled &&
        workspaceAuthority(w) == authority &&
        data?.card.id == card.id &&
        data?.card.version == card.version;
    final sharing = _sharing;
    // The read stops as soon as what it was for goes: another server or
    // session (the workspace says so), or another version shown (the panel's
    // model says so).
    void stop() {
      if (!still()) cancel.cancel();
    }

    final model = _shareModel;
    w.addListener(stop);
    model?.addListener(stop);
    try {
      final bytes = await actions.readFile(
        card,
        file,
        cancellation: cancel,
        alive: still,
        limit: artifactShareMaxBytes,
      );
      if (bytes == null || !still()) return;
      final lease = await sharing.prepareBytes(
        bytes,
        filename: file.name,
        authorized: still,
      );
      if (lease == null) return;
      if (!still()) {
        await lease.dispose();
        return;
      }
      final previous = _sharedLease;
      _sharedLease = lease;
      unawaited(previous?.dispose());
      await sharing.shareFile(lease, artifactMimeType(file.name));
    } catch (failure) {
      if (!_shareSheetBusy(failure) && mounted && still()) {
        showRaftToast(context, raftText(context, 'Share failed'));
      }
    } finally {
      w.removeListener(stop);
      model?.removeListener(stop);
    }
  }

  Future<void> _openOrigin(ArtifactOrigin origin) async {
    final serverAuthority = channelSearchPageAuthority(w);
    await w.jumpToMessage(
      origin.conversationId,
      origin.messageId,
      replaceEntry: widget.page,
    );
    if (mounted &&
        widget.page &&
        channelSearchPageAuthority(w) == serverAuthority &&
        w.channel?.id == origin.conversationId) {
      widget.onClose();
    }
  }

  Widget _collectionMeta(
    BuildContext context,
    ArtifactCard card,
    ArtifactViewerData? data,
  ) {
    final origin = data?.origin;
    final conversation = origin == null || card.fromAnotherServer
        ? null
        : w.channelById(origin.conversationId);
    final direct = conversation?.type == 'dm';
    final name = conversation == null
        ? null
        : direct
        ? conversation.peerLabel
        : '#${conversation.name}';
    final t = RaftTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x2,
      children: [
        Flexible(
          child: ArtifactScopeChip(
            key: const ValueKey('artifact-viewer-scope'),
            card: card,
            serverName: w.server?.name,
            viewerHeader: widget.page || widget.inline,
            choices: data == null
                ? const []
                : _visibilityChoices(context, data),
          ),
        ),
        if (origin != null && name != null)
          Flexible(
            child: RaftTextLink(
              label: name,
              semanticLabel: direct
                  ? raftTextZh(
                      context,
                      'From a message with $name',
                      '来自和 $name 的私信里的一条消息',
                    )
                  : raftTextZh(
                      context,
                      'From a message in $name',
                      '来自 $name 里的一条消息',
                    ),
              glyph: RaftGlyph.messageSquare,
              variant: RaftTextLinkVariant.muted,
              typeStyle: t.scale(RaftTypeScale.monoMeta, mono: true),
              maxLines: 1,
              onPressed: () => unawaited(_openOrigin(origin)),
            ),
          ),
      ],
    );
  }

  Widget _header(
    BuildContext context, {
    bool foldComments = false,
    bool foldReview = false,
  }) {
    String tr(String s) => raftText(context, s);
    final data = this.data;
    final card = data?.card ?? widget.seed;
    final title = card == null
        ? tr('Loading Artifact')
        : widget.inCollection
        ? artifactShownTitle(card.title)
        : card.title;
    final meta = card == null
        ? null
        : artifactScopeLabel(
            context,
            card.home,
            fromAnotherServer: card.fromAnotherServer,
            serverName: w.server?.name,
          );
    final more = tr('More actions');
    final detailsLabel = tr('Details');
    final t = RaftTokens.of(context);
    final showComments = discussion?.current == true;
    final commentsOpen = panel == _Panel.comments;
    final commentsCount =
        discussion?.completeCommentCount ?? card?.commentCount ?? 0;
    final numbers = MaterialLocalizations.of(context);
    final countLabel = numbers.formatDecimal(commentsCount);
    final commentsLabel = raftTextZh(
      context,
      'Comments ($countLabel)',
      '评论（$countLabel）',
    );
    final compactHeader = widget.inCollection || widget.inline;
    // Header room, not the window: with none, Details folds into ⋯ exactly
    // as Comments does, and is never in both places at once.
    final foldDetails =
        foldComments || RaftAdaptiveWorkspace.compactOf(context);
    final showDetails = _detailsOffered;
    final hereNow = _presence(data);
    // Everyone here, the reader among them, or null where nobody else is:
    // the trigger's count slot and [_hereCount]'s words are one number said
    // two ways, so they are counted once (Web's `model.here.length` behind
    // its `others > 0`).
    final headCount = (hereNow?.othersHereNow ?? 0) <= 0
        ? null
        : hereNow!.here.length;
    final openActionInHeader =
        !widget.page &&
        (widget.inCollection || (widget.inline && !foldComments));
    final version = data == null
        ? null
        : compactHeader
        ? RaftBadge(
            key: widget.inline
                ? const ValueKey('artifact-version-badge')
                : null,
            label: artifactVersionLabel(context, data.card.version),
            appearance: RaftBadgeRecipeAppearance.outline,
            variant: RaftBadgeRecipeVariant.muted,
            onPressed:
                !widget.inline ||
                    (data.versions.length > 1 && !data.card.fromAnotherServer)
                ? () => setState(() => panel = _Panel.versions)
                : null,
          )
        : ArtifactVersionTag(
            data: data,
            onOpen: () => setState(() => panel = _Panel.versions),
          );
    // Web ArtifactSurfaceVersionTag: the Settled tag rides with the version
    // tag, wherever the head puts it.
    final settledTag = data == null
        ? null
        : artifactSettledTag(context, data.card, readerId: data.viewer?.id);
    final headStatus = version == null || settledTag == null
        ? version
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: RaftSpace.x1,
            children: [version, settledTag],
          );
    final actions = <Widget>[
      if (data != null) ...[
        if (!compactHeader) headStatus!,
        if (openActionInHeader)
          RaftPanelAction(
            key: const ValueKey('artifact-viewer-open-external'),
            responsiveRecipe: true,
            glyph: RaftGlyph.arrowUpRight,
            tooltip: tr(widget.inline ? 'Open in new page' : 'Open in browser'),
            onPressed: () => unawaited(this.actions.openInBrowser(data.card)),
          ),
        if (_framed(data) && _webView && frame.ready)
          RaftButton(
            key: const ValueKey('artifact-viewer-find'),
            glyph: RaftGlyph.search,
            tooltip: tr('Find in page'),
            semanticLabel: tr('Find in page'),
            tone: RaftButtonRecipeVariant.ghost,
            size: widget.inCollection
                ? RaftButtonRecipeSize.iconMd
                : RaftButtonRecipeSize.iconLg,
            onPressed: () => setState(() => finding = !finding),
          ),
        // Web ArtifactReviewHeaderActions: comment mode, where a block can be
        // picked (an HTML page, with a pointer). Its own room, wider than what
        // Comments asks for: the title keeps the version badge and the scope
        // chip beside it.
        if (showComments &&
            !foldReview &&
            frame.ready &&
            _selectionCommentable(data) &&
            _frameKind(data) == ArtifactKind.html &&
            !RaftInteraction.of(context).touch)
          RaftButton(
            key: const ValueKey('artifact-review-toggle'),
            glyph: RaftGlyph.squareDashedMousePointer,
            tooltip: tr('Comment'),
            semanticLabel: tr('Comment'),
            toggled: _selection.mode == ArtifactCommentMode.commenting,
            tone: RaftButtonRecipeVariant.ghost,
            size: widget.inCollection
                ? RaftButtonRecipeSize.iconMd
                : RaftButtonRecipeSize.iconLg,
            onPressed: _selection.mode == ArtifactCommentMode.commenting
                ? _selection.done
                : _selection.enterCommenting,
          ),
        if (showComments && !foldComments)
          RaftButton(
            key: const ValueKey('artifact-comments-trigger'),
            focusNode: commentsFocus,
            glyph: t.desktop ? RaftGlyph.comment : RaftGlyph.messageSquare,
            glyphSize: t.desktop
                ? RaftDesktopMetrics.controlIconSize
                : t.recipeTokens.number('controlIconSize'),
            tooltip: commentsLabel,
            semanticLabel: commentsLabel,
            toggled: commentsOpen,
            tone: RaftButtonRecipeVariant.ghost,
            styleBuilder: (context, state, _) {
              final tokens = RaftTokens.of(context);
              final recipe = RaftPanelToggleActionRecipe.resolve(
                tokens: tokens.recipeTokens,
                states: tokens.recipeStates(
                  responsive: true,
                  hovered: state.hovered,
                  pressed: state.pressed,
                  focusVisible: state.focusVisible,
                  extra: [if (commentsOpen) 'data-pressed'],
                ),
              ).base;
              if (!tokens.desktop) return recipe;
              // This slot replaces Button's already-snapped border recipe.
              final widths = recipe.borderWidth;
              return recipe.copyWith(
                properties: {
                  ...recipe.properties,
                  for (final (side, width) in [
                    ('top', widths.top),
                    ('right', widths.right),
                    ('bottom', widths.bottom),
                    ('left', widths.left),
                  ])
                    if (width > 0)
                      'border-$side-width': CssNum(
                        raftControlBorderPx(context, width),
                        'px',
                      ),
                },
              );
            },
            onPressed: _toggleComments,
            child: commentsCount <= 0
                ? null
                : RaftChrome(
                    child: Text(
                      commentsCount > 99
                          ? '${numbers.formatDecimal(99)}+'
                          : countLabel,
                      key: const ValueKey('artifact-comment-count'),
                      style: t.scale(
                        RaftTypeScale.monoMeta,
                        mono: true,
                        color: t.ui.foregroundHint,
                      ),
                    ),
                  ),
          ),
        if (_reportInCommentsMenu(data))
          RaftDropdownMenu(
            key: const ValueKey('artifact-comment-menu-trigger'),
            label: tr('Comment actions'),
            align: RaftDropdownAlign.end,
            kind: RaftMenuKind.dropdownMenu,
            width: 220,
            entries: [_reportEntry(context)],
            triggerBuilder: (context, focus, onPressed) => RaftPanelAction(
              responsiveRecipe: true,
              glyph: RaftGlyph.chevronDown,
              tooltip: tr('Comment actions'),
              focusNode: focus,
              onPressed: onPressed,
            ),
          ),
        // Web makes the head's title the Details trigger (a
        // `PanelTitleTrigger` popover); here it is an action beside ⋯, as
        // Find and Comments are.
        if (showDetails && !foldDetails)
          RaftButton(
            key: const ValueKey('artifact-details-trigger'),
            glyph: RaftGlyph.info,
            tooltip: detailsLabel,
            semanticLabel: _detailsName(context, hereNow),
            tone: RaftButtonRecipeVariant.ghost,
            size: widget.inCollection
                ? RaftButtonRecipeSize.iconMd
                : RaftButtonRecipeSize.iconLg,
            onPressed: () => unawaited(_openDetails()),
            // Web puts a green dot on its trigger while others are here. A
            // number says more than a dot and takes the same room as the
            // comments count beside it (Kirby, `ArtifactPresence.tsx`: never
            // a number alone, so the button's name carries the word).
            child: headCount == null
                ? null
                : RaftChrome(
                    child: Text(
                      numbers.formatDecimal(headCount),
                      key: const ValueKey('artifact-details-presence-count'),
                      style: t.scale(
                        RaftTypeScale.monoMeta,
                        mono: true,
                        color: t.ui.foregroundHint,
                      ),
                    ),
                  ),
          ),
        RaftDropdownMenu(
          key: const ValueKey('artifact-viewer-menu'),
          label: more,
          surfaceKey: const ValueKey('artifact-viewer-menu-surface'),
          kind: RaftMenuKind.dropdownMenu,
          align: RaftDropdownAlign.end,
          sideOffset: 4,
          width: 220,
          triggerFocus: moreFocus,
          entries: _menu(
            context,
            data,
            openActionInHeader: openActionInHeader,
            // Web `useReviewMenuFold`: the head with no room for comment mode's toggle has it
            // here instead, checked while picking is on (ArtifactViewerMenu's checkbox item).
            // Exactly where the head has none ([_headerReviewMinWidth]): never both.
            menuReview:
                showComments &&
                    foldReview &&
                    frame.ready &&
                    _selectionCommentable(data) &&
                    _frameKind(data) == ArtifactKind.html &&
                    !RaftInteraction.of(context).touch
                ? RaftMenuEntry(
                    label: tr('Comment'),
                    glyph: RaftGlyph.squareDashedMousePointer,
                    checked: _selection.mode == ArtifactCommentMode.commenting,
                    onPressed: _selection.mode == ArtifactCommentMode.commenting
                        ? _selection.done
                        : _selection.enterCommenting,
                  )
                : null,
            // Header room, not the discussion's arrangement: [foldComments]
            // measures this header, and the window stands in for it only where
            // the viewer is the whole window (the page and the full-bleed
            // dialog build their header without a LayoutBuilder).
            menuComments:
                showComments &&
                    (foldComments || RaftAdaptiveWorkspace.compactOf(context))
                ? RaftMenuEntry(
                    label: commentsLabel,
                    glyph: RaftGlyph.messageSquare,
                    // The folded trigger follows Comments across a resize.
                    onPressed: () => _toggleComments(fromMore: !foldComments),
                  )
                : null,
            menuDetails: showDetails && foldDetails
                ? RaftMenuEntry(
                    label: detailsLabel,
                    glyph: RaftGlyph.info,
                    // The head's count slot has nowhere to go in a menu, so
                    // the words it would have named go under the entry.
                    description: _hereCount(context, hereNow),
                    onPressed: () => unawaited(_openDetails()),
                  )
                : null,
          ),
          triggerBuilder: (context, focus, onPressed) => compactHeader
              ? RaftPanelAction(
                  key: const ValueKey('artifact-viewer-menu-trigger'),
                  responsiveRecipe: true,
                  glyph: RaftGlyph.ellipsisVertical,
                  tooltip: more,
                  focusNode: focus,
                  onPressed: onPressed,
                )
              : RaftButton(
                  key: const ValueKey('artifact-viewer-menu-trigger'),
                  glyph: RaftGlyph.ellipsisVertical,
                  tooltip: more,
                  semanticLabel: more,
                  focusNode: focus,
                  tone: RaftButtonRecipeVariant.ghost,
                  size: RaftButtonRecipeSize.iconLg,
                  onPressed: onPressed,
                ),
        ),
      ],
    ];
    if (compactHeader) {
      final t = RaftTokens.of(context);
      final details = card == null
          ? null
          : _collectionMeta(context, card, data);
      final close = panel == _Panel.comments ? _closeComments : widget.onClose;
      const closeKey = ValueKey('artifact-viewer-close');
      // Stacked over another pane by its host (the channel side area): Back
      // replaces the close X and reveals the pane underneath. The comments
      // panel keeps its own Back, which closes the comments.
      final back = panel == _Panel.comments
          ? (widget.page ? close : null)
          : RaftPanelHeaderChrome.maybeOf(context)?.onBack ??
                (widget.page ? close : null);
      return RaftPanelHeaderBar(
        title: title,
        titleSuffix: headStatus,
        columnMargin: widget.page
            ? RaftArtifactCollectionLayout.columnMargin
            : t.desktop
            ? widget.columnMargin ?? RaftDesktopMetrics.pageInset
            : null,
        metaSlot: widget.page && details != null
            ? ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: _collectionMetaMinHeight,
                ),
                child: details,
              )
            : null,
        background: t.ui.layerCanvas,
        desktopBar: widget.inline && !widget.page,
        leading: widget.headerLeading,
        itemGap: widget.headerLeading == null ? null : RaftSpace.x2,
        bottomRule: widget.inline,
        bottomBorder: widget.inline ? RaftSidePanelFrame.headerRule(t) : null,
        onBack: back,
        backKey: closeKey,
        titleSlot: widget.page
            ? null
            : Row(
                spacing: RaftSpace.x2,
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: RaftCssText(
                        title,
                        overflow: TextOverflow.ellipsis,
                        maxLines: RaftScaled.grows(context) ? null : 1,
                        style: t.scale(t.typeSlot('headline')),
                      ),
                    ),
                  ),
                  ?headStatus,
                  if (details != null)
                    Flexible(
                      flex: widget.headerLeading == null ? 1 : 2,
                      child: details,
                    ),
                ],
              ),
        actions: [
          ...actions,
          ...widget.headerActions,
          if (back == null)
            RaftPanelAction(
              key: closeKey,
              responsiveRecipe: true,
              glyph: RaftGlyph.x,
              tooltip: tr('Close'),
              onPressed: close,
            ),
        ],
      );
    }
    return widget.page
        ? RaftPanelHeaderBar(
            title: title,
            subtitle: meta,
            onBack: panel == _Panel.comments ? _closeComments : widget.onClose,
            backKey: const ValueKey('artifact-viewer-close'),
            backTooltip: 'Close',
            actions: actions,
          )
        : RaftLightboxHeader(
            title: title,
            subtitle: meta,
            borderWidth: 1,
            onClose: panel == _Panel.comments ? _closeComments : widget.onClose,
            closeLabel: 'Close',
            actions: actions,
          );
  }

  Widget? _panel(BuildContext context, ArtifactViewerData data) {
    final own = _readsInOwnServer;
    return switch (panel) {
      _Panel.files => ArtifactFilesPanel(
        data: data,
        shownPath: shownPath,
        onShow: (path) => setState(() {
          shownPath = path;
          _commentsIntent = null;
          finding = false;
          // Another file is another page; comment mode stays, as Web's status does.
          _selection.frameGone();
          _anotherPage();
          if (widget.page) panel = _Panel.none;
        }),
        onClose: () => setState(() => panel = _Panel.none),
        onDownload: own
            ? (file) =>
                  unawaited(actions.downloadFile(context, data.card, file))
            : null,
        onDownloadAll: own && data.files.length > 1
            ? () => unawaited(_download())
            : null,
      ),
      _Panel.versions => ArtifactVersionsPanel(
        data: data,
        onPick: _pick,
        onClose: () => setState(() => panel = _Panel.none),
      ),
      _Panel.comments =>
        discussion == null ||
                report == null && (!_regularCommentsOpen || _commentsInSheet)
            ? null
            : _commentsPanel(data, onClose: _closeComments),
      _Panel.none => null,
    };
  }

  String? get _commentChannel {
    final id = widget.conversationId;
    if (id == null) return null;
    final place = _recentPlace;
    final server = place?.json['serverId'];
    if (server != null && server != w.server?.id) return null;
    return artifactDictationChannel(id, place?.id);
  }

  bool _commentActive(ArtifactViewerData shown) =>
      _canComment(shown) &&
      data?.card.id == shown.card.id &&
      data?.card.version == shown.card.version &&
      data?.capabilities.comment == true;

  Widget _commentsPanel(
    ArtifactViewerData data, {
    required VoidCallback onClose,
  }) => ArtifactCommentsPanel(
    store: discussion!,
    review: review,
    data: data,
    conversationId: _commentChannel,
    active: () =>
        widget.presented && _commentActive(data) && panel == _Panel.comments,
    clock: widget.commentClock,
    initialComment:
        _statusComment ?? (discussionLanding ? widget.target.commentId : null),
    filePath: _commentsIntent?.filePath,
    insert: report,
    onClose: onClose,
    onShowInPage: _showCommentInPage,
    landingKey: _listLandings,
    onReviewComposerChanged: report == null && discussion?.reviewId == null
        ? _reviewComposerChanged
        : null,
  );

  Widget _body(BuildContext context) {
    final t = RaftTokens.of(context);
    final data = this.data;
    if (data == null) {
      if (unavailable) {
        return ArtifactViewerState(
          key: const ValueKey('artifact-viewer-unavailable'),
          title: raftText(context, 'Can\'t open this Artifact'),
          detail: raftText(
            context,
            'It doesn\'t exist, or you don\'t have access to it.',
          ),
        );
      }
      return ArtifactLoadingSplash(
        key: const ValueKey('artifact-viewer-loading'),
        kind: widget.seed?.kind,
        starting: false,
      );
    }
    final content = _content(context, data);
    final side = _panel(context, data);
    final draftReview =
        report == null &&
            discussion?.reviewId == null &&
            discussion?.current == true &&
            current
        ? review
        : null;
    // Web `talkBar` (ArtifactSurface.tsx:644, artifactPhoneStatusModel.ts:
    // 68-71): the phone page's foot is the status line, which sends the
    // drafts, so no drafts bar floats over the page.
    final phoneLine =
        draftReview != null &&
        widget.page &&
        !data.card.fromAnotherServer &&
        _canComment(data) &&
        RaftAdaptiveWorkspace.compactOf(context);
    final touchSelection = RaftInteraction.of(context).touch
        ? _openSelection(data)
        : null;
    final quoteStrip =
        phoneLine && touchSelection != null && !touchSelection.writing;
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArtifactVersionNotice(
          card: data.card,
          failedVersion: failedVersion,
          failedLatest: failedLatest,
          onBackToLatest: () => _pick(null),
          onRetry: () => unawaited(_load(pinned)),
        ),
        if (newer case final next?)
          ArtifactNewVersionNotice(
            version: next.version,
            publisher: next.publisher,
            onViewLatest: () => _pick(null),
          ),
        if (finding && _framed(data) && frame.ready)
          ArtifactFindBar(
            frame: frame,
            onClose: () => setState(() => finding = false),
          ),
        Expanded(
          child: SizedBox.expand(
            key: reportArea,
            child: Stack(
              fit: StackFit.expand,
              children: [
                content,
                if (draftReview != null && !phoneLine)
                  Positioned(
                    left: RaftSpace.x3,
                    right: RaftSpace.x3,
                    bottom: RaftSpace.x4,
                    child: Center(
                      child: ArtifactReviewBatchBar(
                        review: draftReview,
                        version: data.card.version,
                        onSent: _showSentDrafts,
                        onDiscarded: _focusCommentsEntry,
                        commentsOpen: _regularCommentsOpen,
                        composerState: _reviewComposerState,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Web ArtifactSurface: the phone page's foot (`talkBar`), where Web's
        // talk bar is; this app has none, so the line stands alone there.
        if (phoneLine && !switching)
          // Web: the quote strip sits over the status line, which keeps its
          // room so the page (and the selection's handles) never moves.
          Visibility(
            visible: !quoteStrip,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: ArtifactPhoneStatusBar(
              store: discussion!,
              review: draftReview,
              data: data,
              onShowComment: _openCommentInList,
              onOpenVersions: () => setState(() => panel = _Panel.versions),
            ),
          ),
      ],
    );
    // One Stack with or without a selection, so the page is never moved to a new parent: moved
    // while a finger is on it, Flutter's platform view drops the rest of that touch, and a
    // WebView whose long-press selection never ends takes no touch after it (Android 17).
    final page = Stack(
      fit: StackFit.expand,
      children: [
        main,
        if (touchSelection != null)
          ArtifactSelectionTouchLayer(
            comments: _selection,
            selection: touchSelection,
            strip: phoneLine,
            onCancel: _cancelSelectionComposer,
            liftToolbar: draftReview != null && _draftsWaiting,
            composer: (context, selection, {required armed}) =>
                _selectionComposer(context, data, selection, armed: armed),
          ),
      ],
    );
    // A pane too narrow for both: the discussion over the artifact.
    final commentsOver =
        side != null && panel == _Panel.comments && !_commentsBeside;
    if (commentsOver ||
        widget.page && (side == null || !_regularCommentsOpen)) {
      return Stack(
        fit: StackFit.expand,
        children: [
          page,
          if (side != null) ColoredBox(color: t.panel, child: side),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: page),
        if (side != null && panel == _Panel.comments)
          Container(
            width: _commentsPanelWidth,
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: t.ui.lineSeam),
              ),
            ),
            child: side,
          )
        else if (side != null)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: t.ui.lineHairline)),
            ),
            child: SizedBox(width: _sidePanelWidth, child: side),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _noteListClosed();
    final t = RaftTokens.of(context);
    final busy = switching || data == null && !unavailable;
    final view = Semantics(
      container: true,
      label: data?.card.title ?? raftText(context, 'Artifact'),
      child: ColoredBox(
        key: const ValueKey('artifact-workspace-viewer'),
        color: widget.inCollection ? t.ui.layerCanvas : t.panel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([discussion]),
              builder: (context, _) {
                final head = widget.inCollection || widget.inline
                    ? LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final measured = width.isFinite && width > 0
                              ? width.round()
                              : null;
                          return _header(
                            context,
                            foldComments:
                                measured != null &&
                                measured < _headerActionsMinWidth,
                            foldReview:
                                measured != null &&
                                measured < _headerReviewMinWidth,
                          );
                        },
                      )
                    : _header(context);
                return widget.wrapHeader?.call(context, head) ?? head;
              },
            ),
            if (!widget.collapsed && busy && data != null)
              const RaftProgressBar(size: RaftProgressRecipeSize.sm),
            if (!widget.collapsed)
              Expanded(
                // The body's own width decides whether the discussion sits
                // beside the artifact; the sheet it falls back to is a route,
                // so the decision is taken where the width is known.
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _paneWidth = constraints.maxWidth;
                    if (_commentsInSheet != (_regularCommentsRoute != null)) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _syncRegularCommentsRoute(),
                      );
                    }
                    return _body(context);
                  },
                ),
              ),
          ],
        ),
      ),
    );
    final scoped = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (raftDismissTopPopup(context)) return;
          // Web's `escapeTopCard` before everything else: the card that is open goes first,
          // wherever in the viewer the focus is, and the key never reaches what is around it.
          if (_closeSelectionCard()) return;
          if (_selection.handleEscape(_selectionFrameNow())) return;
          if (finding) {
            setState(() => finding = false);
          } else if (panel == _Panel.comments) {
            _closeComments();
          } else if (panel != _Panel.none) {
            setState(() => panel = _Panel.none);
          } else {
            widget.onClose();
          }
        },
      },
      child: Focus(focusNode: viewerFocus, autofocus: true, child: view),
    );
    if (widget.inline) return scoped;
    final shown = data;
    final selection = shown == null ? null : _openSelection(shown);
    final safe = PopScope(
      canPop: panel != _Panel.comments && selection == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && raftDismissTopPopup(context)) return;
        // Back on a phone: the comment box goes first, then the selection.
        if (!didPop && selection != null) {
          if (selection.writing) {
            _selection.commentSent();
          } else {
            _selection.clearSelection();
          }
          return;
        }
        if (!didPop && panel == _Panel.comments) _closeComments();
      },
      child: widget.inCollection
          ? scoped
          : SafeArea(bottom: false, child: scoped),
    );
    return widget.page || widget.inCollection
        ? safe
        // ds-allow: full-bleed viewer shell, the same Dialog.fullscreen the attachment preview shell uses (raft_ui)
        : Dialog.fullscreen(backgroundColor: t.panel, child: safe);
  }
}
