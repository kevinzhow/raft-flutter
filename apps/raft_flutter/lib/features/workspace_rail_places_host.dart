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
    more: (hidden) {
      final view = RailPlacesView.of(w);
      final builtIns = railBuiltIns;
      final keys = view.keys;
      return RailMore(
        hidden: hidden,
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

  void selectRailPlace(String id) {
    final key = RailPlaceKey.parse(id, RailPlacesList.desktop);
    final clientId = key?.appClientId;
    if (clientId != null) return openRailApp(clientId);
    if (id == 'search') return openSearchFromRail();
    select(id, fromRail: true);
  }

  /// An App's place: its homepage, as the Web rail opens it outside Raft
  /// Desktop's tabbed browser.
  void openRailApp(String clientId) {
    final app = RailPlacesStore.of(w)
        .snapshot(RailPlacesList.desktop)
        ?.usableApp(clientId);
    final url = app == null ? null : Uri.tryParse(app.homepageUrl);
    if (url != null) {
      unawaited(launchUrl(url, mode: LaunchMode.externalApplication));
    }
  }

  void openRailPlaceMenu(RaftRailDestination destination, Offset at) {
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
