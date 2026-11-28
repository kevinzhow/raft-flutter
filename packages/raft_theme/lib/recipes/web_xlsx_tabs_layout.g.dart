// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webXlsxTabsLayout`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftWebXlsxTabsLayoutRecipe].
class RaftWebXlsxTabsLayoutRecipeStyle {
  const RaftWebXlsxTabsLayoutRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `webXlsxTabsLayout` (`Web src/components/message/attachmentPreviewSurfaces.tsx sha256:b7989ef732b44b23accdd318ba8dbee79d1c0877e9fecaac28c25ee595ede56f`, index.mjs:1).
///
/// Used by: XlsxPreviewPaneTabs.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebXlsxTabsLayoutRecipe {
  static const String recipeName = 'webXlsxTabsLayout';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftWebXlsxTabsLayoutRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftWebXlsxTabsLayoutRecipeStyle(root: s[0]);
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
    [2030, 2163, 2020],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
