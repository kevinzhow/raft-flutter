// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drag`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftDragRecipeStyle extends RaftRecipeSlots {
  RaftDragRecipeStyle({
    required RaftSlotStyle lift,
    required RaftSlotStyle placeholder,
    required RaftSlotStyle hint,
  }) : super([lift, placeholder, hint], RaftDragRecipe.slotNames);
  const RaftDragRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get lift => slotAt(0);
  RaftSlotStyle get placeholder => slotAt(1);
  RaftSlotStyle get hint => slotAt(2);
}

abstract final class RaftDragRecipe {
  static const String recipeName = 'drag';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('opaque', ['true', 'false'], null, true),
  ];
  static RaftDragRecipeStyle resolve({
    bool? opaque,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftDragRecipeStyle._(
    _r.eval([opaque?.toString()], states, tokens),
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
    'aVQDBGxpZnQLcGxhY2Vob2xkZXIEaGludBrxBg8OBAEaBAoUqAM5twNCgQM3DR8EDAIhKjIR'
    'I2cEBw0VEwQUEBEHDQgTBQYHARANCRgLGQwSDg8KFgMXgBgACJgYCQIAAAABAQMBAAI=',
  );
}
