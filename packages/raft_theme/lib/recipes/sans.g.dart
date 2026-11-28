// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sans`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `sans` (default `body`).
enum RaftSansRecipeSize {
  large('large'),
  body('body'),
  small('small'),
  caption('caption'),
  group('group');

  const RaftSansRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `variant` axis of `sans`.
enum RaftSansRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  muted('muted'),
  placeholder('placeholder'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftSansRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftSansRecipe].
class RaftSansRecipeStyle {
  const RaftSansRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `sans` (`dist/components/text/text.mjs`, index.mjs:15954).
///
/// Used by: TextSans.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSansRecipe {
  static const String recipeName = 'sans';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'size',
      ['large', 'body', 'small', 'caption', 'group'],
      'body',
      false,
    ),
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
        'information',
        'muted',
        'placeholder',
        'accent',
        'success',
        'warning',
        'danger',
      ],
      null,
      true,
    ),
  ];

  static RaftSansRecipeStyle resolve({
    RaftSansRecipeSize? size,
    RaftSansRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [size?.css, variant?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftSansRecipeStyle(base: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1939, 1481, 1480, 2664, 1918, 2648],
    [1939, 1481, 1480, 2664, 1918, 2636],
    [1939, 1481, 1480, 2664, 1918, 2660],
    [1939, 1481, 1480, 2664, 1918, 2653],
    [1939, 1481, 1480, 2664, 1918, 2650],
    [1939, 1481, 1480, 2664, 1918, 2631],
    [1939, 1481, 1480, 2664, 1918, 2673],
    [1939, 1481, 1480, 2664, 1918, 2682],
    [1939, 1481, 1480, 2664, 1918, 2643],
    [1939, 1481, 1480, 2634, 1917, 2648],
    [1939, 1481, 1480, 2634, 1917, 2636],
    [1939, 1481, 1480, 2634, 1917, 2660],
    [1939, 1481, 1480, 2634, 1917, 2653],
    [1939, 1481, 1480, 2634, 1917, 2650],
    [1939, 1481, 1480, 2634, 1917, 2631],
    [1939, 1481, 1480, 2634, 1917, 2673],
    [1939, 1481, 1480, 2634, 1917, 2682],
    [1939, 1481, 1480, 2634, 1917, 2643],
    [1939, 1481, 1480, 2669, 1916, 2653],
    [1939, 1481, 1480, 2669, 1916, 2648],
    [1939, 1481, 1480, 2669, 1916, 2636],
    [1939, 1481, 1480, 2669, 1916, 2660],
    [1939, 1481, 1480, 2669, 1916, 2650],
    [1939, 1481, 1480, 2669, 1916, 2631],
    [1939, 1481, 1480, 2669, 1916, 2673],
    [1939, 1481, 1480, 2669, 1916, 2682],
    [1939, 1481, 1480, 2669, 1916, 2643],
    [1939, 1481, 1480, 2687, 1915, 2653],
    [1939, 1481, 1480, 2687, 1915, 2648],
    [1939, 1481, 1480, 2687, 1915, 2636],
    [1939, 1481, 1480, 2687, 1915, 2660],
    [1939, 1481, 1480, 2687, 1915, 2650],
    [1939, 1481, 1480, 2687, 1915, 2631],
    [1939, 1481, 1480, 2687, 1915, 2673],
    [1939, 1481, 1480, 2687, 1915, 2682],
    [1939, 1481, 1480, 2687, 1915, 2643],
    [1939, 1481, 2647, 1474, 2650],
    [1939, 1481, 2647, 1474, 2648],
    [1939, 1481, 2647, 1474, 2636],
    [1939, 1481, 2647, 1474, 2660],
    [1939, 1481, 2647, 1474, 2653],
    [1939, 1481, 2647, 1474, 2631],
    [1939, 1481, 2647, 1474, 2673],
    [1939, 1481, 2647, 1474, 2682],
    [1939, 1481, 2647, 1474, 2643],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [0],
    [1],
    [2],
    [3],
    [4],
    [5],
    [6],
    [7],
    [8],
    [9],
    [9],
    [10],
    [11],
    [12],
    [13],
    [14],
    [15],
    [16],
    [17],
    [18],
    [19],
    [20],
    [21],
    [18],
    [22],
    [23],
    [24],
    [25],
    [26],
    [27],
    [28],
    [29],
    [30],
    [27],
    [31],
    [32],
    [33],
    [34],
    [35],
    [36],
    [37],
    [38],
    [39],
    [40],
    [36],
    [41],
    [42],
    [43],
    [44],
  ];
}
