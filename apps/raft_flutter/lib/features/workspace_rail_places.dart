// The rail's places (Web 1.45 components/layout/RailPlacesNav.tsx,
// railPlaces.ts, railPlaceActions.ts, RailPlaceMenu.tsx, RailMore.tsx): the
// fixed Search, then the person's places on this server in their order, as
// many as the window's height allows, then More, always last, holding the
// places that don't fit, the places not on the list and Edit navigation bar.
// Right click (a touch long press) on a place opens its menu: Move up, Move
// down, Remove from navigation bar (not Chat and Activity), or Add for one in
// More places, then Edit navigation bar; Search has Edit navigation bar alone.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/rail_places.dart';
import '../data/workspace_controller.dart';
import 'administration_immediate.dart' show showUndoToast;
import 'rail_place_drag.dart';
import 'rail_places_store.dart';

/// The person's places as the rail draws them (Web useRailPlaces): the
/// server's list, or until it is read (or from a server with no places yet)
/// Chat and Activity then the account's rail order of the other places.
@immutable
class RailPlacesView {
  const RailPlacesView._(this.ready, this.places, this.placeableApps);

  factory RailPlacesView.of(WorkspaceController w) {
    final snapshot = RailPlacesStore.of(w).snapshot(RailPlacesList.desktop);
    if (snapshot != null) {
      return RailPlacesView._(true, snapshot.places, snapshot.placeableApps);
    }
    final order = RaftUserFields(w.client.user?.json ?? const {});
    return RailPlacesView._(
      false,
      railPlacesFromAccountOrder(order.railTabOrder),
      const [],
    );
  }

  /// Whether this is the server's list: a write needs it.
  final bool ready;

  /// Every place on the list, ones the viewer can't see included.
  final List<RailPlace> places;
  final List<RailPlaceApp> placeableApps;

  List<RailPlaceKey> get keys => [for (final p in places) p.key];

  /// The place [key] stands for: on the list, an installed App this viewer
  /// may put on it, or one of Raft's own.
  RailPlace? placeFor(RailPlaceKey key) {
    for (final place in places) {
      if (place.key == key) return place;
    }
    if (key.appClientId case final id?) {
      for (final app in placeableApps) {
        if (app.clientId == id) return AppRailPlace(app);
      }
      return null;
    }
    final builtIn = key.builtIn;
    return builtIn == null ? null : BuiltInRailPlace(builtIn);
  }

  /// The places in [order] (a drag's preview), or as they are when null.
  RailPlacesView inOrder(List<RailPlaceKey>? order) => order == null
      ? this
      : RailPlacesView._(ready, [
          for (final key in order) ?placeFor(key),
        ], placeableApps);
}

/// An installed App's mark, its logo or its initials.
Widget railAppMark(RailPlaceApp app, double size) => RaftAvatar(
  name: app.name,
  size: size,
  kind: RaftAvatarKind.app,
  imageUrl: app.iconUrl,
);

/// An App's place on the rail (RailAppPlace): its mark and its name.
RaftRailDestination railAppDestination(RailPlaceApp app) => RaftRailDestination(
  id: app.key.wire,
  label: app.name,
  iconWidget: railAppMark(app, 20),
);

/// The rail's destinations with the person's places on: [fixed] (Search,
/// where the rail has it), then each place of [view] the viewer can see
/// ([builtIns] has it, or it is an App).
List<RaftRailDestination> railPlaceDestinations(
  RailPlacesView view, {
  required List<RaftRailDestination> fixed,
  required Map<RailBuiltIn, RaftRailDestination> builtIns,
}) => [
  ...fixed,
  for (final place in view.places)
    switch (place) {
      AppRailPlace(:final app) => railAppDestination(app),
      BuiltInRailPlace(:final id) => builtIns[id],
    },
].nonNulls.toList();

/// What changing the person's places does, the same from the rail item's
/// menu, More and Edit navigation bar: one write of the whole list. A write
/// another client got in first shows the server's list and says so; any
/// other failure puts the list back and says so.
class RailPlaceActions {
  RailPlaceActions(this.context, this.w) : serverId = w.server?.id;

  final BuildContext context;
  final WorkspaceController w;

  /// The server the actions were offered for; on another, they do nothing.
  final String? serverId;

  RailPlacesStore get _store => RailPlacesStore.of(w);

  List<RailPlaceKey>? get _keys => w.server?.id == serverId
      ? _store.snapshot(RailPlacesList.desktop)?.keys
      : null;

  /// [at]: the version the edit was made on (a drag's, from when it made
  /// its list); else the store's own.
  Future<RailPlacesSaveResult> save(List<RailPlaceKey>? keys, {int? at}) async {
    final result = await _store.save(RailPlacesList.desktop, keys, at: at);
    if (context.mounted) reportRailPlacesSave(context, result);
    return result;
  }

  /// Applied at once, with Undo in a toast; Undo puts it back where it was.
  void remove(RailPlaceKey key, String name) {
    final keys = _keys, serverId = this.serverId;
    final next = keys == null ? null : removePlace(keys, key);
    if (next == null || serverId == null) return;
    final at = keys!.indexOf(key);
    unawaited(save(next));
    showUndoToast(
      context,
      w,
      title: raftFormat(context, 'Removed {name} from your navigation bar', {
        'name': name,
      }),
      serverId: serverId,
      undo: () {
        final now = _keys;
        if (now == null || now.contains(key)) return;
        unawaited(save([...now]..insert(at.clamp(0, now.length), key)));
      },
    );
  }

  void add(RailPlaceKey key) {
    final keys = _keys;
    final next = keys == null ? null : addPlace(keys, key);
    if (next != null) unawaited(save(next));
  }

  void move(RailPlaceKey key, List<RailPlaceKey> visible, int direction) {
    final keys = _keys;
    final next = keys == null ? null : movePlace(keys, visible, key, direction);
    if (next != null) unawaited(save(next));
  }
}

void reportRailPlacesSave(BuildContext context, RailPlacesSaveResult result) {
  final host = RaftToastHost.maybeOf(context);
  switch (result) {
    case RailPlacesSaveResult.conflict:
      host?.show(
        raftText(
          context,
          'Your navigation bar was just changed on another device. The latest is shown.',
        ),
        tone: RaftToastRecipeTone.warning,
      );
    case RailPlacesSaveResult.failed:
      host?.show(
        raftText(context, "Couldn't save your navigation bar. Try again."),
        tone: RaftToastRecipeTone.error,
      );
    case RailPlacesSaveResult.saved || RailPlacesSaveResult.skipped:
  }
}

/// A place's menu (RailPlaceMenu), the same on the rail and for a place in
/// More: for a place on the list Move up, Move down and Remove from
/// navigation bar (none for Chat and Activity), for one not on it Add to
/// navigation bar, then Edit navigation bar. [place] null is Search, which
/// has Edit navigation bar alone. An action left null shows disabled.
Future<void> showRailPlaceMenu(
  BuildContext context,
  WorkspaceController w, {
  required Offset at,
  required RailPlaceKey? place,
  required bool onList,
  VoidCallback? onMoveUp,
  VoidCallback? onMoveDown,
  VoidCallback? onRemove,
  VoidCallback? onAdd,
  required VoidCallback onEdit,
}) => showRaftMessageContextMenu<void>(
  context: context,
  anchor: at,
  builder: (menu) {
    // Opened for one server: another on screen closes it, and nothing it
    // offered runs there.
    final serverId = w.server?.id;
    void run(VoidCallback? action) {
      Navigator.of(menu).pop();
      if (w.server?.id == serverId) action?.call();
    }

    VoidCallback? item(VoidCallback? action) =>
        action == null ? null : () => run(action);
    return _ClosesOnServerChange(
      w: w,
      serverId: serverId,
      child: RaftContextMenuContent(
        key: const ValueKey('rail-place-menu'),
        onDismiss: () => Navigator.of(menu).pop(),
        entries: [
          if (place != null && onList) ...[
            RaftContextMenuContentItem(
              itemKey: const ValueKey('rail-place-menu-move-up'),
              label: raftText(context, 'Move up'),
              glyph: RaftGlyph.arrowUp,
              onPressed: item(onMoveUp),
            ),
            RaftContextMenuContentItem(
              itemKey: const ValueKey('rail-place-menu-move-down'),
              label: raftText(context, 'Move down'),
              glyph: RaftGlyph.arrowDown,
              onPressed: item(onMoveDown),
            ),
            if (RailPlacesList.desktop.removable(place))
              RaftContextMenuContentItem(
                itemKey: const ValueKey('rail-place-menu-remove'),
                label: raftText(context, 'Remove from navigation bar'),
                glyph: RaftGlyph.x,
                onPressed: item(onRemove),
              ),
            const RaftContextMenuContentSeparator(),
          ],
          if (place != null && !onList) ...[
            RaftContextMenuContentItem(
              itemKey: const ValueKey('rail-place-menu-add'),
              label: raftText(context, 'Add to navigation bar'),
              glyph: RaftGlyph.plus,
              onPressed: item(onAdd),
            ),
            const RaftContextMenuContentSeparator(),
          ],
          RaftContextMenuContentItem(
            itemKey: const ValueKey('rail-place-menu-edit'),
            label: raftText(context, 'Edit navigation bar'),
            glyph: RaftGlyph.panelTop,
            onPressed: () => run(onEdit),
          ),
        ],
      ),
    );
  },
);

/// Pops its route when a server other than [serverId] is on screen, or a
/// rail place is picked up.
class _ClosesOnServerChange extends StatefulWidget {
  const _ClosesOnServerChange({
    required this.w,
    required this.serverId,
    required this.child,
  });

  final WorkspaceController w;
  final String? serverId;
  final Widget child;

  @override
  State<_ClosesOnServerChange> createState() => _ClosesOnServerChangeState();
}

class _ClosesOnServerChangeState extends State<_ClosesOnServerChange> {
  bool _closed = false;

  late final _drag = RailPlaceDrag.of(widget.w);

  @override
  void initState() {
    super.initState();
    widget.w.addListener(_check);
    _drag.addListener(_check);
  }

  @override
  void dispose() {
    widget.w.removeListener(_check);
    _drag.removeListener(_check);
    super.dispose();
  }

  void _check() {
    // A finger's long press opened it and the same finger picks the place
    // up: it closes as the drag starts (Web useCloseOnRailDrag).
    if (_closed ||
        !mounted ||
        (widget.w.server?.id == widget.serverId && !_drag.dragging)) {
      return;
    }
    _closed = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// More, the rail's last item (RailMore): the places that don't fit the
/// window ([hidden], in order), More places (Raft's own and installed Apps
/// that aren't on the list; choosing one opens it) and Edit navigation bar.
/// It takes the selected look when the place on screen is in it.
class RailMore extends StatelessWidget {
  const RailMore({
    super.key,
    required this.hidden,
    required this.notOnList,
    required this.selected,
    required this.onSelected,
    required this.onEdit,
    required this.drag,
  });

  final List<RaftRailDestination> hidden, notOnList;

  /// The rail's place drag: it opens More (a place held on it), drops on it
  /// and on its menu, and drags its places out onto the rail.
  final RailPlaceDrag drag;
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    RaftMenuEntry entry(RaftRailDestination d) => RaftMenuEntry(
      label: d.label,
      leading:
          d.iconWidget ??
          RaftIcon(d.glyph ?? RaftGlyph.circle, size: RaftMetrics.iconSm),
      onPressed: () => onSelected(d.id),
      wrap: (row) => RailMoreRowDrag(drag: drag, id: d.id, child: row),
    );
    final inside = [...hidden, ...notOnList];
    final label = raftText(context, 'More');
    return RaftDropdownMenu(
      key: const ValueKey('rail-more'),
      label: label,
      kind: RaftMenuKind.dropdownMenu,
      controller: drag.moreMenu,
      surfaceKey: const ValueKey('rail-more-menu'),
      panelKey: drag.menuKey,
      // A drag through More holds it open: Back puts the place back (the
      // drag's), and a drag let go on a row doesn't choose the row.
      heldOpen: () => drag.swallowsClick,
      width: 224,
      side: RaftDropdownSide.right,
      align: RaftDropdownAlign.start,
      sideOffset: 8,
      entries: [
        for (final d in hidden) entry(d),
        if (hidden.isNotEmpty && notOnList.isNotEmpty)
          const RaftMenuEntry.separator(),
        if (notOnList.isNotEmpty) ...[
          RaftMenuEntry.heading(raftText(context, 'More places')),
          for (final d in notOnList) entry(d),
        ],
        if (inside.isNotEmpty) const RaftMenuEntry.separator(),
        RaftMenuEntry(
          label: raftText(context, 'Edit navigation bar'),
          glyph: RaftGlyph.panelTop,
          onPressed: onEdit,
        ),
      ],
      triggerBuilder: (context, focus, action) => KeyedSubtree(
        key: drag.moreKey,
        child: RaftWorkspaceRailAction(
          key: const ValueKey('rail-more-button'),
          label: label,
          glyph: RaftGlyph.ellipsis,
          navigation: true,
          onPressed: action,
          focusNode: focus,
          showTooltip: !drag.dragging,
          selected: inside.any((d) => d.id == selected),
          attention: inside.any((d) => d.attention && d.id != selected),
        ),
      ),
    );
  }
}

/// An App's place opened after the App stopped being usable here (Web
/// RailPlaceUnavailable): over the main area, "Stamp isn't on Raft HQ
/// anymore" with Go to Apps, until the person goes anywhere. The page under
/// it stays.
class RailPlaceUnavailable extends StatelessWidget {
  const RailPlaceUnavailable({
    super.key,
    required this.w,
    required this.onGoToApps,
  });

  final WorkspaceController w;
  final VoidCallback onGoToApps;

  @override
  Widget build(BuildContext context) {
    final store = RailPlacesStore.of(w);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final shown = store.unavailable, server = w.server;
        if (shown == null || server == null || !store.on) {
          return const SizedBox.shrink();
        }
        return ColoredBox(
          key: const ValueKey('rail-place-unavailable'),
          color: RaftTokens.of(context).colors['layer-canvas']!,
          child: Center(
            child: SingleChildScrollView(
              child: RaftEmptyState(
                glyph: RaftGlyph.blocks,
                titleHeading: true,
                title: raftFormat(context, "{app} isn't on {server} anymore", {
                  'app': shown.name,
                  'server': server.name,
                }),
                // Only for someone who may open Apps (review #823 M5; Web
                // offers it to everyone, and it goes nowhere for a guest).
                action: !w.canVisitSection('apps')
                    ? null
                    : RaftButton(
                        key: const ValueKey(
                          'rail-place-unavailable-go-to-apps',
                        ),
                        label: raftText(context, 'Go to Apps'),
                        uiVariant: RaftButtonVariant.primary,
                        uiSize: RaftButtonSize.md,
                        onPressed: () {
                          store.clearUnavailable();
                          onGoToApps();
                        },
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The main area on the desktop rail's window ([wide]): [child], and over
/// it, while an App's place is unavailable, [RailPlaceUnavailable]. What it
/// covers takes no focus, no pointer and reads nothing out (Web `inert`),
/// and stays in the tree. With the places off it is [child] alone; it
/// listens to the store itself, so rail_places_v0 turning on after start
/// counts (review #823 R2-B1).
class RailPlaceUnavailableHost extends StatelessWidget {
  const RailPlaceUnavailableHost({
    super.key,
    required this.w,
    required this.wide,
    required this.onGoToApps,
    required this.child,
  });

  final WorkspaceController w;
  final bool wide;
  final VoidCallback onGoToApps;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!wide) return child;
    final store = RailPlacesStore.of(w);
    return ListenableBuilder(
      listenable: store,
      child: child,
      builder: (context, child) {
        if (!store.on) return child!;
        final covering = store.unavailable != null && w.server != null;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            RaftCoveredPane(
              key: const ValueKey('rail-place-covered'),
              covered: covering || RaftCoveredPane.of(context),
              child: ExcludeFocus(
                excluding: covering,
                child: ExcludeSemantics(
                  excluding: covering,
                  child: IgnorePointer(ignoring: covering, child: child),
                ),
              ),
            ),
            if (covering)
              Positioned.fill(
                child: RailPlaceUnavailable(w: w, onGoToApps: onGoToApps),
              ),
          ],
        );
      },
    );
  }
}
