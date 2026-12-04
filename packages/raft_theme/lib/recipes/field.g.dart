// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `field`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `field` (default `md`).
enum RaftFieldRecipeSize {
  sm('sm'),
  md('md');

  const RaftFieldRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftFieldRecipe].
class RaftFieldRecipeStyle {
  const RaftFieldRecipeStyle({
    required this.root,
    required this.item,
    required this.label,
    required this.description,
    required this.error,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `error`.
  final RaftSlotStyle error;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'item': item,
    'label': label,
    'description': description,
    'error': error,
  };
}

/// raft-ui recipe `field` (`dist/components/field/field.mjs`, index.mjs:9073).
///
/// Used by: Field, FieldDescription, FieldError, FieldItem, FieldLabel.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftFieldRecipe {
  static const String recipeName = 'field';
  static const List<String> slotNames = [
    'root',
    'item',
    'label',
    'description',
    'error',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md'], 'md', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftFieldRecipeStyle resolve({
    RaftFieldRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftFieldRecipeStyle(
      root: s[0],
      item: s[1],
      label: s[2],
      description: s[3],
      error: s[4],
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
    [1654, 1442, 1446, 1507],
    [..._classPrefix0, 2670],
    [949, 2805, 1605, 1498, 2684, 2670, 1499],
    [2805, 1605, 2670, 2681],
    [2805, 1605, 2670, 1499, 2675],
    [..._classPrefix0, 2678],
    [949, 2805, 1605, 1498, 2684, 2678, 1499],
  ];
  static const List<int> _classPrefix0 = [
    1655,
    1442,
    1928,
    1508,
    153,
    94,
    121,
    136,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
    [0, 5, 6, 3, 4],
  ];
}
