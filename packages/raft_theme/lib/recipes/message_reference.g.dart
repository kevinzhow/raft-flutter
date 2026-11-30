// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageReference`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageReferenceRecipeVariant {
  primary('primary'),
  secondary('secondary'),
  accent('accent'),
  muted('muted'),
  info('info'),
  link('link'),
  pending('pending'),
  unavailable('unavailable');

  const RaftMessageReferenceRecipeVariant(this.css);
  final String css;
}

class RaftMessageReferenceRecipeStyle extends RaftRecipeSlots {
  RaftMessageReferenceRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle chipLabel,
    required RaftSlotStyle suffix,
    required RaftSlotStyle icon,
    required RaftSlotStyle indicator,
    required RaftSlotStyle readMark,
  }) : super([
         root,
         chipLabel,
         suffix,
         icon,
         indicator,
         readMark,
       ], RaftMessageReferenceRecipe.slotNames);
  const RaftMessageReferenceRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get chipLabel => slotAt(1);
  RaftSlotStyle get suffix => slotAt(2);
  RaftSlotStyle get icon => slotAt(3);
  RaftSlotStyle get indicator => slotAt(4);
  RaftSlotStyle get readMark => slotAt(5);
}

abstract final class RaftMessageReferenceRecipe {
  static const String recipeName = 'messageReference';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      [
        'primary',
        'secondary',
        'accent',
        'muted',
        'info',
        'link',
        'pending',
        'unavailable',
      ],
      'muted',
      false,
    ),
    RaftRecipeAxis('capped', ['true', 'false'], null, true),
  ];
  static RaftMessageReferenceRecipeStyle resolve({
    RaftMessageReferenceRecipeVariant? variant,
    bool? capped,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageReferenceRecipeStyle._(
    _r.eval([variant?.css, capped?.toString()], states, tokens),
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
    'lgVYBgRyb290CWNoaXBMYWJlbAZzdWZmaXgEaWNvbglpbmRpY2F0b3IIcmVhZE1hcmtQhQEG'
    'GAEVAX0BJQxwAQMHCER2AQwIATt/EwIdOQQB1AIBZAoFAQIH6QGAAGgFWQEFLQIGAwcBBRIE'
    'AVMFiAEwU2M2DBUmDgIMDgECUgIDCAoTBSQDEyE4TkE7Hw0LCgAoJiUnLhsxJD0+FSkQNSNA'
    'D0s6GS8wKxQCOU4IP0NNIUo2IkgKLkZDMjNCAwIHBgo8EgRMLkSADgcBCzwSBUwuRYAKAggJ'
    'Id0ATgc3HDEkPhURNIB3ADq4KQctGyBHHh1PLKAc0gAbAjcgLpg0oBfIAFsIDA4WRxsqEyAu'
    '2wAf2gBBABfcAEGQH9oAQQAY3ABBkB8BNx7YAEEDHBdJHtcAP4Ad2gA9AhoXSNgAPYAdEDcD'
    'AAYABwgHCQoJCwwLDQ4NgAIPDxAPERIRAAEAAgADAAQABQ==',
  );
}
