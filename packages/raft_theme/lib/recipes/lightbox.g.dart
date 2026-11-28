// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `lightbox`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftLightboxRecipe].
class RaftLightboxRecipeStyle {
  const RaftLightboxRecipeStyle({
    required this.portal,
    required this.backdrop,
    required this.content,
    required this.header,
    required this.toolbar,
    required this.headerMeta,
    required this.headerLabel,
    required this.title,
    required this.actions,
    required this.body,
    required this.bodyContent,
    required this.stage,
    required this.media,
    required this.navigationButton,
    required this.infoDock,
    required this.infoBar,
    required this.infoTitle,
    required this.infoActions,
    required this.thumbnailStrip,
    required this.thumbnail,
    required this.thumbnailOverlay,
    required this.close,
  });

  /// Slot `portal`.
  final RaftSlotStyle portal;

  /// Slot `backdrop`.
  final RaftSlotStyle backdrop;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `toolbar`.
  final RaftSlotStyle toolbar;

  /// Slot `headerMeta`.
  final RaftSlotStyle headerMeta;

  /// Slot `headerLabel`.
  final RaftSlotStyle headerLabel;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `bodyContent`.
  final RaftSlotStyle bodyContent;

  /// Slot `stage`.
  final RaftSlotStyle stage;

  /// Slot `media`.
  final RaftSlotStyle media;

  /// Slot `navigationButton`.
  final RaftSlotStyle navigationButton;

  /// Slot `infoDock`.
  final RaftSlotStyle infoDock;

  /// Slot `infoBar`.
  final RaftSlotStyle infoBar;

  /// Slot `infoTitle`.
  final RaftSlotStyle infoTitle;

  /// Slot `infoActions`.
  final RaftSlotStyle infoActions;

  /// Slot `thumbnailStrip`.
  final RaftSlotStyle thumbnailStrip;

  /// Slot `thumbnail`.
  final RaftSlotStyle thumbnail;

  /// Slot `thumbnailOverlay`.
  final RaftSlotStyle thumbnailOverlay;

  /// Slot `close`.
  final RaftSlotStyle close;

  Map<String, RaftSlotStyle> get slots => {
    'portal': portal,
    'backdrop': backdrop,
    'content': content,
    'header': header,
    'toolbar': toolbar,
    'headerMeta': headerMeta,
    'headerLabel': headerLabel,
    'title': title,
    'actions': actions,
    'body': body,
    'bodyContent': bodyContent,
    'stage': stage,
    'media': media,
    'navigationButton': navigationButton,
    'infoDock': infoDock,
    'infoBar': infoBar,
    'infoTitle': infoTitle,
    'infoActions': infoActions,
    'thumbnailStrip': thumbnailStrip,
    'thumbnail': thumbnail,
    'thumbnailOverlay': thumbnailOverlay,
    'close': close,
  };
}

/// raft-ui recipe `lightbox` (`dist/components/lightbox/lightbox.mjs`, index.mjs:6865).
///
/// Used by: LightboxActions, LightboxBody, LightboxClose, LightboxContent, LightboxHeader, LightboxHeaderLabel, LightboxHeaderMeta, LightboxInfoActions, LightboxInfoBar, LightboxInfoDock, LightboxInfoTitle, LightboxMedia, LightboxNavigationButton, LightboxPortal, LightboxStage, LightboxThumbnail, LightboxThumbnailStrip, LightboxTitle, LightboxToolbar.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftLightboxRecipe {
  static const String recipeName = 'lightbox';
  static const List<String> slotNames = [
    'portal',
    'backdrop',
    'content',
    'header',
    'toolbar',
    'headerMeta',
    'headerLabel',
    'title',
    'actions',
    'body',
    'bodyContent',
    'stage',
    'media',
    'navigationButton',
    'infoDock',
    'infoBar',
    'infoTitle',
    'infoActions',
    'thumbnailStrip',
    'thumbnail',
    'thumbnailOverlay',
    'close',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('nested', ['true', 'false'], null, true),
  ];

  static RaftLightboxRecipeStyle resolve({
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [nested?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftLightboxRecipeStyle(
      portal: s[0],
      backdrop: s[1],
      content: s[2],
      header: s[3],
      toolbar: s[4],
      headerMeta: s[5],
      headerLabel: s[6],
      title: s[7],
      actions: s[8],
      body: s[9],
      bodyContent: s[10],
      stage: s[11],
      media: s[12],
      navigationButton: s[13],
      infoDock: s[14],
      infoBar: s[15],
      infoTitle: s[16],
      infoActions: s[17],
      thumbnailStrip: s[18],
      thumbnail: s[19],
      thumbnailOverlay: s[20],
      close: s[21],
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
    [2484, 1895, 2795],
    [1424, 1881, 909, 1192],
    [2395, 1424, 1881, 1425, 1429, 1192, 143, 142, 146, 145, 144],
    [2394, 2549, 1425, 1897, 1493, 2326, 2437, 2356, 2413, 934, 2547, 260, 262],
    [
      2394,
      2549,
      1425,
      1897,
      1493,
      1700,
      2440,
      2355,
      2412,
      69,
      67,
      70,
      68,
      943,
      955,
      911,
      2547,
      260,
      262,
    ],
    [1425, 2163, 1426, 1897, 1490],
    [
      1879,
      2549,
      1897,
      2451,
      1695,
      2511,
      896,
      2463,
      1481,
      2638,
      1482,
      2211,
      2704,
      2653,
    ],
    [2163, 1426, 2731, 2463, 1481, 2659, 1474, 2648],
    [1425, 2549, 1897, 1489, 262],
    [2394, 2145, 1426, 2308, 911, 1465, 1449, 1441, 1450],
    [2417, 2336, 2359],
    [2395, 2484, 1425, 2145, 1426, 1897, 1902, 2302],
    [2394, 1950, 2012, 941, 934, 2547],
    [
      2394,
      691,
      2797,
      1879,
      1897,
      1902,
      2713,
      1390,
      2295,
      2298,
      2300,
      1010,
      468,
      470,
      2560,
      2513,
      942,
      956,
      912,
      2648,
      2547,
      1826,
      699,
      1459,
      1464,
      477,
    ],
    [2395, 691, 1892, 969, 2797, 1425, 1902],
    [
      2394,
      1425,
      1897,
      2769,
      2014,
      2165,
      1491,
      2512,
      2465,
      2404,
      2348,
      916,
      2648,
      2546,
      2495,
      2499,
    ],
    [2163, 1426, 2731, 1481, 2647, 1482, 2648],
    [1425, 2549, 1897, 1489, 86, 93, 89, 91, 83, 85, 88, 2361],
    [2395, 691, 1890, 970, 2797, 1425, 1897, 1902, 1490],
    [
      1640,
      2394,
      2484,
      2561,
      2302,
      2715,
      1390,
      427,
      428,
      426,
      2513,
      942,
      2279,
      2547,
      960,
      1822,
      1154,
    ],
    [2395, 691, 1881, 938, 2725, 1390, 910, 1616, 1583],
    [2394],
    [1424, 1881, 1192, 910],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
    ],
    [
      0,
      22,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
    ],
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
    ],
  ];
}
