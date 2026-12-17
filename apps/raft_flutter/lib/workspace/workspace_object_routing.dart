import 'package:flutter/foundation.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import '../data/raft_location.dart';
import '../features/desktop_browser_panel.dart' show openBrowserExternal;
import '../features/server_rollout_flags.dart';
import '../features/attachment_preview_gate.dart';
import '../features/attachment_view.dart' show attachmentIsInlineImage;
import '../features/attachment_preview_dialog.dart' show attachmentPreviewKind;
import 'object_modules.dart';
import 'raft_own_page.dart';
import 'page_object.dart';
import '../data/rail_places.dart';
import '../features/rail_places_store.dart';
import '../features/channel_side_web_preview.dart';
import '../features/channel_side_cards.dart';
import '../features/channel_side_store.dart';
import 'open_object.dart';
import 'workspace_panes.dart';

export 'open_object.dart';
export 'workspace_panes.dart' show ObjectRef;

/// Temporary developer gate until the shell can render the recorded tabs.
/// Production builds cannot consume an open without presenting its content.
const _developerTabs =
    kDebugMode &&
    bool.fromEnvironment('RAFT_WORKSPACE_TABS', defaultValue: false);

class WorkspaceObjectRouting extends ServerRolloutFlags {
  /// Whether this build can mount the shell at all. When false, callers must
  /// not create the router: it evaluates rollouts and loads rail places.
  static bool get developerGate => _developerTabs;

  WorkspaceObjectRouting._(super.w) {
    watchWorkspace();
  }
  static final _owners = Expando<WorkspaceObjectRouting>();
  static final _testRouters = Expando<OpenObjectRouter>();
  @visibleForTesting
  static void debugRouter(WorkspaceController w, OpenObjectRouter? router) {
    assert(() {
      _testRouters[w] = router;
      return true;
    }());
  }

  static WorkspaceObjectRouting of(WorkspaceController w) =>
      _owners[w] ??= WorkspaceObjectRouting._(w);
  @override
  List<String> get rolloutKeys => const [RaftFeatureFlags.workspaceTabs];
  @override
  bool get canEvaluateRollouts => _developerTabs;

  /// The `workspace_tabs_v0` rollout as last evaluated (false until known).
  bool get tabsRolloutOn =>
      rolloutValue(RaftFeatureFlags.workspaceTabs) == true;

  /// A mounted shell registers only while it can present model contents.
  /// Identity-checked disposal protects a replacement mount from stale cleanup.
  Object? _mount;
  VoidCallback registerShell({required bool Function(String) visible}) {
    final token = Object();
    _mount = token;
    router.visible = visible;
    return () {
      if (identical(_mount, token)) {
        _mount = null;
        _router?.registered = false;
        _router?.visible = (_) => false;
      }
    };
  }

  VoidCallback registerVisible(bool Function(String) visible) =>
      registerShell(visible: visible);

  OpenObjectRouter? _router;

  /// Re-evaluate authority synchronously before every open. Old anchors are
  /// never reused on server/account switch, even before a flag request ends.
  OpenObjectRouter get router {
    final authority =
        '${w.client.origin}\n${w.client.user?.id}\n${w.server?.id}';
    if (_router == null) {
      final pages = PageObjects(
        desktopAvailable: () => desktopBrowserAvailable(w),
      );
      _router = OpenObjectRouter(
        WorkspacePanes(workspaceObjectModules(pages: pages)),
        pages: pages,
      );
    }
    _router!.setAuthority(authority);
    _router!.ownPage = (ref) => raftOwnPageOf(ref, raftAppHostnames(w));
    _router!.openBrowser = (url) {
      openBrowserExternal(Uri.parse(url));
      return true;
    };
    _router!.openOwnPage = (url) {
      final uri = Uri.tryParse(url);
      if (uri == null) return false;
      final RaftLocation next;
      try {
        next = RaftLocation.parse(
          uri.path + (uri.hasQuery ? '?${uri.query}' : ''),
        );
      } on FormatException {
        // Not a /s/<slug> workspace address (`/`, `/channels`, `/docs`):
        // decline, so the New tab keeps its own page.
        return false;
      }
      if (next.serverSlug != w.location.serverSlug ||
          next.route == RaftRoute.unknown) {
        openBrowserExternal(uri);
        return true;
      }
      w.navigation.navigate(next);
      // Navigation state is not a ChangeNotifier; the workspace view
      // rebuilds from the controller.
      w.notifyListeners();
      return true;
    };
    final pages = _router!.pages;
    pages.apps.clear();
    for (final app
        in RailPlacesStore.existing(w)
                ?.snapshot(RailPlacesList.desktop)
                ?.placeableApps ??
            const <RailPlaceApp>[]) {
      final url = PageObjects.normalize(app.homepageUrl);
      if (url != null) {
        pages.apps[Uri.parse(url).origin] = (
          clientId: app.clientId,
          startUrl: app.homepageUrl,
        );
      }
    }
    pages.shownInMain.clear();
    final anchor = workspaceAnchorOf(w.location.uri.path);
    if (anchor != null && anchor.startsWith('app:')) {
      pages.shownInMain.add(anchor.substring(4).toLowerCase());
    }
    _router!.fileCanTab = (ref, asTab) {
      if (knownAttachmentPreviewGate(w) != true) return false;
      final file = ref.fields['file'];
      if (file is! Map<String, dynamic>) return false;
      final kind = attachmentPreviewKind(file);
      return isHtmlFile(file) ||
          kind == 'pdf' ||
          kind == 'document' ||
          (asTab && (kind != null || attachmentIsInlineImage(file)));
    };
    return _router!
      ..anchor = workspaceAnchorOf(w.location.uri.path)
      ..enabled =
          _developerTabs &&
          (rolloutValue(RaftFeatureFlags.workspaceTabs) ?? false)
      ..registered = _developerTabs && _mount != null;
  }

  /// Whether a file's metadata is an HTML page (by MIME type or name). The
  /// tab host and [OpenObjectRouter.fileCanTab] must agree on this.
  static bool isHtmlFile(Map<String, dynamic> file) =>
      '${file['mimeType']}'.split(';').first.trim().toLowerCase() ==
          'text/html' ||
      _htmlFileName.hasMatch('${file['filename'] ?? ''}');

  /// Same fallback contract as Web openObjectInShell: the call site's legacy
  /// body runs unchanged if the mounted router declines the open.
  static bool open(WorkspaceController w, ObjectRef ref, OpenOptions options) {
    final accepted = (kDebugMode && _testRouters[w] != null)
        ? _testRouters[w]!.openInShell(ref, options)
        : _developerTabs && of(w).router.openInShell(ref, options);
    // Web (ThreadHeadTabMenu "Open as tab"): only the same thread, opened in
    // front, leaves the legacy side panel; an unrelated thread there or a
    // background open keeps it.
    if (accepted &&
        ref.kind == 'thread' &&
        !options.background &&
        !options.middle &&
        !options.backgroundModifier) {
      final legacy = w.messageDomain.threadParentMessageId;
      if (legacy != null && legacy == ref.fields['parentMessageId']) {
        w.closeThread();
      }
    }
    if (accepted && ref.kind == 'panel') {
      // Retire a previously opened legacy card only after the shell accepts.
      // A declined open must keep the existing side-stack behaviour intact.
      for (final card in ChannelSideCard.values) {
        if (ref.fields['panel'] == card.name) ChannelSideCards.close(w, card);
      }
    }
    return accepted;
  }
}

final _htmlFileName = RegExp(r'\.html?$', caseSensitive: false);
