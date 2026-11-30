// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `table`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftTableRecipeAlign {
  left('left'),
  right('right');

  const RaftTableRecipeAlign(this.css);
  final String css;
}

class RaftTableRecipeStyle extends RaftRecipeSlots {
  RaftTableRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle body,
    required RaftSlotStyle row,
    required RaftSlotStyle head,
    required RaftSlotStyle cell,
    required RaftSlotStyle colgroup,
    required RaftSlotStyle column,
    required RaftSlotStyle caption,
    required RaftSlotStyle sortableHead,
    required RaftSlotStyle sortButton,
    required RaftSlotStyle headSortButton,
    required RaftSlotStyle sortArrow,
  }) : super([
         root,
         header,
         body,
         row,
         head,
         cell,
         colgroup,
         column,
         caption,
         sortableHead,
         sortButton,
         headSortButton,
         sortArrow,
       ], RaftTableRecipe.slotNames);
  const RaftTableRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get body => slotAt(2);
  RaftSlotStyle get row => slotAt(3);
  RaftSlotStyle get head => slotAt(4);
  RaftSlotStyle get cell => slotAt(5);
  RaftSlotStyle get colgroup => slotAt(6);
  RaftSlotStyle get column => slotAt(7);
  RaftSlotStyle get caption => slotAt(8);
  RaftSlotStyle get sortableHead => slotAt(9);
  RaftSlotStyle get sortButton => slotAt(10);
  RaftSlotStyle get headSortButton => slotAt(11);
  RaftSlotStyle get sortArrow => slotAt(12);
}

abstract final class RaftTableRecipe {
  static const String recipeName = 'table';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('align', ['left', 'right'], null, true),
    RaftRecipeAxis('sorted', ['true', 'false'], null, true),
  ];
  static RaftTableRecipeStyle resolve({
    RaftTableRecipeAlign? align,
    bool? sorted,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTableRecipeStyle._(
    _r.eval([align?.css, sorted?.toString()], states, tokens),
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
    'zQMWDQRyb290BmhlYWRlcgRib2R5A3JvdwSIDw4EY2VsbAhjb2xncm91cAaACBR1bW4HY2Fw'
    'dGlvbgxzb3J0YWJsZUiAKQAKiAwGQnV0dG9uDog5AFOwDgAJiBkBQXKAUiI47wIBAQG2AlIf'
    'AQGKAQcCAQoZE0IGBMcCJwoHCNYBeEIGp4AgAlANQYAlOAE0Fg4QJhwQSAEJAQINBSRHBAQT'
    'BjUMDhYtMAAEAAEDAggdHgcIBhESEAsyNgsNJygvFRw0MQYFN4gLHQMmLjEBIBQpExg1GhcK'
    'CQQPKhkfFCIlIyQhMRUpE5ATAScoyQAVAgIsK9EALQAw0gAtATALuHABMweYcQAzgCnOAD4C'
    'GzEW0QA/ABuIhM8ALAAw0wAsEDAAAAABAAIAAwEEBA0BBQUOgA0IAQAGAAcDCAsIgAIGDxEP'
    'AwkMCYACBBASEAAK',
  );
}
