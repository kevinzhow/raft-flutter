part of 'workspace_view.dart';

/// The desktop rail with the person's places on (rail_places_v0): what it
/// draws, its More, each place's menu and Edit navigation bar.
extension _WorkspaceRailPlaces on _WorkspaceViewState {
  /// The person's places shape the desktop rail; the phone keeps its own
  /// navigation (the phone list is the bottom bar's).
  bool get railPlacesOn => wide && RailPlacesStore.of(w).on;

  Map<RailBuiltIn, RaftRailDestination> get railBuiltIns =>
      workspaceRailBuiltIns(
        w,
        tr: tr,
        desktopFrame: showWorkspaceTopBar && RaftTokens.of(context).desktop,
        chatAttention: hasChatAttention,
        activityAttention: hasActivityAttention,
      );

  /// The fixed Search, where the rail has it (no global top bar).
  bool get railHasSearch => !showWorkspaceTopBar;

  RaftRailOverflow railPlacesOverflow(String selected) => RaftRailOverflow(
    fixedCount: railHasSearch ? 1 : 0,
    trailingCount: guest ? 1 : 0,
    onPlaceSlots: (count) => RailPlaceDrag.of(w).placeSlots = count,
    more: (hidden) {
      final view = RailPlacesView.of(w);
      final builtIns = railBuiltIns;
      final keys = view.keys;
      // A drag doesn't change More: it holds what it held before the rail
      // made room.
      final drag = RailPlaceDrag.of(w);
      if (drag.preview == null) drag.settledHidden = hidden;
      return RailMore(
        drag: drag,
        hidden: drag.preview == null ? hidden : drag.settledHidden,
        notOnList: [
          for (final id in builtInsNotOnList(keys, builtIns.containsKey))
            ?builtIns[id],
          for (final app in appsNotOnList(keys, view.placeableApps))
            railAppDestination(app),
        ],
        selected: selected,
        onSelected: selectRailPlace,
        onEdit: openEditNavigationBar,
      );
    },
  );

  /// The person's places as the rail draws them: during a drag, with the
  /// held place where it stands.
  RailPlacesView get railPlacesDrawn =>
      RailPlacesView.of(w).inOrder(RailPlaceDrag.of(w).preview);

  /// [rail] with the place drag over it, told what it needs this build.
  Widget railPlaceDragHost(Widget rail) {
    final drag = RailPlaceDrag.of(w);
    final builtIns = railBuiltIns;
    final view = RailPlacesView.of(w);
    RaftRailDestination? destination(String id) {
      final key = RailPlaceKey.parse(id, RailPlacesList.desktop);
      final place = key == null ? null : view.placeFor(key);
      return switch (place) {
        AppRailPlace(:final app) => railAppDestination(app),
        BuiltInRailPlace(:final id) => builtIns[id],
        null => id == 'search' ? builtIns[RailBuiltIn.search] : null,
      };
    }

    drag.sync(
      RailDragHost(
        context: context,
        fixed: {if (railHasSearch) 'search'},
        nav: railItemArea,
        drawn: (key) =>
            key.appClientId != null || builtIns[key.builtIn] != null,
        nameOf: (id) =>
            id == 'more' ? tr('More') : destination(id)?.label ?? id,
        iconOf: (id) {
          final d = destination(id);
          if (d == null) return const SizedBox.shrink();
          return d.iconWidget ??
              RaftIcon(d.glyph ?? RaftGlyph.circle, size: 20);
        },
      ),
    );
    return RailPlaceDragLayer(drag: drag, child: rail);
  }

  /// A rail item as the place drag sees it. A Guest's Saved is not a place:
  /// it is neither dragged nor moved past.
  Widget wrapRailPlace(RaftRailDestination d, Widget item) =>
      d.id == guestSavedRailId
      ? item
      : RailPlaceSlot(
          drag: RailPlaceDrag.of(w),
          id: d.id,
          draggable: d.id != 'search' && RailPlacesView.of(w).ready,
          child: item,
        );

  void selectRailPlace(String id) {
    // Letting go of a drag never clicks (Web useClickBlock).
    if (RailPlaceDrag.of(w).swallowsClick) return;
    // Any rail choice takes an App's empty state away, the place already on
    // screen too (review #823 B6; Web: any navigation does).
    RailPlacesStore.of(w).clearUnavailable();
    final key = RailPlaceKey.parse(id, RailPlacesList.desktop);
    final clientId = key?.appClientId;
    if (clientId != null) {
      unawaited(openRailApp(clientId));
      return;
    }
    if (id == 'search') return openSearchFromRail();
    select(id, fromRail: true);
  }

  /// An App's place (Web useOpenRailApp off Raft Desktop): its homepage
  /// outside Raft. The places are read again first unless the last read is
  /// recent; an App no longer usable here shows its empty state in the main
  /// area instead.
  Future<void> openRailApp(String clientId) async {
    final store = RailPlacesStore.of(w);
    final serverId = w.server?.id, generation = w.client.generation;
    final name = [
      for (final place
          in store.snapshot(RailPlacesList.desktop)?.places ??
              const <RailPlace>[])
        if (place case AppRailPlace(:final app) when app.clientId == clientId)
          app.name,
    ].firstOrNull;
    await store.ensureFresh();
    if (!mounted ||
        w.server?.id != serverId ||
        w.client.generation != generation) {
      return;
    }
    final app = store.snapshot(RailPlacesList.desktop)?.usableApp(clientId);
    if (app == null) {
      store.showUnavailable(clientId, name ?? clientId);
      return;
    }
    // Only a web page leaves Raft from here (review #823 B7).
    final url = Uri.tryParse(app.homepageUrl);
    if (url == null ||
        !const {'https', 'http'}.contains(url.scheme) ||
        url.host.isEmpty) {
      return;
    }
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Nothing opened; the place stays as it was.
    }
  }

  void openRailPlaceMenu(RaftRailDestination destination, Offset at) {
    // A Guest's Saved is not a place: it has no place menu.
    if (destination.id == guestSavedRailId) return;
    // A finger's long press: the menu waits for the finger to lift, so the
    // same finger can still move on and drag the place.
    if (RailPlaceDrag.of(w)
        .deferMenu(() => openRailPlaceMenu(destination, at))) {
      return;
    }
    final view = RailPlacesView.of(w);
    final key = RailPlaceKey.parse(destination.id, RailPlacesList.desktop);
    final actions = RailPlaceActions(context, w);
    final builtIns = railBuiltIns;
    final visible = [
      for (final place in view.places)
        if (place is AppRailPlace ||
            builtIns.containsKey((place as BuiltInRailPlace).id))
          place.key,
    ];
    final onList = key != null && view.keys.contains(key);
    final at0 = key == null ? -1 : visible.indexOf(key);
    final ready = view.ready;
    unawaited(
      showRailPlaceMenu(
        context,
        w,
        at: at,
        place: key,
        onList: onList,
        onMoveUp: ready && onList && at0 > 0
            ? () => actions.move(key, visible, -1)
            : null,
        onMoveDown: ready && onList && at0 >= 0 && at0 < visible.length - 1
            ? () => actions.move(key, visible, 1)
            : null,
        onRemove: ready && onList
            ? () => actions.remove(key, destination.label)
            : null,
        onAdd: ready && key != null && !onList ? () => actions.add(key) : null,
        onEdit: openEditNavigationBar,
      ),
    );
  }

  void openEditNavigationBar() {
    if (RailPlacesStore.of(w).snapshot(RailPlacesList.desktop) == null) return;
    RailPlaceLook look(RaftRailDestination d) =>
        (label: d.label, icon: d.iconWidget ?? RaftIcon(d.glyph!, size: 16));
    final builtIns = railBuiltIns;
    unawaited(
      showEditNavigationBarDialog(
        context,
        w,
        fixed: [
          if (railHasSearch)
            if (builtIns[RailBuiltIn.search] case final search?) look(search),
        ],
        builtIns: {
          for (final MapEntry(:key, :value) in builtIns.entries)
            if (key != RailBuiltIn.search) key: look(value),
        },
      ),
    );
  }
}
