import 'raft/button.dart';

import 'package:flutter/material.dart';

import 'raft/ui_tokens.dart';
import 'status_bar.dart';
import 'text_scaling.dart' show RaftScaled;
import 'theme.dart';
import 'localization.dart';

class RaftMobilePageHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const RaftMobilePageHeader({
    super.key,
    required this.title,
    this.leading,
    this.onBack,
    this.backKey,
    this.backLabel = 'Back',
    this.actions = const [],
    this.background,
    this.border,
    this.headerHeight,
    this.inset = 16,
  });

  final Widget title;
  final Widget? leading;
  final VoidCallback? onBack;
  final Key? backKey;
  final String backLabel;
  final List<Widget> actions;
  final Color? background;
  final BorderSide? border;

  final double? headerHeight;

  final double inset;

  static const height = 56.0;
  static const actionExtent = 48.0;

  static BorderSide defaultBorder(RaftTokens t) => BorderSide(
    color: t.ui.lineSeam,
    width: t.size('stroke.rule', fallback: 1),
  );

  @override
  Size get preferredSize => Size.fromHeight(headerHeight ?? height);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftStatusBarSource(
      color: background ?? t.panel,
      child: Container(
        height: RaftScaled.grows(context) ? null : headerHeight ?? height,
        constraints: RaftScaled.grows(context)
            ? BoxConstraints(minHeight: headerHeight ?? height)
            : null,
        padding: EdgeInsets.symmetric(horizontal: inset - 8),
        decoration: BoxDecoration(
          color: background ?? t.panel,
          border: Border(bottom: border ?? defaultBorder(t)),
        ),
        child: Row(
          children: [
            if (onBack != null || leading != null) ...[
              SizedBox.square(
                dimension: actionExtent,
                child: onBack != null
                    ? RaftMobileBackButton(
                        key: backKey,
                        onPressed: onBack,
                        tooltip: backLabel,
                      )
                    : Center(child: leading),
              ),
              const SizedBox(width: 8),
            ] else
              const SizedBox(width: 8),
            Expanded(child: Semantics(header: true, child: title)),
            for (final action in actions)
              action is RaftWideHeaderAction
                  ? SizedBox(
                      height: actionExtent,
                      child: Center(child: action),
                    )
                  : SizedBox.square(
                      dimension: actionExtent,
                      child: Center(child: action),
                    ),
          ],
        ),
      ),
    );
  }
}

class RaftWideHeaderAction extends StatelessWidget {
  const RaftWideHeaderAction({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

class RaftMobileBackButton extends StatelessWidget {
  const RaftMobileBackButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Back',
  });
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) => RaftButton.iconAction(
    onPressed: onPressed,
    tooltip: raftText(context, tooltip),
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    padding: EdgeInsets.zero,
    icon: const BackButtonIcon(),
  );
}
