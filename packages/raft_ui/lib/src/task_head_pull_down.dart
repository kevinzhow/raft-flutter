// Task v2 dialog (Web v1.45 TaskConversationDialog / TaskHeadPullDown): the
// head is the conversation's first row and scrolls away with it; while it is
// out of view the bar names the task's state, and selecting it pulls the head
// down again over the messages without losing the place in the discussion.
// This is the task everywhere -- a phone's, a desktop's, a task window's and
// the one beside a list (TaskConversationDialog.tsx:575-604,
// TaskContentSlot.tsx:163); v1.24's pinned head, at most 45% of the dialog,
// is gone with the version that had it.
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'tap_slop.dart' show RaftTapTarget;
import 'components.dart' show RaftAvatar, RaftAvatarKind;
import 'flex_shrink_row.dart';
import 'icons.dart';
import 'mounted_avatar_recipe.dart';
import 'raft/ui_tokens.dart';
import 'popover_surface.dart';
import 'space.dart';
import 'task.dart' show RaftTaskStatus;
import 'theme.dart';
import 'tooltip.dart' show RaftTooltip;
import 'tokens/tokens.dart' show RaftTypeScale;

/// Whether the task head's inline row intersects the discussion viewport.
class RaftTaskHeadVisibility extends ValueNotifier<bool> {
  RaftTaskHeadVisibility() : super(true);
}

/// Web `TaskHeadInView`: the head as a timeline row, reporting whether any of
/// it is on screen. Out of view is read from the head's edge against the
/// viewport that holds it, including timelines with a center sliver.
class RaftTaskHeadInView extends StatefulWidget {
  const RaftTaskHeadInView({
    super.key,
    required this.visibility,
    required this.child,
  });
  final RaftTaskHeadVisibility visibility;
  final Widget child;

  @override
  State<RaftTaskHeadInView> createState() => _RaftTaskHeadInViewState();
}

class _RaftTaskHeadInViewState extends State<RaftTaskHeadInView> {
  ScrollPosition? position;
  bool measurementPending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next != position) {
      position?.removeListener(schedule);
      position = next;
      position?.addListener(schedule);
    }
    schedule();
  }

  @override
  void didUpdateWidget(RaftTaskHeadInView old) {
    super.didUpdateWidget(old);
    schedule();
  }

  @override
  void dispose() {
    position?.removeListener(schedule);
    super.dispose();
  }

  void schedule() {
    if (measurementPending) return;
    measurementPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      measurementPending = false;
      if (mounted) measure();
    });
  }

  void measure() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    final scroll = position;
    if (viewport == null || scroll == null || !scroll.hasContentDimensions) {
      return;
    }
    // A centered viewport stops painting skipped slivers. Its reveal offset
    // still locates the inline head even when it lies before that paint range.
    final leading = viewport.getOffsetToReveal(box, 0).offset;
    widget.visibility.value =
        scroll.pixels < leading + box.size.height &&
        scroll.pixels + scroll.viewportDimension > leading;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The bar's summary of the task once the head has scrolled away: "Task #7",
/// its title, its status and its assignee, with a chevron; it opens and
/// closes the head's panel (Web `task-modal-bar-summary`). Short of room the
/// title is cut first, then the assignee's name; the rest keeps its width
/// (TaskConversationDialog.tsx:384-405).
class RaftTaskBarSummary extends StatelessWidget {
  const RaftTaskBarSummary({
    super.key,
    required this.label,
    required this.title,
    required this.status,
    required this.assignee,
    required this.barWidth,
    required this.open,
    required this.onToggle,
    this.assigneeIsAgent = false,
    this.focusNode,
  });
  final String label, title, status;

  /// The assignee's name; null while unassigned.
  final String? assignee;

  /// The width of the bar's name, the summary's `@container`: the assignee's
  /// name shows only from 22rem (352px) on.
  final double barWidth;
  final bool assigneeIsAgent, open;
  final VoidCallback onToggle;

  /// The toggle's focus, owned by the host: closing the panel returns focus
  /// here (Web `barRef.focus()`).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final name = assignee;
    final titleStyle = t.scale(RaftTypeScale.subhead);
    return Semantics(
      button: true,
      expanded: open,
      child: Focus(
        focusNode: focusNode,
        child: RaftTapTarget(
          child: GestureDetector(
            key: const ValueKey('task-modal-bar-summary'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: RaftFlexShrinkRow(
              gap: RaftSpace.x1_5,
              truncating: true,
              // The label, status and chevron are `shrink-0`; the title
              // `shrink-[100]`; the assignee `min-w-0`.
              fixed: {0, 2, name == null ? 3 : 4},
              shrink: const {1: 100},
              children: [
                Text(
                  label,
                  key: const ValueKey('task-modal-bar-label'),
                  maxLines: 1,
                  style: t.scale(
                    RaftTypeScale.subhead,
                    weight: FontWeight.w700,
                  ),
                ),
                RaftTooltip(
                  message: title,
                  onlyWhenTruncated: true,
                  excludeFromSemantics: true,
                  child: Text(
                    title,
                    key: const ValueKey('task-modal-bar-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                ),
                RaftTaskStatus(
                  key: const ValueKey('task-modal-bar-status'),
                  status: status,
                ),
                if (name != null)
                  // The avatar, named for screen readers; the name beside it
                  // only where the bar has room for it whole (Web `@[22rem]`).
                  RaftFlexShrinkRow(
                    gap: RaftSpace.x1,
                    truncating: true,
                    fixed: const {0},
                    children: [
                      Semantics(
                        label: name,
                        child: SizedBox.square(
                          dimension: RaftSpace.x4,
                          child: ExcludeSemantics(
                            child: RaftAvatar(
                              name: name,
                              kind: assigneeIsAgent
                                  ? RaftAvatarKind.agent
                                  : RaftAvatarKind.human,
                              mountedContext:
                                  RaftMountedAvatarContext.compactList,
                              content: RaftMountedAvatarFallback(
                                avatarContext:
                                    RaftMountedAvatarContext.compactList,
                                identity: assigneeIsAgent
                                    ? RaftMountedAvatarIdentity.agent
                                    : RaftMountedAvatarIdentity.human,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (barWidth >= 352)
                        Text(
                          name,
                          key: const ValueKey('task-modal-bar-assignee-name'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.scale(
                            RaftTypeScale.callout,
                            color: t.ui.foregroundMuted,
                          ),
                        ),
                    ],
                  ),
                AnimatedRotation(
                  turns: open ? .5 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: RaftIcon(
                    RaftGlyph.chevronDown,
                    size: 14,
                    color: t.ui.foregroundMuted,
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

/// Hangs [panel] from the bar ([link] is the bar's target) over the
/// conversation while [open]. The messages remain interactive and a press or
/// scroll start dismisses the panel (Web TaskHeadPullDown: no scrim, the
/// messages stay live under it).
Widget raftTaskPullDownHost({
  required LayerLink link,
  required bool open,
  required VoidCallback onClose,
  required Widget panel,
  required Widget child,
}) => LayoutBuilder(
  builder: (context, constraints) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      if (open)
        CompositedTransformFollower(
          link: link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          child: SizedBox(
            width: constraints.maxWidth,
            child: _PullDownPanel(
              maxHeight: MediaQuery.sizeOf(context).height * .7,
              onClose: onClose,
              child: panel,
            ),
          ),
        ),
    ],
  ),
);

/// How far up (px) a drag that starts on the panel must travel to close it.
const _swipeCloseDistance = 40.0;

/// The panel: focus moves into it when it opens (so Escape closes it, not
/// the dialog around it).
class _PullDownPanel extends StatefulWidget {
  const _PullDownPanel({
    required this.maxHeight,
    required this.onClose,
    required this.child,
  });
  final double maxHeight;
  final VoidCallback onClose;
  final Widget child;

  @override
  State<_PullDownPanel> createState() => _PullDownPanelState();
}

class _PullDownPanelState extends State<_PullDownPanel> {
  final focus = FocusNode(debugLabel: 'task head pull-down');
  final scroll = ScrollController();
  // A touch that started on the panel: where, and whether its content was at
  // its end (up is the panel's own scroll until then).
  Offset? swipeFrom;
  bool swipeAtEnd = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  @override
  void dispose() {
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void swipeStart(PointerDownEvent e) {
    swipeFrom = e.kind == PointerDeviceKind.touch ? e.position : null;
    final p = scroll.hasClients ? scroll.position : null;
    swipeAtEnd = p == null || p.pixels >= p.maxScrollExtent - 1;
  }

  void swipeEnd(PointerUpEvent e) {
    final from = swipeFrom;
    swipeFrom = null;
    if (from == null || !swipeAtEnd) return;
    final d = e.position - from;
    if (d.dy <= -_swipeCloseDistance && d.dy.abs() > d.dx.abs()) {
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
    },
    child: Focus(
      focusNode: focus,
      child: ConstrainedBox(
        key: const ValueKey('task-head-pull-down'),
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: Listener(
          onPointerDown: swipeStart,
          onPointerUp: swipeEnd,
          onPointerCancel: (_) => swipeFrom = null,
          child: RaftPopoverSurface(
            child: SingleChildScrollView(
              controller: scroll,
              child: widget.child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The messages under the pull-down: a press ([onClose]: a tap puts focus
/// where the reader meant) or a scroll start ([onScrollClose]) closes it.
/// The wrappers stay in the tree whether or not it is open, so opening it
/// never rebuilds (and rewinds) the messages.
Widget raftTaskPullDownDismiss({
  required bool open,
  required VoidCallback onClose,
  required VoidCallback onScrollClose,
  required Widget child,
}) => NotificationListener<ScrollStartNotification>(
  onNotification: (_) {
    if (open) onScrollClose();
    return false;
  },
  child: Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) {
      if (open) onClose();
    },
    child: child,
  ),
);
