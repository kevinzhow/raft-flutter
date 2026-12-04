// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drawerMotion`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `drawerMotion` (`dist/components/drawer/drawer.recipe.mjs`, index.mjs:3169).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftDrawerMotionRecipeStyle resolve({
    RaftDrawerMotionRecipeSide? side,
    RaftDrawerMotionRecipeAxis? axis,
    bool? snapPoints,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [side?.css, axis?.css, snapPoints?.toString()],
      states,
      tokens,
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    _classPrefix0,
    _classPrefix1,
    [2749, 1405, 1417, 2211, 1615, 1616],
    [2749, 1405, 2211, 1615, 1616],
    [..._classPrefix0, 521],
    [..._classPrefix1, 529, 536],
    [..._classPrefix1, 530, 537],
    _classPrefix2,
    [..._classPrefix2, 529, 536],
    [..._classPrefix2, 530, 537],
    _classPrefix3,
    [..._classPrefix3, 529, 536],
    [..._classPrefix3, 530, 537],
    _classPrefix4,
    [..._classPrefix4, 529, 536],
    [..._classPrefix4, 530, 537],
    _classPrefix5,
    [..._classPrefix5, 529, 536],
    [..._classPrefix5, 530, 537],
  ];
  static const List<int> _classPrefix0 = [
    2308,
    2749,
    1406,
    1417,
    1365,
    1238,
    1237,
    1232,
    2211,
  ];
  static const List<int> _classPrefix1 = [
    511,
    514,
    506,
    523,
    531,
    524,
    522,
    525,
    526,
    528,
    527,
    2313,
    2737,
    2304,
    950,
    2743,
    1408,
    1413,
    2804,
    1234,
    1367,
    1365,
    1363,
    1240,
    1237,
    1227,
    1372,
    1302,
    2211,
  ];
  static const List<int> _classPrefix2 = [..._classPrefix1, 518, 534, 541];
  static const List<int> _classPrefix3 = [..._classPrefix1, 517, 535, 540];
  static const List<int> _classPrefix4 = [..._classPrefix1, 515, 533, 538];
  static const List<int> _classPrefix5 = [..._classPrefix1, 516, 532, 539];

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
