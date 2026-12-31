// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `drawerMotion`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `side` axis of `drawerMotion`; `css` is the value as written in the raft-ui source.
enum RaftDrawerMotionRecipeSide {
  down('down'), up('up'), left('left'), right('right');
  const RaftDrawerMotionRecipeSide(this.css); final String css;
}

/// `axis` axis of `drawerMotion`; `css` is the value as written in the raft-ui source.
enum RaftDrawerMotionRecipeAxis {
  x('x'), y('y');
  const RaftDrawerMotionRecipeAxis(this.css); final String css;
}

/// Resolved slots of [RaftDrawerMotionRecipe].
class RaftDrawerMotionRecipeStyle {
  const RaftDrawerMotionRecipeStyle({
    required this.overlay, required this.popup, required this.content, required this.swipeHandle});
  final RaftSlotStyle overlay, popup, content, swipeHandle;
  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay, 'popup': popup, 'content': content, 'swipeHandle': swipeHandle};
}

/// raft-ui recipe `drawerMotion` (`dist/components/drawer/drawer.recipe.mjs`, index.mjs:3262).
///
/// Used by: DrawerActions, DrawerBody, DrawerClose, DrawerContent, DrawerDescription, DrawerFooter, DrawerHeader, DrawerOverlay, DrawerTitle.
abstract final class RaftDrawerMotionRecipe {
  static const String recipeName = 'drawerMotion';
  static const List<String> slotNames = ['overlay', 'popup', 'content', 'swipeHandle'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['down', 'up', 'left', 'right'], null, true),
    RaftRecipeAxis('axis', ['x', 'y'], null, true),
    RaftRecipeAxis('snapPoints', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDrawerMotionRecipeStyle resolve({
    RaftDrawerMotionRecipeSide? side, RaftDrawerMotionRecipeAxis? axis, bool? snapPoints,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([side?.css, axis?.css, snapPoints?.toString()], states, tokens);
    return RaftDrawerMotionRecipeStyle(overlay: s[0], popup: s[1], content: s[2], swipeHandle: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix0,
    _classPrefix1,
    [2921, 1485, 1498, 2338, 1702, 1703],
    [2921, 1485, 2338, 1702, 1703],
    [..._classPrefix0, 549],
    [..._classPrefix1, 557, 564],
    [..._classPrefix1, 558, 565],
    _classPrefix2,
    [..._classPrefix2, 557, 564],
    [..._classPrefix2, 558, 565],
    _classPrefix3,
    [..._classPrefix3, 557, 564],
    [..._classPrefix3, 558, 565],
    _classPrefix4,
    [..._classPrefix4, 557, 564],
    [..._classPrefix4, 558, 565],
    _classPrefix5,
    [..._classPrefix5, 557, 564],
    [..._classPrefix5, 558, 565],
  ];
  static const List<int> _classPrefix0 = [2445, 2921, 1486, 1498, 1438, 1305, 1304, 1299, 2338];
  static const List<int> _classPrefix1 = [539, 542, 534, 551, 559, 552, 550, 553, 554, 556, 555, 2455, 2908, 2440, 1002, 2915, 1488, 1493, 2985, 1301, 1440, 1438, 1436, 1307, 1304, 1294, 1446, 1375, 2338];
  static const List<int> _classPrefix2 = [..._classPrefix1, 546, 562, 569];
  static const List<int> _classPrefix3 = [..._classPrefix1, 545, 563, 568];
  static const List<int> _classPrefix4 = [..._classPrefix1, 543, 561, 566];
  static const List<int> _classPrefix5 = [..._classPrefix1, 544, 560, 567];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3], [0, 5, 2, 3], [4, 5, 2, 3], [0, 5, 2, 3], [0, 6, 2, 3],
    [4, 6, 2, 3], [0, 6, 2, 3], [0, 7, 2, 3], [4, 7, 2, 3], [0, 7, 2, 3], [0, 8, 2, 3], [4, 8, 2, 3],
    [0, 8, 2, 3], [0, 9, 2, 3], [4, 9, 2, 3], [0, 9, 2, 3], [0, 10, 2, 3], [4, 10, 2, 3], [0, 10, 2, 3],
    [0, 11, 2, 3], [4, 11, 2, 3], [0, 11, 2, 3], [0, 12, 2, 3], [4, 12, 2, 3], [0, 12, 2, 3], [0, 13, 2, 3],
    [4, 13, 2, 3], [0, 13, 2, 3], [0, 14, 2, 3], [4, 14, 2, 3], [0, 14, 2, 3], [0, 15, 2, 3], [4, 15, 2, 3],
    [0, 15, 2, 3], [0, 16, 2, 3], [4, 16, 2, 3], [0, 16, 2, 3], [0, 17, 2, 3], [4, 17, 2, 3], [0, 17, 2, 3],
    [0, 18, 2, 3], [4, 18, 2, 3], [0, 18, 2, 3],
  ];
}
