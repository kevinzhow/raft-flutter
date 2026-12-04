// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webSelectionPanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `width` axis of `webSelectionPanel` (default `content`).
enum RaftWebSelectionPanelRecipeWidth {
  content('content'),
  trigger('trigger');

  const RaftWebSelectionPanelRecipeWidth(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftWebSelectionPanelRecipe].
class RaftWebSelectionPanelRecipeStyle {
  const RaftWebSelectionPanelRecipeStyle({
    required this.root,
    required this.header,
    required this.list,
    required this.content,
    required this.empty,
    required this.title,
    required this.clear,
    required this.search,
    required this.input,
    required this.searchIcon,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `list`.
  final RaftSlotStyle list;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `empty`.
  final RaftSlotStyle empty;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `clear`.
  final RaftSlotStyle clear;

  /// Slot `search`.
  final RaftSlotStyle search;

  /// Slot `input`.
  final RaftSlotStyle input;

  /// Slot `searchIcon`.
  final RaftSlotStyle searchIcon;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'list': list,
    'content': content,
    'empty': empty,
    'title': title,
    'clear': clear,
    'search': search,
    'input': input,
    'searchIcon': searchIcon,
  };
}

/// raft-ui recipe `webSelectionPanel` (`Web src/components/ui/SelectionPopover.tsx sha256:70e0c0cd94cd4c04e8affb90ed7f5e8648870d49d6ce5293b0595876bc296fca`, index.mjs:1).
///
/// Used by: SelectionPopoverSections.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebSelectionPanelRecipe {
  static const String recipeName = 'webSelectionPanel';
  static const List<String> slotNames = [
    'root',
    'header',
    'list',
    'content',
    'empty',
    'title',
    'clear',
    'search',
    'input',
    'searchIcon',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('width', ['content', 'trigger'], 'content', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftWebSelectionPanelRecipeStyle resolve({
    RaftWebSelectionPanelRecipeWidth? width,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([width?.css], states, tokens);
    return RaftWebSelectionPanelRecipeStyle(
      root: s[0],
      header: s[1],
      list: s[2],
      content: s[3],
      empty: s[4],
      title: s[5],
      clear: s[6],
      search: s[7],
      input: s[8],
      searchIcon: s[9],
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
    [1442, 2579, 1926, 1930, 1508, 2481, 2457, 2350],
    [1969, 2166],
    [2336],
    [2478, 2493, 2669, 2681],
    [2670, 1491, 2681],
    [2534, 1378, 2757, 2264, 2322, 1481, 1393, 1403, 1495, 2684, 1854, 2670],
    [1442, 1699, 2107, 2579, 1926, 1508, 954, 965, 2479, 2681, 1936],
    [1730, 2188, 1443, 945, 2669, 2679, 2322, 2385],
    [2579, 2606],
    [..._classPrefix0, 2758],
  ];
  static const List<int> _classPrefix0 = [
    1966,
    2201,
    2327,
    1814,
    2322,
    2539,
    927,
    2679,
    2576,
    2522,
    2526,
    1442,
    2016,
    1446,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
    [10, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  ];
}
