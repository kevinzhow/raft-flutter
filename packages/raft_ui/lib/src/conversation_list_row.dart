import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;

import 'icons.dart';
import 'theme.dart';

/// Retired legacy row retained only as a type token for `tool/performance/activity_bounce.dart`.
class RaftConversationListRow extends StatelessWidget {
  const RaftConversationListRow({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

enum RaftConversationAvatarKind { channel, dm, thread }

class RaftConversationAvatarTile extends StatelessWidget {
  const RaftConversationAvatarTile({
    super.key,
    required this.kind,
    this.face,
    this.channelGlyph = RaftGlyph.hash,
  });
  final RaftConversationAvatarKind kind;
  final RaftGlyph channelGlyph;
  final Widget? face;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (kind == RaftConversationAvatarKind.dm && face != null) {
      return SizedBox.square(
        key: const ValueKey('conversation-card-avatar'),
        dimension: 36,
        child: Center(child: face),
      );
    }
    final muted = t.colors['foreground-muted']!;
    return SizedBox.square(
      key: const ValueKey('conversation-card-avatar'),
      dimension: 36,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.colors['fill-muted'],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: kind == RaftConversationAvatarKind.dm
                    ? RaftDirectMessageIcon(size: 16, color: muted)
                    : RaftIcon(channelGlyph, size: 16, color: muted),
              ),
            ),
          ),
          if (kind == RaftConversationAvatarKind.thread)
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.colors['layer-card'],
                  border: Border.all(color: t.colors['line-muted']!),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: RaftThreadIcon(size: 11, color: muted),
              ),
            ),
        ],
      ),
    );
  }
}

class RaftListRowTaskBadge extends StatelessWidget {
  const RaftListRowTaskBadge({
    super.key,
    required this.status,
    required this.label,
  });
  final Widget status;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [status, const SizedBox(width: 4), Text(label, maxLines: 1)],
  );
}

class RaftListRowSender {
  const RaftListRowSender._();

  static InlineSpan face(Widget face) => WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: _SenderFaceBaseline(
      child: Padding(padding: const EdgeInsets.only(right: 4), child: face),
    ),
  );

  static InlineSpan name(BuildContext context, String name) => TextSpan(
    text: '$name: ',
    style: TextStyle(
      fontWeight: FontWeight.w600,
      color: RaftTokens.of(context).strong,
    ),
  );
}

class _SenderFaceBaseline extends SingleChildRenderObjectWidget {
  const _SenderFaceBaseline({required super.child});

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _RenderSenderFaceBaseline();
}

class _RenderSenderFaceBaseline extends RenderProxyBox {
  // Web centers this inline-flex face on the preview with vertical-align: -2px.
  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) =>
      size.height - 2;
}
