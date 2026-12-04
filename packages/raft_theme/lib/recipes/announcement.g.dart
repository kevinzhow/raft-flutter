// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `announcement`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftAnnouncementRecipe].
class RaftAnnouncementRecipeStyle {
  const RaftAnnouncementRecipeStyle({
    required this.content,
    required this.body,
    required this.header,
    required this.label,
    required this.dot,
    required this.title,
    required this.picture,
    required this.text,
    required this.footer,
    required this.action,
    required this.secondary,
  });

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `dot`.
  final RaftSlotStyle dot;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `picture`.
  final RaftSlotStyle picture;

  /// Slot `text`.
  final RaftSlotStyle text;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `secondary`.
  final RaftSlotStyle secondary;

  Map<String, RaftSlotStyle> get slots => {
    'content': content,
    'body': body,
    'header': header,
    'label': label,
    'dot': dot,
    'title': title,
    'picture': picture,
    'text': text,
    'footer': footer,
    'action': action,
    'secondary': secondary,
  };
}

/// raft-ui recipe `announcement` (`dist/components/announcement-dialog/announcement-dialog.mjs`, index.mjs:28558).
///
/// Used by: AnnouncementDialogAction, AnnouncementDialogBody, AnnouncementDialogContent, AnnouncementDialogFooter, AnnouncementDialogHeader, AnnouncementDialogLabel, AnnouncementDialogPicture, AnnouncementDialogSecondaryAction, AnnouncementDialogText, AnnouncementDialogTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftAnnouncementRecipe {
  static const String recipeName = 'announcement';
  static const List<String> slotNames = [
    'content',
    'body',
    'header',
    'label',
    'dot',
    'title',
    'picture',
    'text',
    'footer',
    'action',
    'secondary',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftAnnouncementRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftAnnouncementRecipeStyle(
      content: s[0],
      body: s[1],
      header: s[2],
      label: s[3],
      dot: s[4],
      title: s[5],
      picture: s[6],
      text: s[7],
      footer: s[8],
      action: s[9],
      secondary: s[10],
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
    [196, 2051, 1504, 2326, 2335],
    [2166, 1972, 2354, 393, 2471, 2452],
    [1442, 2188, 1926, 1930, 1510],
    [1442, 2188, 1926, 1508, 2806, 2670, 2684],
    [2579, 2595, 2534, 953, 970, 897],
    [2220, 2806, 2237, 2690, 1491, 2736],
    [2222, 1707, 2797, 2327, 951, 965, 430, 427, 2539, 907],
    [
      2220,
      2188,
      2806,
      433,
      496,
      431,
      497,
      432,
      420,
      422,
      424,
      419,
      421,
      423,
      436,
      438,
      2704,
      2684,
    ],
    [1442, 2579, 1450, 1926, 1930, 1510, 965, 2497, 206, 974, 2471, 2453, 2347],
    [2205, 1724, 2175, 2188, 2046, 2490, 2800, 2672, 1491, 207, 208],
    [2188, 2046, 2800, 208],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
