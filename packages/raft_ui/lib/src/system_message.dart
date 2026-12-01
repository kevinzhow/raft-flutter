import 'package:flutter/material.dart';

import 'icons.dart';
import 'message_read_faces.dart';
import 'message_rule_row.dart';
import 'recipe_surface.dart';
import 'recipes/message_system.g.dart';
import 'theme.dart';
import 'tooltip.dart';

class _SystemGroupScope extends InheritedWidget {
  const _SystemGroupScope({required super.child});
  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SystemGroupScope>() != null;
  @override
  bool updateShouldNotify(_SystemGroupScope oldWidget) => false;
}

class RaftSystemMessage extends StatelessWidget {
  const RaftSystemMessage({
    super.key,
    required this.content,
    required this.timestamp,
    this.tooltip,
  });
  final String content, timestamp;
  final String? tooltip;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    final recipe = RaftMessageSystemRecipe.resolve(
      tokens: tokens,
      states: t.recipeStates(responsive: true),
    );
    final base = recipe.systemRoot.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final gap = recipe.systemRoot.columnGap ?? 8;
    final timeStyle = recipe.systemTime.text(tokens, base: base);
    final contentStyle = recipe.systemContent.text(tokens, base: base);
    final inGroup = _SystemGroupScope.of(context);
    return Padding(
      padding: inGroup
          ? recipe.systemRoot.padding.copyWith(top: 4, bottom: 6)
          : recipe.systemRoot.padding,
      child: RaftMessageRuleRow(
        gap: gap,
        ruleColor: t.colors['line-hairline']!,
        beforeKey: const ValueKey('system-message-rule-before'),
        afterKey: const ValueKey('system-message-rule-after'),
        naturalWidth:
            raftMessageTextWidth(context, timestamp, timeStyle) +
            gap +
            raftMessageTextWidth(context, content, contentStyle),
        child: Row(
          children: [
            Text(timestamp, style: timeStyle),
            SizedBox(width: gap),
            Flexible(
              child: RaftTooltip(
                message: tooltip ?? content,
                onlyWhenTruncated: tooltip == null,
                child: Text(
                  content,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: contentStyle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RaftSystemMessageGroup extends StatelessWidget {
  const RaftSystemMessageGroup({
    super.key,
    required this.summary,
    required this.expanded,
    required this.onToggle,
    required this.children,
    this.toggleKey,
    this.trailing,
  });
  final String summary;
  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  final Key? toggleKey;
  final Widget? trailing;

  static bool containsExpandedRows(BuildContext context) =>
      _SystemGroupScope.of(context);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final recipe = RaftMessageSystemRecipe.resolve(
      tokens: tokens,
      states: t.recipeStates(),
    );
    final label = recipe.systemGroupDisclosure.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final chevron = recipe.systemGroupChevron;
    return Padding(
      padding: recipe.systemGroup.margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _trailing(
            Padding(
              padding: recipe.systemGroupHeader.padding,
              child: Center(
                child: RaftTooltip(
                  message: summary,
                  onlyWhenTruncated: true,
                  child: GestureDetector(
                    key: toggleKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggle,
                    child: Semantics(
                      button: true,
                      expanded: expanded,
                      child: Padding(
                        padding: recipe.systemGroupDisclosure.padding,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                summary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: label,
                              ),
                            ),
                            SizedBox(
                              width:
                                  recipe.systemGroupDisclosure.columnGap ?? 6,
                            ),
                            RotatedBox(
                              quarterTurns: expanded ? 3 : 1,
                              child: RaftIcon(
                                RaftGlyph.chevronRight,
                                size: chevron.width ?? 12,
                                color: chevron.textStyle(tokens).color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (expanded)
            _SystemGroupScope(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
            ),
        ],
      ),
    );
  }

  Widget _trailing(Widget header) => trailing == null
      ? header
      : RaftMessageSystemTrailing(trailing: trailing!, child: header);
}
