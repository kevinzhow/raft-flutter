// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageEmbed`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageEmbedRecipeSize {
  item('item'),
  content('content');

  const RaftMessageEmbedRecipeSize(this.css);
  final String css;
}

class RaftMessageEmbedRecipeStyle extends RaftRecipeSlots {
  RaftMessageEmbedRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle content,
    required RaftSlotStyle footer,
  }) : super([root, header, content, footer], RaftMessageEmbedRecipe.slotNames);
  const RaftMessageEmbedRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get footer => slotAt(3);
}

abstract final class RaftMessageEmbedRecipe {
  static const String recipeName = 'messageEmbed';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['item', 'content'], null, true),
  ];
  static RaftMessageEmbedRecipeStyle resolve({
    RaftMessageEmbedRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageEmbedRecipeStyle._(
    _r.eval([size?.css], states, tokens),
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
    'ggEWBARyb290BmhlYWRlcgdjb250ZW50BmaAEzdlchaPBxoCDlECkwNAtgMbA5EBNgEBAUqc'
    'AQ4tlwFwBRAHAQsUEwIDABAGBQQNDA8OAwsREgELE80AFgMVCQgSzgATCgoBAAMEAAEAAgAB',
  );
}
