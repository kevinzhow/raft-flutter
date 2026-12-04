// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `conversationPanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftConversationPanelRecipe].
class RaftConversationPanelRecipeStyle {
  const RaftConversationPanelRecipeStyle({
    required this.root,
    required this.content,
    required this.tabs,
    required this.footer,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `tabs`.
  final RaftSlotStyle tabs;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'content': content,
    'tabs': tabs,
    'footer': footer,
  };
}

/// raft-ui recipe `conversationPanel` (`dist/components/conversation-panel/conversation-panel.recipe.mjs`, index.mjs:5933).
///
/// Used by: ConversationPanelContent, ConversationPanelFooter, ConversationPanelRoot, ConversationPanelTabs, ProfilePanelBody.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftConversationPanelRecipe {
  static const String recipeName = 'conversationPanel';
  static const List<String> slotNames = ['root', 'content', 'tabs', 'footer'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftConversationPanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftConversationPanelRecipeStyle(
      root: s[0],
      content: s[1],
      tabs: s[2],
      footer: s[3],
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
    [1442, 1730, 2166, 2188, 1443, 1446, 922, 1498, 2679, 1861, 1858],
    [1442, 2166, 2188, 1443, 1446, 922],
    [2579, 954, 966, 922, 138, 139, 141, 140, 1992, 2077, 137, 2076],
    [2453, 922, 1861, 1858],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
