// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `tabs`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftTabsRecipeVariant {
  default_('default'),
  underline('underline');

  const RaftTabsRecipeVariant(this.css);
  final String css;
}

enum RaftTabsRecipePlacement {
  top('top'),
  bottom('bottom'),
  left('left'),
  right('right');

  const RaftTabsRecipePlacement(this.css);
  final String css;
}

class RaftTabsRecipeStyle extends RaftRecipeSlots {
  RaftTabsRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle list,
    required RaftSlotStyle background,
    required RaftSlotStyle tab,
    required RaftSlotStyle content,
    required RaftSlotStyle label,
    required RaftSlotStyle panel,
    required RaftSlotStyle indicator,
  }) : super([
         root,
         list,
         background,
         tab,
         content,
         label,
         panel,
         indicator,
       ], RaftTabsRecipe.slotNames);
  const RaftTabsRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get list => slotAt(1);
  RaftSlotStyle get background => slotAt(2);
  RaftSlotStyle get tab => slotAt(3);
  RaftSlotStyle get content => slotAt(4);
  RaftSlotStyle get label => slotAt(5);
  RaftSlotStyle get panel => slotAt(6);
  RaftSlotStyle get indicator => slotAt(7);
}

abstract final class RaftTabsRecipe {
  static const String recipeName = 'tabs';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'underline'], 'default', false),
    RaftRecipeAxis(
      'placement',
      ['top', 'bottom', 'left', 'right'],
      'top',
      false,
    ),
  ];
  static RaftTabsRecipeStyle resolve({
    RaftTabsRecipeVariant? variant,
    RaftTabsRecipePlacement? placement,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTabsRecipeStyle._(
    _r.eval([variant?.css, placement?.css], states, tokens),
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
    '+ARbCARyb290BGxpc3QKYmFja2dyb3VuZAN0YWIHY29udGVudAVsYWJlbAVwYW5lbAlpbmRp'
    'Y2F0b3Jf/QHPAQwCEHFeBAsCCQYJAcIBBwEJBAIHIhMsJAEYBwMDBAGIACcCASEGArIBCxgB'
    'AyMRAQUBAgUErgENAXIJDTEPAgIBAgQlRj5KeQoHiCsniwEGAhweBQ4BEFgQLwhDAQMSFgFb'
    'D1E9K1xETV1UAEMyPklMGAE5MYARFFYVWVUFPl1IFxYvVzBYWikqCgsuAoByIycoN0VBM1IQ'
    'FE8MCToGHBsdJR4fGiYFUV48PjUAAUgDWystEMgAUABHiFGAFAA/yQAUBC1ASksZ3QBkzgBj'
    'BUIDSEYsEckAW5BHyAC+ADSIbAAqsFcAM9EAWAs2QVMPDk4NCDsHJCHIAJMANJCo5wA7ASIS'
    'uDuYzgETEtwAPYA7kDoEQjhQIBO4PZjFATER6AA+JCMCAAcJCQMBCAoNDhASFAACAwMDCwsP'
    'ERMVAAQABQIGBgwMAAI=',
  );
}
