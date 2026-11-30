// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `conversationPanel`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftConversationPanelRecipeStyle extends RaftRecipeSlots {
  RaftConversationPanelRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle content,
    required RaftSlotStyle tabs,
    required RaftSlotStyle footer,
  }) : super([
         root,
         content,
         tabs,
         footer,
       ], RaftConversationPanelRecipe.slotNames);
  const RaftConversationPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get tabs => slotAt(2);
  RaftSlotStyle get footer => slotAt(3);
}

abstract final class RaftConversationPanelRecipe {
  static const String recipeName = 'conversationPanel';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftConversationPanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftConversationPanelRecipeStyle._(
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
    'XBQEBHJvb3QHY29udGVudAR0YWJzBmaAEShlchOOAQEB/gUgDL4DAQM03gH8AVABVxKGAnlj'
    'BAkGCg4PBwgDCRIGBpAIFQoRBAUDAgELDQAMAhADAAAAAQACAAM=',
  );
}
