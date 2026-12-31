// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `announcement`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftAnnouncementRecipe].
class RaftAnnouncementRecipeStyle {
  const RaftAnnouncementRecipeStyle({
    required this.content, required this.body, required this.header, required this.label, required this.dot,
    required this.title, required this.picture, required this.text, required this.footer,
    required this.action, required this.secondary});
  final RaftSlotStyle content, body, header, label, dot, title, picture, text, footer, action, secondary;
  Map<String, RaftSlotStyle> get slots => {
    'content': content, 'body': body, 'header': header, 'label': label, 'dot': dot, 'title': title,
    'picture': picture, 'text': text, 'footer': footer, 'action': action, 'secondary': secondary};
}

/// raft-ui recipe `announcement` (`dist/components/announcement-dialog/announcement-dialog.mjs`, index.mjs:29370).
///
/// Used by: AnnouncementDialogAction, AnnouncementDialogBody, AnnouncementDialogContent, AnnouncementDialogFooter, AnnouncementDialogHeader, AnnouncementDialogLabel, AnnouncementDialogPicture, AnnouncementDialogSecondaryAction, AnnouncementDialogText, AnnouncementDialogTitle.
abstract final class RaftAnnouncementRecipe {
  static const String recipeName = 'announcement';
  static const List<String> slotNames = [
    'content', 'body', 'header', 'label', 'dot', 'title', 'picture', 'text', 'footer', 'action', 'secondary'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftAnnouncementRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftAnnouncementRecipeStyle(
      content: s[0], body: s[1], header: s[2], label: s[3], dot: s[4], title: s[5], picture: s[6], text: s[7],
      footer: s[8], action: s[9], secondary: s[10]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [214, 2179, 1586, 2468, 2479],
    [2292, 2095, 2498, 421, 2631, 2611],
    [1522, 2314, 2049, 2053, 1592],
    [1522, 2314, 2049, 1590, 2987, 2841, 2855],
    [2748, 2764, 2697, 1005, 1022, 946],
    [2351, 2987, 2369, 2861, 1572, 2907],
    [2353, 1802, 2977, 2469, 1003, 1017, 458, 455, 2702, 956],
    [2351, 2314, 2987, 461, 524, 459, 525, 460, 448, 450, 452, 447, 449, 451, 464, 466, 2875, 2855],
    [1522, 2748, 1531, 2049, 2053, 1592, 1017, 2657, 225, 1026, 2631, 2612, 2491],
    [2332, 1819, 2301, 2314, 2174, 2650, 2980, 2843, 1572, 226, 227],
    [2314, 2174, 2980, 227],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
