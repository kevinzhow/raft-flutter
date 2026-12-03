// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drawerMotion`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `side` axis of `drawerMotion`.
enum RaftDrawerMotionRecipeSide {
  down('down'),
  up('up'),
  left('left'),
  right('right');

  const RaftDrawerMotionRecipeSide(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `axis` axis of `drawerMotion`.
enum RaftDrawerMotionRecipeAxis {
  x('x'),
  y('y');

  const RaftDrawerMotionRecipeAxis(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftDrawerMotionRecipe].
class RaftDrawerMotionRecipeStyle {
  const RaftDrawerMotionRecipeStyle({
    required this.overlay,
    required this.popup,
    required this.content,
    required this.swipeHandle,
  });

  /// Slot `overlay`.
  final RaftSlotStyle overlay;

  /// Slot `popup`.
  final RaftSlotStyle popup;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `swipeHandle`.
  final RaftSlotStyle swipeHandle;

  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay,
    'popup': popup,
    'content': content,
    'swipeHandle': swipeHandle,
  };
}

/// raft-ui recipe `drawerMotion` (`dist/components/drawer/drawer.recipe.mjs`, index.mjs:2996).
///
/// Used by: DrawerActions, DrawerBody, DrawerClose, DrawerContent, DrawerDescription, DrawerFooter, DrawerHeader, DrawerOverlay, DrawerTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDrawerMotionRecipe {
  static const String recipeName = 'drawerMotion';
  static const List<String> slotNames = [
    'overlay',
    'popup',
    'content',
    'swipeHandle',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['down', 'up', 'left', 'right'], null, true),
    RaftRecipeAxis('axis', ['x', 'y'], null, true),
    RaftRecipeAxis('snapPoints', ['true', 'false'], null, true),
  ];

  static RaftDrawerMotionRecipeStyle resolve({
    RaftDrawerMotionRecipeSide? side,
    RaftDrawerMotionRecipeAxis? axis,
    bool? snapPoints,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [side?.css, axis?.css, snapPoints?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftDrawerMotionRecipeStyle(
      overlay: s[0],
      popup: s[1],
      content: s[2],
      swipeHandle: s[3],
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
    _classPrefix0,
    _classPrefix1,
    [2726, 1390, 1401, 2185, 1595, 1596],
    [2726, 1390, 2185, 1595, 1596],
    [..._classPrefix0, 518],
    [..._classPrefix1, 526, 533],
    [..._classPrefix1, 527, 534],
    _classPrefix2,
    [..._classPrefix2, 526, 533],
    [..._classPrefix2, 527, 534],
    _classPrefix3,
    [..._classPrefix3, 526, 533],
    [..._classPrefix3, 527, 534],
    _classPrefix4,
    [..._classPrefix4, 526, 533],
    [..._classPrefix4, 527, 534],
    _classPrefix5,
    [..._classPrefix5, 526, 533],
    [..._classPrefix5, 527, 534],
  ];
  static const List<int> _classPrefix0 = [
    2283,
    2726,
    1391,
    1401,
    1349,
    1224,
    1223,
    1218,
    2185,
  ];
  static const List<int> _classPrefix1 = [
    508,
    511,
    503,
    520,
    528,
    521,
    519,
    522,
    523,
    525,
    524,
    2288,
    2705,
    2279,
    939,
    2720,
    1393,
    1398,
    2782,
    1220,
    1351,
    1349,
    1347,
    1226,
    1223,
    1213,
    1356,
    1287,
    2185,
  ];
  static const List<int> _classPrefix2 = [..._classPrefix1, 515, 531, 538];
  static const List<int> _classPrefix3 = [..._classPrefix1, 514, 532, 537];
  static const List<int> _classPrefix4 = [..._classPrefix1, 512, 530, 535];
  static const List<int> _classPrefix5 = [..._classPrefix1, 513, 529, 536];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 2, 3],
    [0, 5, 2, 3],
    [4, 5, 2, 3],
    [0, 5, 2, 3],
    [0, 6, 2, 3],
    [4, 6, 2, 3],
    [0, 6, 2, 3],
    [0, 7, 2, 3],
    [4, 7, 2, 3],
    [0, 7, 2, 3],
    [0, 8, 2, 3],
    [4, 8, 2, 3],
    [0, 8, 2, 3],
    [0, 9, 2, 3],
    [4, 9, 2, 3],
    [0, 9, 2, 3],
    [0, 10, 2, 3],
    [4, 10, 2, 3],
    [0, 10, 2, 3],
    [0, 11, 2, 3],
    [4, 11, 2, 3],
    [0, 11, 2, 3],
    [0, 12, 2, 3],
    [4, 12, 2, 3],
    [0, 12, 2, 3],
    [0, 13, 2, 3],
    [4, 13, 2, 3],
    [0, 13, 2, 3],
    [0, 14, 2, 3],
    [4, 14, 2, 3],
    [0, 14, 2, 3],
    [0, 15, 2, 3],
    [4, 15, 2, 3],
    [0, 15, 2, 3],
    [0, 16, 2, 3],
    [4, 16, 2, 3],
    [0, 16, 2, 3],
    [0, 17, 2, 3],
    [4, 17, 2, 3],
    [0, 17, 2, 3],
    [0, 18, 2, 3],
    [4, 18, 2, 3],
    [0, 18, 2, 3],
  ];
}
