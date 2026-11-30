// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `searchThread`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSearchThreadRecipeStyle extends RaftRecipeSlots {
  RaftSearchThreadRecipeStyle({
    required RaftSlotStyle thread,
    required RaftSlotStyle threadHeader,
    required RaftSlotStyle threadMeta,
    required RaftSlotStyle threadTimestamp,
    required RaftSlotStyle threadTitle,
    required RaftSlotStyle threadMessages,
  }) : super([
         thread,
         threadHeader,
         threadMeta,
         threadTimestamp,
         threadTitle,
         threadMessages,
       ], RaftSearchThreadRecipe.slotNames);
  const RaftSearchThreadRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get thread => slotAt(0);
  RaftSlotStyle get threadHeader => slotAt(1);
  RaftSlotStyle get threadMeta => slotAt(2);
  RaftSlotStyle get threadTimestamp => slotAt(3);
  RaftSlotStyle get threadTitle => slotAt(4);
  RaftSlotStyle get threadMessages => slotAt(5);
}

abstract final class RaftSearchThreadRecipe {
  static const String recipeName = 'searchThread';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSearchThreadRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSearchThreadRecipeStyle._(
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
    'nwEIBgZ0aHJlYWQMmAYASIADAmVyCpgMBE1ldGEPmAoJVGltZXN0YW1wC6gPA3RsZQ6oJk1z'
    'c2FnZXMcpQcHFrYDBAQuAQEBBgKPA3uRASFXFG8NFRAjHVoLAhAGBxAVFgEAGRcEFBMSEQkD'
    'BQwNCwYbBxoCDw4ECBgJGQYDBAoUAgCAAAgBAAIAAwAEAAU=',
  );
}
