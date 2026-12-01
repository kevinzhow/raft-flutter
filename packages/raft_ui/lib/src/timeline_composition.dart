import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'theme.dart' show RaftTokens;

enum RaftTimelineSparseAnchor { top, bottom }

enum RaftTimelineHost { chatPanel, threadPanel }

@immutable
class RaftTimelineCompositionRecipe {
  const RaftTimelineCompositionRecipe();
  RaftTimelineSparseAnchor anchorFor(RaftTimelineHost host) =>
      host == RaftTimelineHost.chatPanel
      ? RaftTimelineSparseAnchor.bottom
      : RaftTimelineSparseAnchor.top;
  bool emitsDayDivider(RaftTimelineHost host) =>
      host == RaftTimelineHost.chatPanel;
  EdgeInsets get messageInset => const EdgeInsets.symmetric(horizontal: 12);

  EdgeInsets messageInsetFor(double viewportWidth, {bool desktop = false}) =>
      desktop && viewportWidth >= 768
      ? const EdgeInsets.symmetric(horizontal: 8)
      : messageInset;

  EdgeInsets messageInsetOf(BuildContext context) {
    final tokens = RaftTokens.of(context);
    return messageInsetFor(tokens.viewportWidth ?? 0, desktop: tokens.desktop);
  }

  double get sentinelExtent => 1;
  EdgeInsets get channelHeaderInset =>
      const EdgeInsets.only(left: 12, right: 12, top: 12);
  EdgeInsets get footerInset =>
      const EdgeInsets.only(left: 12, right: 12, bottom: 12);
  double get footerTailExtent => 12;

  List<Widget> centeredSlivers({
    List<Widget> header = const [],
    required Widget history,
    required Widget forward,
    Widget? footer,
    bool reserveSentinels = true,
  }) => [
    ...header,
    if (reserveSentinels)
      SliverToBoxAdapter(child: SizedBox(height: sentinelExtent)),
    history,
    forward,
    if (reserveSentinels)
      SliverToBoxAdapter(child: SizedBox(height: sentinelExtent)),
    if (footer != null) SliverToBoxAdapter(child: footer),
  ];

  double leadingSpace({
    required RaftTimelineSparseAnchor anchor,
    required double viewportExtent,
    required double precedingExtent,
    required double tailExtent,
  }) => anchor == RaftTimelineSparseAnchor.top
      ? 0
      : math.max(0, viewportExtent - precedingExtent - tailExtent);
}

class RaftTimelineFooter extends StatelessWidget {
  const RaftTimelineFooter({
    super.key,
    this.loadingNewer,
    this.aboveComposer = false,
  });
  final Widget? loadingNewer;
  final bool aboveComposer;
  @override
  Widget build(BuildContext context) {
    const recipe = RaftTimelineCompositionRecipe();
    return Padding(
      padding: aboveComposer
          ? recipe.footerInset.copyWith(
              bottom: recipe.footerInset.bottom - recipe.sentinelExtent,
            )
          : recipe.footerInset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loadingNewer != null) loadingNewer!,
          if (!aboveComposer) SizedBox(height: recipe.footerTailExtent),
        ],
      ),
    );
  }
}
