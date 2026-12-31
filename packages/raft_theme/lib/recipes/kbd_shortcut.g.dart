// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `kbdShortcut`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `kbdShortcut` (default `sm`); `css` is the value as written in the raft-ui source.
enum RaftKbdShortcutRecipeSize {
  sm('sm'), md('md');
  const RaftKbdShortcutRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftKbdShortcutRecipe].
class RaftKbdShortcutRecipeStyle {
  const RaftKbdShortcutRecipeStyle({
    required this.root, required this.cap, required this.text, required this.icon, required this.label});
  final RaftSlotStyle root, cap, text, icon, label;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'cap': cap, 'text': text, 'icon': icon, 'label': label};
}

/// raft-ui recipe `kbdShortcut` (`dist/components/kbd/kbd-shortcut.mjs`, index.mjs:31000).
///
/// Used by: KbdShortcut.
abstract final class RaftKbdShortcutRecipe {
  static const String recipeName = 'kbdShortcut';
  static const List<String> slotNames = ['root', 'cap', 'text', 'icon', 'label'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['sm', 'md'], 'sm', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftKbdShortcutRecipeStyle resolve({
    RaftKbdShortcutRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftKbdShortcutRecipeStyle(root: s[0], cap: s[1], text: s[2], icon: s[3], label: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2027, 2748, 2049],
    [1095, 1801],
    [1001, 2071, 732],
    [1001, 2748],
    [2791],
    [1095],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 2, 3, 4],
  ];
}
