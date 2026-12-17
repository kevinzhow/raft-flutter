import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart';

import 'workspace_panes.dart';

// Web shellDrag: 6 client px; touch must hold 500ms before moving.
const _pickupDistance = 6.0;
const _hold = Duration(milliseconds: 500);
const _edge = .25;

/// Pointer ownership and geometry stay outside the persistent pane model.
class WorkspaceDrag extends StatefulWidget {
  const WorkspaceDrag({
    super.key,
    required this.model,
    required this.anchor,
    required this.changed,
    required this.child,
    this.resolveObject,
    required this.label,
    this.hostOf = const {},
  });
  final ObjectRef? Function(ObjectRef)? resolveObject;
  final Map<String, String> hostOf;
  final String Function(String) label;
  final WorkspacePanes model;
  final String anchor;
  final VoidCallback changed;
  final Widget child;
  @override
  State<WorkspaceDrag> createState() => _WorkspaceDragState();
}

class _WorkspaceDragState extends State<WorkspaceDrag> {
  final regions = <_WorkspaceDragRegionState>{};
  Timer? hold;
  int? pointer;
  String? tab;
  ObjectRef? object;
  Offset? start, position;
  bool ready = false, dragging = false, consumed = false;
  PaneDrop? drop;
  Rect? shade;
  String? refusal;
  final root = GlobalKey();

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_key);
  }

  KeyEventResult _key(KeyEvent event) {
    if (event is KeyDownEvent) consumed = false;
    if (dragging &&
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      cancel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void arm(String id, PointerDownEvent e) {
    cancel();
    if (e.buttons != kPrimaryButton) return;
    pointer = e.pointer;
    tab = id;
    start = position = e.position;
    consumed = false;
    ready = e.kind == PointerDeviceKind.mouse;
    if (!ready) hold = Timer(_hold, () => ready = true);
  }

  void armObject(ObjectRef ref, PointerDownEvent e) {
    if (e.buttons != kPrimaryButton) return;
    if (widget.resolveObject != null) {
      final resolved = widget.resolveObject!(ref);
      if (resolved == null) return;
      ref = resolved;
    }
    final keys = HardwareKeyboard.instance;
    if (pointer == e.pointer ||
        e.kind != PointerDeviceKind.mouse ||
        keys.isControlPressed ||
        keys.isMetaPressed ||
        keys.isAltPressed ||
        keys.isShiftPressed ||
        widget.model.registry.key(ref) == null) {
      return;
    }
    arm(
      widget.model.tabOf(widget.anchor, widget.model.registry.key(ref)!) ?? '',
      e,
    );
    object = ref;
  }

  void cancel() {
    consumed = false;
    hold?.cancel();
    hold = null;
    pointer = null;
    tab = null;
    object = null;
    start = null;
    ready = false;
    if (dragging || shade != null) {
      setState(() {
        dragging = false;
        shade = null;
        drop = null;
        refusal = null;
      });
    }
  }

  void move(PointerMoveEvent e) {
    final id = tab, origin = start;
    if (pointer != e.pointer || id == null || origin == null) return;
    if (!ready) {
      if ((e.position - origin).distance > _pickupDistance) cancel();
      return;
    }
    if (!dragging && (e.position - origin).distance < _pickupDistance) return;
    consumed = dragging = true;
    position = e.position;
    PaneDrop? next;
    String? refused;
    Rect? area;
    // A tab-bar slot keeps its thin insertion line and its index; the
    // whole-pane "stays" substitution below is only for the pane body.
    var inBar = false;
    final m = widget.model;
    for (final region in regions.toList()) {
      final rect = region.rect;
      if (rect == null || !rect.contains(e.position)) continue;
      final w = region.widget;
      if (w.tab != null || w.object != null) continue;
      if (w.pane == null) {
        next = const PaneDrop.split('conversation');
        area = Rect.fromLTRB(rect.center.dx, rect.top, rect.right, rect.bottom);
      } else {
        final pane = m
            .entry(widget.anchor)
            .panes
            .where((p) => p.id == w.pane)
            .firstOrNull;
        if (pane == null) continue;
        final slots =
            regions
                .where(
                  (r) =>
                      r.widget.tab != null &&
                      r.widget.pane == pane.id &&
                      r.visible &&
                      r.rect != null &&
                      rect.contains(r.rect!.center),
                )
                .toList()
              ..sort((a, b) => a.rect!.left.compareTo(b.rect!.left));
        final bar = slots
            .where(
              (s) =>
                  e.position.dy >= s.rect!.top &&
                  e.position.dy < s.rect!.bottom,
            )
            .toList();
        if (bar.isNotEmpty) {
          inBar = true;
          final before = bar
              .where(
                (s) => s.widget.tab != id && e.position.dx < s.rect!.center.dx,
              )
              .firstOrNull;
          final owner = before == null
              ? m.paneOf(bar.last.widget.tab!)!
              : m.paneOf(before.widget.tab!)!;
          final others = owner.tabs.where((t) => t != id).toList();
          next = PaneDrop.into(
            owner.id,
            index: before == null
                ? others.length
                : others.indexOf(before.widget.tab!),
          );
          final x = before?.rect?.left ?? bar.last.rect!.right;
          area = Rect.fromLTWH(
            x,
            bar.first.rect!.top,
            RaftTokens.of(context).border,
            bar.first.rect!.height,
          );
        } else {
          final x = (e.position.dx - rect.left) / rect.width;
          final y = (e.position.dy - rect.top) / rect.height;
          final side = x < _edge
              ? 'left'
              : x > 1 - _edge
              ? 'right'
              : y < _edge
              ? 'top'
              : y > 1 - _edge
              ? 'bottom'
              : null;
          next = side == null
              ? PaneDrop.into(
                  pane.id,
                  index: m.paneOf(id)?.id == pane.id
                      ? pane.tabs.indexOf(id)
                      : null,
                )
              : PaneDrop.split(side, of: pane.id);
          area = switch (side) {
            'left' => Rect.fromLTRB(
              rect.left,
              rect.top,
              rect.center.dx,
              rect.bottom,
            ),
            'right' => Rect.fromLTRB(
              rect.center.dx,
              rect.top,
              rect.right,
              rect.bottom,
            ),
            'top' => Rect.fromLTRB(
              rect.left,
              rect.top,
              rect.right,
              rect.center.dy,
            ),
            'bottom' => Rect.fromLTRB(
              rect.left,
              rect.center.dy,
              rect.right,
              rect.bottom,
            ),
            _ => rect,
          };
          if (object == null && m.changesNothing(id, next)) {
            next = null;
            area = null;
          }
        }
      }
      if (object != null &&
          next != null &&
          !inBar &&
          m.changesNothing(id, next)) {
        final own = m.paneOf(id)!;
        if (m.refusal(widget.anchor, PaneDrop.into(own.id), tabId: id) ==
            null) {
          // Keep the tab's index: a null index would read as a move to the
          // end, so dropObject would reorder instead of staying (Web stays).
          next = PaneDrop.into(own.id, index: own.tabs.indexOf(id));
          area = regions
              .where((r) => r.widget.pane == own.id && r.widget.tab == null)
              .firstOrNull
              ?.rect;
        }
      }
      if (next != null && object == null && m.changesNothing(id, next)) {
        next = null;
        area = null;
      }
      if (next != null &&
          m.refusal(widget.anchor, next, tabId: id.isEmpty ? null : id) !=
              null) {
        refused = m.refusal(widget.anchor, next, tabId: id.isEmpty ? null : id);
        next = null;
        area = null;
      }
      break;
    }
    setState(() {
      drop = next;
      refusal = refused;
      shade = area;
    });
  }

  void end(PointerUpEvent e) {
    if (pointer != e.pointer) return;
    final suppressTap = consumed;
    final id = tab, landing = drop;
    if (dragging && id != null && landing != null) {
      final pane = object == null
          ? widget.model.move(id, landing)
          : widget.model.dropObject(widget.anchor, object!, landing);
      if (pane != null) {
        widget.model.focus(widget.anchor, widget.hostOf[pane] ?? pane);
      }
      widget.changed();
    }
    cancel();
    if (suppressTap) {
      consumed = true;
      // ignore: raft_lints/avoid_unreviewed_idle_work -- One microtask after a consumed physical release suppresses its tap; never reschedules.
      scheduleMicrotask(() {
        if (pointer == null) consumed = false;
      });
    }
  }

  String _label(BuildContext context) => switch (refusal ?? drop?.side) {
    'columns' => raftText(context, 'Up to 4 panes side by side'),
    'maximized' => raftText(context, 'Restore the layout first'),
    'left' => raftText(context, 'Split left'),
    'right' => raftText(context, 'Split right'),
    'top' => raftText(context, 'Split above'),
    'bottom' => raftText(context, 'Split below'),
    'conversation' => raftText(context, 'Split right of the conversation'),
    _ =>
      object != null && tab == ''
          ? raftText(context, 'Open in this pane')
          : raftText(context, 'Move to this pane'),
  };

  @override
  void didUpdateWidget(WorkspaceDrag old) {
    super.didUpdateWidget(old);
    if (old.anchor != widget.anchor || old.model != widget.model) cancel();
  }

  @override
  void dispose() {
    hold?.cancel();
    FocusManager.instance.removeEarlyKeyEventHandler(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final recipe = RaftPaneDropOverlayRecipe.resolve(
      tokens: tokens.recipeTokens,
    );
    final lift = RaftDragRecipe.resolve(tokens: tokens.recipeTokens);
    final box = root.currentContext?.findRenderObject() as RenderBox?;
    final local = shade == null || box == null
        ? null
        : shade!.shift(-box.localToGlobal(Offset.zero));
    return _WorkspaceDragScope(
      owner: this,
      child: Focus(
        onKeyEvent: (_, event) {
          if (dragging &&
              event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            cancel();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Listener(
          onPointerMove: move,
          onPointerUp: end,
          onPointerCancel: (_) => cancel(),
          child: Stack(
            key: root,
            fit: StackFit.expand,
            children: [
              widget.child,
              if (refusal != null)
                Align(
                  alignment: Alignment.topRight,
                  child: IgnorePointer(
                    child: RaftCard(
                      child: Padding(
                        padding: const EdgeInsets.all(RaftSpace.x2),
                        child: Text(_label(context)),
                      ),
                    ),
                  ),
                ),
              if (local != null)
                Positioned.fromRect(
                  rect: local,
                  child: IgnorePointer(
                    child: RaftRecipeBox(
                      style: recipe.place,
                      tokens: tokens.recipeTokens,
                      key: const ValueKey('shell-drop-highlight'),
                      child: drop?.into != null
                          ? null
                          : Center(child: Text(_label(context))),
                    ),
                  ),
                ),
              if (dragging && position != null && box != null)
                Positioned(
                  left: box.globalToLocal(position!).dx,
                  top: box.globalToLocal(position!).dy,
                  child: IgnorePointer(
                    child: RaftRecipeBox(
                      key: const ValueKey('shell-drag-lift'),
                      style: lift.lift,
                      tokens: tokens.recipeTokens,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: RaftSpace.x2_5,
                          vertical: RaftSpace.x1_5,
                        ),
                        child: Text(
                          object == null
                              ? widget.label(tab!)
                              : (object!.fields['title'] ??
                                        object!.fields['taskId'] ??
                                        object!.fields['artifactId'] ??
                                        object!.fields['fileId'] ??
                                        object!.fields['url'] ??
                                        '')
                                    .toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceDragScope extends InheritedWidget {
  const _WorkspaceDragScope({required this.owner, required super.child});
  final _WorkspaceDragState owner;
  @override
  bool updateShouldNotify(_WorkspaceDragScope old) => owner != old.owner;
}

/// A visible pane, conversation, or tab. Hidden/merged pane bodies never register.
class WorkspaceDragRegion extends StatefulWidget {
  const WorkspaceDragRegion({
    super.key,
    this.pane,
    this.tab,
    this.object,
    this.viewport,
    required this.child,
  });
  final String? pane, tab;
  final ObjectRef? object;
  final Rect? Function()? viewport;
  final Widget child;
  @override
  State<WorkspaceDragRegion> createState() => _WorkspaceDragRegionState();
  static bool consumed(BuildContext context) =>
      context.findAncestorStateOfType<_WorkspaceDragState>()?.consumed ?? false;
}

class _WorkspaceDragRegionState extends State<WorkspaceDragRegion> {
  _WorkspaceDragState? owner;
  bool get visible {
    final bounds = rect, viewport = widget.viewport?.call();
    return bounds != null &&
        viewport != null &&
        bounds.left >= viewport.left - .5 &&
        bounds.right <= viewport.right + .5;
  }

  Rect? get rect {
    final box = context.findRenderObject() as RenderBox?;
    return box != null && box.attached && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    owner?.regions.remove(this);
    owner = context
        .dependOnInheritedWidgetOfExactType<_WorkspaceDragScope>()
        ?.owner;
    owner?.regions.add(this);
  }

  @override
  void dispose() {
    owner?.regions.remove(this);
    super.dispose();
  }

  // One key for the child, so an owner that appears after an async restore
  // (and the Listener it brings) moves the attachment or card underneath
  // instead of re-creating it. No owner (gate off): no Listener.
  final _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) => owner == null
      ? KeyedSubtree(key: _childKey, child: widget.child)
      : Listener(
          onPointerDown: (e) {
            if (widget.object case final ref?) {
              owner?.armObject(ref, e);
            } else if (widget.tab case final id?) {
              owner?.arm(id, e);
            }
          },
          child: KeyedSubtree(key: _childKey, child: widget.child),
        );
}
