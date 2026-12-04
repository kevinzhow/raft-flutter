// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `banner`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `status` axis of `banner`.
enum RaftBannerRecipeStatus {
  default_('default'),
  destructive('destructive'),
  warning('warning'),
  info('info'),
  success('success');

  const RaftBannerRecipeStatus(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `banner` (default `md`).
enum RaftBannerRecipeSize {
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftBannerRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftBannerRecipe].
class RaftBannerRecipeStyle {
  const RaftBannerRecipeStyle({
    required this.root,
    required this.title,
    required this.description,
    required this.action,
    required this.close,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `close`.
  final RaftSlotStyle close;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'title': title,
    'description': description,
    'action': action,
    'close': close,
  };
}

/// raft-ui recipe `banner` (`dist/components/banner/banner.mjs`, index.mjs:19576).
///
/// Used by: Banner, BannerAction, BannerClose, BannerDescription, BannerTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftBannerRecipe {
  static const String recipeName = 'banner';
  static const List<String> slotNames = [
    'root',
    'title',
    'description',
    'action',
    'close',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['default', 'destructive', 'warning', 'info', 'success'],
      null,
      true,
    ),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftBannerRecipeStyle resolve({
    RaftBannerRecipeStatus? status,
    RaftBannerRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([status?.css, size?.css], states, tokens);
    return RaftBannerRecipeStyle(
      root: s[0],
      title: s[1],
      description: s[2],
      action: s[3],
      close: s[4],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [..._classPrefix1, 1522, 2479, 2493, 1759, 1755, 343, 354, 500, 1740],
    [2188, 2806, 2679, 2553, 1491, 996, 241],
    [2188, 2806, 1497, 2679, 996, 2552],
    [
      2219,
      1442,
      2579,
      1450,
      1926,
      1932,
      1508,
      2569,
      996,
      992,
      243,
      242,
      247,
      246,
      245,
      244,
      248,
    ],
    [1001, 2553, 2569, 180, 169],
    [..._classPrefix2, 2480, 2495],
    [..._classPrefix2, 2481, 2496],
    [..._classPrefix1, 907, 1522, 2479, 2493, 1759, 1755, 343, 354, 500, 1740],
    [..._classPrefix3, 2480, 2495],
    [..._classPrefix3, 2481, 2496],
    [..._classPrefix1, 905, 1522, 2479, 2493, 1759, 1755, 343, 354, 500, 1740],
    [..._classPrefix4, 2480, 2495],
    [..._classPrefix4, 2481, 2496],
    [..._classPrefix1, 947, 1522, 2479, 2493, 1759, 1755, 343, 354, 500, 1740],
    [..._classPrefix5, 2480, 2495],
    [..._classPrefix5, 2481, 2496],
    [..._classPrefix1, 919, 1522, 2479, 2493, 1759, 1755, 343, 354, 500, 1740],
    [..._classPrefix6, 2480, 2495],
    [..._classPrefix6, 2481, 2496],
    [..._classPrefix1, 939, 1522, 2479, 2493, 1759, 1755, 343, 354, 500, 1740],
    [..._classPrefix7, 2480, 2495],
    [..._classPrefix7, 2481, 2496],
  ];
  static const List<int> _classPrefix0 = [
    1647,
    195,
    1532,
    1527,
    337,
    349,
    122,
    127,
    2797,
    1537,
    1928,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    2539,
    952,
    1498,
    2669,
    2679,
    2522,
    2525,
    2524,
    347,
    359,
    123,
    126,
    129,
    124,
    1758,
    1754,
    1742,
    1741,
    1735,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix0,
    1523,
    2539,
    952,
    1498,
    2669,
    2679,
    2522,
    2525,
    2524,
    1760,
    1756,
    347,
    355,
    359,
    344,
    123,
    126,
    129,
    124,
    1758,
    1754,
    1742,
    1741,
    1735,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix2, 907];
  static const List<int> _classPrefix4 = [..._classPrefix2, 905];
  static const List<int> _classPrefix5 = [..._classPrefix2, 947];
  static const List<int> _classPrefix6 = [..._classPrefix2, 919];
  static const List<int> _classPrefix7 = [..._classPrefix2, 939];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
    [5, 1, 2, 3, 4],
    [6, 1, 2, 3, 4],
    [7, 1, 2, 3, 4],
    [8, 1, 2, 3, 4],
    [9, 1, 2, 3, 4],
    [10, 1, 2, 3, 4],
    [11, 1, 2, 3, 4],
    [12, 1, 2, 3, 4],
    [13, 1, 2, 3, 4],
    [14, 1, 2, 3, 4],
    [15, 1, 2, 3, 4],
    [16, 1, 2, 3, 4],
    [17, 1, 2, 3, 4],
    [18, 1, 2, 3, 4],
    [19, 1, 2, 3, 4],
    [20, 1, 2, 3, 4],
    [21, 1, 2, 3, 4],
  ];
}
