// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `formSection`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftFormSectionRecipe].
class RaftFormSectionRecipeStyle {
  const RaftFormSectionRecipeStyle({
    required this.root,
    required this.head,
    required this.titleRow,
    required this.title,
    required this.description,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `head`.
  final RaftSlotStyle head;

  /// Slot `titleRow`.
  final RaftSlotStyle titleRow;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'head': head,
    'titleRow': titleRow,
    'title': title,
    'description': description,
  };
}

/// raft-ui recipe `formSection` (`dist/components/form-section/form-section.mjs`, index.mjs:3827).
///
/// Used by: FormSection.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftFormSectionRecipe {
  static const String recipeName = 'formSection';
  static const List<String> slotNames = [
    'root',
    'head',
    'titleRow',
    'title',
    'description',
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

  static RaftFormSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFormSectionRecipeStyle(
      root: s[0],
      head: s[1],
      titleRow: s[2],
      title: s[3],
      description: s[4],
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
    [1442, 1446, 1502, 2505, 1436, 648, 647],
    [1442, 2188, 1446, 1505],
    [1442, 2188, 1926, 1508],
    [1962, 2188, 1443, 1498, 2678, 1491, 2684],
    [1962, 1498, 2678, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
