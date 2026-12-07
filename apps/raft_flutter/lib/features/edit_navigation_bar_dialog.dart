// Edit navigation bar (Web 1.45 components/layout/EditNavigationBarDialog.tsx):
// the keyboard's and the screen reader's whole path to the person's places.
// Search first, fixed, where the rail has it; the places in order, each with
// Move up, Move down and Remove (Chat and Activity with no Remove); then Add,
// Raft's own places and installed Apps with a page that aren't on the list.
// Nothing changes until Save, which writes the list at the version it was
// opened at; a list changed on another device meanwhile is shown here with a
// note to look again (the 409 carries it).
//
// The phone-and-tablet list ([RailPlacesList.mobile]) uses the same dialog:
// it is read always complete, so its places only move (no Remove, no Add).
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/rail_places.dart';
import '../data/workspace_controller.dart';
import 'rail_places_store.dart';
import 'workspace_rail_places.dart';

/// How the dialog draws one built-in place: its label and its mark.
typedef RailPlaceLook = ({String label, Widget icon});

/// The dialog's draft: the list being edited, whether a save is out and
/// whether the last save met a newer list.
class EditNavigationBarDraft extends ChangeNotifier {
  EditNavigationBarDraft(this.w, this.list, {required this.canSee})
    : serverId = w.server?.id,
      _keys = RailPlacesStore.of(w).snapshot(list)?.keys ?? const [],
      _base = RailPlacesStore.of(w).base(list);

  final WorkspaceController w;
  final RailPlacesList list;
  final String? serverId;

  /// The built-in places this viewer can see; the others stay on the list
  /// unshown.
  final bool Function(RailBuiltIn) canSee;

  List<RailPlaceKey> _keys;

  /// The version the draft was made on: Save writes at it, so a list
  /// changed meanwhile meets a 409 (review #823 B1). Null when this client's
  /// own writes were out at open; Save then follows them.
  int? _base;
  bool _saving = false, _conflict = false, _disposed = false;

  List<RailPlaceKey> get keys => _keys;
  bool get saving => _saving;
  bool get conflict => _conflict;

  RailPlacesSnapshot? get _snapshot => RailPlacesStore.of(w).snapshot(list);

  /// The places of the draft the viewer sees, Apps drawn from what is known.
  List<RailPlace> get shown => [
    for (final place in _snapshot?.placesFor(_keys) ?? const <RailPlace>[])
      if (place is AppRailPlace || canSee((place as BuiltInRailPlace).id))
        place,
  ];

  List<RailBuiltIn> get addableBuiltIns => list == RailPlacesList.desktop
      ? builtInsNotOnList(_keys, canSee, list: list)
      : const [];

  List<RailPlaceApp> get addableApps => list == RailPlacesList.desktop
      ? appsNotOnList(_keys, _snapshot?.placeableApps ?? const [])
      : const [];

  void move(RailPlaceKey key, int direction) {
    final next = movePlace(
      _keys,
      [for (final p in shown) p.key],
      key,
      direction,
    );
    if (next != null) _set(next);
  }

  void remove(RailPlaceKey key) {
    final next = removePlace(_keys, key, list: list);
    if (next != null) _set(next);
  }

  void add(RailPlaceKey key) {
    final next = addPlace(_keys, key);
    if (next != null) _set(next);
  }

  void _set(List<RailPlaceKey> next) {
    _keys = next;
    notifyListeners();
  }

  /// Saves the draft. Saved or skipped closes the dialog; on a 409 it shows
  /// the list the server has now and stays open.
  Future<RailPlacesSaveResult> save() async {
    if (_saving) return RailPlacesSaveResult.skipped;
    if (serverId == null || w.server?.id != serverId) {
      return RailPlacesSaveResult.skipped;
    }
    _saving = true;
    notifyListeners();
    final store = RailPlacesStore.of(w);
    final result = await store.save(list, _keys, at: _base);
    // Closed meanwhile (another server on screen): nothing to show.
    if (_disposed) return result;
    _saving = false;
    if (result == RailPlacesSaveResult.conflict) {
      _keys = _snapshot?.keys ?? _keys;
      _base = store.base(list);
      _conflict = true;
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

Future<void> showEditNavigationBarDialog(
  BuildContext context,
  WorkspaceController w, {
  RailPlacesList list = RailPlacesList.desktop,
  List<RailPlaceLook> fixed = const [],
  required Map<RailBuiltIn, RailPlaceLook> builtIns,
}) => showRaftDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => EditNavigationBarDialog(
    w: w,
    list: list,
    fixed: fixed,
    builtIns: builtIns,
  ),
);

class EditNavigationBarDialog extends StatefulWidget {
  const EditNavigationBarDialog({
    super.key,
    required this.w,
    required this.list,
    required this.fixed,
    required this.builtIns,
  });

  final WorkspaceController w;
  final RailPlacesList list;
  final List<RailPlaceLook> fixed;
  final Map<RailBuiltIn, RailPlaceLook> builtIns;

  @override
  State<EditNavigationBarDialog> createState() =>
      _EditNavigationBarDialogState();
}

class _EditNavigationBarDialogState extends State<EditNavigationBarDialog> {
  late final draft = EditNavigationBarDraft(
    widget.w,
    widget.list,
    canSee: widget.builtIns.containsKey,
  );
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    // Opened for one server: another server on screen closes it.
    widget.w.addListener(_identity);
  }

  @override
  void dispose() {
    widget.w.removeListener(_identity);
    draft.dispose();
    super.dispose();
  }

  void _identity() {
    if (draft.w.server?.id != draft.serverId) _close();
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    // A second Save before the first's frame (a double click, a click and
    // Enter) waits for the first (review #823 R2-B2).
    if (draft.saving) return;
    final result = await draft.save();
    if (!mounted) return;
    if (result == RailPlacesSaveResult.saved ||
        result == RailPlacesSaveResult.skipped) {
      _close();
    } else if (result == RailPlacesSaveResult.failed) {
      // Also after a 409's note: this save failed (review #823 B5).
      reportRailPlacesSave(context, result);
    }
  }

  RailPlaceLook _look(RailPlace place) => switch (place) {
    AppRailPlace(:final app) => (label: app.name, icon: railAppMark(app, 20)),
    BuiltInRailPlace(:final id) =>
      widget.builtIns[id] ??
          (label: id.name, icon: const RaftIcon(RaftGlyph.circle, size: 16)),
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: draft,
    builder: (context, _) {
      final t = RaftTokens.of(context);
      final shown = draft.shown;
      final addBuiltIns = draft.addableBuiltIns, addApps = draft.addableApps;
      Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: RaftSpace.x2),
        child: Semantics(
          header: true,
          child: Text(
            raftText(context, text),
            style: t.scale(RaftTypeScale.subhead, weight: FontWeight.w600),
          ),
        ),
      );
      Widget mark(Widget icon) => SizedBox.square(
        // Web size-5.
        dimension: RaftSpace.x5,
        child: Center(child: icon),
      );
      Widget action(
        String label,
        RaftGlyph glyph,
        VoidCallback? onPressed, {
        Key? key,
      }) => RaftTooltip(
        message: label,
        child: Semantics(
          label: label,
          button: true,
          child: RaftButton.iconAction(
            key: key,
            icon: RaftIcon(glyph, size: 16),
            onPressed: draft.saving ? null : onPressed,
          ),
        ),
      );
      final removable = draft.list == RailPlacesList.desktop;
      // While a save is out nothing closes it (Web handleOpenChange).
      return PopScope(
        canPop: !draft.saving,
        child: RaftDialog.shell(
          surfaceKey: const ValueKey('edit-navigation-bar-dialog'),
          title: raftText(context, 'Edit navigation bar'),
          maxWidth: 448,
          onClose: draft.saving ? null : _close,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (draft.conflict)
                Padding(
                  padding: const EdgeInsets.only(bottom: RaftSpace.x4),
                  child: RaftBanner(
                    key: const ValueKey('edit-navigation-bar-conflict'),
                    size: RaftBannerRecipeSize.sm,
                    description: raftText(
                      context,
                      'Your navigation bar was just changed on another device. This is the latest; check it and save again.',
                    ),
                  ),
                ),
              heading('On your navigation bar'),
              RaftListRowGroup(
                key: const ValueKey('edit-navigation-bar-places'),
                children: [
                  for (final look in widget.fixed)
                    RaftListRow(
                      interactive: false,
                      variant: RaftListRowVariant.plain,
                      children: [
                        mark(look.icon),
                        RaftListRowBody(
                          children: [
                            RaftListRowTitle(look.label),
                            RaftListRowSubtitle(
                              raftText(context, 'Always first'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  for (final (index, place) in shown.indexed)
                    RaftListRow(
                      key: ValueKey('edit-nav-place-${place.key.wire}'),
                      interactive: false,
                      variant: RaftListRowVariant.plain,
                      children: [
                        mark(_look(place).icon),
                        RaftListRowBody(
                          children: [RaftListRowTitle(_look(place).label)],
                        ),
                        action(
                          raftFormat(context, 'Move {name} up', {
                            'name': _look(place).label,
                          }),
                          RaftGlyph.arrowUp,
                          index == 0 ? null : () => draft.move(place.key, -1),
                          key: ValueKey('edit-nav-up-${place.key.wire}'),
                        ),
                        action(
                          raftFormat(context, 'Move {name} down', {
                            'name': _look(place).label,
                          }),
                          RaftGlyph.arrowDown,
                          index == shown.length - 1
                              ? null
                              : () => draft.move(place.key, 1),
                          key: ValueKey('edit-nav-down-${place.key.wire}'),
                        ),
                        if (removable && draft.list.removable(place.key))
                          action(
                            raftFormat(context, 'Remove {name}', {
                              'name': _look(place).label,
                            }),
                            RaftGlyph.x,
                            () => draft.remove(place.key),
                            key: ValueKey('edit-nav-remove-${place.key.wire}'),
                          )
                        else if (removable)
                          // Chat and Activity have no Remove; the space keeps
                          // the arrows in line with the other rows'.
                          const SizedBox.square(
                            dimension: RaftMetrics.buttonMd,
                          ),
                      ],
                    ),
                ],
              ),
              if (addBuiltIns.isNotEmpty || addApps.isNotEmpty) ...[
                const SizedBox(height: RaftSpace.x4),
                heading('Add'),
                RaftListRowGroup(
                  key: const ValueKey('edit-navigation-bar-add'),
                  children: [
                    for (final (key, look) in [
                      for (final id in addBuiltIns)
                        if (widget.builtIns[id] case final look?)
                          (RailPlaceKey.builtIn(id), look),
                      for (final app in addApps)
                        (
                          app.key,
                          (label: app.name, icon: railAppMark(app, 20)),
                        ),
                    ])
                      RaftListRow(
                        key: ValueKey('edit-nav-add-row-${key.wire}'),
                        interactive: false,
                        variant: RaftListRowVariant.plain,
                        children: [
                          mark(look.icon),
                          RaftListRowBody(
                            children: [RaftListRowTitle(look.label)],
                          ),
                          Semantics(
                            label: raftFormat(context, 'Add {name}', {
                              'name': look.label,
                            }),
                            button: true,
                            excludeSemantics: true,
                            child: RaftButton(
                              key: ValueKey('edit-nav-add-${key.wire}'),
                              label: raftText(context, 'Add'),
                              glyph: RaftGlyph.plus,
                              uiVariant: RaftButtonVariant.outline,
                              uiSize: RaftButtonSize.md,
                              onPressed: draft.saving
                                  ? null
                                  : () => draft.add(key),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
          footer: [
            RaftButton(
              key: const ValueKey('edit-navigation-bar-cancel'),
              label: raftText(context, 'Cancel'),
              uiVariant: RaftButtonVariant.ghost,
              uiSize: RaftButtonSize.lg,
              onPressed: draft.saving ? null : _close,
            ),
            RaftButton(
              key: const ValueKey('edit-navigation-bar-save'),
              label: raftText(context, 'Save'),
              uiVariant: RaftButtonVariant.primary,
              uiSize: RaftButtonSize.lg,
              loading: draft.saving,
              onPressed: _save,
            ),
          ],
        ),
      );
    },
  );
}
