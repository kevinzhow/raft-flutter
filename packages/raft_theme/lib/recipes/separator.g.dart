// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `separator`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSeparatorRecipeStyle extends RaftRecipeSlots {
  RaftSeparatorRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle labeledRoot,
    required RaftSlotStyle labeledLine,
    required RaftSlotStyle labeledContent,
  }) : super([
         root,
         labeledRoot,
         labeledLine,
         labeledContent,
       ], RaftSeparatorRecipe.slotNames);
  const RaftSeparatorRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get labeledRoot => slotAt(1);
  RaftSlotStyle get labeledLine => slotAt(2);
  RaftSlotStyle get labeledContent => slotAt(3);
}

abstract final class RaftSeparatorRecipe {
  static const String recipeName = 'separator';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSeparatorRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSeparatorRecipeStyle._(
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
    'aA4EBHJvb3QLbGFiZWxlZFLIAAsETGluZQ6gC0FDb250ZW50EpYHhgECAwGOAwELFQe4AbgB'
    '/AGvAlBiA30EBg4CAwABBAUICQsHDQQRDgoABQwFDwYQAAAAAQACAAM=',
  );
}
