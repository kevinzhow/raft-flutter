import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'raft/ui_tokens.dart';
import 'status_bar.dart';
import 'theme.dart';

enum RaftPanelPresentation { attached, phonePage }

enum RaftPanelEdgeStyle { attachedPanel, activityInbox, drawer }

abstract final class RaftPanelEdge {
  static RaftPanelPresentation presentationOf(BuildContext context) =>
      forWidth(MediaQuery.sizeOf(context).width);

  static RaftPanelPresentation forWidth(double width) =>
      width < RaftLayoutMetrics.desktopBreakpoint
      ? RaftPanelPresentation.phonePage
      : RaftPanelPresentation.attached;

  static bool drawsEdge(RaftPanelPresentation presentation) =>
      presentation == RaftPanelPresentation.attached;

  static Color seam(RaftTokens t) => t.ui.lineSeam;

  static BorderSide? side(RaftTokens t, RaftPanelEdgeStyle style) {
    switch (style) {
      case RaftPanelEdgeStyle.attachedPanel:
        return BorderSide(color: seam(t), width: 1);
      case RaftPanelEdgeStyle.activityInbox:
        final width = t.size('stroke.activityInboxEdge', fallback: 1);
        return width == 0 ? null : BorderSide(color: t.line, width: width);
      case RaftPanelEdgeStyle.drawer:
        return null;
    }
  }

  static Border? left(
    BuildContext context, [
    RaftPanelEdgeStyle style = RaftPanelEdgeStyle.attachedPanel,
  ]) => leftFor(RaftTokens.of(context), presentationOf(context), style);

  static Border? besideNavigation(
    BuildContext context, [
    RaftPanelEdgeStyle style = RaftPanelEdgeStyle.activityInbox,
  ]) {
    if (RaftNavigationColumnScope.onRightOf(context)) return null;
    return left(context, style);
  }

  static Border? leftFor(
    RaftTokens t,
    RaftPanelPresentation presentation, [
    RaftPanelEdgeStyle style = RaftPanelEdgeStyle.attachedPanel,
  ]) {
    if (!drawsEdge(presentation)) return null;
    final line = side(t, style);
    return line == null ? null : Border(left: line);
  }

  static Border? masterRight(BuildContext context) {
    if (!drawsEdge(presentationOf(context))) return null;
    final t = RaftTokens.of(context);
    return Border(right: BorderSide(color: seam(t), width: 1));
  }
}

class RaftNavigationColumnScope extends InheritedWidget {
  const RaftNavigationColumnScope({
    super.key,
    required this.onRight,
    required super.child,
  });

  final bool onRight;

  static bool onRightOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftNavigationColumnScope>()
          ?.onRight ??
      false;

  @override
  bool updateShouldNotify(RaftNavigationColumnScope oldWidget) =>
      onRight != oldWidget.onRight;
}

class RaftPanelMasterEdge extends StatelessWidget {
  const RaftPanelMasterEdge({
    super.key,
    required this.split,
    required this.child,
  });
  final bool split;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final edge = split ? RaftPanelEdge.masterRight(context) : null;
    final backdrop = RaftTokens.of(context).canvas;
    return RaftStatusBarSource(
      color: Colors.transparent,
      border: edge == null
          ? null
          : Border(
              right: edge.right.copyWith(
                color: Color.alphaBlend(edge.right.color, backdrop),
              ),
            ),
      child: Container(
        key: const Key('desktop-master-edge'),
        decoration: BoxDecoration(border: edge),
        child: child,
      ),
    );
  }
}
