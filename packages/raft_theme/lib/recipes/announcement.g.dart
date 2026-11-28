// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `announcement`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftAnnouncementRecipe].
class RaftAnnouncementRecipeStyle {
  const RaftAnnouncementRecipeStyle({
    required this.content,
    required this.body,
    required this.header,
    required this.label,
    required this.dot,
    required this.title,
    required this.picture,
    required this.text,
    required this.footer,
    required this.action,
    required this.secondary,
  });

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `dot`.
  final RaftSlotStyle dot;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `picture`.
  final RaftSlotStyle picture;

  /// Slot `text`.
  final RaftSlotStyle text;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `secondary`.
  final RaftSlotStyle secondary;

  Map<String, RaftSlotStyle> get slots => {
    'content': content,
    'body': body,
    'header': header,
    'label': label,
    'dot': dot,
    'title': title,
    'picture': picture,
    'text': text,
    'footer': footer,
    'action': action,
    'secondary': secondary,
  };
}

/// raft-ui recipe `announcement` (`dist/components/announcement-dialog/announcement-dialog.mjs`, index.mjs:27801).
///
/// Used by: AnnouncementDialogAction, AnnouncementDialogBody, AnnouncementDialogContent, AnnouncementDialogFooter, AnnouncementDialogHeader, AnnouncementDialogLabel, AnnouncementDialogPicture, AnnouncementDialogSecondaryAction, AnnouncementDialogText, AnnouncementDialogTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftAnnouncementRecipe {
  static const String recipeName = 'announcement';
  static const List<String> slotNames = [
    'content',
    'body',
    'header',
    'label',
    'dot',
    'title',
    'picture',
    'text',
    'footer',
    'action',
    'secondary',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static RaftAnnouncementRecipeStyle resolve({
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
    return RaftAnnouncementRecipeStyle(
      content: s[0],
      body: s[1],
      header: s[2],
      label: s[3],
      dot: s[4],
      title: s[5],
      picture: s[6],
      text: s[7],
      footer: s[8],
      action: s[9],
      secondary: s[10],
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
    [189, 2025, 1487, 2301, 2310],
    [2145, 1949, 2328, 390, 2446, 2427],
    [1425, 2163, 1897, 1901, 1493],
    [1425, 2163, 1897, 1491, 2784, 2638, 2653],
    [2549, 2564, 2507, 942, 959, 886],
    [2194, 2784, 2211, 2659, 1474, 2704],
    [2196, 1684, 2775, 2302, 940, 954, 428, 425, 2512, 896],
    [
      2194,
      2163,
      2784,
      431,
      493,
      429,
      494,
      430,
      418,
      420,
      422,
      417,
      419,
      421,
      434,
      436,
      2672,
      2653,
    ],
    [1425, 2549, 1433, 1897, 1901, 1493, 954, 2472, 199, 963, 2446, 2428, 2321],
    [2179, 1702, 2154, 2163, 2020, 2465, 2778, 2640, 1474, 200, 201],
    [2163, 2020, 2778, 201],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
