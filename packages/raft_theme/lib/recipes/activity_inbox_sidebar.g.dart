// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `activityInboxSidebar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftActivityInboxSidebarRecipe].
class RaftActivityInboxSidebarRecipeStyle {
  const RaftActivityInboxSidebarRecipeStyle({
    required this.sidebar,
    required this.sidebarBody,
    required this.sidebarContent,
  });

  /// Slot `sidebar`.
  final RaftSlotStyle sidebar;

  /// Slot `sidebarBody`.
  final RaftSlotStyle sidebarBody;

  /// Slot `sidebarContent`.
  final RaftSlotStyle sidebarContent;

  Map<String, RaftSlotStyle> get slots => {
    'sidebar': sidebar,
    'sidebarBody': sidebarBody,
    'sidebarContent': sidebarContent,
  };
}

/// raft-ui recipe `activityInboxSidebar` (`dist/components/activity-inbox/activity-inbox-sidebar.recipe.mjs`, index.mjs:25444).
///
/// Used by: ActivityInboxSidebar.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftActivityInboxSidebarRecipe {
  static const String recipeName = 'activityInboxSidebar';
  static const List<String> slotNames = [
    'sidebar',
    'sidebarBody',
    'sidebarContent',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftActivityInboxSidebarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftActivityInboxSidebarRecipeStyle(
      sidebar: s[0],
      sidebarBody: s[1],
      sidebarContent: s[2],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2579, 2003, 2064, 2778, 968, 966, 922],
    [922],
    [2488, 406, 405, 50, 52, 404, 407, 408, 2082, 51, 54, 403, 55, 53, 409, 65],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
