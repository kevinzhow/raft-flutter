// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `lightbox`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `lightbox` (`dist/components/lightbox/lightbox.mjs`, index.mjs:7346).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftLightboxRecipeStyle resolve({
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([nested?.toString()], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2511, 1924, 2817],
    [1441, 1910, 920, 1206],
    [2418, 1441, 1910, 1442, 1446, 1206, 148, 147, 151, 150, 149],
    [2417, 2579, 1442, 1926, 1510, 2352, 2462, 2381, 2438, 945, 2577, 268, 270],
    [
      2417,
      2579,
      1442,
      1926,
      1510,
      1722,
      2465,
      2380,
      2437,
      69,
      67,
      70,
      68,
      954,
      966,
      922,
      2577,
      268,
      270,
    ],
    [1442, 2188, 1443, 1926, 1507],
    [
      1908,
      2579,
      1926,
      2476,
      1718,
      2538,
      907,
      2488,
      1498,
      2670,
      1499,
      2237,
      2736,
      2684,
    ],
    [2188, 1443, 2754, 2488, 1498, 2690, 1491, 2679],
    [1442, 2579, 1926, 1506, 270],
    [2417, 2166, 1443, 2333, 922, 1482, 1466, 1458, 1467],
    [2442, 2362, 2384],
    [2418, 2511, 1442, 2166, 1443, 1926, 1931, 2327],
    [2417, 1973, 2036, 952, 945, 2577],
    [
      2417,
      697,
      2819,
      1908,
      1926,
      1931,
      2320,
      2323,
      2325,
      1022,
      471,
      473,
      2591,
      2540,
      953,
      967,
      923,
      2679,
      2577,
      1850,
      704,
      1476,
      1481,
      480,
    ],
    [2418, 697, 1921, 980, 2819, 1442, 1931],
    [
      2417,
      1442,
      1926,
      2790,
      2040,
      2190,
      1508,
      2539,
      2490,
      2429,
      2373,
      927,
      2679,
      2576,
      2522,
      2526,
    ],
    [2188, 1443, 2754, 1498, 2678, 1499, 2679],
    [1442, 2579, 1926, 1506, 86, 93, 89, 91, 83, 85, 88, 2386],
    [2418, 697, 1919, 981, 2819, 1442, 1926, 1931, 1507],
    [
      1661,
      2417,
      2511,
      2592,
      2327,
      429,
      430,
      428,
      2540,
      953,
      2304,
      2577,
      971,
      1846,
      1166,
    ],
    [2418, 697, 1910, 949, 921, 1637, 1602],
    [2417],
    [1441, 1910, 1206, 921],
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
