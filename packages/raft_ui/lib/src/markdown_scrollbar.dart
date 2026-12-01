import 'package:flutter/cupertino.dart' show CupertinoScrollbar;
import 'package:flutter/material.dart';

import 'interaction.dart';

Widget buildMarkdownScrollbar(
  BuildContext context,
  ScrollController controller,
  Widget child,
  bool? thumbVisibility,
) {
  final touch = RaftInteraction.of(context).touch;
  final cupertinoTouch =
      touch && Theme.of(context).platform == TargetPlatform.iOS;
  final scrollChild = MediaQuery(data: MediaQuery.of(context), child: child);
  return MediaQuery.removePadding(
    context: context,
    removeLeft: true,
    removeTop: true,
    removeRight: true,
    removeBottom: true,
    child: ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: cupertinoTouch
          // ds-allow: platform scrollbar chrome, using Cupertino idle paint
          ? RawScrollbar(
              controller: controller,
              interactive: false,
              thumbVisibility: thumbVisibility ?? false,
              padding: EdgeInsets.zero,
              crossAxisMargin: 0,
              mainAxisMargin: 3,
              thickness: CupertinoScrollbar.defaultThickness,
              radius: CupertinoScrollbar.defaultRadius,
              minThumbLength: 36,
              minOverscrollLength: 8,
              fadeDuration: const Duration(milliseconds: 250),
              timeToFade: const Duration(milliseconds: 1200),
              thumbColor: Theme.of(context).brightness == Brightness.dark
                  // ds-allow: Flutter 3.47.8 Cupertino scrollbar's native idle dark color.
                  ? const Color(0x80ffffff)
                  // ds-allow: Flutter 3.47.8 Cupertino scrollbar's native idle light color.
                  : const Color(0x59000000),
              child: scrollChild,
            )
          : Scrollbar(
              controller: controller,
              interactive: !touch,
              thumbVisibility: thumbVisibility,
              child: scrollChild,
            ),
    ),
  );
}
