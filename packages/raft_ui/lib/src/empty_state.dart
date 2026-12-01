import 'package:flutter/widgets.dart';

import 'icons.dart';
import 'panel_layout.dart' show RaftCssText;
import 'theme.dart';

({
  double inline,
  double titleSize,
  double titleLine,
  double bodySize,
  double bodyLine,
})
raftEmptyStateMetrics(RaftTokens t) {
  if (t.desktop) {
    final title = t.typeSlot('headline'), body = t.typeSlot('callout');
    return (
      inline: 16,
      titleSize: title.fontSize,
      titleLine: title.lineHeight,
      bodySize: body.fontSize,
      bodyLine: body.lineHeight,
    );
  }
  return (
    inline: t.size('space.emptyInline', fallback: 24),
    titleSize: t.size('type.emptyTitle.size', fallback: 17),
    titleLine: t.size('type.emptyTitle.line', fallback: 22),
    bodySize: t.size('type.emptyBody.size', fallback: 14),
    bodyLine: t.size('type.emptyBody.line', fallback: 20),
  );
}

class RaftEmptyState extends StatelessWidget {
  const RaftEmptyState({
    super.key,
    required this.title,
    required this.detail,
    this.glyph,
    this.action,
    this.titleHeading = false,
    this.blockPadding,
  });

  final String title, detail;
  final double? blockPadding;
  final bool titleHeading;
  final RaftGlyph? glyph;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final m = raftEmptyStateMetrics(t);
    final titleStyle = TextStyle(
      locale: t.textLocale,
      fontFamilyFallback: t.fontFallback,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      fontFamily: t.fontFamily('font.emptyTitle'),
      fontSize: m.titleSize,
      height: m.titleLine / m.titleSize,
      color: t.colors['foreground-empty-title'] ?? t.muted,
    );
    final bodyStyle = DefaultTextStyle.of(context).style.copyWith(
      fontSize: m.bodySize,
      height: m.bodyLine / m.bodySize,
      color: t.colors['foreground-empty-body'] ?? t.muted,
    );
    final contentMax = t.size('size.emptyContentMax', fallback: 384);
    final descriptionMax = t.size('size.emptyDescriptionMax', fallback: 300);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: m.inline,
          vertical: blockPadding ?? t.size('space.emptyBlock', fallback: 48),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: contentMax > 0 ? contentMax : double.infinity,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RaftIcon(
                glyph ?? RaftGlyph.messageSquare,
                size: t.size('size.emptyGlyph', fallback: 36),
                color: t.colors['foreground-empty-icon'] ?? t.strong,
              ),
              SizedBox(height: t.size('space.emptyIconAfter', fallback: 16)),
              Semantics(
                header: titleHeading,
                child: RaftCssText(
                  title,
                  style: titleStyle,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: descriptionMax > 0
                      ? descriptionMax
                      : double.infinity,
                ),
                child: RaftCssText(
                  detail,
                  style: bodyStyle,
                  textAlign: TextAlign.center,
                ),
              ),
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
