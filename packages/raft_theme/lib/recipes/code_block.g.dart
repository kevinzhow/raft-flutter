// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `codeBlock`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftCodeBlockRecipeStyle extends RaftRecipeSlots {
  RaftCodeBlockRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle title,
    required RaftSlotStyle actions,
    required RaftSlotStyle corner,
    required RaftSlotStyle body,
    required RaftSlotStyle action,
  }) : super([
         root,
         header,
         title,
         actions,
         corner,
         body,
         action,
       ], RaftCodeBlockRecipe.slotNames);
  const RaftCodeBlockRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get title => slotAt(2);
  RaftSlotStyle get actions => slotAt(3);
  RaftSlotStyle get corner => slotAt(4);
  RaftSlotStyle get body => slotAt(5);
  RaftSlotStyle get action => slotAt(6);
}

abstract final class RaftCodeBlockRecipe {
  static const String recipeName = 'codeBlock';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftCodeBlockRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftCodeBlockRecipeStyle._(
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
    '4gEnBwRyb290BmhlYWRlcgV0aXRsZQdhY3Rpb25zBmNvcm5lcgRib2R5BpgTC0ZV3wIBAgEB'
    'FC58AYgACDcG1wEbAwsudYALf5kCAR8DBA8KAhcGaCCRAQk+EQID0AEFIhAbXA4HHC4VHgYO'
    'EBwBJQgPTAIPATIPQgcNIzkvLQcwNjI7ERMQPwsZJCggEhM1Mx5CQAUtGkQeQgouGSgfCAwN'
    'CQsKCTQORT0YFxUWJRI5IS0iKQAxHgQDAQI3OEE/BRQQJzwoKkMbFz46LCs/Jg8cHQYAAAAB'
    'AAIAAwAEAAUABg==',
  );
}
