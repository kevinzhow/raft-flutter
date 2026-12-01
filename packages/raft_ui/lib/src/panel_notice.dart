import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/widgets.dart';

import 'recipe_surface.dart';
import 'recipes/panel_notice.g.dart';
import 'recipes/recipe_runtime.dart' show RaftRecipeStates;
import 'theme.dart';
import 'viewport_breakpoints.dart';

export 'recipes/panel_notice.g.dart' show RaftPanelNoticeRecipeStatus;

class RaftPanelNotice extends StatelessWidget {
  const RaftPanelNotice({
    super.key,
    required this.content,
    this.status = RaftPanelNoticeRecipeStatus.warning,
    this.leading,
    this.actions = const [],
  });

  final RaftPanelNoticeRecipeStatus status;
  final Widget? leading;

  final Widget Function(BuildContext context, TextStyle style) content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final recipe = RaftPanelNoticeRecipe.resolve(
      status: status,
      states: RaftRecipeStates({
        if (t.dark) RaftRecipeStates.dark,
      }, raftBreakpointWidth(context)),
      tokens: tokens,
    );
    final style = recipe.root.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final lineHeight = MediaQuery.textScalerOf(context)
        .scale((style.fontSize ?? 14) * (style.height ?? 20 / 14));
    final gap = recipe.root.columnGap ?? 10;
    return Semantics(
      liveRegion: true,
      container: true,
      child: RaftRecipeBox(
        style: recipe.root,
        tokens: tokens,
        width: double.infinity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading != null) ...[leading!, SizedBox(width: gap)],
            Expanded(child: content(context, style)),
            if (actions.isNotEmpty) ...[
              SizedBox(width: gap),
              SizedBox(
                height: lineHeight,
                child: OverflowBox(
                  fit: OverflowBoxFit.deferToChild,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: recipe.actions.columnGap ?? 12,
                    children: actions,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
