import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

const double _inset = 16;

class ActivityLoadFailed extends StatelessWidget {
  const ActivityLoadFailed({
    super.key,
    required this.onRetry,
    this.unavailable = false,
  });

  final VoidCallback onRetry;
  final bool unavailable;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topStart,
    child: Padding(
      padding: const EdgeInsets.all(_inset),
      child: RaftBanner(
        status: RaftBannerRecipeStatus.warning,
        glyph: RaftGlyph.triangleAlert,
        description: raftText(
          context,
          unavailable
              ? 'Activity is temporarily unavailable.'
              : "Couldn't load Activity.",
        ),
        action: RaftButton(
          label: raftText(context, 'Retry'),
          uiVariant: RaftButtonVariant.standard,
          uiSize: RaftButtonSize.md,
          onPressed: onRetry,
        ),
      ),
    ),
  );
}
