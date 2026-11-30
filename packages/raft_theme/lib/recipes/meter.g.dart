// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `meter`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMeterRecipeSize {
  sm('sm'),
  md('md');

  const RaftMeterRecipeSize(this.css);
  final String css;
}

class RaftMeterRecipeStyle extends RaftRecipeSlots {
  RaftMeterRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle label,
    required RaftSlotStyle value,
    required RaftSlotStyle track,
    required RaftSlotStyle indicator,
  }) : super([
         root,
         header,
         label,
         value,
         track,
         indicator,
       ], RaftMeterRecipe.slotNames);
  const RaftMeterRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get label => slotAt(2);
  RaftSlotStyle get value => slotAt(3);
  RaftSlotStyle get track => slotAt(4);
  RaftSlotStyle get indicator => slotAt(5);
}

abstract final class RaftMeterRecipe {
  static const String recipeName = 'meter';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('warning', ['true', 'false'], 'false', false),
    RaftRecipeAxis('size', ['sm', 'md'], 'md', false),
  ];
  static RaftMeterRecipeStyle resolve({
    bool? warning,
    RaftMeterRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMeterRecipeStyle._(
    _r.eval([warning?.toString(), size?.css], states, tokens),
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
    'ngFfBgRyb290BmhlYWRlcgVsYWJlbAV2YWx1ZQV0cmFjawlpbmRpY2F0b3InsQQBAQG1AgE/'
    'rgMJGAgwAQgQBAQxTSMcrwEDBwX4AYgBtQEaDBw5CCEBFDcILAcIEhAmGQ0LgBwkCRkKFxgO'
    'DwUZJSEMIgUeIx8hIAcbJhoEExEdCQYUBSQHCBwVFpguDwACCwEABgABAAIAAwAEAAU=',
  );
}
