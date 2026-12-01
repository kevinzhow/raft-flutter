import 'package:flutter/material.dart';

import 'localization.dart';
import 'message_reference_chip.dart';
import 'theme.dart';
import 'tooltip.dart';

class RaftAttachmentCommentRef extends StatelessWidget {
  const RaftAttachmentCommentRef({
    super.key,
    required this.filename,
    this.anchorLabel,
    this.anchorQuote,
    this.onJump,
    this.fontSize = 14,
  });
  final String filename;

  final String? anchorLabel;
  final String? anchorQuote;

  final VoidCallback? onJump;

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final detail = anchorLabel == null || anchorLabel!.isEmpty
        ? filename
        : '$filename · $anchorLabel';
    final chip = RaftReferenceChip(
      label: raftFormat(context, 're: {name}', {'name': detail}),
      appearance: const RaftReferenceAppearance(
        RaftReferenceKind.attachmentComment,
      ),
      fontSize: fontSize,
    );
    final title = raftFormat(
      context,
      onJump != null
          ? 'Jump to the message with {detail}'
          : 'Comment on {detail}',
      {'detail': detail},
    );
    final quote = anchorQuote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: RaftTooltip(
            message: title,
            child: onJump == null
                ? chip
                : Semantics(
                    link: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onJump,
                      child: chip,
                    ),
                  ),
          ),
        ),
        if (quote != null && quote.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.only(left: 10),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: t.colors['line-muted']!, width: 2),
              ),
            ),
            child: Text(
              quote,
              style: TextStyle(
                fontFamily: t.headingFont,
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w400,
                color: t.colors['foreground-muted'],
              ),
            ),
          ),
      ],
    );
  }
}
