// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `lightbox`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftLightboxRecipe].
class RaftLightboxRecipeStyle {
  const RaftLightboxRecipeStyle({
    required this.portal, required this.backdrop, required this.content, required this.header,
    required this.toolbar, required this.headerMeta, required this.headerLabel, required this.title,
    required this.actions, required this.body, required this.bodyContent, required this.stage,
    required this.media, required this.navigationButton, required this.infoDock, required this.infoBar,
    required this.infoTitle, required this.infoActions, required this.thumbnailStrip, required this.thumbnail,
    required this.thumbnailOverlay, required this.close});
  final RaftSlotStyle
    portal, backdrop, content, header, toolbar, headerMeta, headerLabel, title, actions, body, bodyContent,
    stage, media, navigationButton, infoDock, infoBar, infoTitle, infoActions, thumbnailStrip, thumbnail,
    thumbnailOverlay, close;
  Map<String, RaftSlotStyle> get slots => {
    'portal': portal, 'backdrop': backdrop, 'content': content, 'header': header, 'toolbar': toolbar,
    'headerMeta': headerMeta, 'headerLabel': headerLabel, 'title': title, 'actions': actions, 'body': body,
    'bodyContent': bodyContent, 'stage': stage, 'media': media, 'navigationButton': navigationButton,
    'infoDock': infoDock, 'infoBar': infoBar, 'infoTitle': infoTitle, 'infoActions': infoActions,
    'thumbnailStrip': thumbnailStrip, 'thumbnail': thumbnail, 'thumbnailOverlay': thumbnailOverlay,
    'close': close};
}

/// raft-ui recipe `lightbox` (`dist/components/lightbox/lightbox.mjs`, index.mjs:7512).
///
/// Used by: LightboxActions, LightboxBody, LightboxClose, LightboxContent, LightboxHeader, LightboxHeaderLabel, LightboxHeaderMeta, LightboxInfoActions, LightboxInfoBar, LightboxInfoDock, LightboxInfoTitle, LightboxMedia, LightboxNavigationButton, LightboxPortal, LightboxStage, LightboxThumbnail, LightboxThumbnailStrip, LightboxTitle, LightboxToolbar.
abstract final class RaftLightboxRecipe {
  static const String recipeName = 'lightbox';
  static const List<String> slotNames = [
    'portal', 'backdrop', 'content', 'header', 'toolbar', 'headerMeta', 'headerLabel', 'title', 'actions',
    'body', 'bodyContent', 'stage', 'media', 'navigationButton', 'infoDock', 'infoBar', 'infoTitle',
    'infoActions', 'thumbnailStrip', 'thumbnail', 'thumbnailOverlay', 'close'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('nested', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftLightboxRecipeStyle resolve({
    bool? nested, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([nested?.toString()], states, tokens);
    return RaftLightboxRecipeStyle(
      portal: s[0], backdrop: s[1], content: s[2], header: s[3], toolbar: s[4], headerMeta: s[5],
      headerLabel: s[6], title: s[7], actions: s[8], body: s[9], bodyContent: s[10], stage: s[11],
      media: s[12], navigationButton: s[13], infoDock: s[14], infoBar: s[15], infoTitle: s[16],
      infoActions: s[17], thumbnailStrip: s[18], thumbnail: s[19], thumbnailOverlay: s[20], close: s[21]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2043, 2991],
    [1517, 2025, 966, 1268],
    [2569, 1517, 2025, 1518, 1523, 1268, 159, 158, 162, 161, 160],
    [2568, 2741, 1518, 2045, 1588, 2492, 2615, 2524, 2588, 993, 2737, 292, 295],
    [2568, 2741, 1518, 2045, 1588, 1813, 2618, 2523, 2587, 73, 71, 74, 72, 1002, 1014, 968, 2737, 292, 295],
    [1518, 2310, 1519, 2045, 1585],
    [2023, 2741, 2045, 2629, 1817, 2687, 952, 2641, 1575, 2834, 1576, 2365, 2900, 2848],
    [2310, 1519, 2920, 2641, 1575, 2854, 1568, 2843],
    [1518, 2741, 2045, 1584, 295],
    [2568, 2288, 1519, 2473, 968, 1559, 1543, 1535, 1544],
    [2592, 2502, 2527],
    [2569, 2665, 1518, 2288, 1519, 2045, 2050, 2465],
    [2568, 2092, 2160, 1000, 993, 2737],
    [2568, 729, 2993, 2023, 2045, 2050, 2458, 2461, 2463, 1072, 497, 499, 2753, 2696, 1001, 1015, 969, 2843, 2737, 1945, 738, 1553, 1558, 506],
    [2569, 729, 2039, 1028, 2993, 1518, 2050],
    [2568, 1518, 2045, 2963, 2164, 2312, 1586, 2695, 2643, 2578, 2516, 973, 2843, 2736, 2677, 2681],
    [2310, 1519, 2920, 1575, 2842, 1576, 2843],
    [1518, 2741, 2045, 1584, 92, 99, 95, 97, 89, 91, 94, 2530],
    [2569, 729, 2037, 1029, 2993, 1518, 2045, 2050, 1585],
    [1748, 2568, 2665, 2754, 2465, 455, 456, 454, 2696, 1001, 2436, 2737, 1019, 1941, 1227],
    [2569, 729, 2025, 997, 967, 1722, 1683],
    [2568],
    [1517, 2025, 1268, 967],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
    [0, 22, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
  ];
}
