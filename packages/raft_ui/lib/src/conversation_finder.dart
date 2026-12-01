import 'form_controls.dart' show RaftBareInput;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'icons.dart';
import 'raft/css_box.dart';
import 'text_scaling.dart';
import 'theme.dart';

abstract final class RaftConversationFinderMetrics {
  static const fieldInset = EdgeInsets.fromLTRB(8, 10, 8, 8);

  static const panelOffset = Offset(8, 4);

  static const glyphSize = 16.0;

  static const panelInset = 16.0;

  static double panelMaxHeight(double viewportHeight) =>
      math.min(viewportHeight * .6, 352);
}

class RaftConversationFinderField extends StatelessWidget {
  const RaftConversationFinderField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onKeyEvent,
    required this.onTapOutside,
    this.inputKey,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final KeyEventResult Function(FocusNode node, KeyEvent event) onKeyEvent;
  final VoidCallback onTapOutside;
  final Key? inputKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final border = raftControlBorderPx(context, 1.5);
    final grows = RaftScaled.grows(context);
    final style = RaftTypography.body(
      t,
      size: t.size('type.finderInput.size', fallback: 14),
      line: 20,
      color: t.colors['foreground'],
    );
    return Padding(
      padding: RaftConversationFinderMetrics.fieldInset,
      child: ListenableBuilder(
        listenable: focusNode,
        builder: (context, _) => Container(
          height: grows ? null : 36,
          constraints: grows ? const BoxConstraints(minHeight: 36) : null,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: t.colors['layer-card'],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: t.colors['line-strong']!, width: border),
            boxShadow: focusNode.hasFocus
                ? [BoxShadow(color: t.colors['primary-soft']!, spreadRadius: 3)]
                : null,
          ),
          child: Row(
            spacing: 8,
            children: [
              ExcludeSemantics(
                child: RaftIcon(
                  RaftGlyph.search,
                  size: 16,
                  color: t.colors['foreground-hint'],
                ),
              ),
              Expanded(
                child: Semantics(
                  label: hint,
                  textField: true,
                  child: Focus(
                    onKeyEvent: onKeyEvent,
                    child: RaftBareInput(
                      fieldKey: inputKey,
                      controller: controller,
                      focusNode: focusNode,
                      style: style,
                      cursorColor: style.color,
                      hintText: hint,
                      hintStyle: style.copyWith(
                        color: t.colors['foreground-hint'],
                      ),
                      onTapOutside: onTapOutside,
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

class RaftConversationFinderPanel extends StatelessWidget {
  const RaftConversationFinderPanel({
    super.key,
    required this.children,
    this.emptyLabel,
  });
  final List<Widget> children;

  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: RaftConversationFinderMetrics.panelMaxHeight(
            MediaQuery.sizeOf(context).height,
          ),
        ),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: t.popover,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.colors['line-muted']!, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .16),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: emptyLabel != null
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Text(
                  emptyLabel!,
                  style: RaftTypography.body(
                    t,
                    size: 14,
                    line: 20,
                    color: t.colors['foreground-hint'],
                  ),
                ),
              )
            : ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: children,
              ),
      ),
    );
  }
}

class RaftConversationFinderRow extends StatelessWidget {
  const RaftConversationFinderRow({
    super.key,
    required this.leading,
    required this.label,
    required this.active,
    required this.onPressed,
    required this.onHover,
    this.sublabel,
  });
  final Widget leading;
  final String label;
  final String? sublabel;
  final bool active;
  final VoidCallback onPressed, onHover;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return MouseRegion(
      onEnter: (_) => onHover(),
      child: Semantics(
        button: true,
        selected: active,
        label: sublabel == null ? label : '$label, $sublabel',
        excludeSemantics: true,
        onTap: onPressed,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: active ? t.colors['primary-soft'] : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              spacing: 10,
              children: [
                leading,
                Expanded(
                  child: Row(
                    spacing: 8,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RaftTypography.body(
                            t,
                            size: 14,
                            line: 20,
                            weight: FontWeight.w500,
                            color: t.colors['foreground'],
                          ),
                        ),
                      ),
                      if (sublabel != null)
                        Expanded(
                          child: Text(
                            sublabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: RaftTypography.body(
                              t,
                              size: 12,
                              line: 16,
                              color: t.colors['foreground-hint'],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
