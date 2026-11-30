// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `conversationPanelEmptyState`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftConversationPanelEmptyStateRecipeStyle extends RaftRecipeSlots {
  RaftConversationPanelEmptyStateRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle brand,
    required RaftSlotStyle brandMark,
  }) : super([
         root,
         brand,
         brandMark,
       ], RaftConversationPanelEmptyStateRecipe.slotNames);
  const RaftConversationPanelEmptyStateRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get brand => slotAt(1);
  RaftSlotStyle get brandMark => slotAt(2);
}

abstract final class RaftConversationPanelEmptyStateRecipe {
  static const String recipeName = 'conversationPanelEmptyState';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftConversationPanelEmptyStateRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftConversationPanelEmptyStateRecipeStyle._(
    _r.eval(const [], states, tokens),
    slotNames,
  );
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'ZgwDBHJvb3QFYnJhbmQJkAVTTWFyax7ZAgkDCIsIAQMtBwrUAakBEQV3bhIxWAeIARsKIx8Y'
    'QwoDBgMRBAoPEAUGDA0aCRQVCB0HERwGGA4LFxMbCxYEDA0AAxkSFwECAAAAAQAC',
  );
}
