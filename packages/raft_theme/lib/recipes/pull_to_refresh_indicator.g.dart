// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `pullToRefreshIndicator`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftPullToRefreshIndicatorRecipePlatform {
  default_('default'),
  android('android');

  const RaftPullToRefreshIndicatorRecipePlatform(this.css);
  final String css;
}

class RaftPullToRefreshIndicatorRecipeStyle extends RaftRecipeSlots {
  RaftPullToRefreshIndicatorRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle surface,
    required RaftSlotStyle spinner,
    required RaftSlotStyle status,
  }) : super([
         root,
         surface,
         spinner,
         status,
       ], RaftPullToRefreshIndicatorRecipe.slotNames);
  const RaftPullToRefreshIndicatorRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get surface => slotAt(1);
  RaftSlotStyle get spinner => slotAt(2);
  RaftSlotStyle get status => slotAt(3);
}

abstract final class RaftPullToRefreshIndicatorRecipe {
  static const String recipeName = 'pullToRefreshIndicator';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('platform', ['default', 'android'], 'default', false),
  ];
  static RaftPullToRefreshIndicatorRecipeStyle resolve({
    RaftPullToRefreshIndicatorRecipePlatform? platform,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPullToRefreshIndicatorRecipeStyle._(
    _r.eval([platform?.css], states, tokens),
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
    'kwFfBARyb290B3N1cmZhY2UHc3Bpbm5lcgZzdGF0dXMlswXgAWwBAVUBhAIGF/QBpAEBATAG'
    'BY0CEmABtAEhHgMKHQEGOiUcBAQELRcGDQkjGBAdFQ8THwcIEQYECQ8QGgchgAoFDQwLARsK'
    'kBwFHB4kChQVgBkJAA4eEhkWARciIIgrDQUEAgMBAAQBAQUAAgAD',
  );
}
