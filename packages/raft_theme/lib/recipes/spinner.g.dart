// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `spinner`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftSpinnerRecipeSize {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftSpinnerRecipeSize(this.css);
  final String css;
}

enum RaftSpinnerRecipeVariant {
  default_('default'),
  inverse('inverse');

  const RaftSpinnerRecipeVariant(this.css);
  final String css;
}

class RaftSpinnerRecipeStyle extends RaftRecipeSlots {
  RaftSpinnerRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle ring,
    required RaftSlotStyle pixel,
  }) : super([root, ring, pixel], RaftSpinnerRecipe.slotNames);
  const RaftSpinnerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get ring => slotAt(1);
  RaftSlotStyle get pixel => slotAt(2);
}

abstract final class RaftSpinnerRecipe {
  static const String recipeName = 'spinner';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'sm', false),
    RaftRecipeAxis('variant', ['default', 'inverse'], null, true),
  ];
  static RaftSpinnerRecipeStyle resolve({
    RaftSpinnerRecipeSize? size,
    RaftSpinnerRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSpinnerRecipeStyle._(
    _r.eval([size?.css, variant?.css], states, tokens),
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
    'ngEUAwRyb290BHJpbmcFcGl4ZWwYwgQBkAAsswIujAQcCtwCEQUX0gLLARcrBR85CQoJEQwT'
    'DQ4PFgMABRMKFQsJBQgUEgcQoBUCAwAXqB8BBAGgCQEEAbATAAWoEwAFuBMBBgKgCRMGAhcD'
    'AAADBAQFBgYHCAgJAAEAAg==',
  );
}
