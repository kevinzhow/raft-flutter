// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inboxItemSkeleton`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftInboxItemSkeletonRecipeStyle extends RaftRecipeSlots {
  RaftInboxItemSkeletonRecipeStyle({
    required RaftSlotStyle list,
    required RaftSlotStyle row,
    required RaftSlotStyle leading,
    required RaftSlotStyle line,
    required RaftSlotStyle title,
    required RaftSlotStyle bar,
    required RaftSlotStyle contextBar,
    required RaftSlotStyle titleBar,
    required RaftSlotStyle bodyBar,
    required RaftSlotStyle timestampBar,
  }) : super([
         list,
         row,
         leading,
         line,
         title,
         bar,
         contextBar,
         titleBar,
         bodyBar,
         timestampBar,
       ], RaftInboxItemSkeletonRecipe.slotNames);
  const RaftInboxItemSkeletonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get list => slotAt(0);
  RaftSlotStyle get row => slotAt(1);
  RaftSlotStyle get leading => slotAt(2);
  RaftSlotStyle get line => slotAt(3);
  RaftSlotStyle get title => slotAt(4);
  RaftSlotStyle get bar => slotAt(5);
  RaftSlotStyle get contextBar => slotAt(6);
  RaftSlotStyle get titleBar => slotAt(7);
  RaftSlotStyle get bodyBar => slotAt(8);
  RaftSlotStyle get timestampBar => slotAt(9);
}

abstract final class RaftInboxItemSkeletonRecipe {
  static const String recipeName = 'inboxItemSkeleton';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftInboxItemSkeletonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftInboxItemSkeletonRecipeStyle._(
    _r.eval(const [], states, tokens),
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
    'pAERCgRsaXN0A3JvdwdsZWFkaW5ngBAXbmUFdGl0bGUDYmFyCmNvbnRleHRCYXIIkBSACAQH'
    'Ym9keYAHCQx0aW1lc3RhbXCADFkYpQQBAdIB/wQBAzvJAbYBhgGIAWEBAQMBAUvqAZ0BAQEW'
    'CgQECwYHCQECAA0ODBARDwETAgsFARIECQgKAwEVARYBFAEXAAAAAQACAAMABAAFAAYABwAI'
    'AAk=',
  );
}
