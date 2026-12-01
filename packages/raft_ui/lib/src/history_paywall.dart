import 'package:flutter/material.dart';

import 'card.dart';
import 'card_parts.dart';
import 'chat_composition.dart' show RaftConversationDateHeader;
import 'icons.dart';
import 'inline_thread_surface.dart';
import 'message_row_recipe.dart';
import 'raft/button.dart';
import 'recipe_surface.dart';
import 'recipes/message_list.g.dart' show RaftMessageListRecipe;
import 'theme.dart';

@immutable
class RaftHiddenMessagePreview {
  const RaftHiddenMessagePreview({
    required this.id,
    required this.author,
    required this.timestamp,
    required this.text,
    this.avatar,
  });

  final String id, author, timestamp;

  final String text;
  final Widget? avatar;
}

@immutable
class RaftHiddenTargetReplies {
  const RaftHiddenTargetReplies({
    required this.summary,
    required this.reply,
    required this.semanticLabel,
    required this.onOpen,
  });

  final String summary, semanticLabel;
  final RaftInlineReply reply;
  final VoidCallback onOpen;
}

class RaftHistoryPaywall extends StatelessWidget {
  const RaftHistoryPaywall({
    super.key,
    required this.title,
    required this.description,
    required this.upgradeLabel,
    required this.onUpgrade,
    this.glimpse = const [],
    this.target,
    this.before = const [],
    this.after = const [],
    this.targetReplies,
    this.noRecentLabel,
    this.recentDividerLabel,
    this.fill = false,
    this.inset = false,
  });

  final String title, description, upgradeLabel;
  final VoidCallback onUpgrade;
  final List<RaftHiddenMessagePreview> glimpse, before, after;

  final RaftHiddenMessagePreview? target;
  final RaftHiddenTargetReplies? targetReplies;

  final String? noRecentLabel;

  final String? recentDividerLabel;

  final bool fill;

  final bool inset;

  static const double fadeExtent = 48;
  static const double glimpseOpacity = 0.7, neighbourOpacity = 0.4;
  static const double targetOpacity = 0.6;

  @override
  Widget build(BuildContext context) {
    final paywall = _build(context);
    if (fill) {
      return LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: box.hasBoundedHeight ? box.maxHeight - 8 : 0,
            ),
            child: Align(alignment: Alignment.bottomCenter, child: paywall),
          ),
        ),
      );
    }
    return inset
        ? Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: paywall,
          )
        : paywall;
  }

  Widget _build(BuildContext context) {
    final t = RaftTokens.of(context);
    final targetMode = target != null;
    return Semantics(
      container: true,
      label: title,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (targetMode) ...[
              _Glimpse(
                key: const ValueKey('history-paywall-before'),
                rows: before,
                opacity: neighbourOpacity,
                fadeUp: true,
              ),
              Opacity(
                key: const ValueKey('history-paywall-target'),
                opacity: targetOpacity,
                child: _Rows(
                  rows: [target!],
                  replies: targetReplies,
                  interactiveReplies: true,
                ),
              ),
            ] else if (glimpse.isNotEmpty)
              _Glimpse(
                key: const ValueKey('history-paywall-preview'),
                rows: glimpse,
                opacity: glimpseOpacity,
                fadeUp: true,
              ),
            if (targetMode || glimpse.isNotEmpty) const SizedBox(height: 8),
            RaftCard(
              key: const ValueKey('history-paywall-card'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RaftCardSectionHeader(
                    aboveContent: true,
                    leading: RaftCardLeading(
                      ExcludeSemantics(
                        child: RaftIcon(
                          RaftGlyph.history,
                          size: 20,
                          color: t.colors['foreground-muted'],
                        ),
                      ),
                    ),
                    title: RaftCardTitle(Text(title)),
                    description: RaftCardDescription(Text(description)),
                  ),
                  RaftCardContent(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: RaftButton(
                        key: const ValueKey('history-paywall-upgrade'),
                        label: upgradeLabel,
                        uiVariant: RaftButtonVariant.primary,
                        uiSize: RaftButtonSize.md,
                        onPressed: onUpgrade,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (targetMode && after.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Glimpse(
                key: const ValueKey('history-paywall-after'),
                rows: after,
                opacity: neighbourOpacity,
                fadeUp: false,
              ),
            ],
            if (noRecentLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _Notice(noRecentLabel!),
              )
            else if (recentDividerLabel != null)
              KeyedSubtree(
                key: const ValueKey('history-paywall-recent-divider'),
                child: RaftConversationDateHeader(label: recentDividerLabel!),
              ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftMessageListRecipe.resolve(
      tokens: t.recipeTokens,
      states: t.recipeStates(responsive: true),
    );
    return Center(
      child: Text(
        label,
        key: const ValueKey('history-paywall-none-recent'),
        textAlign: TextAlign.center,
        style: recipe.notice.text(
          t.recipeTokens,
          base: DefaultTextStyle.of(context).style,
        ),
      ),
    );
  }
}

class _Glimpse extends StatelessWidget {
  const _Glimpse({
    super.key,
    required this.rows,
    required this.opacity,
    required this.fadeUp,
  });

  final List<RaftHiddenMessagePreview> rows;
  final double opacity;
  final bool fadeUp;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final veil = RaftTokens.of(context).colors['layer-canvas']!;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) {
              final stop = bounds.height <= 0
                  ? 1.0
                  : (RaftHistoryPaywall.fadeExtent / bounds.height).clamp(
                      0.0,
                      1.0,
                    );
              return LinearGradient(
                begin: fadeUp ? Alignment.topCenter : Alignment.bottomCenter,
                end: fadeUp ? Alignment.bottomCenter : Alignment.topCenter,
                colors: [veil.withValues(alpha: 0), veil],
                stops: [0, stop],
              ).createShader(bounds);
            },
            child: _Rows(rows: rows),
          ),
        ),
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({
    required this.rows,
    this.replies,
    this.interactiveReplies = false,
  });

  final List<RaftHiddenMessagePreview> rows;
  final RaftHiddenTargetReplies? replies;
  final bool interactiveReplies;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final row in rows)
        IgnorePointer(
          ignoring: !(interactiveReplies && replies != null),
          child: RaftMessageRow(
            key: ValueKey('history-paywall-row-${row.id}'),
            author: row.author,
            timestamp: row.timestamp,
            avatar: row.avatar,
            content: Text(
              row.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            inlineReplies: replies == null
                ? null
                : RaftInlineThreadSurface(
                    key: const ValueKey('history-paywall-target-replies'),
                    replyCount: 1,
                    replies: [replies!.reply],
                    summary: Text(replies!.summary),
                    semanticLabel: replies!.semanticLabel,
                    onOpen: replies!.onOpen,
                  ),
          ),
        ),
    ],
  );
}

class RaftOlderMessageNotice extends StatelessWidget {
  const RaftOlderMessageNotice({
    super.key,
    required this.label,
    required this.upgradeLabel,
    required this.onUpgrade,
    this.withIcon = true,
  });

  final String label, upgradeLabel;
  final VoidCallback onUpgrade;

  final bool withIcon;

  @override
  Widget build(BuildContext context) {
    final muted = RaftTokens.of(context).colors['foreground-muted']!;
    return Wrap(
      key: const ValueKey('history-older-message'),
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        if (withIcon)
          ExcludeSemantics(
            child: RaftIcon(RaftGlyph.history, size: 14, color: muted),
          ),
        Text(label, style: TextStyle(color: muted)),
        RaftButton(
          key: const ValueKey('history-older-message-upgrade'),
          label: upgradeLabel,
          uiVariant: RaftButtonVariant.link,
          uiSize: RaftButtonSize.inline,
          onPressed: onUpgrade,
        ),
      ],
    );
  }
}
