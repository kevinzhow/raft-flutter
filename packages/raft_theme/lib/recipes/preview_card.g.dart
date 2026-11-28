// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `previewCard`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `previewCard` (default `profile`).
enum RaftPreviewCardRecipeSize {
  profile('profile'),
  item('item');

  const RaftPreviewCardRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftPreviewCardRecipe].
class RaftPreviewCardRecipeStyle {
  const RaftPreviewCardRecipeStyle({
    required this.trigger,
    required this.positioner,
    required this.popup,
    required this.header,
    required this.separator,
    required this.title,
    required this.description,
    required this.arrow,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `popup`.
  final RaftSlotStyle popup;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `separator`.
  final RaftSlotStyle separator;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `arrow`.
  final RaftSlotStyle arrow;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'positioner': positioner,
    'popup': popup,
    'header': header,
    'separator': separator,
    'title': title,
    'description': description,
    'arrow': arrow,
  };
}

/// raft-ui recipe `previewCard` (`dist/components/preview-card/preview-card.mjs`, index.mjs:7991).
///
/// Used by: PreviewCardArrow, PreviewCardContent, PreviewCardDescription, PreviewCardHeader, PreviewCardPopup, PreviewCardSeparator, PreviewCardTitle, PreviewCardTrigger.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPreviewCardRecipe {
  static const String recipeName = 'previewCard';
  static const List<String> slotNames = [
    'trigger',
    'positioner',
    'popup',
    'header',
    'separator',
    'title',
    'description',
    'arrow',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['profile', 'item'], 'profile', false),
  ];

  static RaftPreviewCardRecipeStyle resolve({
    RaftPreviewCardRecipeSize? size,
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
    return RaftPreviewCardRecipeStyle(
      trigger: s[0],
      positioner: s[1],
      popup: s[2],
      header: s[3],
      separator: s[4],
      title: s[5],
      description: s[6],
      arrow: s[7],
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
    [],
    [1895, 2796, 2297, 1170, 1171],
    [
      1943,
      2175,
      2302,
      2297,
      2289,
      2707,
      2279,
      2781,
      2719,
      1394,
      1399,
      1350,
      1349,
      1225,
      1223,
      1218,
      1272,
      2185,
      2512,
      916,
      2648,
      2546,
      2495,
      2499,
      2763,
    ],
    [1425, 1899, 1493, 2456, 2434, 2326, 1910],
    [961, 954],
    [1939, 2731, 1481, 2659, 1474, 2648],
    [1939, 2731, 2456, 2470, 1910, 1481, 2637, 2653],
    [
      2563,
      2501,
      955,
      916,
      1077,
      1079,
      1078,
      1112,
      1114,
      1113,
      1100,
      1103,
      1102,
      1106,
      1107,
      1108,
      1092,
      1094,
      1093,
      1095,
      1096,
      1097,
      1082,
      1083,
      1084,
      1085,
      1087,
      1086,
    ],
    [
      1943,
      2175,
      2302,
      2297,
      2289,
      2707,
      2279,
      2781,
      2719,
      1394,
      1399,
      1350,
      1349,
      1225,
      1223,
      1218,
      1272,
      2185,
      2512,
      916,
      2648,
      2546,
      2495,
      2499,
      2766,
      1992,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
    [0, 1, 8, 3, 4, 5, 6, 7],
  ];
}
