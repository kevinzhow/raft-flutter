// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `copyableCode`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `copyableCode` (default `md`).
enum RaftCopyableCodeRecipeSize {
  sm('sm'),
  md('md');

  const RaftCopyableCodeRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftCopyableCodeRecipe].
class RaftCopyableCodeRecipeStyle {
  const RaftCopyableCodeRecipeStyle({
    required this.root,
    required this.code,
    required this.codeInner,
    required this.action,
    required this.iconSwap,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `code`.
  final RaftSlotStyle code;

  /// Slot `codeInner`.
  final RaftSlotStyle codeInner;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `iconSwap`.
  final RaftSlotStyle iconSwap;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'code': code,
    'codeInner': codeInner,
    'action': action,
    'iconSwap': iconSwap,
  };
}

/// raft-ui recipe `copyableCode` (`dist/components/copyable-code/copyable-code.mjs`, index.mjs:4641).
///
/// Used by: CopyableCode, CopyableCodeAction, CopyableCodeRoot.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftCopyableCodeRecipe {
  static const String recipeName = 'copyableCode';
  static const List<String> slotNames = [
    'root',
    'code',
    'codeInner',
    'action',
    'iconSwap',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md'], 'md', false),
  ];

  static RaftCopyableCodeRecipeStyle resolve({
    RaftCopyableCodeRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftCopyableCodeRecipeStyle(
      root: s[0],
      code: s[1],
      codeInner: s[2],
      action: s[3],
      iconSwap: s[4],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1630, 1425, 2775, 2163, 1897, 1491],
    [..._classPrefix0, 2476],
    [938, 2775, 2163, 2020, 977],
    [2549, 9, 8, 392],
    [
      2484,
      1880,
      13,
      17,
      16,
      20,
      14,
      15,
      21,
      2180,
      1130,
      1129,
      1131,
      1128,
      1127,
      1126,
      1121,
      1120,
      1125,
      1124,
      1123,
      1122,
      2567,
      18,
      19,
    ],
    [..._classPrefix0, 2146, 2477],
  ];
  static const List<int> _classPrefix0 = [
    2163,
    1426,
    1479,
    2513,
    940,
    954,
    913,
    2665,
    2648,
    2454,
    1916,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
    [0, 5, 2, 3, 4],
  ];
}
