// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `lightbox`.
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
    [2672, 2047, 2998],
    [1521, 2029, 970, 1272],
    [2573, 1521, 2029, 1522, 1527, 1272, 160, 159, 163, 162, 161],
    [2572, 2748, 1522, 2049, 1592, 2496, 2622, 2528, 2595, 997, 2744, 293, 296],
    [2572, 2748, 1522, 2049, 1592, 1817, 2625, 2527, 2594, 73, 71, 74, 72, 1006, 1018, 972, 2744, 293, 296],
    [1522, 2314, 1523, 2049, 1589],
    [2027, 2748, 2049, 2636, 1821, 2694, 956, 2648, 1579, 2841, 1580, 2369, 2907, 2855],
    [2314, 1523, 2927, 2648, 1579, 2861, 1572, 2850],
    [1522, 2748, 2049, 1588, 296],
    [2572, 2292, 1523, 2477, 972, 1563, 1547, 1539, 1548],
    [2599, 2506, 2531],
    [2573, 2672, 1522, 2292, 1523, 2049, 2054, 2469],
    [2572, 2096, 2164, 1004, 997, 2744],
    [2572, 733, 3000, 2027, 2049, 2054, 2462, 2465, 2467, 1076, 499, 501, 2760, 2703, 1005, 1019, 973, 2850, 2744, 1949, 742, 1557, 1562, 508],
    [2573, 733, 2043, 1032, 3000, 1522, 2054],
    [2572, 1522, 2049, 2970, 2168, 2316, 1590, 2702, 2650, 2585, 2520, 977, 2850, 2743, 2684, 2688],
    [2314, 1523, 2927, 1579, 2849, 1580, 2850],
    [1522, 2748, 2049, 1588, 92, 99, 95, 97, 89, 91, 94, 2534],
    [2573, 733, 2041, 1033, 3000, 1522, 2049, 2054, 1589],
    [1752, 2572, 2672, 2761, 2469, 457, 458, 456, 2703, 1005, 2440, 2744, 1023, 1945, 1231],
    [2573, 733, 2029, 1001, 971, 1726, 1687],
    [2572],
    [1521, 2029, 1272, 971],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
    [0, 22, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
  ];
}
