import 'token_geometry.dart';

import 'package:flutter/material.dart';

import 'icons.dart';
import 'localization.dart';
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;
import 'theme.dart';

abstract final class RaftCodeBlockFrame {
  static BoxDecoration decoration(RaftTokens t) => BoxDecoration(
    color: t.colors['layer-code'],
    border: Border.all(color: t.colors['line-hairline']!, width: t.border),
    borderRadius: t.corner('radius.container', fallback: 10),
  );

  // ignore: raft_lints/off_grid_spacing -- Web measured: 12 + 34 action + 5 inset.
  static const padding = EdgeInsets.fromLTRB(12, 8, 51, 8);

  static const minHeight = 46.0;

  static const actionInset = 6.0;

  static Widget copyButton({
    required bool copied,
    required String tooltip,
    required VoidCallback? onPressed,
  }) => RaftButton(
    label: '',
    uiVariant: RaftButtonVariant.ghost,
    uiSize: RaftButtonSize.iconMd,
    glyph: copied ? RaftGlyph.check : RaftGlyph.copy,
    glyphSize: 18,
    tooltip: tooltip,
    onPressed: onPressed,
  );
}

class RaftCodeScrollRegion extends StatefulWidget {
  const RaftCodeScrollRegion({
    super.key,
    required this.child,
    required this.onOverflowChanged,
  });

  final Widget child;

  final ValueChanged<bool> onOverflowChanged;

  @override
  State<RaftCodeScrollRegion> createState() => _RaftCodeScrollRegionState();
}

class _RaftCodeScrollRegionState extends State<RaftCodeScrollRegion> {
  bool overflow = false, focused = false;

  bool onMetrics(ScrollMetricsNotification n) {
    if (n.metrics.axis != Axis.horizontal) return false;
    final next = n.metrics.maxScrollExtent > 0;
    if (next != overflow && mounted) {
      setState(() => overflow = next);
      widget.onOverflowChanged(next);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final keyboard =
        focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: onMetrics,
      child: Focus(
        key: const ValueKey('code-block-region'),
        canRequestFocus: overflow,
        skipTraversal: !overflow,
        onFocusChange: (value) => setState(() => focused = value),
        child: Semantics(
          container: overflow,
          focusable: overflow,
          focused: overflow && focused,
          label: overflow ? raftText(context, 'Code') : null,
          child: Stack(
            children: [
              ExcludeSemantics(excluding: overflow, child: widget.child),
              if (overflow && keyboard)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      key: const ValueKey('code-block-ring'),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: t.colors['foreground']!,
                          width: t.border * 2,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
