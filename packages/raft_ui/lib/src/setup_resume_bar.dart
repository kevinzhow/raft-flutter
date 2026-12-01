import 'package:flutter/material.dart';

import 'components.dart';
import 'design_primitives.dart';
import 'localization.dart';
import 'recipes/button_variants.g.dart';
import 'theme.dart';
import 'system_inset.dart';

class RaftSetupResumeBar extends StatelessWidget {
  const RaftSetupResumeBar({
    super.key,
    required this.onResume,
    this.loading = false,
  });
  final VoidCallback onResume;

  final bool loading;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final foreground = t.strong;
    final bar = Container(
      key: const ValueKey('server-setup-resume-bar'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: t.semantic.primarySoft,
        border: Border.all(color: t.semantic.lineMuted, width: t.border),
        borderRadius: BorderRadius.circular(8),
        boxShadow: t.themeShadows.md.paintOrder,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          Text(
            raftText(context, 'Your server is not set up yet.'),
            style: RaftTypography.heading(
              t,
              size: 14,
              line: 20,
              color: foreground,
            ),
          ),
          RaftButton(
            key: const ValueKey('server-setup-resume'),
            label: raftText(context, loading ? 'Opening…' : 'Resume setup'),
            variant: RaftControlVariant.outline,
            size: RaftButtonRecipeSize.md,
            onPressed: loading ? null : onResume,
          ),
        ],
      ),
    );
    return Material(
      type: MaterialType.transparency,
      child: RaftBottomInsetSurface(
        avoidKeyboard: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SizedBox(width: double.infinity, child: bar),
          ),
        ),
      ),
    );
  }
}
