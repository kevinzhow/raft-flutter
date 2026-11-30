// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `segmentedControl`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftSegmentedControlRecipeVariant {
  default_('default'),
  onFrame('on-frame');

  const RaftSegmentedControlRecipeVariant(this.css);
  final String css;
}

enum RaftSegmentedControlRecipeIconsOnlyBelow {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg'),
  xl('xl'),
  v2xl('2xl');

  const RaftSegmentedControlRecipeIconsOnlyBelow(this.css);
  final String css;
}

class RaftSegmentedControlRecipeStyle extends RaftRecipeSlots {
  RaftSegmentedControlRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle item,
    required RaftSlotStyle label,
    required RaftSlotStyle count,
  }) : super([root, item, label, count], RaftSegmentedControlRecipe.slotNames);
  const RaftSegmentedControlRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get item => slotAt(1);
  RaftSlotStyle get label => slotAt(2);
  RaftSlotStyle get count => slotAt(3);
}

abstract final class RaftSegmentedControlRecipe {
  static const String recipeName = 'segmentedControl';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'on-frame'], null, true),
    RaftRecipeAxis(
      'iconsOnlyBelow',
      ['xs', 'sm', 'md', 'lg', 'xl', '2xl'],
      null,
      true,
    ),
    RaftRecipeAxis('inFitToolbar', ['true', 'false'], null, true),
    RaftRecipeAxis('iconsOnlyMeasured', ['true', 'false'], null, true),
  ];
  static RaftSegmentedControlRecipeStyle resolve({
    RaftSegmentedControlRecipeVariant? variant,
    RaftSegmentedControlRecipeIconsOnlyBelow? iconsOnlyBelow,
    bool? inFitToolbar,
    bool? iconsOnlyMeasured,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSegmentedControlRecipeStyle._(
    _r.eval(
      [
        variant?.css,
        iconsOnlyBelow?.css,
        inFitToolbar?.toString(),
        iconsOnlyMeasured?.toString(),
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
    'sBEZBARyb290BGl0ZW0FbGFiZWwFY291bnRvLgG4AACOkAUABogEAALIABaoAA/iAQwCZnkX'
    'Aw+cAQEmCBa9iCYABIAEBAMPAgQUiCAAG4gEABaAAwNdLiEPgAZdCAemAZMBPhEFbysGV4MB'
    'FYcBHhYIJFgQDUErOxBcYl1uX1JZZzNkLWBNTk9QKVxiaV1YY1ErLFpeaDU2NGVmMDEvYVZq'
    'V2sqWy46OTs/PT48NzhTQEJBAW0DVGxVFc0AQAVKS0lMSBbNABUGaUVGREdDG9MAFpAyzgBI'
    'BScoJiklGtIAFZAwzgBMkBqYUQAg2AAb0wBtBB0eHB8bzgBtkBXTAG2QGtQAbcgAG9MAbQQY'
    'GRcaFs4AbZAV0wBtkBrUAG3IABvTAG0EExQSFRHOAG2QFdMAbZAa1ABtyAAb0wBtBCIjISQg'
    'zgBtkBXTAG2QGtQAbcgAG9MAbQQODw0QDM4AbZAV0wBtkBrUAG3IABuQPAAcqCCgHw0yCwoI'
    'CQABBAMHBQYCIdkAHJA+ACLZACGYZgAn3wAikEraAGyS3AAm3gAhkEjaAHDIAyUALOQAJ98A'
    'nZMM2gCdu2XaAJ3IA1XaAJ3NA33aAJ2TPNoAnbuV2gCdyAOF2gCdzQOt2gCdk2zaAJ27xdoA'
    'ncgDtdoAnc0D3doAnZOc2gCdu/XaAJ3IA+XaAJ3NBA3aAJ2TzNoAnbwl2gCdyAQV2gCdzQQ9'
    'Bg8ABAAFBgWABQUHCAcJCgmABQULDAsNDg2ABQUPEA8REhGABQUTFBMVFhWABQUXGBcZGhmA'
    'BQUbHBsdHh2ABfwAPgUfIB8hIiGABQUjJCMlJiWABQUnKCcpKimABQUrLCstLi2ABQUvMC8x'
    'MjGABQUzNDM1NjWABQU3ODc5OjmABQUAAQACAAM=',
  );
}
