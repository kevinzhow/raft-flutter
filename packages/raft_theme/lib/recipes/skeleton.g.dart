// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `skeleton`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftSkeletonRecipeVariant {
  line('line'),
  block('block'),
  circle('circle');

  const RaftSkeletonRecipeVariant(this.css);
  final String css;
}

class RaftSkeletonRecipeStyle extends RaftRecipeSlots {
  RaftSkeletonRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftSkeletonRecipe.slotNames);
  const RaftSkeletonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftSkeletonRecipe {
  static const String recipeName = 'skeleton';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['line', 'block', 'circle'], 'block', false),
  ];
  static RaftSkeletonRecipeStyle resolve({
    RaftSkeletonRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSkeletonRecipeStyle._(
    _r.eval([variant?.css], states, tokens),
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
    'NwwBBHJvb3QK/AWDAdkBgAARmQTjA9MBfQMIAAcIBQQDAgYHoAgACagHBAEBAAEC',
  );
}
