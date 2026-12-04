// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webSelectionRow`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftWebSelectionRowRecipe].
class RaftWebSelectionRowRecipeStyle {
  const RaftWebSelectionRowRecipeStyle({
    required this.root,
    required this.leading,
    required this.label,
    required this.indicator,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `leading`.
  final RaftSlotStyle leading;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `indicator`.
  final RaftSlotStyle indicator;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'leading': leading,
    'label': label,
    'indicator': indicator,
  };
}

/// raft-ui recipe `webSelectionRow` (`Web src/components/ui/SelectionPopover.tsx sha256:70e0c0cd94cd4c04e8affb90ed7f5e8648870d49d6ce5293b0595876bc296fca`, index.mjs:1).
///
/// Used by: SelectionPopoverOptionRow.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebSelectionRowRecipe {
  static const String recipeName = 'webSelectionRow';
  static const List<String> slotNames = [
    'root',
    'leading',
    'label',
    'indicator',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('checked', ['true', 'false'], 'false', false),
    RaftRecipeAxis('disabled', ['true', 'false'], 'false', false),
    RaftRecipeAxis('italic', ['true', 'false'], 'false', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftWebSelectionRowRecipeStyle resolve({
    bool? checked,
    bool? disabled,
    bool? italic,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [checked?.toString(), disabled?.toString(), italic?.toString()],
      states,
      tokens,
    );
    return RaftWebSelectionRowRecipeStyle(
      root: s[0],
      leading: s[1],
      label: s[2],
      indicator: s[3],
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
    [..._classPrefix0, 1007, 2680],
    [1442, 2600, 2579, 1926, 1931],
    [2801, 2684],
    [2579, 2679, 2606],
    [2754],
    [..._classPrefix1, 1491],
    [..._classPrefix1, 1495],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    1688,
    2797,
    1926,
    1930,
    1508,
    2327,
    2538,
    2478,
    2694,
    2669,
    2322,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2679, 1839, 1457];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [0, 1, 4, 3],
    [5, 1, 2, 3],
    [5, 1, 4, 3],
    [0, 1, 2, 3],
    [0, 1, 4, 3],
    [6, 1, 2, 3],
    [6, 1, 4, 3],
  ];
}
