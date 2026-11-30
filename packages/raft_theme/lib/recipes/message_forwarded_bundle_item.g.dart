// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageForwardedBundleItem`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageForwardedBundleItemRecipeAction {
  static_('static'),
  interactive('interactive');

  const RaftMessageForwardedBundleItemRecipeAction(this.css);
  final String css;
}

class RaftMessageForwardedBundleItemRecipeStyle extends RaftRecipeSlots {
  RaftMessageForwardedBundleItemRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle meta,
    required RaftSlotStyle author,
    required RaftSlotStyle itemContent,
    required RaftSlotStyle attachments,
    required RaftSlotStyle attachment,
    required RaftSlotStyle attachmentName,
    required RaftSlotStyle attachmentMeta,
  }) : super([
         root,
         meta,
         author,
         itemContent,
         attachments,
         attachment,
         attachmentName,
         attachmentMeta,
       ], RaftMessageForwardedBundleItemRecipe.slotNames);
  const RaftMessageForwardedBundleItemRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get meta => slotAt(1);
  RaftSlotStyle get author => slotAt(2);
  RaftSlotStyle get itemContent => slotAt(3);
  RaftSlotStyle get attachments => slotAt(4);
  RaftSlotStyle get attachment => slotAt(5);
  RaftSlotStyle get attachmentName => slotAt(6);
  RaftSlotStyle get attachmentMeta => slotAt(7);
}

abstract final class RaftMessageForwardedBundleItemRecipe {
  static const String recipeName = 'messageForwardedBundleItem';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('action', ['static', 'interactive'], 'static', false),
  ];
  static RaftMessageForwardedBundleItemRecipeStyle resolve({
    RaftMessageForwardedBundleItemRecipeAction? action,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageForwardedBundleItemRecipeStyle._(
    _r.eval([action?.css], states, tokens),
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
    '4QElCARyb290BG1ldGEGYXV0aG9yC2l0ZW1Db250ZW50C2F0dGFjaG2ACgFzCrgLAA64CgNO'
    'YW1lyAAOAE2AR2cp3QPeAcQBZpMDCBADAgMHCgUBAQEHAckBgAE1EXQHgQEenwE5KQ8rJjkd'
    'AwkBAhBBNQkEHB0hJAoEGAUVFxEMJiAlBA4jCyQDGBYoBAQFGRENFBYVEhAeAhsaIg8kAAIY'
    'JwQfDA0lFcoAFRgDBggHEwEJCgAAAAEAAgADAAQBBQgABgAH',
  );
}
