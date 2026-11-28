// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageImageGallery`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `messageImageGallery` (`dist/components/message-attachment/message-image-gallery.recipe.mjs`, index.mjs:14802).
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

  static RaftMessageImageGalleryRecipeStyle resolve({
    RaftMessageImageGalleryRecipeCount? count,
    bool? single,
    bool? laidOut,
    RaftMessageImageGalleryRecipeFit? fit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [count?.css, single?.toString(), laidOut?.toString(), fit?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [191, 2775, 2018, 2591],
    [1514, 1489],
    [1637, 2484, 2302, 2663, 940, 954, 896, 1878, 2774, 2003, 1905, 2512],
    [938, 2588],
    [691, 1881, 1425, 1897, 1902, 918],
    [691, 1881, 2725, 1396, 1819, 2297, 1446, 1447],
    [
      691,
      2797,
      1808,
      1897,
      1902,
      1472,
      1612,
      2493,
      974,
      2572,
      2511,
      942,
      956,
      912,
      2648,
      1826,
      699,
      2297,
      1464,
      474,
    ],
    [1637, 2484, 2302, 2663, 940, 954, 896, 1878, 2774, 2003, 1905, 2512, 426],
    [
      1637,
      2484,
      2302,
      2663,
      940,
      954,
      896,
      1878,
      2774,
      2003,
      1905,
      2512,
      425,
      423,
    ],
    [
      1637,
      2484,
      2302,
      2663,
      940,
      954,
      896,
      1878,
      2774,
      2003,
      1905,
      2512,
      424,
      428,
    ],
    [
      1637,
      2484,
      2302,
      2663,
      940,
      954,
      896,
      1878,
      2774,
      2003,
      1905,
      2512,
      424,
      428,
      426,
    ],
    [
      1637,
      2484,
      2302,
      2663,
      940,
      954,
      896,
      1878,
      2774,
      2003,
      1905,
      2512,
      424,
      428,
      425,
      423,
    ],
    [1637, 2484, 2302, 2663, 2513, 940, 954, 896],
    [1637, 2484, 2302, 2663, 2513, 940, 954, 896, 426],
    [1637, 2484, 2302, 2663, 2513, 940, 954, 896, 425, 423],
    [1637, 2484, 2302, 2663, 2513, 940, 954, 896, 424, 428],
    [1637, 2484, 2302, 2663, 2513, 940, 954, 896, 424, 428, 426],
    [1637, 2484, 2302, 2663, 2513, 940, 954, 896, 424, 428, 425, 423],
    [1514, 1489, 1515],
    [1514, 1489, 1516],
    [1514, 1489, 1517],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
    [0, 1, 7, 3, 4, 5, 6],
    [0, 1, 8, 3, 4, 5, 6],
    [0, 1, 9, 3, 4, 5, 6],
    [0, 1, 10, 3, 4, 5, 6],
    [0, 1, 11, 3, 4, 5, 6],
    [0, 1, 2, 3, 4, 5, 6],
    [0, 1, 7, 3, 4, 5, 6],
    [0, 1, 8, 3, 4, 5, 6],
    [0, 1, 12, 3, 4, 5, 6],
    [0, 1, 13, 3, 4, 5, 6],
    [0, 1, 14, 3, 4, 5, 6],
    [0, 1, 15, 3, 4, 5, 6],
    [0, 1, 16, 3, 4, 5, 6],
    [0, 1, 17, 3, 4, 5, 6],
    [0, 1, 12, 3, 4, 5, 6],
    [0, 1, 13, 3, 4, 5, 6],
    [0, 1, 14, 3, 4, 5, 6],
    [0, 18, 2, 3, 4, 5, 6],
    [0, 18, 7, 3, 4, 5, 6],
    [0, 18, 8, 3, 4, 5, 6],
    [0, 18, 9, 3, 4, 5, 6],
    [0, 18, 10, 3, 4, 5, 6],
    [0, 18, 11, 3, 4, 5, 6],
    [0, 18, 2, 3, 4, 5, 6],
    [0, 18, 7, 3, 4, 5, 6],
    [0, 18, 8, 3, 4, 5, 6],
    [0, 18, 12, 3, 4, 5, 6],
    [0, 18, 13, 3, 4, 5, 6],
    [0, 18, 14, 3, 4, 5, 6],
    [0, 18, 15, 3, 4, 5, 6],
    [0, 18, 16, 3, 4, 5, 6],
    [0, 18, 17, 3, 4, 5, 6],
    [0, 18, 12, 3, 4, 5, 6],
    [0, 18, 13, 3, 4, 5, 6],
    [0, 18, 14, 3, 4, 5, 6],
    [0, 19, 2, 3, 4, 5, 6],
    [0, 19, 7, 3, 4, 5, 6],
    [0, 19, 8, 3, 4, 5, 6],
    [0, 19, 9, 3, 4, 5, 6],
    [0, 19, 10, 3, 4, 5, 6],
    [0, 19, 11, 3, 4, 5, 6],
    [0, 19, 2, 3, 4, 5, 6],
    [0, 19, 7, 3, 4, 5, 6],
    [0, 19, 8, 3, 4, 5, 6],
    [0, 19, 12, 3, 4, 5, 6],
    [0, 19, 13, 3, 4, 5, 6],
    [0, 19, 14, 3, 4, 5, 6],
    [0, 19, 15, 3, 4, 5, 6],
    [0, 19, 16, 3, 4, 5, 6],
    [0, 19, 17, 3, 4, 5, 6],
    [0, 19, 12, 3, 4, 5, 6],
    [0, 19, 13, 3, 4, 5, 6],
    [0, 19, 14, 3, 4, 5, 6],
    [0, 20, 2, 3, 4, 5, 6],
    [0, 20, 7, 3, 4, 5, 6],
    [0, 20, 8, 3, 4, 5, 6],
    [0, 20, 9, 3, 4, 5, 6],
    [0, 20, 10, 3, 4, 5, 6],
    [0, 20, 11, 3, 4, 5, 6],
    [0, 20, 2, 3, 4, 5, 6],
    [0, 20, 7, 3, 4, 5, 6],
    [0, 20, 8, 3, 4, 5, 6],
    [0, 20, 12, 3, 4, 5, 6],
    [0, 20, 13, 3, 4, 5, 6],
    [0, 20, 14, 3, 4, 5, 6],
    [0, 20, 15, 3, 4, 5, 6],
    [0, 20, 16, 3, 4, 5, 6],
    [0, 20, 17, 3, 4, 5, 6],
    [0, 20, 12, 3, 4, 5, 6],
    [0, 20, 13, 3, 4, 5, 6],
    [0, 20, 14, 3, 4, 5, 6],
  ];
}
