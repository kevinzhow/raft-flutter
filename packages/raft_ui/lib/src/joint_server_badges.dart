import 'package:flutter/material.dart';

import 'indicators.dart';
import 'theme.dart';

const double _nameGap = 6;

class RaftJointServerBadges extends StatelessWidget {
  const RaftJointServerBadges({super.key, required this.labels});
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    return ClipRect(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          for (final label in labels)
            Flexible(
              child: RaftBadge(
                label: label,
                appearance: RaftBadgeRecipeAppearance.soft,
                variant: RaftBadgeRecipeVariant.information,
                fontFamily: t.monoFont,
                center: true,
              ),
            ),
        ],
      ),
    );
  }
}

class RaftMemberNameLine extends StatelessWidget {
  const RaftMemberNameLine({
    super.key,
    required this.name,
    required this.labels,
  });
  final Widget name;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return name;
    return LayoutBuilder(
      builder: (context, box) {
        final badges = RaftJointServerBadges(
          key: const ValueKey('member-server-badges'),
          labels: labels,
        );
        return Row(
          children: [
            Flexible(child: name),
            const SizedBox(width: _nameGap),
            box.hasBoundedWidth
                ? ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                    child: badges,
                  )
                : badges,
          ],
        );
      },
    );
  }
}
