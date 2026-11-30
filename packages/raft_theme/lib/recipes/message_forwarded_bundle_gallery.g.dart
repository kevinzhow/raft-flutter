// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageForwardedBundleGallery`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageForwardedBundleGalleryRecipeCount {
  v1('1'),
  v2('2'),
  v3('3');

  const RaftMessageForwardedBundleGalleryRecipeCount(this.css);
  final String css;
}

class RaftMessageForwardedBundleGalleryRecipeStyle extends RaftRecipeSlots {
  RaftMessageForwardedBundleGalleryRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle row,
    required RaftSlotStyle tile,
  }) : super([
         root,
         row,
         tile,
       ], RaftMessageForwardedBundleGalleryRecipe.slotNames);
  const RaftMessageForwardedBundleGalleryRecipeStyle._(
    super.slots,
    super.names,
  );
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get row => slotAt(1);
  RaftSlotStyle get tile => slotAt(2);
}

abstract final class RaftMessageForwardedBundleGalleryRecipe {
  static const String recipeName = 'messageForwardedBundleGallery';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['1', '2', '3'], null, true),
  ];
  static RaftMessageForwardedBundleGalleryRecipeStyle resolve({
    RaftMessageForwardedBundleGalleryRecipeCount? count,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageForwardedBundleGalleryRecipeStyle._(
    _r.eval([count?.css], states, tokens),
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
    'TDYDBHJvb3QDcm93BHRpbGUPxAEnAcABAgLuAgGbBRcBAQHwBOEEBgMADg0CCQgDAwUEBQkI'
    'CgcCgAUAC5AFCwwGAQAAAQEDBAUAAg==',
  );
}
