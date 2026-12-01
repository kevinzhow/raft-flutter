import 'package:flutter/material.dart';

import 'design_primitives.dart' show RaftTypography;
import 'icons.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText, RaftInlineIconButton;
import 'panel_notice.dart';
import 'raft/button.dart';
import 'recipes/button_variants.g.dart'
    show RaftButtonRecipeSize, RaftButtonRecipeVariant;
import 'theme.dart';
import 'tooltip.dart';

class RaftRuntimeErrorBanner extends StatelessWidget {
  const RaftRuntimeErrorBanner({
    super.key,
    required this.message,
    this.detail,
    this.billingBody,
    this.billingNote,
    this.onOpenModelSettings,
    this.copied = false,
    this.onCopy,
    this.onViewLogs,
  });

  final String message;

  final String? detail;

  final String? billingBody;

  final String? billingNote;

  final VoidCallback? onOpenModelSettings;

  final bool copied;

  final VoidCallback? onCopy;

  final VoidCallback? onViewLogs;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final link = RaftTypography.body(
      t,
      size: 13,
      line: 18,
      weight: FontWeight.w600,
      color: t.strong,
    ).copyWith(decoration: TextDecoration.underline);
    final billing = billingBody != null;
    return RaftPanelNotice(
      key: const ValueKey('runtime-error-banner'),
      leading: const Padding(
        padding: EdgeInsets.only(top: 2),
        child: RaftIcon(RaftGlyph.triangleAlert, size: 16),
      ),
      content: (context, style) {
        final quiet = style.copyWith(
          fontWeight: FontWeight.w400,
          color: t.colors['foreground-muted'],
        );
        if (billing) {
          return Column(
            key: const ValueKey('agent-billing-banner'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RaftCssText(message, style: style),
              RaftCssText(billingBody!, style: quiet),
              if (billingNote != null)
                RaftCssText(
                  billingNote!,
                  key: const ValueKey('agent-billing-banner-ask-admin'),
                  style: quiet,
                ),
            ],
          );
        }
        if (detail != null) {
          return Column(
            key: const ValueKey('runtime-error-headline'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RaftCssText(message, style: style),
              RaftTooltip(
                message: detail!,
                child: RaftCssText(
                  detail!,
                  key: const ValueKey('runtime-error-detail'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: quiet,
                ),
              ),
            ],
          );
        }
        return RaftTooltip(
          message: message,
          child: RaftCssText(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        );
      },
      actions: [
        if (billing && onOpenModelSettings != null)
          RaftButton(
            key: const ValueKey('agent-billing-banner-model-settings'),
            label: raftText(context, 'View model settings'),
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            onPressed: onOpenModelSettings,
          ),
        if (onCopy != null)
          RaftInlineIconButton(
            key: const ValueKey('runtime-error-copy'),
            glyph: copied ? RaftGlyph.check : RaftGlyph.copy,
            size: 14,
            tooltip: raftText(context, copied ? 'Copied' : 'Copy info'),
            onPressed: onCopy,
          ),
        if (onViewLogs != null)
          GestureDetector(
            key: const ValueKey('runtime-error-view-logs'),
            behavior: HitTestBehavior.opaque,
            onTap: onViewLogs,
            child: Semantics(
              button: true,
              child: RaftCssText(
                raftText(context, 'View logs'),
                maxLines: 1,
                style: link,
              ),
            ),
          ),
      ],
    );
  }
}
