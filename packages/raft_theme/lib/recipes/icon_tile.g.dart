// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `iconTile`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftIconTileRecipeVariant {
  default_('default'),
  warning('warning'),
  information('information');

  const RaftIconTileRecipeVariant(this.css);
  final String css;
}

enum RaftIconTileRecipeSize {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftIconTileRecipeSize(this.css);
  final String css;
}

class RaftIconTileRecipeStyle extends RaftRecipeSlots {
  RaftIconTileRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftIconTileRecipe.slotNames);
  const RaftIconTileRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftIconTileRecipe {
  static const String recipeName = 'iconTile';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      ['default', 'warning', 'information'],
      'default',
      false,
    ),
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'md', false),
  ];
  static RaftIconTileRecipeStyle resolve({
    RaftIconTileRecipeVariant? variant,
    RaftIconTileRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftIconTileRecipeStyle._(
    _r.eval([variant?.css, size?.css], states, tokens),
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
    'swEVAQRyb290FssDBAEBCaUDDByQBxEF0IAMEwgcHAEBAUQFDAoIDwkKDgQFFRABkAqACQIR'
    'CwCoCgISDQKoCgITDAOgKwEHFKgrAQcUsCsBBxSwKwEHFLgrAAawKwAGuCsABrgrAAaIKwwD'
    'AAECAwQFBgcICQoL',
  );
}
