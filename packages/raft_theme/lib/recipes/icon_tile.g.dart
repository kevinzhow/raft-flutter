// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `iconTile`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `iconTile` (default `default`).
enum RaftIconTileRecipeVariant {
  default_('default'),
  warning('warning'),
  information('information');

  const RaftIconTileRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `iconTile` (default `md`).
enum RaftIconTileRecipeSize {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftIconTileRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftIconTileRecipe].
class RaftIconTileRecipeStyle {
  const RaftIconTileRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `iconTile` (`dist/components/icon-tile/icon-tile.mjs`, index.mjs:16683).
///
/// Used by: IconTile.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftIconTileRecipe {
  static const String recipeName = 'iconTile';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      ['default', 'warning', 'information'],
      'default',
      false,
    ),
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'md', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftIconTileRecipeStyle resolve({
    RaftIconTileRecipeVariant? variant,
    RaftIconTileRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftIconTileRecipeStyle(root: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1908, 2579, 1926, 1931, 2548, 473, 907, 2684, 2608, 462],
    [1908, 2579, 1926, 1931, 473, 907, 2684, 2609, 2538, 458],
    [1908, 2579, 1926, 1931, 473, 907, 2684, 2610, 2540, 463],
    [1908, 2579, 1926, 1931, 473, 907, 2684, 2611, 2539, 464],
    [1908, 2579, 1926, 1931, 2548, 473, 947, 2679, 2608, 462],
    [1908, 2579, 1926, 1931, 473, 947, 2679, 2609, 2538, 458],
    [1908, 2579, 1926, 1931, 473, 947, 2679, 2610, 2540, 463],
    [1908, 2579, 1926, 1931, 473, 947, 2679, 2611, 2539, 464],
    [1908, 2579, 1926, 1931, 2548, 473, 919, 2679, 2608, 462],
    [1908, 2579, 1926, 1931, 473, 919, 2679, 2609, 2538, 458],
    [1908, 2579, 1926, 1931, 473, 919, 2679, 2610, 2540, 463],
    [1908, 2579, 1926, 1931, 473, 919, 2679, 2611, 2539, 464],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [1],
    [2],
    [3],
    [4],
    [5],
    [6],
    [7],
    [8],
    [9],
    [10],
    [11],
  ];
}
