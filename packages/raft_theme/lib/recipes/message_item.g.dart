// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageItem`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageItemRecipe].
class RaftMessageItemRecipeStyle {
  const RaftMessageItemRecipeStyle({
    required this.root, required this.gutter, required this.avatarSlot, required this.continuationTime,
    required this.content, required this.header, required this.senderGroup, required this.sender,
    required this.senderButton, required this.senderBadges, required this.meta, required this.time,
    required this.inlineStatus, required this.delegatedBy, required this.delegatedByName,
    required this.delegatedByButton, required this.delegatedAvatar, required this.edited,
    required this.trailing, required this.body, required this.searchMatch, required this.embedded,
    required this.attachments, required this.footer, required this.toolbar, required this.toolbarButton});
  final RaftSlotStyle
    root, gutter, avatarSlot, continuationTime, content, header, senderGroup, sender, senderButton,
    senderBadges, meta, time, inlineStatus, delegatedBy, delegatedByName, delegatedByButton, delegatedAvatar,
    edited, trailing, body, searchMatch, embedded, attachments, footer, toolbar, toolbarButton;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'gutter': gutter, 'avatarSlot': avatarSlot, 'continuationTime': continuationTime,
    'content': content, 'header': header, 'senderGroup': senderGroup, 'sender': sender,
    'senderButton': senderButton, 'senderBadges': senderBadges, 'meta': meta, 'time': time,
    'inlineStatus': inlineStatus, 'delegatedBy': delegatedBy, 'delegatedByName': delegatedByName,
    'delegatedByButton': delegatedByButton, 'delegatedAvatar': delegatedAvatar, 'edited': edited,
    'trailing': trailing, 'body': body, 'searchMatch': searchMatch, 'embedded': embedded,
    'attachments': attachments, 'footer': footer, 'toolbar': toolbar, 'toolbarButton': toolbarButton};
}

/// raft-ui recipe `messageItem` (`dist/components/message-item/message-item.recipe.mjs`, index.mjs:14016).
///
/// Used by: MessageItem, MessageItemAttachments, MessageItemAvatarSlot, MessageItemBody, MessageItemContent, MessageItemContinuationTime, MessageItemDelegatedAvatar, MessageItemDelegatedBy, MessageItemDelegatedByButton, MessageItemDelegatedByName, MessageItemEdited, MessageItemEmbedded, MessageItemFooter, MessageItemGutter, MessageItemHeader, MessageItemInlineStatus, MessageItemMeta, MessageItemSearchMatch, MessageItemSender, MessageItemSenderBadges, MessageItemSenderButton, MessageItemSenderGroup, MessageItemTime, MessageItemToolbar, MessageItemToolbarButton, MessageItemTrailing.
abstract final class RaftMessageItemRecipe {
  static const String recipeName = 'messageItem';
  static const List<String> slotNames = [
    'root', 'gutter', 'avatarSlot', 'continuationTime', 'content', 'header', 'senderGroup', 'sender',
    'senderButton', 'senderBadges', 'meta', 'time', 'inlineStatus', 'delegatedBy', 'delegatedByName',
    'delegatedByButton', 'delegatedAvatar', 'edited', 'trailing', 'body', 'searchMatch', 'embedded',
    'attachments', 'footer', 'toolbar', 'toolbarButton'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('compact', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageItemRecipeStyle resolve({
    bool? compact, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([compact?.toString()], states, tokens);
    return RaftMessageItemRecipeStyle(
      root: s[0], gutter: s[1], avatarSlot: s[2], continuationTime: s[3], content: s[4], header: s[5],
      senderGroup: s[6], sender: s[7], senderButton: s[8], senderBadges: s[9], meta: s[10], time: s[11],
      inlineStatus: s[12], delegatedBy: s[13], delegatedByName: s[14], delegatedByButton: s[15],
      delegatedAvatar: s[16], edited: s[17], trailing: s[18], body: s[19], searchMatch: s[20],
      embedded: s[21], attachments: s[22], footer: s[23], toolbar: s[24], toolbarButton: s[25]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 1021, 1023, 947, 1927, 1912, 930, 594, 2389, 1382, 1914, 1902, 1903, 1867, 1868, 2460, 1540, 1541],
    [2665, 2741, 2728, 2968],
    [2665, 2741, 2727, 1518, 2968, 2050, 420],
    [729, 2669, 2719, 2974, 2802, 2891, 1573, 2861, 2811],
    [216, 2310, 1519, 2831, 2843],
    [2184, 1518, 2310, 2044, 1585, 2465, 211, 2082, 1900, 1901],
    [1518, 2310, 2044, 1585, 2465, 1521, 2171, 117, 121, 116, 119, 120, 118],
    _classPrefix1,
    [..._classPrefix1, 1058, 1452, 2923, 1951],
    [2023, 2741, 2045, 1584],
    [2310, 2920, 2834, 2845],
    [2741, 2974, 1573, 2861, 2802, 2845],
    [2741, 2834, 2845],
    [2024, 1624, 2044, 2326, 2740, 2976, 1898, 1899, 1896, 1897, 2834, 2848],
    [2310, 2920],
    [2310, 2920, 1058, 1450, 2923, 1951, 2690, 2460, 1558],
    [2770, 1659, 2704, 2460, 968, 940, 1270, 1271, 2732, 1062],
    [2338, 2974, 2834, 2845],
    [729, 2028, 1025, 2993, 1518, 1823, 2045, 2720, 78],
    [2980, 2721, 79, 2831, 2843, 2724],
    [718, 2704, 996, 2637, 2662, 1035, 2722, 2867],
    [2310, 2346],
    [2788, 2346],
    [2345, 1518, 1527, 2045, 1585],
    [729, 2985, 1518, 2045, 2434, 725, 595, 2212, 2892, 1441, 2671, 1584, 2466, 2695, 2476, 973, 2677, 2681, 2679, 2736],
    [2023, 2741, 2045, 2050, 499, 2764, 2694, 2270, 2266, 1000, 993, 2475, 2848, 1936, 735, 1386, 1241, 2460, 1558, 503],
    [..._classPrefix0, 1023, 947, 1927, 1912, 930, 594, 2389, 1382, 1914, 1902, 1903, 1867, 1868, 2460, 1540, 1541, 1022, 596],
  ];
  static const List<int> _classPrefix0 = [1750, 2665, 1518, 1821, 1595, 1929, 1930, 1563, 1564, 1915, 1916, 1928, 1562, 1913, 2288, 2630, 2663];
  static const List<int> _classPrefix1 = [2310, 2920, 2868, 1568, 2843, 2690, 2460, 1558];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
    [26, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
  ];
}
