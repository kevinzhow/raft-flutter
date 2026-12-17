import 'workspace_panes.dart';
import 'page_object.dart';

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
    this.backgroundModifier = false,
    this.inRaft = false,
    this.openInBrowser = false,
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
      sideSlot,
      backgroundModifier,
      inRaft,
      openInBrowser;
}

typedef ObjectOpener = bool Function(ObjectRef ref, OpenOptions options);

/// A mounted shell owns this entry. Its state resets on an authority
/// change. Native window rules remain with the existing legacy openers.
class OpenObjectRouter {
  OpenObjectRouter(this.panes, {PageObjects? pages})
    : pages = pages ?? PageObjects();
  final PageObjects pages;
  ({ObjectRef? artifact, bool raft}) Function(ObjectRef) ownPage = (_) =>
      (artifact: null, raft: false);
  bool Function(String url) openOwnPage = (_) => false;
  bool Function(String url) openBrowser = (_) => false;
  final _openedAfter = <String, String>{};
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
    _openedAfter.clear();
  }

  String? anchor;
  bool enabled = false, registered = false;
  bool Function(String tabId) visible = (_) => false;

  /// Mounted presentation observer. Called after the entire routing transaction,
  /// including New tab replacement, rather than during intermediate mutations.
  void Function(bool foreground)? onChanged;

  /// The file adapter supplies its preview gate and supported preview kinds.
  /// Unknown/unavailable preview state must leave the open to today's viewer.
  bool Function(ObjectRef ref, bool asTab) fileCanTab = (_, _) => false;

  /// Same plain-conversation admission as routeOpen, without opening on pickup.
  ObjectRef? draggedObject(ObjectRef ref) {
    final own = ownPage(ref);
    if (own.artifact != null) {
      ref = own.artifact!;
    } else if (own.raft) {
      return null;
    }
    if (!enabled ||
        !registered ||
        anchor == null ||
        panes.registry.key(ref) == null) {
      return null;
    }
    if (!['artifact', 'task', 'file', 'page'].contains(ref.kind)) return null;
    if (ref.kind == 'file' && !fileCanTab(ref, false)) return null;
    if (ref.kind == 'page' &&
        pages.placement(ref, 'conversation', false) != TabPlacement.tab) {
      return null;
    }
    return ref;
  }

  bool openObject(
    ObjectRef ref,
    OpenOptions options, {
    required ObjectOpener legacy,
  }) {
    if (openInShell(ref, options)) return true;
    return legacy(ref, options);
  }

  bool openInShell(ObjectRef ref, OpenOptions o) {
    final accepted = _openInShell(ref, o);
    if (accepted) {
      onChanged?.call(!(o.background || o.middle || o.backgroundModifier));
    }
    return accepted;
  }

  bool _openInShell(ObjectRef ref, OpenOptions o) {
    final own = ownPage(ref);
    if (own.artifact case final artifact?) {
      return _openInShell(artifact, o);
    }
    if (own.raft) {
      final url = ref.fields['url'];
      return enabled &&
          registered &&
          o.source == OpenSource.newTab &&
          panes.tabs[o.openerTab]?.ref.kind == 'newTab' &&
          url is String &&
          openOwnPage(url);
    }
    final opener = o.openerTab;
    if (enabled &&
        registered &&
        opener != null &&
        o.source == OpenSource.newTab &&
        panes.tabs[opener]?.ref.kind == 'newTab') {
      return _fromNewTab(ref, o, opener);
    }
    final at = anchor;
    if (!enabled ||
        !registered ||
        at == null ||
        o.objectWindow ||
        o.otherButton ||
        (o.modified && !o.inRaft) ||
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
    if (kind == 'page' &&
        pages.placement(ref, o.source.name, o.openInBrowser) !=
            TabPlacement.tab) {
      return false;
    }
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

  bool _fromNewTab(ObjectRef ref, OpenOptions o, String opener) {
    if (o.otherButton || o.objectWindow) return false;
    if (ref.kind == 'page' &&
        pages.placement(ref, o.source.name, o.openInBrowser) ==
            TabPlacement.main) {
      return false;
    }
    if (ref.kind == 'page' &&
        pages.placement(ref, o.source.name, o.openInBrowser) ==
            TabPlacement.elsewhere) {
      final url = ref.fields['url'];
      return url is String && openBrowser(url);
    }
    if (ref.kind == 'panel' &&
        !['tasks', 'files'].contains(ref.fields['panel'])) {
      return false;
    }
    if (ref.kind == 'file' && !fileCanTab(ref, o.asTab)) return false;
    final key = panes.registry.key(ref);
    final original = panes.tabs[opener]!;
    final pane = panes.paneOf(opener)!;
    if (key == null) return false;
    final background = o.background || o.middle || o.backgroundModifier;
    final existing = panes.tabOf(original.anchor, key);
    if (existing != null) {
      panes.open(original.anchor, ref, background: background);
      if (!background) {
        panes.focus(original.anchor, panes.paneOf(existing)!.id);
        panes.close(opener, remember: false);
      }
      return true;
    }
    final index = pane.tabs.indexOf(opener);
    final front = pane.front;
    final id = panes.open(
      original.anchor,
      ref,
      paneId: pane.id,
      background: true,
    );
    pane.tabs.remove(id);
    var at = index + 1;
    if (background) {
      while (at < pane.tabs.length && _openedAfter[pane.tabs[at]] == opener) {
        at++;
      }
      _openedAfter[id] = opener;
    }
    pane.tabs.insert(background ? at : index, id);
    if (!background) {
      panes.close(opener, remember: false);
      pane.front = front == opener ? id : front;
      panes.focus(original.anchor, pane.id);
    }
    return true;
  }
}
