// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `announcement`.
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

/// raft-ui recipe `announcement` (`dist/components/announcement-dialog/announcement-dialog.mjs`, index.mjs:29365).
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
    [213, 2175, 1582, 2464, 2475],
    [2288, 2091, 2494, 419, 2624, 2604],
    [1518, 2310, 2045, 2049, 1588],
    [1518, 2310, 2045, 1586, 2980, 2834, 2848],
    [2741, 2757, 2690, 1001, 1018, 942],
    [2347, 2980, 2365, 2854, 1568, 2900],
    [2349, 1798, 2970, 2465, 999, 1013, 456, 453, 2695, 952],
    [2347, 2310, 2980, 459, 522, 457, 523, 458, 446, 448, 450, 445, 447, 449, 462, 464, 2868, 2848],
    [1518, 2741, 1527, 2045, 2049, 1588, 1013, 2650, 224, 1022, 2624, 2605, 2487],
    [2328, 1815, 2297, 2310, 2170, 2643, 2973, 2836, 1568, 225, 226],
    [2310, 2170, 2973, 226],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
