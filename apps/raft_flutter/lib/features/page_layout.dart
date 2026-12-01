import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../platform/system_bars.dart';

double raftPageHeaderHeight(BuildContext context) =>
    RaftLayoutMetrics.shellHeaderHeight(
      RaftTokens.of(context),
      MediaQuery.sizeOf(context).height,
    );

class RaftPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const RaftPageHeader({
    super.key,
    required this.title,
    required this.height,
    this.subtitle,
    this.icon,
    this.onBack,
    this.backKey,
    this.backLabel = 'Back',
    this.actions = const [],
    this.mobile = false,
    this.variant = RaftPanelHeaderVariant.canonical,
    this.leftInset,
    this.bottomRule = false,
    this.iconBackground,
    this.background,
  });

  final double? leftInset;
  final bool bottomRule;

  final Color? iconBackground;

  final Color? background;
  final String title;
  final String? subtitle;
  final Widget? icon;

  final VoidCallback? onBack;
  final Key? backKey;
  final String backLabel;
  final List<Widget> actions;
  final double height;
  final bool mobile;
  final RaftPanelHeaderVariant variant;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    if (mobile) {
      return switch (variant) {
        RaftPanelHeaderVariant.canonical => RaftPanelHeaderBar(
          title: title,
          background: background,
          subtitle: subtitle,
          onBack: onBack,
          backKey: backKey,
          backTooltip: backLabel,
          actions: actions,
        ),
        RaftPanelHeaderVariant.tasks => RaftMobileRootHeader(
          title: title,
          subtitle: subtitle,
          actions: actions,
        ),
      };
    }
    return RaftPanelHeaderBar(
      key: const Key('page-header-surface'),
      title: title,
      background: background,
      subtitle: subtitle,
      inlineMeta: variant == RaftPanelHeaderVariant.tasks,
      leftPadding: leftInset,
      bottomRule: bottomRule,
      actions: actions,
    );
  }
}

PreferredSizeWidget raftPageAppBar(
  BuildContext context, {
  required String title,
  List<Widget> actions = const [],
}) {
  if (MediaQuery.sizeOf(context).width >= RaftLayoutMetrics.desktopBreakpoint) {
    // ds-allow: Native Scaffold AppBar preserves desktop sizing and automatic route Back.
    return AppBar(title: Text(title), actions: actions);
  }
  final navigator = Navigator.of(context);
  return PreferredSize(
    preferredSize: Size.fromHeight(raftPageHeaderHeight(context)),
    child: RaftSystemBarSurface(
      statusBarFallback: RaftTokens.of(context).panel,
      // ds-allow: Native Scaffold appBar ink host and safe-area background; raft_ui owns the header content.
      child: Material(
        color: RaftTokens.of(context).panel,
        child: SafeArea(
          bottom: false,
          child: RaftPanelHeaderBar(
            title: title,
            onBack: navigator.canPop() ? () => navigator.maybePop() : null,
            actions: actions,
          ),
        ),
      ),
    ),
  );
}
