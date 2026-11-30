import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'design_primitives.dart';
import 'hover_region.dart';
import 'raft/list_row_action.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart';

class SourceTaskRowExtent extends SingleChildRenderObjectWidget {
  const SourceTaskRowExtent({super.key, required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _SourceTaskRowExtent();
}

class _SourceTaskRowExtent extends RenderProxyBox {
  @override
  void performLayout() {
    child!.layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(
      Size(child!.size.width, child!.size.height.roundToDouble()),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final measured = child!.getDryLayout(constraints.loosen());
    return constraints.constrain(
      Size(measured.width, measured.height.roundToDouble()),
    );
  }
}

class RaftConversationCardRecipe {
  const RaftConversationCardRecipe(this.tokens, {this.saved = false});
  final RaftTokens tokens;
  final bool saved;

  bool get flat => true;
  EdgeInsets get listInset => saved
      ? const EdgeInsets.symmetric(vertical: gap)
      : const EdgeInsets.fromLTRB(0, 4, 0, 16);
  double get listGap => saved ? 2 : 0;
  double get metadataGap => 8;
  EdgeInsets get contentInset => EdgeInsets.symmetric(
    horizontal: saved && !tokens.desktop ? RaftLayoutMetrics.panelInset : 16,
    vertical: saved ? tokens.size('css.settings-row-inset', fallback: 12) : 12,
  );
  static const inset = EdgeInsets.all(12);
  static const gap = 8.0;
  static const actionFade = Duration(milliseconds: 150);

  Color get background => tokens.canvas;
  Color get hoverBackground => tokens.ui.fillPressed;
  Color selectedFill(Color base) => tokens.ui['info-soft'];
  BorderSide get border => BorderSide.none;
  BorderRadius get radius => BorderRadius.zero;
  TextStyle get body => tokens.scale(RaftTypeScale.callout, color: tokens.ink);
  TextStyle get metadata =>
      tokens.scale(RaftTypeScale.caption, color: tokens.ui.foregroundHint);
  TextStyle titleStyle(bool unread) => tokens.scale(
    RaftTypeScale.subhead,
    color: titleColor(unread),
    weight: unread ? FontWeight.w700 : FontWeight.w600,
  );
  TextStyle get timestamp => tokens
      .scale(
        RaftTypeScale.monoMeta,
        mono: true,
        color: tokens.ui.foregroundHint,
      )
      .copyWith(height: (saved ? 16 : 20) / 12);
  Color get titleIconColor => tokens.ui.foregroundHint;
  Color titleColor(bool unread) => unread ? tokens.strong : tokens.muted;
  Color get senderColor => tokens.muted;
}

class RaftConversationCard extends StatefulWidget {
  const RaftConversationCard({
    super.key,
    required this.child,
    required this.onOpen,
    this.saved = false,
    this.selected = false,
    this.topRule = false,
    this.onContextMenu,
    this.popupOpen = false,
    this.onActivate,
    this.onPointerActivate,
    this.doubleClickInterval = kDoubleTapTimeout,
    this.semanticLabel,
    this.actions,
  });
  final Widget child;
  final VoidCallback onOpen;
  final ValueChanged<int>? onActivate;
  final ValueChanged<int>? onPointerActivate;
  final Duration doubleClickInterval;
  final bool saved;
  final ValueChanged<Offset>? onContextMenu;
  final bool popupOpen;
  final bool selected;
  final bool topRule;
  final String? semanticLabel;
  final Widget? actions;

  static bool actionsVisibleOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_ConversationActionScope>()
          ?.visible ??
      false;

  @override
  State<RaftConversationCard> createState() => _RaftConversationCardState();
}

class _RaftConversationCardState extends State<RaftConversationCard> {
  bool hovered = false, focused = false;
  final focusNode = FocusNode(debugLabel: 'conversation-card');
  Offset? lastPointer;
  Duration? pendingTapTime, lastTapTime;
  Offset? pendingTapPosition, lastTapPosition;
  int clickCount = 0;

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }

  void openContextMenu(Offset at) {
    if (!widget.saved) focusNode.requestFocus();
    widget.onContextMenu?.call(at);
  }

  void deliverActivation() {
    final callback = pendingTapPosition != null
        ? widget.onPointerActivate ?? widget.onActivate
        : widget.onActivate;
    if (callback == null) {
      widget.onOpen();
      return;
    }
    final time = pendingTapTime, position = pendingTapPosition;
    final interval = time != null && lastTapTime != null
        ? time - lastTapTime!
        : null;
    final repeat =
        interval != null &&
        interval >= Duration.zero &&
        interval <= widget.doubleClickInterval &&
        position != null &&
        lastTapPosition != null &&
        (position - lastTapPosition!).distance <= kDoubleTapSlop;
    clickCount = repeat ? clickCount + 1 : 1;
    lastTapTime = time;
    lastTapPosition = position;
    pendingTapTime = null;
    pendingTapPosition = null;
    callback(clickCount);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftConversationCardRecipe(t, saved: widget.saved);
    final selected = widget.selected && !widget.saved;
    final showActions =
        hovered || focused || widget.popupOpen || widget.selected;
    final base = hovered ? recipe.hoverBackground : recipe.background;
    final background = selected ? recipe.selectedFill(base) : base;

    Widget surface(Widget child) {
      if (widget.saved) {
        return Material(
          color: recipe.background,
          child: Stack(
            children: [
              if (hovered || widget.popupOpen)
                Positioned.fill(
                  left: RaftConversationCardRecipe.gap,
                  right: RaftConversationCardRecipe.gap,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.ui['fill-cell-hover'],
                      borderRadius: BorderRadius.circular(t.radius),
                    ),
                  ),
                ),
              child,
            ],
          ),
        );
      }
      return Material(
        color: !selected && (hovered || widget.popupOpen)
            ? recipe.hoverBackground
            : background,
        child: Stack(
          children: [
            child,
            if (widget.topRule)
              Positioned(
                top: 0,
                left: 16,
                right: 0,
                height: 1,
                child: IgnorePointer(
                  child: ColoredBox(color: t.ui.lineHairline),
                ),
              ),
          ],
        ),
      );
    }

    return _ConversationActionScope(
      visible: widget.actions != null && showActions,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (value) => setState(() => focused = value),
        child: RaftHoverRegion(
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (e) => lastPointer = e.position,
            child: surface(
              RaftListRowAction(
                selected: selected,
                semanticLabel: widget.semanticLabel,
                onTapDown:
                    widget.onActivate == null &&
                        widget.onPointerActivate == null
                    ? null
                    : (details) {
                        pendingTapTime = SchedulerBinding
                            .instance
                            .currentSystemFrameTimeStamp;
                        pendingTapPosition = details.globalPosition;
                      },
                onTapCancel: () {
                  pendingTapTime = null;
                  pendingTapPosition = null;
                },
                onPressed: deliverActivation,
                focusNode: focusNode,
                onLongPress: widget.onContextMenu == null
                    ? null
                    : () => openContextMenu(lastPointer ?? Offset.zero),
                onSecondaryTapDown: widget.onContextMenu == null
                    ? null
                    : (details) => openContextMenu(details.globalPosition),
                decorate: false,
                child: Padding(
                  padding: recipe.contentInset,
                  child: Stack(
                    children: [
                      widget.child,
                      if (widget.actions != null)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: ExcludeSemantics(
                            excluding: !showActions,
                            child: IgnorePointer(
                              ignoring: !showActions,
                              child: AnimatedOpacity(
                                opacity: showActions ? 1 : 0,
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : RaftConversationCardRecipe.actionFade,
                                child: Material(
                                  color: selected
                                      ? recipe.selectedFill(recipe.background)
                                      : recipe.background,
                                  child: widget.actions!,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConversationActionScope extends InheritedWidget {
  const _ConversationActionScope({required this.visible, required super.child});
  final bool visible;
  @override
  bool updateShouldNotify(_ConversationActionScope oldWidget) =>
      visible != oldWidget.visible;
}

class RaftConversationTimestamp extends StatelessWidget {
  const RaftConversationTimestamp({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final hidden = RaftConversationCard.actionsVisibleOf(context);
    return ExcludeSemantics(
      excluding: hidden,
      child: AnimatedOpacity(
        opacity: hidden ? 0 : 1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : RaftConversationCardRecipe.actionFade,
        child: child,
      ),
    );
  }
}
