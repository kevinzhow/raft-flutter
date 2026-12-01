import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart' as recipes;

import '../platform/system_bars.dart';

const _scaledHeaderPadding = RaftMetrics.fieldVerticalPadding;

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
    final t = RaftTokens.of(context);
    final recipe = RaftPanelHeaderRecipe(
      t,
      viewportHeight: MediaQuery.sizeOf(context).height,
      mobile: mobile,
      variant: variant,
    );
    final tile = t.option('pageHeader.icon', or: 'none') == 'tile';
    if (!tile && !mobile && variant == RaftPanelHeaderVariant.tasks) {
      return RaftPanelHeaderBar(
        key: const Key('page-header-surface'),
        title: title,
        background: background,
        subtitle: subtitle,
        inlineMeta: true,
        leftPadding: leftInset,
        bottomRule: bottomRule,
        actions: actions,
      );
    }
    if (mobile && variant == RaftPanelHeaderVariant.canonical) {
      return RaftPanelHeaderBar(
        title: title,
        background: background,
        subtitle: subtitle,
        onBack: onBack,
        backKey: backKey,
        backTooltip: backLabel,
        actions: actions,
      );
    }
    if (mobile) {
      return RaftMobileRootHeader(
        title: title,
        subtitle: subtitle,
        actions: actions,
      );
    }
    final canonical = variant == RaftPanelHeaderVariant.canonical;
    if (canonical) {
      return RaftPanelHeaderBar(
        key: const Key('page-header-surface'),
        title: title,
        background: background,
        subtitle: subtitle,
        leftPadding: leftInset,
        bottomRule: bottomRule,
        iconSlot: icon == null || !tile
            ? null
            : RaftPanelHeaderMutedTile(icon: icon!),
        actions: actions,
      );
    }
    final source = recipes.RaftPanelHeaderRecipe.resolve(
      states: recipes.RaftRecipeStates(
        {if (t.dark) recipes.RaftRecipeStates.dark},
        MediaQuery.sizeOf(context).width,
        MediaQuery.sizeOf(context).height,
      ),
      tokens: t.recipeTokens,
    );
    final titleStyle = canonical
        ? source.title.text(t.recipeTokens, base: RaftTypography.body(t))
        : recipe.title;
    final subtitleStyle = canonical
        ? source.meta.text(t.recipeTokens, base: RaftTypography.body(t))
        : recipe.subtitle;
    final gap = canonical
        ? RaftResourceMetrics.elegantHeaderGap
        : RaftLayoutMetrics.panelGap;
    final grows = RaftScaled.grows(context);
    final lines = grows ? null : 1;
    final clip = grows ? TextOverflow.clip : TextOverflow.ellipsis;
    final restingPadding = canonical && mobile
        ? RaftResourceMetrics.elegantMobileHeaderInset
        : EdgeInsets.symmetric(horizontal: RaftLayoutMetrics.panelInset);
    final header = Container(
      key: const Key('page-header-surface'),
      height: grows ? null : height,
      constraints: grows ? BoxConstraints(minHeight: height) : null,
      padding: grows
          ? restingPadding.copyWith(
              top: restingPadding.top < _scaledHeaderPadding
                  ? _scaledHeaderPadding
                  : restingPadding.top,
              bottom: restingPadding.bottom < _scaledHeaderPadding
                  ? _scaledHeaderPadding
                  : restingPadding.bottom,
            )
          : restingPadding,
      decoration: BoxDecoration(
        color: background ?? recipe.background,
        border: Border(
          bottom: canonical && mobile
              ? BorderSide(color: t.line)
              : recipe.border,
        ),
      ),
      child: Row(
        children: [
          if (!mobile && icon != null) ...[
            Container(
              width: RaftLayoutMetrics.panelIcon,
              height: RaftLayoutMetrics.panelIcon,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: iconBackground ?? recipe.iconBackground,
                border: Border.all(color: t.line, width: t.border),
                borderRadius: recipe.iconRadius,
              ),
              child: IconTheme.merge(
                data: IconThemeData(size: 18, color: t.ink),
                child: icon!,
              ),
            ),
            SizedBox(width: gap),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!canonical)
                  Text(
                    title,
                    maxLines: lines,
                    overflow: clip,
                    style: titleStyle,
                  ),
                if (canonical)
                  RaftCssText(
                    title,
                    maxLines: lines,
                    overflow: clip,
                    style: titleStyle,
                  ),
                if (canonical && subtitle != null && subtitle!.isNotEmpty)
                  const SizedBox(
                    height: RaftResourceMetrics.elegantHeaderMetaGap,
                  ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  canonical
                      ? RaftCssText(
                          subtitle,
                          maxLines: lines,
                          overflow: clip,
                          style: subtitleStyle,
                        )
                      : Text(
                          subtitle!,
                          maxLines: lines,
                          overflow: clip,
                          style: subtitleStyle,
                        ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
    return RaftStatusBarSource(color: recipe.background, child: header);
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
