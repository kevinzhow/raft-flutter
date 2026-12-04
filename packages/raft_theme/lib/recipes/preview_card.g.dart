// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `previewCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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
    required this.bodyScroll,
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

  /// Slot `bodyScroll`.
  final RaftSlotStyle bodyScroll;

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
    'bodyScroll': bodyScroll,
    'arrow': arrow,
  };
}

/// raft-ui recipe `previewCard` (`dist/components/preview-card/preview-card.mjs`, index.mjs:8767).
///
/// Used by: PreviewCardArrow, PreviewCardBody, PreviewCardContent, PreviewCardHeader, PreviewCardPopup, PreviewCardSeparator, PreviewCardSubtitle, PreviewCardTitle, PreviewCardTrigger.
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
    'bodyScroll',
    'arrow',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['profile', 'item'], 'profile', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftPreviewCardRecipeStyle resolve({
    RaftPreviewCardRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftPreviewCardRecipeStyle(
      trigger: s[0],
      positioner: s[1],
      popup: s[2],
      header: s[3],
      separator: s[4],
      title: s[5],
      description: s[6],
      bodyScroll: s[7],
      arrow: s[8],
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
    [],
    [1924, 2818, 2322, 1182, 1183],
    [..._classPrefix0, 2785],
    [1442, 2579, 1928, 1510, 2481, 2459, 2352, 1940],
    [2579, 972, 965],
    [1962, 2754, 1498, 2690, 1491, 2679],
    [1962, 2579, 2754, 2481, 2495, 1940, 1498, 2669, 2684],
    [2166],
    [
      2594,
      2528,
      966,
      927,
      1089,
      1091,
      1090,
      1124,
      1126,
      1125,
      1112,
      1115,
      1114,
      1118,
      1119,
      1120,
      1104,
      1106,
      1105,
      1107,
      1108,
      1109,
      1094,
      1095,
      1096,
      1097,
      1099,
      1098,
    ],
    [..._classPrefix0, 2787, 2016],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    1966,
    2201,
    1446,
    2327,
    2322,
    2314,
    2739,
    2304,
    2803,
    2742,
    1409,
    1414,
    1366,
    1365,
    1239,
    1237,
    1232,
    1287,
    2211,
    2539,
    927,
    2679,
    2576,
    2522,
    2526,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 1, 9, 3, 4, 5, 6, 7, 8],
  ];
}
