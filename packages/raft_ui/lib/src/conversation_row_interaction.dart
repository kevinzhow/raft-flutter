import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'hover_region.dart';
import 'raft/list_row_action.dart';

/// Input shared by the conversation card and list row. Each host still owns
/// its selected, hover and action presentation.
final class ConversationRowInteraction {
  ConversationRowInteraction(String debugLabel)
    : _focusNode = FocusNode(debugLabel: debugLabel);

  final FocusNode _focusNode;
  bool hovered = false, focused = false;
  Offset? _lastPointer;
  Duration? _pendingTapTime, _lastTapTime;
  Offset? _pendingTapPosition, _lastTapPosition;
  int _clickCount = 0;

  void dispose() => _focusNode.dispose();

  Widget build({
    required void Function(VoidCallback) update,
    required Widget Function(Widget) surface,
    required bool selected,
    required String? semanticLabel,
    required VoidCallback onOpen,
    required ValueChanged<int>? onActivate,
    required ValueChanged<int>? onPointerActivate,
    required ValueChanged<Offset>? onContextMenu,
    required Duration doubleClickInterval,
    required Widget child,
    bool focusOnContextMenu = true,
  }) {
    void openContextMenu(Offset at) {
      // A DOM row with role=button takes focus before contextmenu, so
      // focus-within chrome stays visible while its menu is open.
      if (focusOnContextMenu) _focusNode.requestFocus();
      onContextMenu?.call(at);
    }

    void clearPendingTap() {
      _pendingTapTime = null;
      _pendingTapPosition = null;
    }

    void deliverActivation() {
      final callback = _pendingTapPosition != null
          ? onPointerActivate ?? onActivate
          : onActivate;
      if (callback == null) {
        onOpen();
        return;
      }
      final time = _pendingTapTime, position = _pendingTapPosition;
      final lastTime = _lastTapTime, lastPosition = _lastTapPosition;
      final interval = time != null && lastTime != null
          ? time - lastTime
          : null;
      final repeat =
          interval != null &&
          interval >= Duration.zero &&
          interval <= doubleClickInterval &&
          position != null &&
          lastPosition != null &&
          (position - lastPosition).distance <= kDoubleTapSlop;
      _clickCount = repeat ? _clickCount + 1 : 1;
      _lastTapTime = time;
      _lastTapPosition = position;
      clearPendingTap();
      callback(_clickCount);
    }

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      // Source group-focus-within includes the row's nested action button.
      onFocusChange: (value) => update(() => focused = value),
      child: RaftHoverRegion(
        onEnter: (_) => update(() => hovered = true),
        onExit: (_) => update(() => hovered = false),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _lastPointer = e.position,
          child: surface(
            RaftListRowAction(
              selected: selected,
              semanticLabel: semanticLabel,
              // Count completed taps without a double-tap recognizer, so
              // the first activation never waits for the second tap.
              onTapDown: onActivate == null && onPointerActivate == null
                  ? null
                  : (details) {
                      _pendingTapTime =
                          SchedulerBinding.instance.currentSystemFrameTimeStamp;
                      _pendingTapPosition = details.globalPosition;
                    },
              onTapCancel: clearPendingTap,
              onPressed: deliverActivation,
              focusNode: _focusNode,
              onLongPress: onContextMenu == null
                  ? null
                  : () => openContextMenu(_lastPointer ?? Offset.zero),
              onSecondaryTapDown: onContextMenu == null
                  ? null
                  : (details) => openContextMenu(details.globalPosition),
              child: child,
              decorate: false,
            ),
          ),
        ),
      ),
    );
  }
}
