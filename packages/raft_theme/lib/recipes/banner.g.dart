// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `banner`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftBannerRecipeStatus {
  default_('default'),
  destructive('destructive'),
  warning('warning'),
  info('info'),
  success('success');

  const RaftBannerRecipeStatus(this.css);
  final String css;
}

enum RaftBannerRecipeSize {
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftBannerRecipeSize(this.css);
  final String css;
}

class RaftBannerRecipeStyle extends RaftRecipeSlots {
  RaftBannerRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
    required RaftSlotStyle action,
    required RaftSlotStyle close,
  }) : super([
         root,
         title,
         description,
         action,
         close,
       ], RaftBannerRecipe.slotNames);
  const RaftBannerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get title => slotAt(1);
  RaftSlotStyle get description => slotAt(2);
  RaftSlotStyle get action => slotAt(3);
  RaftSlotStyle get close => slotAt(4);
}

abstract final class RaftBannerRecipe {
  static const String recipeName = 'banner';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['default', 'destructive', 'warning', 'info', 'success'],
      null,
      true,
    ),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false),
  ];
  static RaftBannerRecipeStyle resolve({
    RaftBannerRecipeStatus? status,
    RaftBannerRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftBannerRecipeStyle._(
    _r.eval([status?.css, size?.css], states, tokens),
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
    'jQcaBQRyb290BXRpdGxlC2Rlc2NyaXB0aW9uBmFjiAYRBWNsb3NlUX8BAQIBAiUJDi0BmAAl'
    'WgYBAwIEAQWOAYkDAgwUCAUpBAWaAwgpBgEKDQEEBQVnVgUBAQyINQkBnAECBJIBZB+AgAtg'
    'DAIBGQIBDg0BDQpYC38JFiguCCwrERUABE8tOkgfJ01ORUdGFBgBAwUCNjMyMS8pP0I3NBIW'
    'GTwwBz1QTkolIQkGPVAmTiFJET4jTCQ5OyhLISALCg8ODQwQBSJKSwcGJcgATwAqqFAFODUU'
    'FxgTsFQBQEPhACUCQUQp2wCbABu4nAAm4ABPAhtAQ+IAJt4AdwAa6wB3ABrjAHcAGt4AdwAe'
    '6wB3AB7jAHcAHt4AdwAc6wB3ABzjAHcAHN4AdwAd6wB3AB3jAHcdHUFEAwAFBgcICQoLDA0O'
    'DxAREhMUFQABAAIAAwAE',
  );
}
