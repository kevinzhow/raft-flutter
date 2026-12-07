// Dragging the person's places on the desktop rail (Web 1.45
// components/layout/RailPlacesNav.tsx, railPlaceDrag.ts, railDrag.ts,
// RailMore.tsx).
//
// A place is dragged to reorder: a mouse's drag starts only past 6px, a
// finger's past 10px after a 500ms still hold (felt when it arms), so a click
// (a tap) still opens it and a held finger's wobble still opens its menu;
// once a drag has started, letting go never clicks, not even where it
// started. Space picks a focused place up, the arrows move it, Space drops
// it, Escape or Back cancels (any drag, a pointer's too), Enter still opens.
// While a place is dragged no rail tooltip shows. A drag lives as long as the
// rail that draws it, on the server it started on.
//
// With a pointer, one rule (railSlotAt) makes room and drops, wherever the
// drag started: over a place's upper half it stands before it, over its
// lower half after it, in the gap between two places between them, over its
// own slot it stays. The rail draws the list with it there (the preview) as
// the hand moves, and a release saves that list. On a full rail, past the
// last place shown is More: it stands before that place instead.
//
// - Over Search it is refused ("Search stays first"): nothing makes room and a
//   release puts it back.
// - Held on More for a moment, More opens; let go on the open menu or on More
//   and the place is removed (with Undo, as Remove). Let go on More before it
//   opens and it moves to the rail's last spot. Chat and Activity are refused
//   there ("Chat and Activity stay on the rail"): More doesn't open.
// - A place in the open More menu is dragged out onto the rail, which makes
//   room; let go there and it is added at that spot (moved, for a place that
//   only didn't fit). Back on the menu, or anywhere off the rail, it goes back.
//   The menu doesn't change during the drag; the place's row stays dimmed.
//
// The keyboard's drag stays on the rail: the arrows step over the places and
// Search (refused), the others making room; Space drops it where it stands.
// Each step is announced (dnd-kit's announcements, Web's words).
//
// Every write is one save of the whole list through RailPlacesStore (its
// version, its 409), with RailPlaceActions' toasts, at the version the list
// the person saw was made on.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/rail_places.dart';
import '../data/workspace_controller.dart';
import 'drag_visuals.dart';
import 'rail_places_store.dart';
import 'workspace_rail_places.dart';

/// How far a mouse or a pen moves before its press is a drag.
const railDragMouseSlop = 6.0;

/// How long a finger holds still before it can drag.
const railDragTouchHold = Duration(milliseconds: 500);

/// How far a held finger moves before its press is a drag: a wobble within
/// it is not a move (Web's touch drag distance).
const railDragTouchSlop = 10.0;

/// How long a place is held on More before its menu opens.
const railMoreDwell = Duration(milliseconds: 500);

/// How long after a drag's release a click is still the drag's own.
const _clickAfterDrop = Duration(milliseconds: 50);

/// A place on the rail where it stands: its slot's top and bottom.
typedef RailStandingPlace = ({String key, double top, double bottom});

/// Where a place held by a pointer at height [y] stands on the rail, over
/// [places] (in order; [held], the dragged place, among them once it stands
/// there): next to `target`, before it or `after` it. Null: over the held
/// place itself, or in a gap beside it, it stays (Web railSlotAt).
({String target, bool after})? railSlotAt(
  List<RailStandingPlace> places,
  String held,
  double y,
) {
  for (var i = 0; i < places.length; i++) {
    final place = places[i];
    if (y < place.top) {
      if (place.key == held || (i > 0 && places[i - 1].key == held)) {
        return null;
      }
      return (target: place.key, after: false);
    }
    if (y <= place.bottom) {
      if (place.key == held) return null;
      return (target: place.key, after: y > (place.top + place.bottom) / 2);
    }
  }
  if (places.isEmpty || places.last.key == held) return null;
  return (target: places.last.key, after: true);
}

/// Where a dragged place came from.
enum RailDragSource { rail, menu }

/// What the rail tells the drag each build.
@immutable
class RailDragHost {
  const RailDragHost({
    required this.context,
    required this.fixed,
    required this.nav,
    required this.drawn,
    required this.nameOf,
    required this.iconOf,
  });

  /// The workspace's context: words, toasts, announcements.
  final BuildContext context;

  /// The fixed tabs on the rail (Search, where the rail has it).
  final Set<String> fixed;

  /// The rail's item area (Web's nav): off it, a drop is a cancel.
  final GlobalKey nav;

  /// Whether the viewer sees [key] (a place they can't see isn't drawn).
  final bool Function(RailPlaceKey key) drawn;
  final String Function(String id) nameOf;
  final Widget Function(String id) iconOf;
}

class _Press {
  _Press(
    this.pointer,
    this.key,
    this.from,
    this.start,
    this.touch,
    this.serverId,
  ) : armed = !touch;
  final int pointer;
  final RailPlaceKey key;
  final RailDragSource from;
  final Offset start;
  final bool touch;

  /// The server on screen when it was pressed: on another, it is over.
  final String? serverId;

  /// A finger's press after its still hold; a mouse's at once.
  bool armed;
}

/// The rail's place drag for one workspace: what is held, where the rail
/// draws it, and what the hand is over. Listeners hear what changes the
/// rail (held, preview, refusal); [hand] is the pointer alone.
class RailPlaceDrag extends ChangeNotifier {
  RailPlaceDrag._(this.w) {
    if (w.services.isDisposed()) {
      _disposed = true;
      return;
    }
    w.addListener(_serverCheck);
    _store = RailPlacesStore.of(w)..addListener(_storeCheck);
    w.services.disposeWithSession(dispose);
  }

  static final _owners = Expando<RailPlaceDrag>();

  static RailPlaceDrag of(WorkspaceController w) =>
      _owners[w] ??= RailPlaceDrag._(w);

  final WorkspaceController w;
  RailPlacesStore? _store;
  bool _disposed = false;

  /// More's menu: opened by a click, or by a place held on More.
  final moreMenu = RaftMenuController();

  /// More's button and its open menu's panel, as drop targets.
  final moreKey = GlobalKey(debugLabel: 'rail more');
  final menuKey = GlobalKey(debugLabel: 'rail more menu');

  /// The held place's slot, which the keyboard's lifted copy follows.
  final liftLink = LayerLink();

  /// The lifted copy and the refusal, over everything.
  final portal = OverlayPortalController();

  /// The pointer, global, while a pointer drags.
  final hand = ValueNotifier<Offset>(Offset.zero);

  RailDragHost? _host;

  /// The rail's latest build.
  void sync(RailDragHost host) => _host = host;

  final _slots = <String, BuildContext>{};

  void register(String id, BuildContext slot) => _slots[id] = slot;

  void unregister(String id, BuildContext slot) {
    if (_slots[id] == slot) _slots.remove(id);
  }

  /// How many places the rail has room for (RaftRailOverflow).
  int placeSlots = 1 << 30;

  /// What More held when the rail last drew the list as it is: a drag
  /// doesn't change More.
  List<RaftRailDestination> settledHidden = const [];

  RailPlaceKey? _held;
  RailDragSource _source = RailDragSource.rail;
  bool _viaPointer = false;
  List<RailPlaceKey>? _preview;

  /// The version [_preview] was made on: its drop saves at it, so a list
  /// another client changed meanwhile meets the store's 409.
  int? _previewBase;
  String? _refusal;
  String? _over;
  String? _said;
  String? _serverId;
  List<String> _steps = const [];
  Offset grab = Offset.zero;
  Size tile = const Size.square(40);
  _Press? _press;
  Timer? _hold, _dwell, _unblock;
  bool _openedByDrag = false, _blockClicks = false;
  VoidCallback? _menuAfterHold;

  /// The place held now.
  RailPlaceKey? get held => _held;
  bool get dragging => _held != null;
  RailDragSource get source => _source;
  bool get viaPointer => _viaPointer;

  /// The list as the rail draws it while the held place stands somewhere
  /// else than where it was; null draws the list as it is.
  List<RailPlaceKey>? get preview => _preview;

  /// Why a drop here is refused, shown beside the hand.
  String? get refusal => _refusal;

  /// A click now is the drag's own: it opens nothing.
  bool get swallowsClick => dragging || _blockClicks;

  List<RailPlaceKey>? get _keys => w.server?.id == _serverId
      ? RailPlacesStore.of(w).snapshot(RailPlacesList.desktop)?.keys
      : null;

  // ---- a pointer ----------------------------------------------------------

  void pressDown(PointerDownEvent e, String id, RailDragSource from) {
    if (dragging || _disposed) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryButton) {
      return;
    }
    final key = RailPlaceKey.parse(id, RailPlacesList.desktop);
    // Search isn't dragged; nothing is until the list is read.
    if (key == null ||
        RailPlacesStore.of(w).snapshot(RailPlacesList.desktop) == null) {
      return;
    }
    _hold?.cancel();
    _blockClicks = false;
    final touch = e.kind == PointerDeviceKind.touch;
    final press = _Press(e.pointer, key, from, e.position, touch, w.server?.id);
    _press = press;
    if (touch) {
      _hold = Timer(railDragTouchHold, () {
        if (!identical(_press, press)) return;
        press.armed = true;
        // Felt, as the sidebar's held row is: the place can move now (Web
        // shows the place's menu here, which waits for the finger to lift).
        unawaited(HapticFeedback.selectionClick());
      });
    }
  }

  void pressMove(PointerMoveEvent e, BuildContext at) {
    final press = _press;
    if (_disposed || press == null || press.pointer != e.pointer) return;
    if (!dragging) {
      final moved = (e.position - press.start).distance;
      if (!press.armed) {
        // A finger that moves before its hold scrolls or taps.
        if (moved > kTouchSlop) _endPress();
        return;
      }
      if (moved <= (press.touch ? railDragTouchSlop : railDragMouseSlop)) {
        return;
      }
      if (!_begin(press, at, e.position)) {
        _endPress();
        return;
      }
    }
    if (_held != null && _viaPointer) _handTo(e.position);
  }

  void pressUp(PointerUpEvent e) {
    if (_disposed || _press?.pointer != e.pointer) return;
    final menu = _menuAfterHold;
    _endPress();
    if (dragging && _viaPointer) return _drop();
    menu?.call();
  }

  void pressCancel(PointerCancelEvent e) {
    if (_disposed || _press?.pointer != e.pointer) return;
    _endPress();
    if (dragging && _viaPointer) cancel();
  }

  /// A place's menu asked for by a finger's long press: it opens when the
  /// finger lifts without having dragged. Opened now, its route would end
  /// the finger's press (a Navigator cancels the pointers on a push), and
  /// the finger could no longer pick the place up. False: open it now.
  bool deferMenu(VoidCallback open) {
    final press = _press;
    if (press == null || !press.touch || dragging) return false;
    _menuAfterHold = open;
    return true;
  }

  void _endPress() {
    _menuAfterHold = null;
    _hold?.cancel();
    _hold = null;
    _press = null;
  }

  bool _begin(_Press press, BuildContext at, Offset global) {
    final box = at.findRenderObject();
    if (_host == null) return false;
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    _serverId = w.server?.id;
    if (_keys == null) return false;
    if (press.from == RailDragSource.rail) {
      tile = box.size;
      grab = box.globalToLocal(press.start);
    } else {
      // From More the copy is a rail tile, held by its middle.
      tile = _railTile() ?? tile;
      grab = tile.center(Offset.zero);
    }
    hand.value = global;
    _start(press.key, press.from, pointer: true);
    return true;
  }

  Size? _railTile() {
    for (final slot in _slots.values) {
      final box = slot.findRenderObject();
      if (box is RenderBox && box.hasSize) return box.size;
    }
    return null;
  }

  void _start(RailPlaceKey key, RailDragSource from, {required bool pointer}) {
    _held = key;
    _source = from;
    _viaPointer = pointer;
    _preview = null;
    _previewBase = null;
    _refusal = null;
    _over = key.wire;
    _said = key.wire;
    _unblock?.cancel();
    FocusManager.instance.addEarlyKeyEventHandler(_onEarlyKey);
    portal.show();
    _say(
      raftFormat(_host!.context, 'Picked up {name}.', {
        'name': _name(key.wire),
      }),
    );
    notifyListeners();
  }

  void _handTo(Offset global) {
    hand.value = global;
    final key = _held!, host = _host, keys = _keys;
    if (host == null || keys == null) return cancel();
    final kept = !RailPlacesList.desktop.removable(key);
    final onMore = _contains(moreKey, global);
    final onMenu = moreMenu.isOpen && _contains(menuKey, global);
    if (_source == RailDragSource.rail && onMore && !kept) {
      if (!moreMenu.isOpen && _dwell == null) {
        _dwell = Timer(railMoreDwell, _openMore);
      }
    } else {
      _stopDwell();
    }
    var preview = _preview, base = _previewBase;
    String? refusal;
    String? over;
    if (onMore || onMenu) {
      over = onMenu ? 'more-menu' : 'more';
      preview = null;
      if (_source == RailDragSource.rail && kept) refusal = _keptRefusal();
    } else if (!_contains(host.nav, global)) {
      preview = null;
    } else {
      over = _closest(global);
      if (over != null && host.fixed.contains(over)) {
        preview = null;
        refusal = _fixedRefusal();
      } else {
        final slot = railSlotAt(_standing(), key.wire, global.dy);
        final target = slot == null
            ? null
            : RailPlaceKey.parse(slot.target, RailPlacesList.desktop);
        if (slot != null && target != null) {
          var next = placeNextTo(keys, key, target, after: slot.after);
          if (next != null && slot.after && !_fits(next, key)) {
            next = placeNextTo(keys, key, target, after: false);
          }
          if (next != null) {
            preview = _source == RailDragSource.rail && listEquals(next, keys)
                ? null
                : next;
            base = _store?.base(RailPlacesList.desktop);
          }
        }
      }
    }
    _announceOver(over);
    _previewBase = base;
    if (listEquals(preview, _preview) && refusal == _refusal) return;
    _preview = preview;
    _refusal = refusal;
    notifyListeners();
  }

  void _openMore() {
    _dwell = null;
    if (!dragging || _disposed) return;
    _openedByDrag = true;
    moreMenu.open();
    // The copy stays over the menu that just opened.
    portal.show();
  }

  void _stopDwell() {
    _dwell?.cancel();
    _dwell = null;
  }

  void _drop() {
    final key = _held!, host = _host, keys = _keys;
    final from = _source, staged = _preview, base = _previewBase;
    final menuOpen = moreMenu.isOpen, at = hand.value;
    final onMore = _contains(moreKey, at);
    final onMenu = menuOpen && _contains(menuKey, at);
    final onNav = host != null && _contains(host.nav, at);
    final over = onNav ? _closest(at) : null;
    _finish();
    if (host == null || keys == null || !host.context.mounted) return;
    final context = host.context, name = _name(key.wire);
    final actions = RailPlaceActions(context, w);
    void cancelled() =>
        _say(raftFormat(context, 'Moving {name} cancelled.', {'name': name}));
    if (from == RailDragSource.rail && (onMore || onMenu)) {
      if (!RailPlacesList.desktop.removable(key)) return cancelled();
      // On the open menu, or on More once it opened: removed, with Undo.
      if (menuOpen) {
        actions.remove(key, name);
        return _say(
          raftFormat(context, 'Removed {name} from your navigation bar', {
            'name': name,
          }),
        );
      }
      // On More before it opened: to the rail's last spot.
      final onRail = _shown(keys);
      final last = onRail.isEmpty
          ? null
          : RailPlaceKey.parse(onRail.last, RailPlacesList.desktop);
      final next = last == null || last == key
          ? null
          : movePlaceTo(keys, key, last);
      if (next != null) unawaited(actions.save(next));
      return _say(
        next == null
            ? raftFormat(context, '{name} dropped.', {'name': name})
            : raftFormat(
                context,
                '{name} dropped at the position of {target}.',
                {'name': name, 'target': _name(last!.wire)},
              ),
      );
    }
    // Let go on Search, back on More or its menu, or off the rail: back.
    if (!onNav || onMore || onMenu || host.fixed.contains(over)) {
      return cancelled();
    }
    // Where the list let go puts it, not where the rail drew it last: a
    // release can come before the frame that draws the place there.
    final onRail = staged == null ? const <String>[] : _shown(staged);
    if (!onRail.contains(key.wire)) {
      // From the rail, let go in its own slot it stays; from More, never on
      // the rail, it goes back.
      if (from == RailDragSource.menu) return cancelled();
      return _say(raftFormat(context, '{name} dropped.', {'name': name}));
    }
    unawaited(actions.save(staged, at: base));
    _say(_landed(context, key.wire, onRail, added: !keys.contains(key)));
  }

  /// Where a pointer's drop put the place: after the place above it on the
  /// rail, or before the one below it when it is first.
  String _landed(
    BuildContext context,
    String key,
    List<String> onRail, {
    required bool added,
  }) {
    final name = _name(key);
    final at = onRail.indexOf(key);
    final above = at > 0 ? onRail[at - 1] : null;
    final below = at >= 0 && at + 1 < onRail.length ? onRail[at + 1] : null;
    final neighbour = above ?? below;
    if (neighbour == null) {
      return added
          ? raftFormat(context, 'Added {name} to your navigation bar.', {
              'name': name,
            })
          : raftFormat(context, '{name} dropped.', {'name': name});
    }
    final values = {'name': name, 'target': _name(neighbour)};
    if (added) {
      return raftFormat(
        context,
        above != null
            ? 'Added {name} to your navigation bar, after {target}.'
            : 'Added {name} to your navigation bar, before {target}.',
        values,
      );
    }
    return raftFormat(
      context,
      above != null
          ? '{name} dropped after {target}.'
          : '{name} dropped before {target}.',
      values,
    );
  }

  // ---- the keyboard -------------------------------------------------------

  /// A key on the focused place [id] (its slot is [at]).
  KeyEventResult keyEvent(String id, KeyEvent e, BuildContext at) {
    if (_disposed || (e is! KeyDownEvent && e is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final k = e.logicalKey;
    if (!dragging) {
      if (k != LogicalKeyboardKey.space || e is! KeyDownEvent) {
        return KeyEventResult.ignored;
      }
      final key = RailPlaceKey.parse(id, RailPlacesList.desktop);
      final box = at.findRenderObject();
      _serverId = w.server?.id;
      if (key == null || _keys == null || _host == null) {
        return KeyEventResult.ignored;
      }
      if (box is RenderBox && box.hasSize) tile = box.size;
      // The arrows step through the rail as it stands now.
      _steps = _ordered().map((s) => s.id).toList();
      _start(key, RailDragSource.rail, pointer: false);
      return KeyEventResult.handled;
    }
    if (_viaPointer || _held?.wire != id) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.space) {
      if (e is KeyDownEvent) _keyboardDrop();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowDown) {
      _step(k == LogicalKeyboardKey.arrowUp ? -1 : 1);
      return KeyEventResult.handled;
    }
    // Enter opens a place, not while it is held.
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _step(int by) {
    final key = _held!, host = _host, keys = _keys;
    if (host == null || keys == null) return cancel();
    final at = _steps.indexOf(_over ?? key.wire);
    final to = (at + by).clamp(0, _steps.length - 1);
    if (at < 0 || to == at) return;
    final over = _steps[to];
    _over = over;
    if (host.fixed.contains(over)) {
      _preview = null;
      _refusal = _fixedRefusal();
    } else {
      final target = RailPlaceKey.parse(over, RailPlacesList.desktop);
      _preview = target == null || target == key
          ? null
          : movePlaceTo(keys, key, target);
      _previewBase = _store?.base(RailPlacesList.desktop);
      _refusal = null;
    }
    _announceOver(over);
    notifyListeners();
  }

  void _keyboardDrop() {
    final key = _held!, over = _over, host = _host, keys = _keys;
    final staged = _preview, base = _previewBase;
    _finish();
    if (host == null || keys == null || !host.context.mounted) return;
    final context = host.context, name = _name(key.wire);
    if (over == null || host.fixed.contains(over)) {
      return _say(
        raftFormat(context, 'Moving {name} cancelled.', {'name': name}),
      );
    }
    // The list the person saw, at the version it was made on.
    if (staged != null) {
      unawaited(RailPlaceActions(context, w).save(staged, at: base));
    }
    _say(
      raftFormat(context, '{name} dropped at the position of {target}.', {
        'name': name,
        'target': _name(over),
      }),
    );
  }

  /// The focus left the held place: the keyboard's drag is cancelled.
  void focusLeft(String id) {
    if (!_disposed && dragging && !_viaPointer && _held?.wire == id) cancel();
  }

  // ---- either -------------------------------------------------------------

  KeyEventResult _onEarlyKey(KeyEvent e) {
    if (!dragging ||
        e is! KeyDownEvent ||
        e.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    // Esc only puts the place back, even with More's menu open.
    cancel();
    return KeyEventResult.handled;
  }

  /// Puts the held place back where it was.
  void cancel() {
    final key = _held, host = _host;
    if (_disposed || key == null) return;
    _endPress();
    _finish();
    if (host != null && host.context.mounted) {
      _say(
        raftFormat(host.context, 'Moving {name} cancelled.', {
          'name': _name(key.wire),
        }),
      );
    }
  }

  void _finish() {
    _clear();
    _blockClicks = true;
    _unblock?.cancel();
    _unblock = Timer(_clickAfterDrop, () => _blockClicks = false);
    // More opened by the drag closes with it; one the person opened stays.
    _closeOpenedMore();
    if (!_disposed) notifyListeners();
  }

  /// Nothing held any more; the lifted copy goes.
  void _clear() {
    _stopDwell();
    FocusManager.instance.removeEarlyKeyEventHandler(_onEarlyKey);
    _held = null;
    _preview = null;
    _previewBase = null;
    _refusal = null;
    _over = null;
    _said = null;
    _steps = const [];
    // Not shown when its layer is already gone (a rail taken away mid-drag).
    if (portal.isShowing) portal.hide();
  }

  void _closeOpenedMore() {
    if (!_openedByDrag) return;
    _openedByDrag = false;
    moreMenu.close();
  }

  /// The rail that draws the drag is gone (the places turned off, a compact
  /// window, the workspace off screen): the press and the drag end without
  /// a word, and nothing is left held. Called as its layer unmounts, so the
  /// listeners hear it once the frame is done.
  void detach() {
    _endPress();
    if (!dragging) return;
    _clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      _closeOpenedMore();
      notifyListeners();
    });
  }

  void _serverCheck() {
    final id = w.server?.id;
    // A finger's hold on one server opens nothing on another.
    if (_press case final press? when press.serverId != id) _endPress();
    if (dragging && id != _serverId) {
      // Another server on screen: the drag ends without a word.
      _endPress();
      _finish();
    }
  }

  void _storeCheck() {
    if (_store?.on ?? false) return;
    // The places turned off: nothing on the rail is a place any more.
    _endPress();
    if (dragging) _finish();
  }

  // ---- what the hand is over ---------------------------------------------

  void _announceOver(String? over) {
    if (over == _said) return;
    _said = over;
    final context = _host?.context, key = _held;
    if (context == null || !context.mounted || key == null) return;
    final name = _name(key.wire);
    final fixed = _host!.fixed;
    _say(switch (over) {
      null => raftFormat(context, '{name} is no longer over a tab.', {
        'name': name,
      }),
      final String id when fixed.contains(id) => _fixedRefusal(),
      'more' ||
      'more-menu' when !RailPlacesList.desktop.removable(key) => _keptRefusal(),
      'more' || 'more-menu' => raftFormat(context, '{name} is over {target}.', {
        'name': name,
        'target': raftText(context, 'More'),
      }),
      final String id => raftFormat(context, '{name} is over {target}.', {
        'name': name,
        'target': _name(id),
      }),
    });
  }

  String _fixedRefusal() => raftText(_host!.context, 'Search stays first');

  String _keptRefusal() =>
      raftText(_host!.context, 'Chat and Activity stay on the rail');

  String _name(String id) => _host?.nameOf(id) ?? id;

  static Rect? _rectOf(BuildContext? context) {
    final box = context?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  static bool _contains(GlobalKey key, Offset global) =>
      _rectOf(key.currentContext)?.contains(global) ?? false;

  /// The rail's items (Search and the places) top to bottom.
  List<({String id, Rect rect})> _ordered() => [
    for (final MapEntry(:key, :value) in _slots.entries)
      if (_rectOf(value) case final rect?) (id: key, rect: rect),
  ]..sort((a, b) => a.rect.top.compareTo(b.rect.top));

  List<RailStandingPlace> _standing() => [
    for (final s in _ordered())
      if (!(_host?.fixed.contains(s.id) ?? false))
        (key: s.id, top: s.rect.top, bottom: s.rect.bottom),
  ];

  /// The rail item whose middle is nearest [global].
  String? _closest(Offset global) {
    String? best;
    var distance = double.infinity;
    for (final s in _ordered()) {
      final d = (s.rect.center - global).distance;
      if (d < distance) {
        distance = d;
        best = s.id;
      }
    }
    return best;
  }

  /// The places the rail shows, top to bottom, were the list [list]: those
  /// the viewer sees, as many as the rail has room for (the rest are More's).
  List<String> _shown(List<RailPlaceKey> list) {
    final drawn = _host?.drawn;
    return [
      for (final k in list)
        if (drawn == null || drawn(k)) k.wire,
    ].take(placeSlots).toList();
  }

  /// Whether [key] would be on the rail, not in More, were the list [next].
  bool _fits(List<RailPlaceKey> next, RailPlaceKey key) =>
      _shown(next).contains(key.wire);

  void _say(String text) {
    final context = _host?.context;
    if (context == null || !context.mounted) return;
    final view = View.maybeOf(context);
    if (view == null) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        text,
        Directionality.of(context),
        assertiveness: Assertiveness.assertive,
      ),
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _endPress();
    _held = null;
    _preview = null;
    _previewBase = null;
    _refusal = null;
    _openedByDrag = false;
    _dwell?.cancel();
    _unblock?.cancel();
    FocusManager.instance.removeEarlyKeyEventHandler(_onEarlyKey);
    w.removeListener(_serverCheck);
    _store?.removeListener(_storeCheck);
    moreMenu.dispose();
    hand.dispose();
    super.dispose();
  }
}

/// A place's item on the rail, as the drag sees it: its pointer, its keys,
/// its words for a screen reader, and dimmed (40%) while it is the one held.
class RailPlaceSlot extends StatefulWidget {
  const RailPlaceSlot({
    super.key,
    required this.drag,
    required this.id,
    required this.draggable,
    required this.child,
  });

  final RailPlaceDrag drag;
  final String id;

  /// A place (not Search) on a list that has been read.
  final bool draggable;
  final Widget child;

  @override
  State<RailPlaceSlot> createState() => _RailPlaceSlotState();
}

class _RailPlaceSlotState extends State<RailPlaceSlot> {
  /// Linked while this place isn't the held one.
  final _idle = LayerLink();

  @override
  void initState() {
    super.initState();
    widget.drag.register(widget.id, context);
  }

  @override
  void didUpdateWidget(RailPlaceSlot old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.drag != widget.drag) {
      old.drag.unregister(old.id, context);
      widget.drag.register(widget.id, context);
    }
  }

  @override
  void dispose() {
    widget.drag.unregister(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drag = widget.drag, id = widget.id;
    final held = drag.held?.wire == id;
    Widget item = widget.child;
    if (widget.draggable) {
      item = MergeSemantics(
        child: Semantics(
          hint: raftText(
            context,
            'Press Space to pick up the tab, arrow keys to move it, Space to drop, Escape to cancel. Press Enter to open it.',
          ),
          child: item,
        ),
      );
    }
    return Listener(
      onPointerDown: widget.draggable
          ? (e) => drag.pressDown(e, id, RailDragSource.rail)
          : null,
      onPointerMove: (e) => drag.pressMove(e, context),
      onPointerUp: drag.pressUp,
      onPointerCancel: drag.pressCancel,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (!focused) drag.focusLeft(id);
        },
        onKeyEvent: widget.draggable
            ? (_, e) => drag.keyEvent(id, e, context)
            : null,
        child: CompositedTransformTarget(
          link: held ? drag.liftLink : _idle,
          // raft-ui drag-and-drop: the place a drag came from stays at 40%.
          child: Opacity(opacity: held ? .4 : 1, child: item),
        ),
      ),
    );
  }
}

/// A place's row in More, as something a pointer drags out onto the rail
/// (a finger after its hold): dimmed while it is the one held.
class RailMoreRowDrag extends StatelessWidget {
  const RailMoreRowDrag({
    super.key,
    required this.drag,
    required this.id,
    required this.child,
  });

  final RailPlaceDrag drag;
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) => drag.pressDown(e, id, RailDragSource.menu),
    onPointerMove: (e) => drag.pressMove(e, context),
    onPointerUp: drag.pressUp,
    onPointerCancel: drag.pressCancel,
    // A finger's hold is the drag's: the menu doesn't scroll and the row
    // isn't chosen once it is held.
    child: GestureDetector(
      supportedDevices: const {PointerDeviceKind.touch},
      onLongPress: () {},
      // Built afresh with More's entries, which the rail rebuilds on every
      // change of the drag (listenWorkspaceRail): the dim needs no listener
      // of its own, and stays a plain on/off Opacity, not an animation.
      child: Opacity(
        opacity: drag.source == RailDragSource.menu && drag.held?.wire == id
            ? .4
            : 1,
        child: child,
      ),
    ),
  );
}

/// The rail with what the hand holds over everything: the lifted copy of the
/// held place (a rail tile on the popover surface) and why a drop there is
/// refused. A drag lives only while its rail does: taken away, it ends.
class RailPlaceDragLayer extends StatefulWidget {
  const RailPlaceDragLayer({
    super.key,
    required this.drag,
    required this.child,
  });

  final RailPlaceDrag drag;
  final Widget child;

  @override
  State<RailPlaceDragLayer> createState() => _RailPlaceDragLayerState();
}

class _RailPlaceDragLayerState extends State<RailPlaceDragLayer> {
  @override
  void didUpdateWidget(RailPlaceDragLayer old) {
    super.didUpdateWidget(old);
    if (old.drag != widget.drag) old.drag.detach();
  }

  @override
  void dispose() {
    widget.drag.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drag = widget.drag;
    // Back during a drag puts the place back, as Escape does; More stays
    // open (Web RailPlacesNav keeps it open while a drag is on).
    return ListenableBuilder(
      listenable: drag,
      builder: (context, layer) => PopScope<Object?>(
        canPop: !drag.dragging,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) drag.cancel();
        },
        child: layer!,
      ),
      child: _layer(drag),
    );
  }

  Widget _layer(RailPlaceDrag drag) =>
      // ds-allow: a drag's lifted copy floats over every surface, More's open menu included; raft-ui has no drag-lift host yet (the drag recipe is unresolved in tool/ds-audit-families.json), and the server strip's drag uses the same OverlayPortal.
      OverlayPortal(
        controller: drag.portal,
        overlayChildBuilder: (context) => IgnorePointer(
          child: ExcludeSemantics(
            child: ListenableBuilder(
              listenable: drag,
              builder: (context, _) {
                final key = drag.held, host = drag._host;
                if (key == null || host == null) return const SizedBox.shrink();
                final t = RaftTokens.of(context);
                final lift = SizedBox.fromSize(
                  key: const ValueKey('rail-drag-lift'),
                  size: drag.tile,
                  child: DecoratedBox(
                    decoration: dragLiftDecoration(t),
                    child: Center(
                      child: IconTheme.merge(
                        data: IconThemeData(color: t.colors['foreground']),
                        child: host.iconOf(key.wire),
                      ),
                    ),
                  ),
                );
                final refusal = drag.refusal;
                if (!drag.viaPointer) {
                  // Beside the held place, on the window's side of the rail.
                  final right = RaftRailEdgeScope.onRightOf(context);
                  return Stack(
                    children: [
                      CompositedTransformFollower(
                        link: drag.liftLink,
                        showWhenUnlinked: false,
                        child: lift,
                      ),
                      if (refusal != null)
                        CompositedTransformFollower(
                          link: drag.liftLink,
                          showWhenUnlinked: false,
                          targetAnchor: right
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          followerAnchor: right
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          offset: Offset(
                            right ? -RaftSpace.x2 : RaftSpace.x2,
                            0,
                          ),
                          child: DragRefusalHint(
                            key: const ValueKey('rail-drag-refusal'),
                            text: refusal,
                          ),
                        ),
                    ],
                  );
                }
                return ValueListenableBuilder<Offset>(
                  valueListenable: drag.hand,
                  builder: (context, global, _) {
                    final overlay = context.findRenderObject();
                    final at = overlay is RenderBox && overlay.hasSize
                        ? overlay.globalToLocal(global)
                        : global;
                    return Stack(
                      children: [
                        Positioned(
                          left: at.dx - drag.grab.dx,
                          top: at.dy - drag.grab.dy,
                          child: lift,
                        ),
                        if (refusal != null)
                          Positioned.fill(
                            child: CustomSingleChildLayout(
                              delegate: DragRefusalHintLayout(at),
                              child: DragRefusalHint(
                                key: const ValueKey('rail-drag-refusal'),
                                text: refusal,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
        child: widget.child,
      );
}
