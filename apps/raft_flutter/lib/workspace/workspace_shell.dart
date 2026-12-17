import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart';

import 'open_object.dart';
import 'pane_highlight.dart';
import 'workspace_panes.dart';
import 'workspace_pane_axis.dart';
import 'workspace_tab_strip.dart';
import 'workspace_drag.dart';

/// Presentation boundary for Web WorkspaceShell / ShellPane / TabHost. The
/// session supplies real module bodies; registration must wait for their readiness.
class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({
    super.key,
    required this.router,
    required this.enabled,
    required this.content,
    required this.label,
    required this.child,
    this.register,
    this.onSave,
    this.escape,
    this.persistence,
    this.keepConversation = false,
  });
  final OpenObjectRouter router;
  final bool enabled;
  final Widget child;
  final Widget Function(BuildContext, WorkspaceTabState) content;
  final String Function(PaneTab) label;
  final VoidCallback Function(bool Function(String))? register;
  final VoidCallback? onSave;
  final bool Function(String)? escape;
  final PanePersistence? persistence;
  final bool keepConversation;
  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  final _nodes = <String, FocusNode>{};

  /// One per pane (strip and body): Escape pressed anywhere in a pane is that
  /// pane's (Web escapeTab), and [_shownFront] names the tab it goes to.
  final _paneNodes = <String, FocusNode>{};
  Map<String, String> _hostOf = const {};
  String? _host(String? id) => _hostOf[id] ?? id;
  Map<String, String?> _shownFront = const {};
  final _keys = <String, GlobalKey>{};
  Set<String> _visible = {};
  VoidCallback? _unregister;
  OpenObjectRouter get r => widget.router;
  WorkspacePanes get model => r.panes;
  bool _focusPending = false;
  String? _locatedPane;
  int _locatedSeq = 0;
  Object? _mount;
  Object? _restoreTicket;
  bool _restored = false;

  /// Anchors shown in this session (Web `mounted[anchor]`). Restored tabs of
  /// anchors not visited yet stay unmounted: no body, no load.
  final _visitedAnchors = <String>{};

  /// Keeps the conversation's state when tabs open, fold or go away (Web
  /// keeps the anchor mounted under its panes).
  final _childKey = GlobalKey();
  Widget get _conversation => KeyedSubtree(key: _childKey, child: widget.child);

  @override
  void initState() {
    super.initState();
    _restore();
  }

  void _restore() {
    final persistence = widget.persistence;
    _restored = persistence == null || !widget.enabled;
    if (_restored) return;
    final ticket = _restoreTicket = Object();
    final router = r;
    unawaited(
      persistence!.restore(model.registry).then((saved) {
        if (!mounted || !identical(_restoreTicket, ticket)) return;
        // No opens are admitted during restore. Never overwrite caller seeds.
        if (router.panes.tabs.isEmpty) {
          router.panes.anchors.addAll(saved.anchors);
          router.panes.tabs.addAll(saved.tabs);
        }
        setState(() {
          _restored = true;
        });
      }),
    );
  }

  @override
  void didUpdateWidget(WorkspaceShell old) {
    super.didUpdateWidget(old);
    if (old.router != r ||
        old.enabled != widget.enabled ||
        old.register != widget.register ||
        old.persistence != widget.persistence) {
      _detach(old.router);
      _restoreTicket = null;
      _visitedAnchors.clear();
      if (old.router != r) {
        for (final node in _nodes.values) {
          node.dispose();
        }
        _nodes.clear();
        _keys.clear();
      }
      _restore();
    }
  }

  void _detach(OpenObjectRouter router) {
    FocusManager.instance.removeLateKeyEventHandler(_globalKey);
    _mount = null;
    _unregister?.call();
    _unregister = null;
    if (router.onChanged == _changed) {
      router.onChanged = null;
      if (widget.register == null) router.registered = false;
      router.visible = (_) => false;
    }
    _visible = {};
  }

  void _attach() {
    if (_mount != null) return;
    _mount = Object();
    FocusManager.instance.addLateKeyEventHandler(_globalKey);
    r.onChanged = _changed;
    r.visible = (id) => mounted && _visible.contains(id);
    _unregister = widget.register?.call(r.visible);
    r.registered = true;
  }

  void _changed(bool foreground, {bool persist = true}) {
    if (!mounted) return;
    _focusPending = _focusPending || foreground;
    setState(() {});
    if (!persist) return;
    widget.onSave?.call();
    final anchor = r.anchor;
    if (anchor != null && widget.persistence != null) {
      unawaited(
        widget.persistence!.save(
          model,
          anchor,
          at: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
  }

  void _select(String id) {
    // A menu row can outlive its tab by a frame.
    final anchor = r.anchor, pane = model.paneOf(id);
    if (anchor == null || pane == null || !model.tabs.containsKey(id)) return;
    model.front(id);
    model.focus(anchor, _host(pane.id));
    _changed(true);
  }

  void _close(String id) {
    model.close(id);
    _changed(true);
  }

  List<RaftMenuEntry> _moves(BuildContext context, String id) {
    final pane = model.paneOf(id), anchor = r.anchor;
    if (pane == null || anchor == null) return const [];
    final columns = model.entry(anchor).columns.values.toList();
    final at = columns.indexWhere((c) => c.contains(pane));
    RaftMenuEntry item(String label, PaneDrop? drop) => RaftMenuEntry(
      label: label,
      onPressed: drop == null || model.refusal(anchor, drop, tabId: id) != null
          ? null
          : () {
              final pane = model.move(id, drop);
              if (pane != null) model.focus(anchor, _host(pane));
              _changed(true);
            },
    );
    return [
      item(
        raftText(context, 'Move to the left pane'),
        at > 0 ? PaneDrop.into(columns[at - 1].first.id) : null,
      ),
      item(
        raftText(context, 'Move to the right pane'),
        at >= 0 && at + 1 < columns.length
            ? PaneDrop.into(columns[at + 1].first.id)
            : null,
      ),
      const RaftMenuEntry.separator(),
      item(
        raftText(context, 'Split right'),
        PaneDrop.split('right', of: pane.id),
      ),
      item(
        raftText(context, 'Split down'),
        PaneDrop.split('bottom', of: pane.id),
      ),
    ];
  }

  int _newTabSerial = 0;

  // Web shellKeys.ts / shortcut registry: bubble after the focused content,
  // and only in this mounted shell. A modal route owns its own focus tree.
  KeyEventResult _globalKey(KeyEvent event) {
    if (!mounted ||
        _mount == null ||
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    return _shellKey(FocusManager.instance.rootScope, event);
  }

  LogicalKeyboardKey? _takenKey;
  KeyEventResult _shellKey(FocusNode node, KeyEvent event) {
    if (event is KeyRepeatEvent) {
      return event.logicalKey == _takenKey
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (event is KeyUpEvent && event.logicalKey == _takenKey) _takenKey = null;
    final result = _dispatchKey(node, event);
    if (event is KeyDownEvent && result == KeyEventResult.handled) {
      _takenKey = event.logicalKey;
    }
    return result;
  }

  KeyEventResult _dispatchKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      return _escape(node, event);
    }
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final anchor = r.anchor;
    if (anchor == null || ModalRoute.of(context)?.isCurrent == false) {
      return KeyEventResult.ignored;
    }
    final primary = FocusManager.instance.primaryFocus;
    final focusContext = primary?.context;
    final editable = focusContext != null && focusContext.mounted
        ? focusContext.findAncestorStateOfType<EditableTextState>()
        : null;
    if (editable?.widget.controller.value.composing.isValid ?? false) {
      return KeyEventResult.ignored;
    }
    final hardware = HardwareKeyboard.instance;
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    final desktop = switch (Theme.of(context).platform) {
      TargetPlatform.linux ||
      TargetPlatform.windows ||
      TargetPlatform.macOS => true,
      _ => false,
    };
    final mod = mac ? hardware.isMetaPressed : hardware.isControlPressed;
    final otherMod = mac ? hardware.isControlPressed : hardware.isMetaPressed;
    final shift = hardware.isShiftPressed;
    final alt = hardware.isAltPressed;
    final key = event.logicalKey;
    final e = model.entry(anchor);
    final panes = e.columns.values
        .expand((c) => c)
        .where((p) => _shownFront.containsKey(p.id))
        .toList();
    final pane =
        panes
            .where((p) => p.id == _host(e.maximized ?? e.last ?? e.focused))
            .firstOrNull ??
        panes.firstOrNull;
    if (mod && !otherMod && !alt && !shift && key == LogicalKeyboardKey.enter) {
      if (editable != null) return KeyEventResult.ignored;
      final focused = _paneNodes.entries
          .where((p) => p.value.hasFocus)
          .firstOrNull
          ?.key;
      if (focused == null) return KeyEventResult.ignored;
      _maximizeShowing(anchor, focused);
      _changed(false);
      return KeyEventResult.handled;
    }
    if (!desktop || kIsWeb) return KeyEventResult.ignored;
    if (!mod && !otherMod && !alt && key == LogicalKeyboardKey.f6) {
      if (panes.isEmpty) return KeyEventResult.ignored;
      final at = panes.indexWhere((p) => p.id == _host(e.focused ?? e.last));
      final to = at < 0
          ? (shift ? panes.length - 1 : 0)
          : (at + (shift ? -1 : 1)) % panes.length;
      model.focus(anchor, panes[to].id);
      _locatedPane = panes[to].id;
      _locatedSeq++;
      _changed(true);
      return KeyEventResult.handled;
    }
    final controlTab =
        hardware.isControlPressed &&
        !hardware.isMetaPressed &&
        !alt &&
        key == LogicalKeyboardKey.tab;
    final macArrow =
        mac &&
        mod &&
        !otherMod &&
        alt &&
        !shift &&
        (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight);
    if (controlTab || macArrow) {
      if (pane == null || pane.tabs.isEmpty) return KeyEventResult.ignored;
      final backwards = macArrow ? key == LogicalKeyboardKey.arrowLeft : shift;
      final at = pane.tabs.indexOf(pane.front ?? '');
      final hadFocus = _paneNodes[pane.id]?.hasFocus ?? false;
      model.front(pane.tabs[(at + (backwards ? -1 : 1)) % pane.tabs.length]);
      _changed(hadFocus);
      return KeyEventResult.handled;
    }
    if (!mod || otherMod || alt) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.keyW && !shift) {
      final front = pane == null ? null : _shownFront[pane.id];
      if (front != null && pane != null) {
        final hadFocus = _paneNodes[pane.id]?.hasFocus ?? false;
        model.close(front);
        _changed(hadFocus);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyT) {
      String? opened;
      if (shift) {
        opened = model.reopen(anchor);
        if (opened == null) return KeyEventResult.handled;
      } else {
        opened = model.open(
          anchor,
          ObjectRef('newTab', {
            'id':
                'key-${DateTime.now().microsecondsSinceEpoch}-${_newTabSerial++}',
          }),
          paneId: pane?.id,
        );
      }
      model.focus(anchor, _host(model.paneOf(opened)?.id));
      _changed(true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _escape(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    final anchor = r.anchor;
    if (anchor == null) return KeyEventResult.ignored;
    final e = model.entry(anchor);
    // Web escapeTab: the tab of the pane the key was pressed in; the focused
    // pane only when focus is nowhere in particular (here: on the shell
    // itself). Focus in the conversation or anywhere else is not a pane's
    // Escape, and the shell takes no step for it either.
    final inPane =
        _visible.where((id) => _nodes[id]?.hasFocus ?? false).firstOrNull ??
        _paneNodes.entries
            .where((pane) => pane.value.hasFocus)
            .map((pane) => _shownFront[pane.key])
            .nonNulls
            .firstOrNull;
    final nowhere = FocusManager.instance.primaryFocus == node;
    final focused =
        inPane ??
        (nowhere
            ? _visible
                  .where((id) => model.paneOf(id)?.id == e.focused)
                  .firstOrNull
            : null);
    if (focused == null) return KeyEventResult.ignored;
    if (widget.escape?.call(focused) ?? false) {
      return KeyEventResult.handled;
    }
    if (e.maximized != null) {
      model.maximize(anchor, null);
      _changed(false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _retire(FocusNode node) {
    WidgetsBinding.instance.addPostFrameCallback((_) => node.dispose());
  }

  @override
  void dispose() {
    _restoreTicket = null;
    _detach(r);
    for (final node in [..._nodes.values, ..._paneNodes.values]) {
      node.dispose();
    }
    super.dispose();
  }

  Widget _body(String id, DisplayPanes projection) {
    final tab = model.tabs[id];
    final pane = model.paneOf(id);
    if (tab == null || pane == null) return const SizedBox.shrink();
    final shown = _visible.contains(id);
    final focus = _nodes.putIfAbsent(
      id,
      () => FocusNode(debugLabel: 'shell-$id'),
    );
    return KeyedSubtree(
      key: _keys.putIfAbsent(id, GlobalKey.new),
      child: Offstage(
        offstage: !shown,
        child: TickerMode(
          enabled: shown,
          child: ExcludeFocus(
            excluding: !shown,
            child: Focus(
              focusNode: focus,
              onFocusChange: (value) {
                if (value) {
                  model.focus(
                    tab.anchor,
                    projection.hostOf[pane.id] ?? pane.id,
                  );
                }
              },
              child: widget.content(
                context,
                WorkspaceTabState(
                  tab: tab,
                  layout: projection.layout,
                  beside: false,
                  front: pane.front == id,
                  visible: shown,
                  paneFocused: model.entry(tab.anchor).focused == pane.id,
                  maximized: model.entry(tab.anchor).maximized == pane.id,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _maximizeShowing(String anchor, String host) {
    final e = model.entry(anchor);
    final shown = _shownFront[host];
    final owner = shown == null ? null : model.paneOf(shown);
    final target = e.maximized == null ? owner?.id ?? host : host;
    if (e.maximized == null && shown != null) model.front(shown);
    model.maximize(anchor, e.maximized == target ? null : target);
  }

  String _label(String id) {
    final tab = model.tabs[id];
    return tab == null ? '' : widget.label(tab);
  }

  Widget _pane(ShellPane pane, DisplayPanes p) {
    final paneAnchor = r.anchor;
    if (paneAnchor == null) return const SizedBox.shrink();
    final tokens = RaftTokens.of(context);
    final ids = [...pane.tabs, ...?p.merged[pane.id]];
    final shown = p.shown[pane.id];
    final folded = p.folded.contains(pane.id);
    return WorkspaceDragRegion(
      key: ValueKey('shell-drop-pane-${pane.id}'),
      pane: pane.id,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        focusNode: _paneNodes.putIfAbsent(
          pane.id,
          () => FocusNode(
            debugLabel: 'shell-pane-${pane.id}',
            canRequestFocus: false,
            skipTraversal: true,
          ),
        ),
        child: RaftRecipeBox(
          style: RaftPaneRecipe.resolve(tokens: tokens.recipeTokens).root,
          tokens: tokens.recipeTokens,
          child: _paneHighlight(
            pane.id,
            Column(
              children: [
                RaftRecipeBox(
                  style: RaftTabBarRecipe.resolve(tokens: tokens.recipeTokens)
                      .root,
                  tokens: tokens.recipeTokens,
                  child: Row(
                    children: [
                      Expanded(
                        child: WorkspaceTabStrip(
                          key: ValueKey('shell-tabs-${pane.id}'),
                          paneId: pane.id,
                          canMove:
                              widget.router.panes
                                  .entry(widget.router.anchor!)
                                  .maximized ==
                              null,
                          ids: ids,
                          selected: shown,
                          label: _label,
                          select: _select,
                          close: _close,
                          moves: _moves,
                        ),
                      ),
                      RaftButton(
                        variant: RaftControlVariant.ghost,
                        size: RaftButtonRecipeSize.iconMd,
                        key: ValueKey('shell-maximize-${pane.id}'),
                        tooltip: model.entry(paneAnchor).maximized == pane.id
                            ? raftText(context, 'Restore')
                            : raftText(context, 'Maximize'),
                        // Web ShellPane: Minimize2 while maximized, else Maximize2.
                        glyph: model.entry(paneAnchor).maximized == pane.id
                            ? RaftGlyph.minimize2
                            : RaftGlyph.maximize2,
                        onPressed: () {
                          final anchor = r.anchor;
                          if (anchor == null) return;
                          _maximizeShowing(anchor, pane.id);
                          _changed(true);
                        },
                      ),
                    ],
                  ),
                ),
                if (!folded)
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [for (final id in ids) _body(id, p)],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paneHighlight(String id, Widget child) {
    return PaneHighlight(
      id: id,
      sequence: _locatedPane == id ? _locatedSeq : 0,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !_restored || r.anchor == null) {
      if (_mount != null) _detach(r);
      return _conversation;
    }
    return LayoutBuilder(
      builder: (context, box) {
        if (!box.hasBoundedWidth ||
            !box.hasBoundedHeight ||
            box.maxWidth <= 0 ||
            box.maxHeight <= 0) {
          if (_mount != null) _detach(r);
          return _conversation;
        }
        final anchor = r.anchor;
        if (anchor == null) {
          if (_mount != null) _detach(r);
          return _conversation;
        }
        _attach();
        _visitedAnchors.add(anchor);
        final e = model.entry(anchor);
        final p = displayPanes(
          e,
          width: box.maxWidth,
          height: box.maxHeight,
          phone: box.maxWidth < raftBreakpointWidth(context),
          used: model.used,
          bar: 56,
        );
        // Before the focus fallback below: it resolves hosts in this frame.
        _hostOf = p.hostOf;
        _visible = {
          for (final pair in p.shown.entries)
            if (!p.folded.contains(pair.key) && pair.value != null) pair.value!,
        };
        if (_focusPending) {
          _focusPending = false;
          final token = _mount;
          final candidate =
              _visible
                  .where(
                    (id) =>
                        (p.hostOf[model.paneOf(id)?.id] ??
                            model.paneOf(id)?.id) ==
                        e.focused,
                  )
                  .firstOrNull ??
              _visible
                  .where(
                    (id) =>
                        _host(model.paneOf(id)?.id) ==
                        _host(e.maximized ?? e.last ?? e.focused),
                  )
                  .firstOrNull ??
              _visible.firstOrNull;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                identical(token, _mount) &&
                candidate != null &&
                _visible.contains(candidate)) {
              _nodes[candidate]?.requestFocus();
            }
          });
        }
        final columns = e.columns.values
            .map(
              (col) =>
                  col.where((pane) => p.shown.containsKey(pane.id)).toList(),
            )
            .where((col) => col.isNotEmpty)
            .toList();
        final laidOut = <String>{
          for (final col in columns)
            for (final pane in col)
              if (!p.folded.contains(pane.id)) ...[
                ...pane.tabs,
                ...?p.merged[pane.id],
              ],
        };
        for (final id
            in _nodes.keys
                .where((id) => !model.tabs.containsKey(id))
                .toList()) {
          _retire(_nodes.remove(id)!);
          _keys.remove(id);
        }
        _shownFront = p.shown;
        for (final id
            in _paneNodes.keys
                .where((id) => !p.shown.containsKey(id))
                .toList()) {
          _retire(_paneNodes.remove(id)!);
        }
        // A stale maximized id is no maximized pane (pane_squeeze.dart).
        final hasMaximized = e.panes.any((pane) => pane.id == e.maximized);
        final conversationBeside =
            widget.keepConversation &&
            !hasMaximized &&
            p.layout != TabLayout.phone;
        return WorkspaceDrag(
          model: model,
          resolveObject: r.draggedObject,
          hostOf: p.hostOf,
          label: _label,
          anchor: anchor,
          changed: () => _changed(true),
          child: Focus(
            onKeyEvent: _shellKey,
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final tab in model.tabs.values)
                  if (!laidOut.contains(tab.id) &&
                      _visitedAnchors.contains(tab.anchor))
                    _body(tab.id, p),
                if (columns.isEmpty)
                  WorkspaceDragRegion(child: _conversation)
                else if (!conversationBeside)
                  // A phone covers the conversation with its tab; keep it
                  // alive (scroll, drafts) without ticking or taking focus.
                  Offstage(
                    child: TickerMode(
                      enabled: false,
                      child: ExcludeFocus(child: _conversation),
                    ),
                  ),
                if (columns.isNotEmpty)
                  WorkspacePaneAxis(
                    axis: Axis.horizontal,
                    ids: [
                      if (conversationBeside) 'conversation',
                      for (final col in columns) col.first.column,
                    ],
                    saved: e.columnSizes,
                    enabled: p.layout != TabLayout.phone && !hasMaximized,
                    label: raftText(context, 'Resize column'),
                    onResizeEnd: () => _changed(false),
                    onReset: (id) {
                      e.columnSizes.remove(id);
                      _changed(false);
                    },
                    onResize: (sizes) {
                      model.resize(anchor, columns: sizes);
                      _changed(false, persist: false);
                    },
                    children: [
                      if (conversationBeside)
                        WorkspaceDragRegion(child: _conversation),
                      for (final col in columns)
                        WorkspacePaneAxis(
                          axis: Axis.vertical,
                          ids: [for (final pane in col) pane.id],
                          saved: e.paneSizes,
                          fixed: {
                            for (final pane in col)
                              if (p.folded.contains(pane.id)) pane.id: 56,
                          },
                          enabled: p.layout != TabLayout.phone && !hasMaximized,
                          label: raftText(context, 'Resize panes'),
                          onResizeEnd: () => _changed(false),
                          onResize: (sizes) {
                            model.resize(anchor, panes: sizes);
                            _changed(false, persist: false);
                          },
                          children: [for (final pane in col) _pane(pane, p)],
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
