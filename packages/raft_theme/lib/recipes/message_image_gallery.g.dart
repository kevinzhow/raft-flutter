// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageImageGallery`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageImageGalleryRecipeCount {
  v1('1'),
  v2('2'),
  v3('3');

  const RaftMessageImageGalleryRecipeCount(this.css);
  final String css;
}

enum RaftMessageImageGalleryRecipeFit {
  cover('cover'),
  contain('contain');

  const RaftMessageImageGalleryRecipeFit(this.css);
  final String css;
}

class RaftMessageImageGalleryRecipeStyle extends RaftRecipeSlots {
  RaftMessageImageGalleryRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle row,
    required RaftSlotStyle item,
    required RaftSlotStyle media,
    required RaftSlotStyle overlay,
    required RaftSlotStyle preview,
    required RaftSlotStyle action,
  }) : super([
         root,
         row,
         item,
         media,
         overlay,
         preview,
         action,
       ], RaftMessageImageGalleryRecipe.slotNames);
  const RaftMessageImageGalleryRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get row => slotAt(1);
  RaftSlotStyle get item => slotAt(2);
  RaftSlotStyle get media => slotAt(3);
  RaftSlotStyle get overlay => slotAt(4);
  RaftSlotStyle get preview => slotAt(5);
  RaftSlotStyle get action => slotAt(6);
}

abstract final class RaftMessageImageGalleryRecipe {
  static const String recipeName = 'messageImageGallery';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['1', '2', '3'], null, true),
    RaftRecipeAxis('single', ['true', 'false'], 'false', false),
    RaftRecipeAxis('laidOut', ['true', 'false'], null, true),
    RaftRecipeAxis('fit', ['cover', 'contain'], null, true),
  ];
  static RaftMessageImageGalleryRecipeStyle resolve({
    RaftMessageImageGalleryRecipeCount? count,
    bool? single,
    bool? laidOut,
    RaftMessageImageGalleryRecipeFit? fit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageImageGalleryRecipeStyle._(
    _r.eval(
      [count?.css, single?.toString(), laidOut?.toString(), fit?.css],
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
    '6QIwBwRyb290A3JvdwRpdGVtBW1lZGlhB292ZXJsYXkHcHJldmlldwZhY3Rpb245xQHmAYAA'
    'FwIu1QEIxAEQBhQCAgwCEo8DHBUBEQgRGYAaXVsZqAELBzQDDwUDWw+NAgW1AQoSAQE7EAM5'
    'Dz4xARYVBAA3KDICGRgMHisqNA0PCSI2JyYuAgwxBgcjEyQlCwgHIzUSICkUFRQHOB8kJRcd'
    'LBEwLQ4QCjMhCCkWBg3JADQBBA7JAA0BAwHKAA4CAgUPywAOAQQQywAPAgMBCIgQAC+AEQAJ'
    'qAgBBAqoCQEDAbAKAgIFC7gKAASQtpgLBQMBAxkYGoADABuAAw4cAAABARITFA4CBwgJCguA'
    'BQUMDQ4PEBGABQcAAwAEAAUABg==',
  );
}
