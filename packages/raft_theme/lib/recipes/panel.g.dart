// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `edge` axis of `panel`.
enum RaftPanelRecipeEdge {
  inset('inset'),
  attached('attached');

  const RaftPanelRecipeEdge(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftPanelRecipe].
class RaftPanelRecipeStyle {
  const RaftPanelRecipeStyle({
    required this.root,
    required this.header,
    required this.body,
    required this.scrollViewport,
    required this.nativeScrollViewport,
    required this.scrollContent,
    required this.section,
    required this.footer,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `scrollViewport`.
  final RaftSlotStyle scrollViewport;

  /// Slot `nativeScrollViewport`.
  final RaftSlotStyle nativeScrollViewport;

  /// Slot `scrollContent`.
  final RaftSlotStyle scrollContent;

  /// Slot `section`.
  final RaftSlotStyle section;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'body': body,
    'scrollViewport': scrollViewport,
    'nativeScrollViewport': nativeScrollViewport,
    'scrollContent': scrollContent,
    'section': section,
    'footer': footer,
  };
}

/// raft-ui recipe `panel` (`dist/components/panel/panel.recipe.mjs`, index.mjs:3082).
///
/// Used by: MessageList, Panel, PanelBody, PanelFooter, PanelHeaderRoot, PanelScrollContent, PanelScrollViewport, PanelSection.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPanelRecipe {
  static const String recipeName = 'panel';
  static const List<String> slotNames = [
    'root',
    'header',
    'body',
    'scrollViewport',
    'nativeScrollViewport',
    'scrollContent',
    'section',
    'footer',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('edge', ['inset', 'attached'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftPanelRecipeStyle resolve({
    RaftPanelRecipeEdge? edge,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([edge?.css], states, tokens);
    return RaftPanelRecipeStyle(
      root: s[0],
      header: s[1],
      body: s[2],
      scrollViewport: s[3],
      nativeScrollViewport: s[4],
      scrollContent: s[5],
      section: s[6],
      footer: s[7],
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
    [570, 922, 2679, 1862, 1859],
    [615],
    [2511, 2166, 1443, 2327],
    [1730, 2166, 691],
    [1730, 2166, 2331, 2333, 691, 606],
    [2182],
    [972, 2471, 2497, 965],
    [2511, 1442, 2579, 1926, 2458, 922, 1862, 1859, 2469, 2359, 2007],
    [570, 922, 2679, 1862, 1859, 1667],
    [570, 922, 2679, 1862, 1859, 1667, 962, 966, 1997],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
    [8, 1, 2, 3, 4, 5, 6, 7],
    [9, 1, 2, 3, 4, 5, 6, 7],
  ];
}
