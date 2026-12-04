// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `popover`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `popover`.
enum RaftPopoverRecipeSize {
  default_('default'),
  item('item');

  const RaftPopoverRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftPopoverRecipe].
class RaftPopoverRecipeStyle {
  const RaftPopoverRecipeStyle({
    required this.trigger,
    required this.positioner,
    required this.content,
    required this.header,
    required this.bodyScroll,
    required this.body,
    required this.actions,
    required this.separator,
    required this.title,
    required this.description,
    required this.close,
    required this.arrow,
    required this.backdrop,
    required this.viewport,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `bodyScroll`.
  final RaftSlotStyle bodyScroll;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `separator`.
  final RaftSlotStyle separator;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `close`.
  final RaftSlotStyle close;

  /// Slot `arrow`.
  final RaftSlotStyle arrow;

  /// Slot `backdrop`.
  final RaftSlotStyle backdrop;

  /// Slot `viewport`.
  final RaftSlotStyle viewport;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'positioner': positioner,
    'content': content,
    'header': header,
    'bodyScroll': bodyScroll,
    'body': body,
    'actions': actions,
    'separator': separator,
    'title': title,
    'description': description,
    'close': close,
    'arrow': arrow,
    'backdrop': backdrop,
    'viewport': viewport,
  };
}

/// raft-ui recipe `popover` (`dist/components/popover/popover.mjs`, index.mjs:8541).
///
/// Used by: CoachMarkContent, MobileNavServerPopoverContent, PopoverActions, PopoverArrow, PopoverBackdrop, PopoverBody, PopoverClose, PopoverContent, PopoverDescription, PopoverHeader, PopoverPopup, PopoverSeparator, PopoverTitle, PopoverTrigger, PopoverViewport.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPopoverRecipe {
  static const String recipeName = 'popover';
  static const List<String> slotNames = [
    'trigger',
    'positioner',
    'content',
    'header',
    'bodyScroll',
    'body',
    'actions',
    'separator',
    'title',
    'description',
    'close',
    'arrow',
    'backdrop',
    'viewport',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['default', 'item'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftPopoverRecipeStyle resolve({
    RaftPopoverRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftPopoverRecipeStyle(
      trigger: s[0],
      positioner: s[1],
      content: s[2],
      header: s[3],
      bodyScroll: s[4],
      body: s[5],
      actions: s[6],
      separator: s[7],
      title: s[8],
      description: s[9],
      close: s[10],
      arrow: s[11],
      backdrop: s[12],
      viewport: s[13],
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
    [2563],
    [1924, 2818, 2322, 1182, 1183],
    _classPrefix0,
    [1442, 2579, 1926, 1930, 2479, 2168, 1508, 2491, 2430, 2376],
    [2166],
    [1442, 2188, 1446, 1507, 2481, 2459, 2352, 608],
    [1442, 2579, 1450, 1926, 1932, 1508, 2481, 2352, 1940],
    [2579, 972, 965],
    [1962, 1498, 2690, 1491, 2679],
    [1962, 1498, 2678, 2684],
    [
      1908,
      1926,
      1931,
      2322,
      1713,
      2198,
      2538,
      2476,
      1498,
      2678,
      1491,
      2679,
      1841,
      702,
      1481,
      478,
    ],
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
    [1441, 1910, 945],
    [949],
    [..._classPrefix0, 2787, 2016],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    1966,
    2201,
    1446,
    2327,
    1814,
    2322,
    2539,
    927,
    2679,
    2576,
    2522,
    2526,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [0, 1, 14, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
