import 'package:flutter/material.dart';

import 'icons.dart';
import 'localization.dart' show raftFormat;
import 'message_body.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/badge.dart';
import 'separator.dart';
import 'raft/button.dart';
import 'raft/ui_tokens.dart';
import 'recipes/badge.g.dart'
    show RaftBadgeRecipeAppearance, RaftBadgeRecipeVariant;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'tooltip.dart' show RaftTooltip;

enum RaftCardTagTone { neutral, info, success, warning, danger }

@immutable
class RaftCardHeader {
  const RaftCardHeader({
    required this.title,
    this.subtitle,
    this.tags = const [],
  });
  final String title;
  final String? subtitle;
  final List<(String, RaftCardTagTone)> tags;
}

sealed class RaftCardElement {
  const RaftCardElement();
}

class RaftCardStack extends RaftCardElement {
  const RaftCardStack({
    required this.children,
    this.row = false,
    this.wrap = false,
    this.actions = false,
  });
  final List<RaftCardElement> children;
  final bool row, wrap, actions;
}

class RaftCardSlot extends RaftCardElement {
  const RaftCardSlot(this.child);

  final Widget child;
}

enum RaftCardTextTone { normal, muted, warning }

class RaftCardText extends RaftCardElement {
  const RaftCardText(
    this.text, {
    this.tone = RaftCardTextTone.normal,
    this.mono = false,
    this.clamp,
  });
  final String text;
  final RaftCardTextTone tone;
  final bool mono;
  final int? clamp;
}

class RaftCardBadge extends RaftCardElement {
  const RaftCardBadge(this.text, {this.variant});
  final String text;
  final RaftBadgeRecipeVariant? variant;
}

class RaftCardRelativeTime extends RaftCardElement {
  const RaftCardRelativeTime(this.at);
  final DateTime at;
}

class RaftCardDuration extends RaftCardElement {
  const RaftCardDuration(this.start, [this.end]);
  final DateTime start;
  final DateTime? end;
}

class RaftCardButton extends RaftCardElement {
  const RaftCardButton({
    required this.label,
    required this.url,
    required this.domain,
    this.ghost = false,
    this.disabledReason,
    this.beside = false,
  });
  final String label, url, domain;
  final bool ghost;
  final String? disabledReason;

  final bool beside;
}

class RaftCardMarkdown extends RaftCardElement {
  const RaftCardMarkdown(this.content);
  final String content;
}

class RaftCardFields extends RaftCardElement {
  const RaftCardFields(this.items);

  final List<(String, String, bool)> items;
}

class RaftCardDivider extends RaftCardElement {
  const RaftCardDivider();
}

bool raftCardDrawsSomething(RaftCardElement element) => switch (element) {
  RaftCardButton() => false,
  RaftCardStack(:final children) => children.any(raftCardDrawsSomething),
  _ => true,
};

bool _isBlock(RaftCardElement element) => switch (element) {
  RaftCardMarkdown() || RaftCardFields() || RaftCardDivider() => true,
  RaftCardStack(:final children) => children.any(_isBlock),
  _ => false,
};

List<RaftCardButton> raftCardButtons(RaftCardElement root) => [
  if (root is RaftCardButton) root,
  if (root is RaftCardStack)
    for (final child in root.children) ...raftCardButtons(child),
];

class RaftMessageCard extends StatelessWidget {
  const RaftMessageCard({
    super.key,
    required this.root,
    this.header,
    this.updated,
    required this.relativeTime,
    required this.duration,
    this.onOpen,
    this.onOpenButton,
    this.besideEnabled = false,
    this.contentOnly = false,
  });
  final RaftCardHeader? header;
  final RaftCardElement root;

  final String? updated;

  final String Function(DateTime at) relativeTime;
  final String Function(DateTime start, DateTime? end) duration;

  final ValueChanged<String>? onOpen;

  final ValueChanged<RaftCardButton>? onOpenButton;

  final bool besideEnabled;
  final bool contentOnly;

  Widget buildBody(BuildContext context) => _node(context, root, inRow: false);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final buttons = raftCardButtons(root);
    final elements = raftCardDrawsSomething(root);
    if (contentOnly) return _node(context, root, inRow: false);
    final radius = t.size('radius.container', fallback: 10);
    final header = this.header;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width < 768
              ? double.infinity
              : 400,
        ),
        child: DecoratedBox(
          key: const ValueKey('message-card'),
          decoration: BoxDecoration(
            color: ui.layerCard,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: ui.lineHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (header != null) _Header(header),
              if (elements || buttons.isNotEmpty || header == null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    header == null ? 12 : 0,
                    12,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (elements) _node(context, root, inRow: false),
                      if (elements && buttons.isNotEmpty)
                        const SizedBox(height: 12),
                      if (buttons.isNotEmpty)
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (i, button) in buttons.indexed)
                              _ButtonLink(
                                button: button,
                                showDomain: !buttons
                                    .skip(i + 1)
                                    .any(
                                      (later) =>
                                          later.disabledReason == null &&
                                          button.disabledReason == null &&
                                          later.url == button.url,
                                    ),
                                onOpen: onOpen,
                                onOpenButton: onOpenButton,
                                besideEnabled: besideEnabled,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              if (updated != null)
                Container(
                  key: const ValueKey('message-card-updated'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: ui.lineHairline)),
                  ),
                  child: Text(
                    updated!,
                    style: t.scale(
                      RaftTypeScale.caption,
                      color: ui.foregroundHint,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _node(
    BuildContext context,
    RaftCardElement element, {
    required bool inRow,
  }) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final muted = t.scale(RaftTypeScale.monoMeta, color: ui.foregroundMuted);
    switch (element) {
      case RaftCardStack(
        :final children,
        :final row,
        :final wrap,
        :final actions,
      ):
        final shown = children.where(raftCardDrawsSomething).toList();
        if (shown.isEmpty) return const SizedBox.shrink();
        if (actions) {
          return Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final child in shown) _node(context, child, inRow: false),
            ],
          );
        }
        if (!row)
          return _column([
            for (final c in shown) _node(context, c, inRow: false),
          ]);
        final segments = <List<RaftCardElement>>[];
        bool? lastBlock;
        for (final child in shown) {
          final block = _isBlock(child);
          if (!block && lastBlock == false) {
            segments.last.add(child);
          } else {
            segments.add([child]);
          }
          lastBlock = block;
        }
        final drawn = [
          for (final segment in segments)
            _isBlock(segment.first)
                ? _node(context, segment.first, inRow: false)
                : _row(context, segment, wrap: wrap),
        ];
        return drawn.length == 1 ? drawn.first : _column(drawn);
      case RaftCardText(:final text, :final tone, :final mono, :final clamp):
        final color = switch (tone) {
          RaftCardTextTone.muted => ui.foregroundMuted,
          RaftCardTextTone.warning => t.colors['warning-strong'] ?? ui.warning,
          RaftCardTextTone.normal => ui.foreground,
        };
        final step = mono ? RaftTypeScale.monoMeta : RaftTypeScale.callout;
        final style = t.scale(step, mono: contentOnly && mono, color: color);
        final lines = inRow ? 1 : clamp;
        final overflow = lines != null
            ? TextOverflow.ellipsis
            : TextOverflow.clip;
        return contentOnly
            ? RaftCssText(
                text,
                maxLines: lines,
                softWrap: !inRow,
                overflow: overflow,
                style: style.copyWith(height: step.height),
              )
            : Text(
                text,
                maxLines: lines,
                softWrap: !inRow,
                overflow: overflow,
                style: style,
              );
      case RaftCardBadge(:final text, :final variant):
        final badge = RaftBadge(
          label: text,
          appearance: RaftBadgeRecipeAppearance.soft,
          variant: variant ?? RaftBadgeRecipeVariant.default_,
        );
        return inRow
            ? badge
            : Align(alignment: Alignment.centerLeft, child: badge);
      case RaftCardRelativeTime(:final at):
        return Text(relativeTime(at), style: muted);
      case RaftCardDuration(:final start, :final end):
        return Text(duration(start, end), style: muted);
      case RaftCardButton():
        return const SizedBox.shrink();
      case RaftCardSlot(:final child):
        return child;
      case RaftCardMarkdown(:final content):
        return RaftMessageBody(
          key: const ValueKey('message-card-markdown'),
          content: content,
          fontSize: RaftTypeScale.callout.fontSize,
          lineHeight: RaftTypeScale.callout.lineHeight,
          onLink: onOpen,
        );
      case RaftCardFields(:final items):
        return _Fields(items);
      case RaftCardDivider():
        return RaftSeparator(color: ui.lineHairline);
    }
  }

  Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const SizedBox(height: 6),
        child,
      ],
    ],
  );

  Widget _row(
    BuildContext context,
    List<RaftCardElement> elements, {
    required bool wrap,
  }) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final parts = <Widget>[];
    for (final (i, element) in elements.indexed) {
      if (i > 0 &&
          elements[i - 1] is! RaftCardBadge &&
          element is! RaftCardBadge) {
        parts.add(
          ExcludeSemantics(
            child: Text(
              '·',
              style: t.scale(RaftTypeScale.callout, color: ui.foregroundMuted),
            ),
          ),
        );
      }
      parts.add(_node(context, element, inRow: true));
    }
    return DefaultTextStyle.merge(
      style: t.scale(RaftTypeScale.callout, color: ui.foregroundMuted),
      child: wrap
          ? Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: parts,
            )
          : Row(
              children: [
                for (final (i, part) in parts.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Flexible(child: part),
                ],
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.header);
  final RaftCardHeader header;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    return Padding(
      key: const ValueKey('message-card-header'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            header.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t
                .scale(RaftTypeScale.subhead, color: ui.foreground)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          if (header.subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              header.subtitle!,
              style: t.scale(RaftTypeScale.callout, color: ui.foregroundMuted),
            ),
          ],
          if (header.tags.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (text, tone) in header.tags)
                  RaftBadge(
                    label: text,
                    appearance: RaftBadgeRecipeAppearance.soft,
                    variant: switch (tone) {
                      RaftCardTagTone.neutral =>
                        RaftBadgeRecipeVariant.default_,
                      RaftCardTagTone.info =>
                        RaftBadgeRecipeVariant.information,
                      RaftCardTagTone.success => RaftBadgeRecipeVariant.success,
                      RaftCardTagTone.warning => RaftBadgeRecipeVariant.warning,
                      RaftCardTagTone.danger => RaftBadgeRecipeVariant.danger,
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields(this.items);
  final List<(String, String, bool)> items;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final label = t.scale(RaftTypeScale.callout, color: ui.foregroundMuted);
    final value = t.scale(RaftTypeScale.callout, color: ui.foreground);
    final mono = t.scale(RaftTypeScale.monoCode, color: ui.foreground);
    return LayoutBuilder(
      key: const ValueKey('message-card-fields'),
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 240;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, (term, details, isMono)) in items.indexed) ...[
              if (i > 0) const SizedBox(height: 6),
              if (stacked) ...[
                Text(term, style: label),
                Text(details, style: isMono ? mono : value),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth / 3,
                      ),
                      child: Text(term, style: label),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        details,
                        textAlign: TextAlign.end,
                        style: isMono ? mono : value,
                      ),
                    ),
                  ],
                ),
            ],
          ],
        );
      },
    );
  }
}

class _ButtonLink extends StatelessWidget {
  const _ButtonLink({
    required this.button,
    required this.showDomain,
    required this.onOpen,
    required this.onOpenButton,
    required this.besideEnabled,
  });
  final RaftCardButton button;
  final bool showDomain;
  final ValueChanged<String>? onOpen;
  final ValueChanged<RaftCardButton>? onOpenButton;
  final bool besideEnabled;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final variant = button.ghost
        ? RaftButtonVariant.ghost
        : RaftButtonVariant.standard;
    final reason = button.disabledReason;
    if (reason != null) {
      return RaftTooltip(
        message: reason,
        child: Semantics(
          hint: reason,
          child: RaftButton(
            label: button.label,
            uiVariant: variant,
            uiSize: RaftButtonSize.sm,
            disabled: true,
          ),
        ),
      );
    }
    final beside = button.beside && besideEnabled;
    final name = '${button.label} · ${button.domain}';
    final activate = onOpenButton != null
        ? () => onOpenButton!(button)
        : onOpen == null
        ? null
        : () => onOpen!(button.url);
    return Semantics(
      link: true,
      label: beside
          ? raftFormat(context, '{name}, opens beside the conversation', {
              'name': name,
            })
          : name,
      excludeSemantics: true,
      child: RaftButton(
        uiVariant: variant,
        uiSize: RaftButtonSize.sm,
        onPressed: activate,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                button.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (showDomain) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  button.domain,
                  key: const ValueKey('message-card-button-domain'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.ui.foregroundMuted),
                ),
              ),
            ],
            const SizedBox(width: 6),
            RaftIcon(
              beside ? RaftGlyph.panelRight : RaftGlyph.arrowUpRight,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}
