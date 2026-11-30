// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inlineCode`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftInlineCodeRecipeAppearance {
  default_('default'),
  message('message');

  const RaftInlineCodeRecipeAppearance(this.css);
  final String css;
}

class RaftInlineCodeRecipeStyle extends RaftRecipeSlots {
  RaftInlineCodeRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftInlineCodeRecipe.slotNames);
  const RaftInlineCodeRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftInlineCodeRecipe {
  static const String recipeName = 'inlineCode';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('appearance', ['default', 'message'], 'default', false),
  ];
  static RaftInlineCodeRecipeStyle resolve({
    RaftInlineCodeRecipeAppearance? appearance,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftInlineCodeRecipeStyle._(
    _r.eval([appearance?.css], states, tokens),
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
    'PCgBBHJvb3QQpgVRiAEtggQBhgMriQNpDSAoYR6HAQIJDAoLBA0FDg8CEIAHDwYDCgEABwUP'
    'DAIJCA4BAAE=',
  );
}
