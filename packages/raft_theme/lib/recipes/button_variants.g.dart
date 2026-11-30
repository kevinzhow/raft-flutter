// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `buttonVariants`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftButtonRecipeVariant {
  primary('primary'),
  accent('accent'),
  warning('warning'),
  danger('danger'),
  default_('default'),
  outline('outline'),
  information('information'),
  muted('muted'),
  success('success'),
  dangerSecondary('danger-secondary'),
  dangerOutline('danger-outline'),
  ghost('ghost'),
  onFrame('on-frame');

  const RaftButtonRecipeVariant(this.css);
  final String css;
}

enum RaftButtonRecipeSize {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg'),
  xl('xl'),
  iconXs('icon-xs'),
  iconSm('icon-sm'),
  iconMd('icon-md'),
  iconLg('icon-lg');

  const RaftButtonRecipeSize(this.css);
  final String css;
}

class RaftButtonRecipeStyle extends RaftRecipeSlots {
  RaftButtonRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle content,
    required RaftSlotStyle loadingIndicator,
  }) : super([root, content, loadingIndicator], RaftButtonRecipe.slotNames);
  const RaftButtonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get loadingIndicator => slotAt(2);
}

abstract final class RaftButtonRecipe {
  static const String recipeName = 'buttonVariants';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      [
        'primary',
        'accent',
        'warning',
        'danger',
        'default',
        'outline',
        'information',
        'muted',
        'success',
        'danger-secondary',
        'danger-outline',
        'ghost',
        'on-frame',
      ],
      'default',
      false,
    ),
    RaftRecipeAxis(
      'size',
      [
        'xs',
        'sm',
        'md',
        'lg',
        'xl',
        'icon-xs',
        'icon-sm',
        'icon-md',
        'icon-lg',
      ],
      'md',
      false,
    ),
  ];
  static RaftButtonRecipeStyle resolve({
    RaftButtonRecipeVariant? variant,
    RaftButtonRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftButtonRecipeStyle._(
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
    'wBI8AwRyb290B2NvbnRlbnQQbG9hZGluZ0luZGljYXRvcoEB/AIBTwICAgYCRAIBkgEFAQIB'
    'BAIBCwIBAg8gAaAAAQICgAQOZAcTFgEHDgMFTAEB6wFHiBcABYApDgEBIyIFCgcKCKABGw0B'
    'NoAPBDQBCQErkDcRBAIPBW8pBQIOKCKBAQMCClY4gF1rBhUNBAQJFA4CAxQOMQYDBAYRATU2'
    'EiU/bFdzWVp/cStCQXJ+PWJjZD9ALzEGBzkfPCQgGRg4ITYzNDs6HRobIyItJnxtblAPRl9D'
    'cGhreEtJAgAWFxReCWyAAVdhW1laRDAHZgtYgAE+WVo97QBTDUdDb2lrfUxKBAEWFxU47QA9'
    'B0hDcGprdwQB7gA4CHVgcGUEFhFdNu0AOAV2b2UFFhLoAToAKtEBOugBJpg/9QEmmD3wASaY'
    'OPABJpg47gEmACf8ASaYP/UBJpg98AEmmDjwASaYOJkm5wDmBCwoek8OzAEkADvrAD3KASLn'
    'ALCQO6kg7AA2qR4ANOsANu8BHAB5+gEcgD32ARyAO/EBHIA28QEcgDaZHABD5gA0BC4pek4N'
    'zAEcBlRTVVFWUkHrAEPKASKYQQA86wBBqSiYPN0DbIA6qDipKgY3NR4cCFw15wA4mSyINgAJ'
    '3QSSqDUEe00MJTKIMYEyAGuZMAReRWd9E90Cjs4AP+oEks4APakrADntADiBKgYWXXQQAwo3'
    '7QA5mSwKCQMAAAADBAUFBQawCBoHBwcICQoKCgsMDAwNDg8PDxARERESExQUFBXhAAgIFhYW'
    'FxgZGRkasAgVGxsbHB0eHh4fICAgISIjIyMkAAEAAg==',
  );
}
