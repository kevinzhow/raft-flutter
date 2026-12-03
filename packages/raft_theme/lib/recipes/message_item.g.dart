// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageItem`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `messageItem` (`dist/components/message-item/message-item.recipe.mjs`, index.mjs:12866).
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

  static RaftMessageItemRecipeStyle resolve({
    bool? compact,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [compact?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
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
    [
      1642,
      2484,
      1425,
      1706,
      1493,
      1812,
      1813,
      1469,
      1470,
      1798,
      1799,
      1811,
      1468,
      1796,
      2145,
      2452,
      2483,
      962,
      964,
      891,
      1810,
      1795,
      876,
      563,
      2233,
      1297,
      1797,
      1786,
      1787,
      1752,
      1753,
      2297,
      1446,
      1447,
    ],
    [2484, 2549, 2540, 2764],
    [2484, 2549, 2539, 1425, 2764, 1902, 391],
    [691, 2488, 2533, 2779, 2606, 2696, 1479, 2666, 2615],
    [192, 2163, 1426, 2635, 2648],
    [2034, 1425, 2163, 1896, 1490, 2302, 187, 1940, 1784, 1785],
    [1425, 2163, 1896, 1490, 2302, 1427, 2021, 108, 112, 107, 110, 111, 109],
    _classList7,
    [..._classList7, 997, 1362, 2734, 1832],
    [1879, 2549, 1897, 1489],
    [2163, 2731, 2638, 2650],
    [2549, 2779, 1479, 2666, 2606, 2650],
    [2549, 2638, 2650],
    [1880, 1526, 1896, 2177, 2548, 2780, 1782, 1783, 1780, 1781, 2638, 2653],
    [2163, 2731],
    [2163, 2731, 997, 1360, 2734, 1832, 2507, 2297, 1464],
    [2577, 1560, 2521, 2297, 911, 884, 1194, 1195, 2542, 1001],
    [2187, 2779, 2638, 2650],
    [691, 1411, 966, 2797, 1425, 1708, 1897, 2534, 74],
    [2784, 2535, 75, 2635, 2648, 2536],
    [680, 2521, 937, 2459, 2482, 976, 2671],
    [2163, 2193],
    [2593, 2193],
    [2192, 1425, 1433, 1897, 1490],
    [
      691,
      2789,
      1425,
      1897,
      2277,
      687,
      2694,
      2129,
      2490,
      1489,
      2303,
      2512,
      2311,
      916,
      2495,
      2499,
      2497,
      2546,
    ],
    [
      1879,
      2549,
      1897,
      1902,
      470,
      2571,
      2511,
      2128,
      2123,
      941,
      934,
      2310,
      2653,
      1817,
      697,
      1301,
      1167,
      2297,
      1464,
      474,
    ],
    [
      1642,
      2484,
      1425,
      1706,
      1493,
      1812,
      1813,
      1469,
      1470,
      1798,
      1799,
      1811,
      1468,
      1796,
      2145,
      2452,
      2483,
      964,
      891,
      1810,
      1795,
      876,
      563,
      2233,
      1297,
      1797,
      1786,
      1787,
      1752,
      1753,
      2297,
      1446,
      1447,
      963,
    ],
  ];
  static const List<int> _classList7 = [
    2163,
    2731,
    2672,
    1474,
    2648,
    2507,
    2297,
    1464,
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
