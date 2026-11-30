// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `buttonSplitMenu`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftButtonSplitMenuRecipeVariant {
  primary('primary'),
  warning('warning'),
  danger('danger'),
  default_('default');

  const RaftButtonSplitMenuRecipeVariant(this.css);
  final String css;
}

enum RaftButtonSplitMenuRecipeSize {
  md('md'),
  lg('lg');

  const RaftButtonSplitMenuRecipeSize(this.css);
  final String css;
}

class RaftButtonSplitMenuRecipeStyle extends RaftRecipeSlots {
  RaftButtonSplitMenuRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftButtonSplitMenuRecipe.slotNames);
  const RaftButtonSplitMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftButtonSplitMenuRecipe {
  static const String recipeName = 'buttonSplitMenu';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      ['primary', 'warning', 'danger', 'default'],
      'default',
      false,
    ),
    RaftRecipeAxis('size', ['md', 'lg'], 'md', false),
  ];
  static RaftButtonSplitMenuRecipeStyle resolve({
    RaftButtonSplitMenuRecipeVariant? variant,
    RaftButtonSplitMenuRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftButtonSplitMenuRecipeStyle._(
    _r.eval([variant?.css, size?.css], states, tokens),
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
    'USYBBGJhc2UOxAUBHJ8EAaEByQQ7HpkCLxnuAQMECQgLCQoFAgQMAQugCQMNBwAGoBUAA7AV'
    'AAOIFQIDAAGIAQECAw==',
  );
}
