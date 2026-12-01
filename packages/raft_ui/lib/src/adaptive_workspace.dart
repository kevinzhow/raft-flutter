import 'raft/button.dart';
import 'hover_region.dart';
import 'focus_visible.dart';
import 'covered_pane.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'localization.dart';
import 'panel_edge.dart';
import 'side_panel_frame.dart';
import 'design_primitives.dart';
import 'icons.dart';
import 'mouse_double_click.dart';
import 'mounted_avatar_recipe.dart';
import 'recipe_surface.dart';
import 'recipes/app_rail.g.dart';
import 'status_bar.dart';
import 'tooltip.dart' show RaftTooltip;
import 'tap_slop.dart';
import 'workspace_shell.dart' show RaftWorkspaceRailAction;
import 'viewport_breakpoints.dart';

export 'covered_pane.dart' show RaftCoveredPane;

class RaftAdaptiveWorkspace extends StatefulWidget {
  const RaftAdaptiveWorkspace({
    super.key,
    required this.content,
    required this.sidebar,
    required this.rail,
    this.thread,
    this.profile,
    this.profileWidth = 380,
    this.onProfileWidthChanged,
    this.profileResizeLabel = 'Resize profile',
    this.onPresentationChanged,
    this.sidebarVisible = true,
    this.mobileNavigation,
    this.mobileRail,
    this.mobileNavigationFloating = false,
    this.mobileNavigationClearance = 0,
    this.sidebarWidth = 240,
    this.threadWidth = 400,
    this.onPanelWidthsChanged,
    this.sidebarResizeLabel = 'Resize sidebar',
    this.threadResizeLabel = 'Resize thread',
    this.trailingExtent = 0,
    this.navigationOnRight = false,
    this.focusScope,
    this.sideRow,
  });
  final Widget content, sidebar, rail;

  final RaftWorkspaceSideRow? sideRow;

  static Widget? foldedThreadOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_FoldedWorkspaceThread>()
      ?.thread;

  final String? focusScope;

  final bool navigationOnRight;

  final bool sidebarVisible;
  final Widget? thread, mobileNavigation;

  final Widget? mobileRail;

  final Widget? profile;
  final double profileWidth;

  final ValueChanged<double>? onProfileWidthChanged;
  final String profileResizeLabel;
  static const profileMinWidth = 300.0, profileMaxWidth = 600.0;
  final void Function(bool mainVisible, bool threadVisible)?
  onPresentationChanged;

  final bool mobileNavigationFloating;

  final double mobileNavigationClearance;
  final double sidebarWidth, threadWidth;
  final void Function(double sidebarWidth, double threadWidth)?
  onPanelWidthsChanged;
  final String sidebarResizeLabel, threadResizeLabel;

  final double trailingExtent;

  static const desktopMinWidth = RaftLayoutMetrics.desktopBreakpoint;
  static const threadMinWidth = RaftLayoutMetrics.threadOverlayBreakpoint;

  static bool compactOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width < desktopMinWidth;

  static bool phoneRailOf(BuildContext context, {RaftRailSide? side}) {
    if (!compactOf(context)) return false;
    final size = MediaQuery.sizeOf(context);
    if (!RaftWindowClass.isRailSized(size)) return false;
    return RaftWindowClass.phoneNavigationFor(
          size,
          displayFeatures: MediaQuery.displayFeaturesOf(context),
          textDirection: Directionality.of(context),
          railSide: side ?? RaftRailSideScope.of(context),
        ) ==
        RaftNavigationPlacement.rail;
  }

  @override
  State<RaftAdaptiveWorkspace> createState() => _RaftAdaptiveWorkspaceState();
}

typedef RaftWorkspaceSideRow = ({
  Listenable changes,
  ({double saved, double floor}) Function() widths,
});

class _FoldedWorkspaceThread extends InheritedWidget {
  const _FoldedWorkspaceThread({required this.thread, required super.child});
  final Widget? thread;

  @override
  bool updateShouldNotify(_FoldedWorkspaceThread old) => thread != old.thread;
}

class RaftThreadPlacement extends InheritedWidget {
  const RaftThreadPlacement({
    super.key,
    required this.split,
    required this.focused,
    this.foldedInSideRow = false,
    this.toggleFocus,
    required super.child,
  });
  final bool split, focused;

  final bool foldedInSideRow;

  final VoidCallback? toggleFocus;

  static RaftThreadPlacement? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RaftThreadPlacement>();

  @override
  bool updateShouldNotify(RaftThreadPlacement old) =>
      split != old.split ||
      focused != old.focused ||
      foldedInSideRow != old.foldedInSideRow;
}

class _RaftAdaptiveWorkspaceState extends State<RaftAdaptiveWorkspace> {
  final mainSlot = GlobalKey();
  final threadSlot = GlobalKey();
  final profileSlot = GlobalKey();
  final railSlot = GlobalKey();
  final sidebarSlot = GlobalKey();

  bool columns(double conversationWidth, double threadSize) =>
      widget.thread != null &&
      widget.profile != null &&
      conversationWidth - threadSize - profileWidth >= 320;

  bool focusedThread(bool split) =>
      split &&
      focusMode &&
      widget.focusScope != null &&
      widget.thread != null &&
      widget.profile == null;

  bool focusMode = false;

  void toggleFocus() => setState(() => focusMode = !focusMode);

  Widget conversation({
    required bool split,
    bool foldInSideRow = false,
    double threadSize = 0,
    double conversationWidth = 0,
  }) {
    final hasSide = widget.thread != null || widget.profile != null;
    final folded = hasSide && !split;
    final focused = focusedThread(split);
    final both = split && columns(conversationWidth, threadSize);
    final profileOverThread =
        widget.thread != null && widget.profile != null && !both;
    final hideMain = widget.thread != null && (!split || focused);
    widget.onPresentationChanged?.call(
      !hideMain,
      widget.thread != null && !(widget.profile != null && !both),
    );
    Widget thread() => KeyedSubtree(
      key: threadSlot,
      child: RaftThreadPlacement(
        split: split,
        focused: focused,
        foldedInSideRow: foldInSideRow,
        toggleFocus:
            split && widget.focusScope != null && widget.profile == null
            ? toggleFocus
            : null,
        child: RaftCoveredPane(
          covered: widget.profile != null && !both,
          child: widget.thread!,
        ),
      ),
    );
    Widget profile() => KeyedSubtree(key: profileSlot, child: widget.profile!);
    Widget mainContent({required bool visible}) => Visibility(
      visible: visible,
      maintainState: true,
      child: _FoldedWorkspaceThread(
        thread: foldInSideRow ? thread() : null,
        child: RaftCoveredPane(
          covered: folded && widget.profile != null,
          child: widget.content,
        ),
      ),
    );
    Widget panel(
      Key key,
      double? width,
      Widget child, {
      required bool sideFrame,
    }) => Builder(
      builder: (context) {
        final t = RaftTokens.of(context);
        final border = RaftPanelEdge.leftFor(
          t,
          RaftPanelPresentation.attached,
        )!;
        return RaftStatusBarSource(
          color: Colors.transparent,
          border: _opaqueOver(border, t.canvas),
          child: sideFrame
              ? SizedBox(
                  key: key,
                  width: width,
                  child: RaftSidePanelFrame(
                    placement: RaftSidePanelPlacement.docked,
                    child: child,
                  ),
                )
              : Container(
                  key: key,
                  width: width,
                  decoration: BoxDecoration(border: border),
                  child: child,
                ),
        );
      },
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Row(
          children: [
            if (focused)
              Offstage(
                child: SizedBox(
                  width: math.max(0, conversationWidth - threadSize),
                  child: KeyedSubtree(
                    key: mainSlot,
                    child: mainContent(visible: false),
                  ),
                ),
              )
            else
              Expanded(
                child: KeyedSubtree(
                  key: mainSlot,
                  child: mainContent(visible: !hideMain || foldInSideRow),
                ),
              ),
            if (focused)
              Expanded(
                child: panel(
                  const Key('workspace-thread-panel'),
                  null,
                  thread(),
                  sideFrame: true,
                ),
              )
            else if (split && both) ...[
              panel(
                const Key('workspace-thread-panel'),
                threadSize,
                thread(),
                sideFrame: true,
              ),
              panel(
                const Key('workspace-profile-panel'),
                profileWidth,
                profile(),
                sideFrame: false,
              ),
            ] else if (split && profileOverThread)
              panel(
                const Key('workspace-thread-panel'),
                threadSize,
                Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(child: ExcludeFocus(child: thread())),
                    Positioned.fill(child: profile()),
                  ],
                ),
                sideFrame: true,
              )
            else if (split && widget.thread != null)
              panel(
                const Key('workspace-thread-panel'),
                threadSize,
                thread(),
                sideFrame: true,
              )
            else if (split && widget.profile != null)
              panel(
                const Key('workspace-profile-panel'),
                profileWidth,
                profile(),
                sideFrame: false,
              ),
          ],
        ),
        if (folded && widget.thread != null && !foldInSideRow)
          Positioned.fill(
            child: widget.profile == null
                ? thread()
                : ExcludeFocus(child: thread()),
          ),
        if (folded && widget.profile != null) Positioned.fill(child: profile()),
      ],
    );
  }

  Widget? retainedSidebar;
  late double sidebarWidth = widget.sidebarWidth.clamp(180, 320);
  late double threadWidth = widget.threadWidth;
  late double profileWidth = clampProfile(widget.profileWidth);
  Listenable? _sideChanges;
  static const _emptySideWidths = (saved: 0.0, floor: 0.0);
  var _sideWidths = _emptySideWidths;

  RaftWorkspaceSideRow? get sideRow =>
      widget.thread != null && widget.profile == null ? widget.sideRow : null;

  void _bindSideRow() {
    final row = sideRow;
    if (!identical(_sideChanges, row?.changes)) {
      _sideChanges?.removeListener(_sideRowChanged);
      _sideChanges = row?.changes;
      _sideChanges?.addListener(_sideRowChanged);
    }
    _sideWidths = row?.widths() ?? _emptySideWidths;
  }

  void _sideRowChanged() {
    final widths = sideRow?.widths() ?? _emptySideWidths;
    if (widths != _sideWidths) setState(() => _sideWidths = widths);
  }

  @override
  void initState() {
    super.initState();
    _bindSideRow();
  }

  @override
  void dispose() {
    _sideChanges?.removeListener(_sideRowChanged);
    super.dispose();
  }

  static double clampProfile(double value) => value.clamp(
    RaftAdaptiveWorkspace.profileMinWidth,
    RaftAdaptiveWorkspace.profileMaxWidth,
  );

  @override
  void didUpdateWidget(RaftAdaptiveWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bindSideRow();
    if (focusMode &&
        (widget.focusScope == null ||
            widget.focusScope != oldWidget.focusScope ||
            widget.thread == null ||
            widget.profile != null)) {
      focusMode = false;
    }
    if (oldWidget.sidebarWidth != widget.sidebarWidth) {
      sidebarWidth = widget.sidebarWidth.clamp(180, 320);
    }
    if (oldWidget.threadWidth != widget.threadWidth) {
      threadWidth = widget.threadWidth;
    }
    if (oldWidget.profileWidth != widget.profileWidth) {
      profileWidth = clampProfile(widget.profileWidth);
    }
  }

  void resizeSidebar(double value) {
    setState(() => sidebarWidth = value.clamp(180, 320));
    widget.onPanelWidthsChanged?.call(sidebarWidth, threadWidth);
  }

  void resizeProfile(double value) =>
      setState(() => profileWidth = clampProfile(value));

  void resizeThread(double value, double maximum) {
    setState(() => threadWidth = value.clamp(360, maximum));
    widget.onPanelWidthsChanged?.call(sidebarWidth, threadWidth);
  }

  Widget navigationRail(RaftTokens t, double railWidth, bool onRight) {
    final rail = RaftRailEdgeScope(onRight: onRight, child: widget.rail);
    final divider = (onRight) && !widget.sidebarVisible
        ? Border(left: BorderSide(color: t.colors['line-muted']!))
        : null;
    return SizedBox(
      key: railSlot,
      width: railWidth,
      child: RaftStatusBarSource(
        color: Colors.transparent,
        border: divider == null ? null : _opaqueOver(divider, t.canvas),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(border: divider),
          child: rail,
        ),
      ),
    );
  }

  Widget navigationSidebar(RaftTokens t, Color color, Border border) =>
      Offstage(
        key: sidebarSlot,
        offstage: !widget.sidebarVisible,
        child: retainedSidebar == null
            ? const SizedBox.shrink()
            : TickerMode(
                enabled: widget.sidebarVisible,
                child: ExcludeFocus(
                  excluding: !widget.sidebarVisible,
                  child: RaftStatusBarSource(
                    color: color,
                    border: _opaqueOver(border, t.canvas),
                    child: Container(
                      key: const Key('workspace-sidebar-panel'),
                      width: sidebarWidth,
                      decoration: BoxDecoration(color: color, border: border),
                      child: Material(color: color, child: retainedSidebar),
                    ),
                  ),
                ),
              ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      if (width < RaftAdaptiveWorkspace.desktopMinWidth) {
        retainedSidebar = null;
        final railed = widget.mobileRail != null;
        final screenHeight = MediaQuery.sizeOf(context).height;
        final sideInsets = MediaQuery.viewPaddingOf(context);
        final railOnRight = RaftRailSideScope.onRight(
          RaftRailSideScope.of(context),
          Directionality.of(context),
        );
        return _MobileKeyboardLayout(
          floating: widget.mobileNavigationFloating && !railed,
          clearance: widget.mobileNavigationClearance,
          navigation: widget.mobileNavigation,
          rail: railed
              ? RaftRailEdgeScope(
                  onRight: railOnRight,
                  child: widget.mobileRail!,
                )
              : null,
          railWidth: railed
              ? RaftLayoutMetrics.railWidth(
                      RaftTokens.of(context),
                      screenHeight,
                    ) +
                    (railOnRight ? sideInsets.right : sideInsets.left)
              : 0,
          railOnRight: railOnRight,
          body: conversation(split: false),
        );
      }
      if (widget.sidebarVisible) retainedSidebar = widget.sidebar;
      final t = RaftTokens.of(context);
      final railWidth = RaftLayoutMetrics.railWidth(
        t,
        MediaQuery.sizeOf(context).height,
      );
      final onRight = widget.navigationOnRight;
      final sidebarColor = t.colors['layer-sidebar'] ?? t.sidebar;
      final sidebarLine = BorderSide(
        color: t.colors['line-sidebar-frame'] ?? t.colors['line-muted']!,
        width: t.size('stroke.sidebarFrame', fallback: 1),
      );
      final sidebarBorder = onRight
          ? Border(left: sidebarLine)
          : Border(right: sidebarLine);
      final hasThread = widget.thread != null || widget.profile != null;
      final conversationWidth =
          width -
          railWidth -
          (widget.sidebarVisible ? sidebarWidth : 0) -
          widget.trailingExtent;
      final (saved: sideSaved, floor: sideFloor) = _sideWidths;
      const chatMin = 360.0;
      const threadMin = 360.0;
      final splitMin = sideFloor > 0
          ? chatMin + threadMin + sideFloor
          : RaftLayoutMetrics.threadSplitContainerWidth;
      final sideThread =
          hasThread &&
          conversationWidth >= splitMin &&
          (width >= RaftLayoutMetrics.threadPortraitSplitViewport ||
              width > MediaQuery.sizeOf(context).height);
      final standaloneMax =
          (width - railWidth - (widget.sidebarVisible ? sidebarWidth : 0) - 320)
              .clamp(threadMin, width * .6);
      final threadMax = sideFloor > 0
          ? math.min(
              standaloneMax,
              math.max(threadMin, conversationWidth - chatMin - sideFloor),
            )
          : standaloneMax;
      final savedThread = threadWidth.clamp(threadMin, standaloneMax);
      final deficit = savedThread + sideSaved + chatMin - conversationWidth;
      final actualThread = sideFloor > 0 && sideThread && deficit > 0
          ? savedThread -
                deficit *
                    (savedThread - threadMin) /
                    (savedThread - threadMin + sideSaved - sideFloor)
          : savedThread;
      return Stack(
        fit: StackFit.expand,
        children: [
          Row(
            textDirection: TextDirection.ltr,
            children: [
              if (!onRight) navigationRail(t, railWidth, onRight),
              if (!onRight) navigationSidebar(t, sidebarColor, sidebarBorder),
              Expanded(
                child: RaftNavigationColumnScope(
                  onRight: onRight,
                  child: conversation(
                    split: sideThread,
                    foldInSideRow: !sideThread && sideFloor > 0,
                    threadSize: actualThread,
                    conversationWidth: conversationWidth,
                  ),
                ),
              ),
              SizedBox(width: widget.trailingExtent),
              if (onRight) navigationSidebar(t, sidebarColor, sidebarBorder),
              if (onRight) navigationRail(t, railWidth, onRight),
            ],
          ),
          if (widget.sidebarVisible)
            Positioned(
              left: onRight ? null : railWidth + sidebarWidth - 4,
              right: onRight ? railWidth + sidebarWidth - 4 : null,
              top: 0,
              bottom: 0,
              width: 8,
              child: RaftPanelResizeHandle(
                key: const Key('sidebar-resize-handle'),
                label: widget.sidebarResizeLabel,
                value: sidebarWidth,
                reversed: onRight,
                onChanged: resizeSidebar,
              ),
            ),
          if (sideThread && widget.thread != null && !focusedThread(sideThread))
            Positioned(
              right:
                  (columns(conversationWidth, actualThread)
                      ? profileWidth
                      : 0) +
                  actualThread -
                  4 +
                  (onRight
                      ? railWidth + (widget.sidebarVisible ? sidebarWidth : 0)
                      : 0),
              top: 0,
              bottom: 0,
              width: 8,
              child: RaftPanelResizeHandle(
                key: const Key('thread-resize-handle'),
                label: widget.threadResizeLabel,
                value: actualThread,
                reversed: true,
                onChanged: (value) => resizeThread(value, threadMax),
              ),
            ),
          if (sideThread &&
              widget.profile != null &&
              (widget.thread == null ||
                  columns(conversationWidth, actualThread)))
            Positioned(
              right:
                  profileWidth -
                  4 +
                  widget.trailingExtent +
                  (onRight
                      ? railWidth + (widget.sidebarVisible ? sidebarWidth : 0)
                      : 0),
              top: 0,
              bottom: 0,
              width: 8,
              child: RaftPanelResizeHandle(
                key: const Key('profile-resize-handle'),
                label: widget.profileResizeLabel,
                value: profileWidth,
                reversed: true,
                onChanged: resizeProfile,
                onChangeEnd: () =>
                    widget.onProfileWidthChanged?.call(profileWidth),
              ),
            ),
        ],
      );
    },
  );
}

class RaftPanelResizeHandle extends StatefulWidget {
  static const double hitExtent = 8;
  const RaftPanelResizeHandle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.reversed = false,
    this.onChangeStart,
    this.onChangeEnd,
    this.hairline = false,
    this.seamLine = false,
    this.min,
    this.max,
    this.defaultValue,
  });
  final String label;
  final double value;

  final double? min, max, defaultValue;
  final ValueChanged<double> onChanged;
  final bool reversed;

  final VoidCallback? onChangeStart;

  final VoidCallback? onChangeEnd;

  final bool hairline;

  final bool seamLine;

  static const double seamOffset = hitExtent / 2;

  @override
  State<RaftPanelResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<RaftPanelResizeHandle> {
  static Color _hairline(RaftTokens t, bool active) {
    final ink = t.colors['foreground']!;
    return active ? ink : ink.withValues(alpha: .25);
  }

  final modality = RaftFocusVisible.shared;
  bool focused = false, hovering = false;
  double? dragValue;

  @override
  void initState() {
    super.initState();
    modality.acquire();
    modality.addListener(_modalityChanged);
  }

  void _modalityChanged() {
    if (focused) setState(() {});
  }

  @override
  void dispose() {
    modality.removeListener(_modalityChanged);
    modality.release();
    super.dispose();
  }

  void change(double delta) {
    widget.onChangeStart?.call();
    widget.onChanged(widget.value + delta);
    widget.onChangeEnd?.call();
  }

  void end() {
    final dragging = dragValue != null;
    setState(() => dragValue = null);
    if (dragging) widget.onChangeEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final focusVisible = focused && modality.keyboard;
    return Semantics(
      label: widget.label,
      value: '${widget.value.round()} px',
      increasedValue: '${widget.value.round() + 16} px',
      decreasedValue: '${widget.value.round() - 16} px',
      onIncrease: () => change(16),
      onDecrease: () => change(-16),
      child: Focus(
        onFocusChange: (value) => setState(() => focused = value),
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent || event is KeyRepeatEvent) {
            final step = HardwareKeyboard.instance.isShiftPressed ? 64.0 : 16.0;
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
              change(widget.reversed ? step : -step);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
              change(widget.reversed ? -step : step);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.home &&
                widget.min != null) {
              change(widget.min! - widget.value);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.end &&
                widget.max != null) {
              change(widget.max! - widget.value);
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: RaftHoverRegion(
          cursor: SystemMouseCursors.resizeColumn,
          onEnter: (_) => setState(() => hovering = true),
          onExit: (_) => setState(() => hovering = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (_) {
              widget.onChangeStart?.call();
              setState(() => dragValue = widget.value);
            },
            onHorizontalDragUpdate: (details) {
              dragValue =
                  (dragValue ?? widget.value) +
                  details.delta.dx * (widget.reversed ? -1 : 1);
              widget.onChanged(dragValue!);
            },
            onHorizontalDragEnd: (_) => end(),
            onHorizontalDragCancel: end,
            onDoubleTap: widget.defaultValue == null
                ? null
                : () => change(widget.defaultValue! - widget.value),
            child: SizedBox(
              width: 8,
              child: widget.seamLine
                  ? Stack(
                      children: [
                        Positioned(
                          left: RaftPanelResizeHandle.seamOffset,
                          top: 0,
                          bottom: 0,
                          width: focusVisible ? 2 : 1,
                          child: ColoredBox(
                            color: focusVisible
                                ? t.ink
                                : hovering || dragValue != null
                                ? t.colors['foreground-muted']!
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Container(
                        width: 1,
                        color: widget.hairline
                            ? _hairline(t, hovering || dragValue != null)
                            : focusVisible && !hovering && dragValue == null
                            ? (t.colors['foreground']!)
                            : Colors.transparent,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftRailDestination {
  const RaftRailDestination({
    required this.id,
    required this.label,
    this.icon,
    this.glyph,
    this.iconWidget,
    this.unread = 0,
    this.attention = false,
    this.attentionInactiveOnly = true,
    this.onDoubleClick,
  }) : assert(icon != null || glyph != null || iconWidget != null);
  final String id, label;
  final IconData? icon;
  final RaftGlyph? glyph;
  final Widget? iconWidget;
  final int unread;

  final bool attention, attentionInactiveOnly;

  final VoidCallback? onDoubleClick;
}

class RaftWorkspaceRail extends StatelessWidget {
  const RaftWorkspaceRail({
    super.key,
    required this.destinations,
    required this.selected,
    required this.onSelected,
    required this.workspaceName,
    required this.onWorkspace,
    this.workspaceTooltip = 'Switch Server',
    this.topBar = false,
    this.workspaceHeader,
    this.footer,
    this.thinDivider = false,
    this.phone = false,
    this.itemAreaKey,
  });

  final GlobalKey? itemAreaKey;
  final List<RaftRailDestination> destinations;

  final bool phone;

  final bool topBar;
  final String selected, workspaceName, workspaceTooltip;
  final ValueChanged<String> onSelected;
  final VoidCallback onWorkspace;

  final Widget? workspaceHeader;
  final Widget? footer;

  final bool thinDivider;

  Widget railGlyph(RaftRailDestination destination, double size) =>
      destination.iconWidget ??
      (destination.glyph != null
          ? RaftIcon(destination.glyph!, size: size)
          : Icon(destination.icon, size: size));

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftRailRecipe(
      t,
      viewportHeight: MediaQuery.sizeOf(context).height,
    );
    final bounds = RaftControlBounds(
      visualHeight: recipe.itemSize,
      density: RaftDensityScope.of(context),
    );
    final pointerFrame = topBar && t.desktop;
    final nav = RaftAppRailRecipe.resolve(
      tokens: t.recipeTokens,
      states: t.recipeStates(
        responsive: pointerFrame,
        extra: [if (topBar) 'first-child'],
      ),
    ).nav;
    final navPadding = nav.padding.resolve(Directionality.of(context));
    final headerHeight = RaftLayoutMetrics.shellHeaderHeight(
      t,
      MediaQuery.sizeOf(context).height,
    );
    final visualSize = recipe.itemSize;
    final footerScrolls = phone && MediaQuery.sizeOf(context).height <= 600;

    final onRight = RaftRailEdgeScope.onRightOf(context);
    final divider = thinDivider
        ? recipe.border.copyWith(width: 1)
        : recipe.border;
    final railBorder = recipe.border.width == 0
        ? null
        : onRight
        ? Border(left: divider)
        : Border(right: divider);
    return RaftTapSlopHost(
      child: RaftStatusBarSource(
        color: recipe.background,
        border: railBorder,
        child: Container(
          width: recipe.width,
          padding: EdgeInsets.only(
            left: onRight ? recipe.border.width : 0,
            right: onRight ? 0 : recipe.border.width,
          ),
          decoration: BoxDecoration(color: recipe.background),
          foregroundDecoration: BoxDecoration(border: railBorder),
          child: SafeArea(
            child: Column(
              children: [
                workspaceHeader ??
                    SizedBox(
                      height: headerHeight,
                      child: RaftTooltip(
                        message: workspaceTooltip,
                        child: RaftButton.iconAction(
                          key: const Key('rail-workspace'),
                          constraints: BoxConstraints.tightFor(
                            width: bounds.layoutHeight,
                            height: bounds.layoutHeight,
                          ),
                          onPressed: onWorkspace,
                          icon: _RailAvatar(
                            name: workspaceName,
                            size: visualSize - 4,
                          ),
                        ),
                      ),
                    ),
                Expanded(
                  key: itemAreaKey,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      phone ? 0 : t.size('space.railInline', fallback: 0),
                      pointerFrame
                          ? navPadding.top
                          : topBar
                          ? MediaQuery.sizeOf(context).height <= 600
                                ? 4
                                : 8
                          : t.size(
                              MediaQuery.sizeOf(context).height <= 600
                                  ? 'space.railNavTopCompact'
                                  : 'space.railNavTop',
                              fallback: navPadding.top,
                            ),
                      phone ? 0 : t.size('space.railInline', fallback: 0),
                      t.size('space.railNavBottom', fallback: 8),
                    ),
                    child: Column(
                      spacing: pointerFrame
                          ? t.themeOverrides?.geometry['space.railItemGap'] ??
                                nav.rowGap ??
                                0
                          : t.size(
                              'space.railItemGap',
                              fallback: nav.rowGap ?? 0,
                            ),
                      children: [
                        for (final d in destinations)
                          RaftMouseDoubleClick(
                            onDoubleClick: d.onDoubleClick,
                            child: RaftWorkspaceRailAction(
                              key: ValueKey('rail-${d.id}'),
                              label: d.label,
                              semanticLabel: d.unread > 0
                                  ? raftFormat(
                                      context,
                                      '{label}, {count} unread',
                                      {
                                        'label': d.label,
                                        'count': '${d.unread}',
                                      },
                                    )
                                  : d.label,
                              glyph: d.glyph,
                              icon: railGlyph(d, recipe.glyphSize),
                              navigation: true,
                              selected: selected == d.id,
                              badge: d.unread > 0
                                  ? RaftRailUnreadCount(count: d.unread)
                                  : null,
                              attention:
                                  d.attention &&
                                  (!d.attentionInactiveOnly ||
                                      selected != d.id),
                              onPressed: () {
                                if (d.onDoubleClick != null &&
                                    RaftMouseDoubleClick.secondClick) {
                                  return;
                                }
                                onSelected(d.id);
                              },
                            ),
                          ),
                        if (footerScrolls && footer != null) footer!,
                      ],
                    ),
                  ),
                ),
                if (!footerScrolls && footer != null) footer!,
                SizedBox(height: t.size('space.railBottom', fallback: 8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RailAvatar extends StatelessWidget {
  const _RailAvatar({required this.name, required this.size});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    return RaftMountedAvatarFrame(
      name: name,
      identity: RaftMountedAvatarIdentity.server,
      extent: MediaQuery.sizeOf(context).height <= 600 ? 32 : size,
    );
  }
}

class RaftRailUnreadCount extends StatelessWidget {
  const RaftRailUnreadCount({super.key, required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final tokens = RaftTokens.of(context);
    final recipe = RaftAppRailRecipe.resolve(
      states: tokens.recipeStates(),
      tokens: tokens.recipeTokens,
    );
    return RaftRecipeBox(
      style: recipe.itemBadge,
      tokens: tokens.recipeTokens,
      child: Text(count > 99 ? '99+' : '$count'),
    );
  }
}

class _MobileKeyboardLayout extends StatelessWidget {
  const _MobileKeyboardLayout({
    required this.floating,
    required this.clearance,
    required this.navigation,
    required this.rail,
    required this.railWidth,
    required this.railOnRight,
    required this.body,
  });

  final bool floating;
  final double clearance;
  final Widget? navigation, rail;
  final double railWidth;
  final bool railOnRight;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final inFlowBar = navigation != null && !floating;
    EdgeInsets withoutRailInset(EdgeInsets insets) => rail == null
        ? insets
        : railOnRight
        ? insets.copyWith(right: 0)
        : insets.copyWith(left: 0);
    final padding = inFlowBar
        ? 0.0
        : navigation != null
        ? math.max(0.0, clearance + media.viewPadding.bottom - keyboard)
        : media.padding.bottom;
    final content = MediaQuery(
      data: media.copyWith(
        viewInsets: media.viewInsets.copyWith(bottom: 0),
        padding: withoutRailInset(media.padding).copyWith(bottom: padding),
        viewPadding: withoutRailInset(media.viewPadding).copyWith(
          bottom: inFlowBar
              ? 0
              : keyboard > 0
              ? media.padding.bottom
              : media.viewPadding.bottom,
        ),
      ),
      child: body,
    );
    return CustomMultiChildLayout(
      delegate: _MobileKeyboardLayoutDelegate(
        floating: floating,
        keyboard: keyboard,
        railWidth: rail == null ? 0 : railWidth,
        railOnRight: railOnRight,
      ),
      children: [
        LayoutId(id: _MobileSlot.content, child: content),
        if (navigation != null)
          LayoutId(id: _MobileSlot.navigation, child: navigation!),
        if (rail != null) LayoutId(id: _MobileSlot.rail, child: rail!),
      ],
    );
  }
}

enum _MobileSlot { content, navigation, rail }

class _MobileKeyboardLayoutDelegate extends MultiChildLayoutDelegate {
  _MobileKeyboardLayoutDelegate({
    required this.floating,
    required this.keyboard,
    required this.railWidth,
    required this.railOnRight,
  });

  final bool floating;
  final double keyboard;
  final double railWidth;
  final bool railOnRight;

  @override
  void performLayout(Size size) {
    var regionLeft = 0.0, regionWidth = size.width;
    if (hasChild(_MobileSlot.rail)) {
      final width = railWidth.clamp(0.0, size.width);
      layoutChild(
        _MobileSlot.rail,
        BoxConstraints.tightFor(width: width, height: size.height),
      );
      positionChild(
        _MobileSlot.rail,
        Offset(railOnRight ? size.width - width : 0, 0),
      );
      regionWidth = size.width - width;
      if (!railOnRight) regionLeft = width;
    }
    var reserved = 0.0;
    if (hasChild(_MobileSlot.navigation)) {
      final bar = layoutChild(
        _MobileSlot.navigation,
        floating
            ? BoxConstraints.tightFor(width: regionWidth)
            : BoxConstraints(maxWidth: regionWidth),
      );
      positionChild(
        _MobileSlot.navigation,
        Offset(
          regionLeft + (regionWidth - bar.width) / 2,
          size.height - bar.height,
        ),
      );
      if (!floating) reserved = bar.height;
    }
    final bottom = keyboard > reserved ? keyboard : reserved;
    layoutChild(
      _MobileSlot.content,
      BoxConstraints.tight(
        Size(regionWidth, (size.height - bottom).clamp(0.0, size.height)),
      ),
    );
    positionChild(_MobileSlot.content, Offset(regionLeft, 0));
  }

  @override
  bool shouldRelayout(_MobileKeyboardLayoutDelegate old) =>
      old.floating != floating ||
      old.keyboard != keyboard ||
      old.railWidth != railWidth ||
      old.railOnRight != railOnRight;
}

Border _opaqueOver(Border border, Color backdrop) => Border(
  left: border.left.copyWith(
    color: Color.alphaBlend(border.left.color, backdrop),
  ),
  right: border.right.copyWith(
    color: Color.alphaBlend(border.right.color, backdrop),
  ),
);
