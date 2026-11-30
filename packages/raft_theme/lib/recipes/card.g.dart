// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `card`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftCardRecipeVariant {
  default_('default'),
  option('option'),
  inset('inset');

  const RaftCardRecipeVariant(this.css);
  final String css;
}

class RaftCardRecipeStyle extends RaftRecipeSlots {
  RaftCardRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle title,
    required RaftSlotStyle leading,
    required RaftSlotStyle description,
    required RaftSlotStyle trailing,
    required RaftSlotStyle content,
    required RaftSlotStyle footer,
  }) : super([
         root,
         header,
         title,
         leading,
         description,
         trailing,
         content,
         footer,
       ], RaftCardRecipe.slotNames);
  const RaftCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get title => slotAt(2);
  RaftSlotStyle get leading => slotAt(3);
  RaftSlotStyle get description => slotAt(4);
  RaftSlotStyle get trailing => slotAt(5);
  RaftSlotStyle get content => slotAt(6);
  RaftSlotStyle get footer => slotAt(7);
}

abstract final class RaftCardRecipe {
  static const String recipeName = 'card';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'option', 'inset'], 'default', false),
  ];
  static RaftCardRecipeStyle resolve({
    RaftCardRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftCardRecipeStyle._(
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
    'wwIUCARyb290BmhlYWRlcgV0aXRsZQdsgAwUaW5nC2Rlc2NyaXB0aW9uCHRyYWlsgBQJB2Nv'
    'bnRlbnQGZoA2JGVyP4gCVAMBwgNtHAILAQcaAQGTAwkEAiwGAQkPAQQDAWxUCQGAAFCpAQIF'
    '4AEViAEMAQt/Ag4rAQsCAQoCCAJYAQEIAQIDDhAKDyYQJzsuBgkFNQ8bGSYEGiMXGB8hIB0e'
    'KRwHMSYLEzkSOwoNMDEPNiI0AwElBzKAEgU3Pj0HMQyAERQzJAImKQ8PJhURIhM4PAIBAAoJ'
    'LC2YUAUvBwgFNQ6YUJhPARYoiE8DOxM3FIhECD4TOj0DJisqC8gAPcsAfyMsLQUmCgkpDgEA'
    'CAABAQkOAQIKAgADAQQLBAAFAQYMDwEHDQc=',
  );
}
