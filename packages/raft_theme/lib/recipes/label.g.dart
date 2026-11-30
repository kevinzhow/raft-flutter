// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `label`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftLabelRecipeSize {
  sm('sm'),
  md('md');

  const RaftLabelRecipeSize(this.css);
  final String css;
}

class RaftLabelRecipeStyle extends RaftRecipeSlots {
  RaftLabelRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle asterisk,
    required RaftSlotStyle sub,
  }) : super([root, asterisk, sub], RaftLabelRecipe.slotNames);
  const RaftLabelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get asterisk => slotAt(1);
  RaftSlotStyle get sub => slotAt(2);
}

abstract final class RaftLabelRecipe {
  static const String recipeName = 'label';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md'], 'md', false),
  ];
  static RaftLabelRecipeStyle resolve({
    RaftLabelRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftLabelRecipeStyle._(
    _r.eval([size?.css], states, tokens),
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
    'WkQDBHJvb3QIYXN0ZXJpc2sDc3ViE+UHuAEGjAIBAQdhMe0BEa0CvgJpCQMDM0YEDQgJEgoG'
    'AAwBAgQQDQUCBw8FCwcDEQ/JABYIDgUBAAMAAQAC',
  );
}
