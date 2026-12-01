import 'package:flutter/material.dart';

import 'design_primitives.dart' show RaftTypography;
import 'empty_state.dart' show raftEmptyStateMetrics;
import 'panel_layout.dart' show RaftCssText;
import 'system_inset.dart' show raftScrollPadding;
import 'theme.dart';

class RaftProductEmptyState extends StatelessWidget {
  const RaftProductEmptyState({
    super.key,
    required this.title,
    required this.icon,
    this.description,
    this.action,
    this.titleHeading = false,
  });

  final bool titleHeading;
  final String title;
  final String? description;
  final Widget? action;
  final Widget Function(BuildContext context, double size, Color color) icon;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final base = DefaultTextStyle.of(context).style;
    final m = raftEmptyStateMetrics(t);
    final contentMax = t.size('size.emptyContentMax', fallback: 384);
    final descriptionMax = t.size('size.emptyDescriptionMax', fallback: 300);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: m.inline,
          vertical: t.size('space.emptyBlock', fallback: 48),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: contentMax > 0 ? contentMax : double.infinity,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                key: const ValueKey('empty-state-icon'),
                child: icon(
                  context,
                  t.size('size.emptyGlyph', fallback: 36),
                  t.colors['foreground-hint']!,
                ),
              ),
              SizedBox(height: t.size('space.emptyIconAfter', fallback: 16)),
              Semantics(
                header: titleHeading,
                child: RaftCssText(
                  title,
                  key: const ValueKey('empty-state-title'),
                  textAlign: TextAlign.center,
                  style: RaftTypography.body(
                    t,
                    size: m.titleSize,
                    line: m.titleLine,
                    weight: FontWeight.w700,
                    color: t.colors['foreground-muted'],
                  ).copyWith(fontFamily: base.fontFamily),
                ),
              ),
              if (description != null) ...[
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: descriptionMax > 0
                        ? descriptionMax
                        : double.infinity,
                  ),
                  child: RaftCssText(
                    description!,
                    textAlign: TextAlign.center,
                    style: RaftTypography.body(
                      t,
                      size: m.bodySize,
                      line: m.bodyLine,
                      color: t.colors['foreground-hint'],
                    ).copyWith(fontFamily: base.fontFamily),
                  ),
                ),
              ],
              if (action != null)
                Padding(
                  padding: EdgeInsets.only(
                    top: t.size('space.emptyActionBefore', fallback: 20),
                  ),
                  child: action,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class RaftProductEmptyPanel extends StatelessWidget {
  const RaftProductEmptyPanel({
    super.key,
    required this.title,
    required this.icon,
    this.description,
    this.action,
    this.titleHeading = false,
    this.background,
  });

  final Color? background;
  final bool titleHeading;
  final String title;
  final String? description;
  final Widget? action;
  final Widget Function(BuildContext context, double size, Color color) icon;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return ColoredBox(
      color: background ?? (t.dark ? Colors.transparent : t.sidebar),
      child: Padding(
        padding: raftScrollPadding(context, const EdgeInsets.all(16)),
        child: SizedBox.expand(
          child: RaftProductEmptyState(
            title: title,
            description: description,
            action: action,
            titleHeading: titleHeading,
            icon: icon,
          ),
        ),
      ),
    );
  }
}
