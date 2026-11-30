// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `checkboxIndicator`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftCheckboxIndicatorRecipeShape {
  square('square'),
  circle('circle');

  const RaftCheckboxIndicatorRecipeShape(this.css);
  final String css;
}

class RaftCheckboxIndicatorRecipeStyle extends RaftRecipeSlots {
  RaftCheckboxIndicatorRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftCheckboxIndicatorRecipe.slotNames);
  const RaftCheckboxIndicatorRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftCheckboxIndicatorRecipe {
  static const String recipeName = 'checkboxIndicator';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('shape', ['square', 'circle'], 'square', false),
    RaftRecipeAxis('checked', ['true', 'false'], null, true),
    RaftRecipeAxis('disabled', ['true', 'false'], 'false', false),
    RaftRecipeAxis('previewOnHover', ['true', 'false'], 'false', false),
  ];
  static RaftCheckboxIndicatorRecipeStyle resolve({
    RaftCheckboxIndicatorRecipeShape? shape,
    bool? checked,
    bool? disabled,
    bool? previewOnHover,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftCheckboxIndicatorRecipeStyle._(
    _r.eval(
      [
        shape?.css,
        checked?.toString(),
        disabled?.toString(),
        previewOnHover?.toString(),
      ],
      states,
      tokens,
    ),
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
    '9QE0AQRyb290F8sDDxCVAwIBDR4GAQf8BIACEQXVBAUcFFILEywMDwwSEQ0OEAcWAQACFQkD'
    'Cw7LAA+oHgAKiA8BBhWwHqAPyQAtAgkFFMkADgIIBBOYPJANAA+4W7APoB6QSgAPsFuwD8kA'
    'LbBbmA6IWwcAAQIDBAQFBYgHBwYHCAkKCgsLiAc=',
  );
}
