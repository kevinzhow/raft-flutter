// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageItem`.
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

/// raft-ui recipe `messageItem` (`dist/components/message-item/message-item.recipe.mjs`, index.mjs:14021).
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
    [..._classPrefix0, 1025, 1027, 951, 1931, 1916, 934, 596, 2393, 1386, 1918, 1906, 1907, 1871, 1872, 2464, 1544, 1545],
    [2672, 2748, 2735, 2975],
    [2672, 2748, 2734, 1522, 2975, 2054, 422],
    [733, 2676, 2726, 2981, 2809, 2898, 1577, 2868, 2818],
    [217, 2314, 1523, 2838, 2850],
    [2188, 1522, 2314, 2048, 1589, 2469, 212, 2086, 1904, 1905],
    [1522, 2314, 2048, 1589, 2469, 1525, 2175, 118, 122, 117, 120, 121, 119],
    _classPrefix1,
    [..._classPrefix1, 1062, 1456, 2930, 1955],
    [2027, 2748, 2049, 1588],
    [2314, 2927, 2841, 2852],
    [2748, 2981, 1577, 2868, 2809, 2852],
    [2748, 2841, 2852],
    [2028, 1628, 2048, 2330, 2747, 2983, 1902, 1903, 1900, 1901, 2841, 2855],
    [2314, 2927],
    [2314, 2927, 1062, 1454, 2930, 1955, 2697, 2464, 1562],
    [2777, 1663, 2711, 2464, 972, 944, 1274, 1275, 2739, 1066],
    [2342, 2981, 2841, 2852],
    [733, 2032, 1029, 3000, 1522, 1827, 2049, 2727, 78],
    [2987, 2728, 79, 2838, 2850, 2731],
    [722, 2711, 1000, 2644, 2669, 1039, 2729, 2874],
    [2314, 2350],
    [2795, 2350],
    [2349, 1522, 1531, 2049, 1589],
    [733, 2992, 1522, 2049, 2438, 729, 597, 2216, 2899, 1445, 2678, 1588, 2470, 2702, 2480, 977, 2684, 2688, 2686, 2743],
    [2027, 2748, 2049, 2054, 501, 2771, 2701, 2274, 2270, 1004, 997, 2479, 2855, 1940, 739, 1390, 1245, 2464, 1562, 505],
    [..._classPrefix0, 1027, 951, 1931, 1916, 934, 596, 2393, 1386, 1918, 1906, 1907, 1871, 1872, 2464, 1544, 1545, 1026, 598],
  ];
  static const List<int> _classPrefix0 = [1754, 2672, 1522, 1825, 1599, 1933, 1934, 1567, 1568, 1919, 1920, 1932, 1566, 1917, 2292, 2637, 2670];
  static const List<int> _classPrefix1 = [2314, 2927, 2875, 1572, 2850, 2697, 2464, 1562];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
    [26, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
  ];
}
