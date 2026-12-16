import 'workspace_panes.dart';

/// Web openObject.ts / shell/routeOpen.ts, pinned at 9f157daf.
enum OpenSource { conversation, list, panel, newTab, rail, url, page }

class OpenOptions {
  const OpenOptions({
    required this.source,
    this.conversationId,
    this.list,
    this.paneId,
    this.openerTab,
    this.background = false,
    this.asTab = false,
    this.toggle = false,
    this.modified = false,
    this.middle = false,
    this.otherButton = false,
    this.objectWindow = false,
    this.sideSlot = false,
  });
  final OpenSource source;
  final String? conversationId, list, paneId, openerTab;
  final bool background,
      asTab,
      toggle,
      modified,
      middle,
      otherButton,
      objectWindow,
      sideSlot;
}

typedef ObjectOpener = bool Function(ObjectRef ref, OpenOptions options);

/// A mounted shell owns this entry. No global router survives an authority
/// change. Native window rules remain with the existing legacy openers.
class OpenObjectRouter {
  OpenObjectRouter(this.panes);
  final WorkspacePanes panes;
  String? _authority;
  void setAuthority(String authority) {
    if (_authority == authority) return;
    _authority = authority;
    // Reset via close so model-owned replacement slots are also discarded.
    for (final id in panes.tabs.keys.toList()) {
      panes.close(id, remember: false);
    }
    panes.anchors.clear();
    panes.used.clear();
    anchor = null;
  }

  String? anchor;
  bool enabled = false, registered = false;
  bool Function(String tabId) visible = (_) => false;

  /// The file adapter supplies its preview gate and supported preview kinds.
  /// Unknown/unavailable preview state must leave the open to today's viewer.
  bool Function(ObjectRef ref, bool asTab) fileCanTab = (_, _) => false;

  bool openObject(
    ObjectRef ref,
    OpenOptions options, {
    required ObjectOpener legacy,
  }) {
    if (openInShell(ref, options)) return true;
    return legacy(ref, options);
  }

  bool openInShell(ObjectRef ref, OpenOptions o) {
    final at = anchor;
    if (!enabled ||
        !registered ||
        at == null ||
        o.objectWindow ||
        o.otherButton ||
        o.modified ||
        o.source == OpenSource.list ||
        o.source == OpenSource.url) {
      return false;
    }
    final key = panes.registry.key(ref);
    if (key == null) return false;
    final existing = panes.tabOf(at, key);
    final kind = ref.kind;
    if (kind == 'panel' && !['tasks', 'files'].contains(ref.fields['panel'])) {
      return false;
    }
    if (kind == 'thread' && !o.asTab && existing == null) return false;
    // Page identity/placement requires the App domain adapter supplied by the
    // page module PR. Do not guess an installed App from an arbitrary URL.
    if (kind == 'page') return false;
    if (kind == 'file' && !fileCanTab(ref, o.asTab)) return false;
    if (o.toggle &&
        existing != null &&
        panes.paneOf(existing)?.front == existing &&
        visible(existing)) {
      panes.close(existing);
      return true;
    }
    final side = kind == 'panel' || o.source == OpenSource.panel || o.sideSlot;
    panes.open(
      at,
      ref,
      background: o.background || o.middle,
      paneId: side ? null : o.paneId ?? panes.entry(at).focused,
    );
    return true;
  }
}
