// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `notificationCenter`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `viewport` axis of `notificationCenter` (default `desktop`).
enum RaftNotificationCenterRecipeViewport {
  desktop('desktop'),
  mobile('mobile');

  const RaftNotificationCenterRecipeViewport(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `notificationCenter` (default `md`).
enum RaftNotificationCenterRecipeSize {
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftNotificationCenterRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `status` axis of `notificationCenter` (default `info`).
enum RaftNotificationCenterRecipeStatus {
  error('error'),
  warning('warning'),
  info('info'),
  success('success');

  const RaftNotificationCenterRecipeStatus(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftNotificationCenterRecipe].
class RaftNotificationCenterRecipeStyle {
  const RaftNotificationCenterRecipeStyle({
    required this.trigger,
    required this.triggerIcon,
    required this.triggerBell,
    required this.triggerDot,
    required this.popup,
    required this.header,
    required this.title,
    required this.count,
    required this.scroller,
    required this.list,
    required this.item,
    required this.itemRow,
    required this.itemIcon,
    required this.itemContent,
    required this.itemTitle,
    required this.itemBody,
    required this.itemActions,
    required this.actionButton,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `triggerIcon`.
  final RaftSlotStyle triggerIcon;

  /// Slot `triggerBell`.
  final RaftSlotStyle triggerBell;

  /// Slot `triggerDot`.
  final RaftSlotStyle triggerDot;

  /// Slot `popup`.
  final RaftSlotStyle popup;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `count`.
  final RaftSlotStyle count;

  /// Slot `scroller`.
  final RaftSlotStyle scroller;

  /// Slot `list`.
  final RaftSlotStyle list;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `itemRow`.
  final RaftSlotStyle itemRow;

  /// Slot `itemIcon`.
  final RaftSlotStyle itemIcon;

  /// Slot `itemContent`.
  final RaftSlotStyle itemContent;

  /// Slot `itemTitle`.
  final RaftSlotStyle itemTitle;

  /// Slot `itemBody`.
  final RaftSlotStyle itemBody;

  /// Slot `itemActions`.
  final RaftSlotStyle itemActions;

  /// Slot `actionButton`.
  final RaftSlotStyle actionButton;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'triggerIcon': triggerIcon,
    'triggerBell': triggerBell,
    'triggerDot': triggerDot,
    'popup': popup,
    'header': header,
    'title': title,
    'count': count,
    'scroller': scroller,
    'list': list,
    'item': item,
    'itemRow': itemRow,
    'itemIcon': itemIcon,
    'itemContent': itemContent,
    'itemTitle': itemTitle,
    'itemBody': itemBody,
    'itemActions': itemActions,
    'actionButton': actionButton,
  };
}

/// raft-ui recipe `notificationCenter` (`dist/components/notification-center/notification-center.mjs`, index.mjs:19208).
///
/// Used by: NotificationCenterActionButton, NotificationCenterCount, NotificationCenterHeader, NotificationCenterItem, NotificationCenterItemActions, NotificationCenterItemBody, NotificationCenterItemContent, NotificationCenterItemIcon, NotificationCenterItemRow, NotificationCenterItemTitle, NotificationCenterList, NotificationCenterPopup, NotificationCenterScroller, NotificationCenterTitle, NotificationCenterTrigger.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftNotificationCenterRecipe {
  static const String recipeName = 'notificationCenter';
  static const List<String> slotNames = [
    'trigger',
    'triggerIcon',
    'triggerBell',
    'triggerDot',
    'popup',
    'header',
    'title',
    'count',
    'scroller',
    'list',
    'item',
    'itemRow',
    'itemIcon',
    'itemContent',
    'itemTitle',
    'itemBody',
    'itemActions',
    'actionButton',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('viewport', ['desktop', 'mobile'], 'desktop', false),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false),
    RaftRecipeAxis('read', ['true', 'false'], 'false', false),
    RaftRecipeAxis(
      'status',
      ['error', 'warning', 'info', 'success'],
      'info',
      false,
    ),
  ];

  static RaftNotificationCenterRecipeStyle resolve({
    RaftNotificationCenterRecipeViewport? viewport,
    RaftNotificationCenterRecipeSize? size,
    bool? read,
    RaftNotificationCenterRecipeStatus? status,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [viewport?.css, size?.css, read?.toString(), status?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftNotificationCenterRecipeStyle(
      trigger: s[0],
      triggerIcon: s[1],
      triggerBell: s[2],
      triggerDot: s[3],
      popup: s[4],
      header: s[5],
      title: s[6],
      count: s[7],
      scroller: s[8],
      list: s[9],
      item: s[10],
      itemRow: s[11],
      itemIcon: s[12],
      itemContent: s[13],
      itemTitle: s[14],
      itemBody: s[15],
      itemActions: s[16],
      actionButton: s[17],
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
      2484,
      1879,
      2559,
      1897,
      1902,
      2303,
      2310,
      2513,
      942,
      964,
      934,
      2654,
      2533,
      2297,
      1816,
      696,
      1300,
      1464,
      476,
      470,
    ],
    [2484, 1879, 2569, 1897, 1902],
    [2569, 2549, 2642],
    [2395, 691, 2691, 2489],
    [1425, 1429, 2302, 2512, 916, 2648, 2546, 2495, 2499, 2765, 1686],
    [1425, 1897, 2456, 2148, 1491, 943, 955, 2463, 260, 262],
    [1481, 2659, 2648],
    [2179, 1479, 2666, 2650],
    [2145, 1426],
    [],
    [
      1645,
      2484,
      2456,
      2470,
      850,
      811,
      861,
      852,
      846,
      839,
      826,
      824,
      2249,
      1790,
      2279,
    ],
    [1425, 1899, 1493],
    [1425, 2549, 1897, 1902, 2189, 2579, 2513, 484, 936, 2648],
    [2163, 1426],
    [2784, 1481, 2672, 1474, 2648, 1604, 1605],
    [2190, 2784, 1933, 1481, 2637, 2653],
    [1425, 1897, 2193, 2178, 1433, 1906, 1491],
    [1425, 2549, 1897, 1902, 2189, 2579, 2513, 484, 908, 2648],
    [1425, 2549, 1897, 1902, 2189, 2579, 2513, 896, 2653, 484],
    [
      1645,
      2484,
      2456,
      2470,
      850,
      811,
      861,
      852,
      846,
      839,
      826,
      824,
      2249,
      1790,
      2410,
      747,
      723,
      756,
      748,
      754,
      750,
      725,
      727,
      724,
    ],
    [1425, 1429, 2302, 2512, 916, 2648, 2546, 2495, 2499, 2765, 1689],
    [1425, 1429, 2302, 2512, 916, 2648, 2546, 2495, 2499, 2765, 1692],
    [1425, 1429, 2302, 2512, 916, 2648, 2546, 2495, 2499, 2772, 1686],
    [1425, 1429, 2302, 2512, 916, 2648, 2546, 2495, 2499, 2772, 1689],
    [1425, 1429, 2302, 2512, 916, 2648, 2546, 2495, 2499, 2772, 1692],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 19, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 19, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 10, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 10, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 19, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 20, 5, 6, 7, 8, 9, 19, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 10, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 10, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 19, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 21, 5, 6, 7, 8, 9, 19, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 10, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 10, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 19, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 22, 5, 6, 7, 8, 9, 19, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 10, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 10, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 19, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 23, 5, 6, 7, 8, 9, 19, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 10, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 10, 11, 18, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 19, 11, 12, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 19, 11, 17, 13, 14, 15, 16, 9],
    [0, 1, 2, 3, 24, 5, 6, 7, 8, 9, 19, 11, 18, 13, 14, 15, 16, 9],
  ];
}
