// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageImageGallery`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `count` axis of `messageImageGallery`.
enum RaftMessageImageGalleryRecipeCount {
  v1('1'),
  v2('2'),
  v3('3');

  const RaftMessageImageGalleryRecipeCount(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `fit` axis of `messageImageGallery`.
enum RaftMessageImageGalleryRecipeFit {
  cover('cover'),
  contain('contain');

  const RaftMessageImageGalleryRecipeFit(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftMessageImageGalleryRecipe].
class RaftMessageImageGalleryRecipeStyle {
  const RaftMessageImageGalleryRecipeStyle({
    required this.root,
    required this.row,
    required this.item,
    required this.media,
    required this.overlay,
    required this.preview,
    required this.action,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `row`.
  final RaftSlotStyle row;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `media`.
  final RaftSlotStyle media;

  /// Slot `overlay`.
  final RaftSlotStyle overlay;

  /// Slot `preview`.
  final RaftSlotStyle preview;

  /// Slot `action`.
  final RaftSlotStyle action;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'row': row,
    'item': item,
    'media': media,
    'overlay': overlay,
    'preview': preview,
    'action': action,
  };
}

/// raft-ui recipe `messageImageGallery` (`dist/components/message-attachment/message-image-gallery.recipe.mjs`, index.mjs:15599).
///
/// Used by: MessageImageGallery, MessageImageGalleryAction, MessageImageGalleryItem, MessageImageGalleryMedia, MessageImageGalleryOverlay, MessageImageGalleryPreview, MessageImageGalleryRow.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageImageGalleryRecipe {
  static const String recipeName = 'messageImageGallery';
  static const List<String> slotNames = [
    'root',
    'row',
    'item',
    'media',
    'overlay',
    'preview',
    'action',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['1', '2', '3'], null, true),
    RaftRecipeAxis('single', ['true', 'false'], 'false', false),
    RaftRecipeAxis('laidOut', ['true', 'false'], null, true),
    RaftRecipeAxis('fit', ['cover', 'contain'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftMessageImageGalleryRecipeStyle resolve({
    RaftMessageImageGalleryRecipeCount? count,
    bool? single,
    bool? laidOut,
    RaftMessageImageGalleryRecipeFit? fit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [count?.css, single?.toString(), laidOut?.toString(), fit?.css],
      states,
      tokens,
    );
    return RaftMessageImageGalleryRecipeStyle(
      root: s[0],
      row: s[1],
      item: s[2],
      media: s[3],
      overlay: s[4],
      preview: s[5],
      action: s[6],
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
    [198, 2797, 2044, 2624],
    [1532, 1506],
    _classPrefix0,
    [949, 2620],
    [697, 1910, 1442, 1926, 1931, 929],
    [697, 1910, 1843, 2322, 1463, 1464],
    [
      697,
      2819,
      1832,
      1926,
      1931,
      1489,
      1633,
      2520,
      985,
      2603,
      2538,
      953,
      967,
      923,
      2679,
      1850,
      704,
      2322,
      1481,
      477,
    ],
    [..._classPrefix0, 428],
    [..._classPrefix0, 427, 425],
    _classPrefix1,
    [..._classPrefix1, 428],
    [..._classPrefix1, 427, 425],
    _classPrefix2,
    [..._classPrefix2, 428],
    [..._classPrefix2, 427, 425],
    _classPrefix3,
    [..._classPrefix3, 428],
    [..._classPrefix3, 427, 425],
    [1532, 1506, 1533],
    [1532, 1506, 1534],
    [1532, 1506, 1535],
  ];
  static const List<int> _classPrefix0 = [
    1658,
    2511,
    2327,
    2694,
    951,
    965,
    907,
    1907,
    2796,
    2027,
    1934,
    2539,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 426, 430];
  static const List<int> _classPrefix2 = [
    1658,
    2511,
    2327,
    2694,
    2540,
    951,
    965,
    907,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix2, 426, 430];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(72, [
    RaftRecipeCombinationColumn([], [0]),
    RaftRecipeCombinationColumn([(stride: 18, options: 4)], [1, 18, 19, 20]),
    RaftRecipeCombinationColumn(
      [
        (stride: 9, options: 2),
        (stride: 3, options: 3),
        (stride: 1, options: 3),
      ],
      [2, 7, 8, 9, 10, 11, 2, 7, 8, 12, 13, 14, 15, 16, 17, 12, 13, 14],
    ),
    RaftRecipeCombinationColumn([], [3]),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
  ]);
}
