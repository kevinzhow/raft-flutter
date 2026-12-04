// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageItem`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftMessageItemRecipe].
class RaftMessageItemRecipeStyle {
  const RaftMessageItemRecipeStyle({
    required this.root,
    required this.gutter,
    required this.avatarSlot,
    required this.continuationTime,
    required this.content,
    required this.header,
    required this.senderGroup,
    required this.sender,
    required this.senderButton,
    required this.senderBadges,
    required this.meta,
    required this.time,
    required this.inlineStatus,
    required this.delegatedBy,
    required this.delegatedByName,
    required this.delegatedByButton,
    required this.delegatedAvatar,
    required this.edited,
    required this.trailing,
    required this.body,
    required this.searchMatch,
    required this.embedded,
    required this.attachments,
    required this.footer,
    required this.toolbar,
    required this.toolbarButton,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `gutter`.
  final RaftSlotStyle gutter;

  /// Slot `avatarSlot`.
  final RaftSlotStyle avatarSlot;

  /// Slot `continuationTime`.
  final RaftSlotStyle continuationTime;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `senderGroup`.
  final RaftSlotStyle senderGroup;

  /// Slot `sender`.
  final RaftSlotStyle sender;

  /// Slot `senderButton`.
  final RaftSlotStyle senderButton;

  /// Slot `senderBadges`.
  final RaftSlotStyle senderBadges;

  /// Slot `meta`.
  final RaftSlotStyle meta;

  /// Slot `time`.
  final RaftSlotStyle time;

  /// Slot `inlineStatus`.
  final RaftSlotStyle inlineStatus;

  /// Slot `delegatedBy`.
  final RaftSlotStyle delegatedBy;

  /// Slot `delegatedByName`.
  final RaftSlotStyle delegatedByName;

  /// Slot `delegatedByButton`.
  final RaftSlotStyle delegatedByButton;

  /// Slot `delegatedAvatar`.
  final RaftSlotStyle delegatedAvatar;

  /// Slot `edited`.
  final RaftSlotStyle edited;

  /// Slot `trailing`.
  final RaftSlotStyle trailing;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `searchMatch`.
  final RaftSlotStyle searchMatch;

  /// Slot `embedded`.
  final RaftSlotStyle embedded;

  /// Slot `attachments`.
  final RaftSlotStyle attachments;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  /// Slot `toolbar`.
  final RaftSlotStyle toolbar;

  /// Slot `toolbarButton`.
  final RaftSlotStyle toolbarButton;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'gutter': gutter,
    'avatarSlot': avatarSlot,
    'continuationTime': continuationTime,
    'content': content,
    'header': header,
    'senderGroup': senderGroup,
    'sender': sender,
    'senderButton': senderButton,
    'senderBadges': senderBadges,
    'meta': meta,
    'time': time,
    'inlineStatus': inlineStatus,
    'delegatedBy': delegatedBy,
    'delegatedByName': delegatedByName,
    'delegatedByButton': delegatedByButton,
    'delegatedAvatar': delegatedAvatar,
    'edited': edited,
    'trailing': trailing,
    'body': body,
    'searchMatch': searchMatch,
    'embedded': embedded,
    'attachments': attachments,
    'footer': footer,
    'toolbar': toolbar,
    'toolbarButton': toolbarButton,
  };
}

/// raft-ui recipe `messageItem` (`dist/components/message-item/message-item.recipe.mjs`, index.mjs:13656).
///
/// Used by: MessageItem, MessageItemAttachments, MessageItemAvatarSlot, MessageItemBody, MessageItemContent, MessageItemContinuationTime, MessageItemDelegatedAvatar, MessageItemDelegatedBy, MessageItemDelegatedByButton, MessageItemDelegatedByName, MessageItemEdited, MessageItemEmbedded, MessageItemFooter, MessageItemGutter, MessageItemHeader, MessageItemInlineStatus, MessageItemMeta, MessageItemSearchMatch, MessageItemSender, MessageItemSenderBadges, MessageItemSenderButton, MessageItemSenderGroup, MessageItemTime, MessageItemToolbar, MessageItemToolbarButton, MessageItemTrailing.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageItemRecipe {
  static const String recipeName = 'messageItem';
  static const List<String> slotNames = [
    'root',
    'gutter',
    'avatarSlot',
    'continuationTime',
    'content',
    'header',
    'senderGroup',
    'sender',
    'senderButton',
    'senderBadges',
    'meta',
    'time',
    'inlineStatus',
    'delegatedBy',
    'delegatedByName',
    'delegatedByButton',
    'delegatedAvatar',
    'edited',
    'trailing',
    'body',
    'searchMatch',
    'embedded',
    'attachments',
    'footer',
    'toolbar',
    'toolbarButton',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('compact', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftMessageItemRecipeStyle resolve({
    bool? compact,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([compact?.toString()], states, tokens);
    return RaftMessageItemRecipeStyle(
      root: s[0],
      gutter: s[1],
      avatarSlot: s[2],
      continuationTime: s[3],
      content: s[4],
      header: s[5],
      senderGroup: s[6],
      sender: s[7],
      senderButton: s[8],
      senderBadges: s[9],
      meta: s[10],
      time: s[11],
      inlineStatus: s[12],
      delegatedBy: s[13],
      delegatedByName: s[14],
      delegatedByButton: s[15],
      delegatedAvatar: s[16],
      edited: s[17],
      trailing: s[18],
      body: s[19],
      searchMatch: s[20],
      embedded: s[21],
      attachments: s[22],
      footer: s[23],
      toolbar: s[24],
      toolbarButton: s[25],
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
    [
      ..._classPrefix0,
      973,
      975,
      902,
      1834,
      1819,
      887,
      567,
      2259,
      1313,
      1821,
      1809,
      1810,
      1775,
      1776,
      2322,
      1463,
      1464,
    ],
    [2511, 2579, 2570, 2795],
    [2511, 2579, 2569, 1442, 2795, 1931, 394],
    [697, 2515, 2563, 2801, 2639, 2728, 1496, 2697, 2648],
    [199, 2188, 1443, 2667, 2679],
    [2060, 1442, 2188, 1925, 1507, 2327, 194, 1963, 1807, 1808],
    [1442, 2188, 1925, 1507, 2327, 1444, 2047, 111, 115, 110, 113, 114, 112],
    _classPrefix1,
    [..._classPrefix1, 1008, 1378, 2757, 1856],
    [1908, 2579, 1926, 1506],
    [2188, 2754, 2670, 2681],
    [2579, 2801, 1496, 2697, 2639, 2681],
    [2579, 2670, 2681],
    [1909, 1544, 1925, 2203, 2578, 2802, 1805, 1806, 1803, 1804, 2670, 2684],
    [2188, 2754],
    [2188, 2754, 1008, 1376, 2757, 1856, 2534, 2322, 1481],
    [2608, 1579, 2548, 2322, 922, 895, 1208, 1209, 2572, 1012],
    [2213, 2801, 2670, 2681],
    [697, 1427, 977, 2819, 1442, 1731, 1926, 2564, 74],
    [2806, 2565, 75, 2667, 2679, 2566],
    [686, 2548, 948, 2484, 2509, 987, 2703],
    [2188, 2219],
    [2626, 2219],
    [2218, 1442, 1450, 1926, 1507],
    [
      697,
      2811,
      1442,
      1926,
      2302,
      693,
      2726,
      2148,
      2517,
      1506,
      2328,
      2539,
      2336,
      927,
      2522,
      2526,
      2524,
      2576,
    ],
    [
      1908,
      2579,
      1926,
      1931,
      473,
      2602,
      2538,
      2147,
      2142,
      952,
      945,
      2335,
      2684,
      1841,
      702,
      1317,
      1179,
      2322,
      1481,
      477,
    ],
    [
      ..._classPrefix0,
      975,
      902,
      1834,
      1819,
      887,
      567,
      2259,
      1313,
      1821,
      1809,
      1810,
      1775,
      1776,
      2322,
      1463,
      1464,
      974,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1663,
    2511,
    1442,
    1729,
    1517,
    1836,
    1837,
    1486,
    1487,
    1822,
    1823,
    1835,
    1485,
    1820,
    2166,
    2477,
    2510,
  ];
  static const List<int> _classPrefix1 = [
    2188,
    2754,
    2704,
    1491,
    2679,
    2534,
    2322,
    1481,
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
      22,
      23,
      24,
      25,
    ],
    [
      26,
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
      22,
      23,
      24,
      25,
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
      22,
      23,
      24,
      25,
    ],
  ];
}
