import 'raft/button.dart';
import 'hover_region.dart';
import 'focus_visible.dart';
import 'covered_pane.dart';
import 'interaction.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'localization.dart';
import 'panel_edge.dart';
import 'panel_layout.dart' show RaftPanelHeaderChrome, raftProfileExpandAction;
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

/// A window-sized workspace layout. Panel sizes follow the Web panel contract.
/// The host owns navigation, persistence, and the mobile application bar.
///
/// Visited desktop sidebars retain state while hidden; their latest data widgets
/// are applied when shown. Change [key] when the content's authority changes.
class RaftAdaptiveWorkspace extends StatefulWidget {
  const RaftAdaptiveWorkspace({
    super.key,
    required this.content,
    required this.sidebar,
    required this.rail,
    this.thread,
    this.profile,
    this.profileWidth = profileDefaultWidth,
    this.profileWidthBounds = defaultProfileWidthBounds,
    this.onProfileWidthChanged,
    this.profileResizeLabel = 'Resize profile',
    this.onPresentationChanged,
    this.sidebarVisible = true,
    this.railVisible = true,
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
    this.threadOnly = false,
  });
  final Widget content, sidebar, rail;

  /// Side columns owned by [content]. Before they would clip in a desktop
  /// split, the thread folds into [foldedThreadOf] inside the conversation.
  final RaftWorkspaceSideRow? sideRow;

  static Widget? foldedThreadOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_FoldedWorkspaceThread>()
      ?.thread;

  static RaftDockedWorkspaceThread? dockedThreadOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_FoldedWorkspaceThread>()
          ?.docked;

  /// Thread focus mode (Web `uiStore.threadMaximized`): while the thread sits
  /// beside its conversation, the conversation column can be hidden so the
  /// thread takes the whole row. This widget owns the on/off choice; the host
  /// only says where it may apply. A non-null [focusScope] (the conversation
  /// the thread belongs to) offers the choice; the choice is dropped for good
  /// when the scope changes or goes null, the thread closes or a profile opens
  /// (Web `restoreThreadLayout`). Layout only: it takes effect where the window
  /// shows the side thread (a narrower window keeps the choice without
  /// applying it). The hidden conversation stays mounted but is not presented,
  /// so nothing reads it meanwhile.
  final String? focusScope;

  /// The thread is all there is to show (a desktop window of its own, Web
  /// ThreadObjectWindows): it fills the row as in focus mode, for good, with
  /// no choice offered. The conversation stays mounted, never presented.
  final bool threadOnly;

  /// The desktop layout puts its navigation column (rail and sidebar, one
  /// unit) on the physical right edge, and the resizable sidebar's handle,
  /// dividers and the docked [trailingExtent] follow. The host decides (touch
  /// devices follow the rail side choice, see
  /// `RaftWindowClass.desktopNavigationOnRight`); computers keep the left.
  final bool navigationOnRight;

  /// The host derives this from the mounted route, not panel width or theme.
  /// Tasks and content masters exclude conversation navigation from layout,
  /// interaction and semantics.
  final bool sidebarVisible;

  /// False drops the desktop rail and its width (a window showing one
  /// conversation, which has no navigation of its own).
  final bool railVisible;
  final Widget? thread, mobileNavigation;

  /// The phone layout's navigation when [phoneRailOf] holds: the desktop rail
  /// on the leading edge instead of the bottom bar. Null on pages without root
  /// navigation. [mobileNavigation] then only carries what docks at the bottom
  /// of the content (the live activity strip) and never floats.
  final Widget? mobileRail;

  /// Web `ProfilePanel`: the profile side panel, a surface of its own beside
  /// the thread (both stay mounted); it overlays the thread when the
  /// conversation is too narrow for three columns, and the whole workspace
  /// when folded.
  final Widget? profile;
  final double profileWidth;
  final ({double contentFloor, double maxWidth}) profileWidthBounds;

  /// The host stores the accepted width when the resize ends.
  final ValueChanged<double>? onProfileWidthChanged;
  final String profileResizeLabel;
  static const profileMinWidth = 300.0, profileMaxWidth = 600.0;
  static const profileDefaultWidth = 400.0;
  static const defaultProfileWidthBounds = (
    contentFloor: 320.0,
    maxWidth: profileMaxWidth,
  );

  static double fitDefaultProfileWidth({
    required double available,
    required double preferred,
  }) {
    if (preferred != profileDefaultWidth) return preferred;
    const masterRoom = profileDefaultWidth - 360;
    final profileRoom =
        profileDefaultWidth - defaultProfileWidthBounds.contentFloor;
    final totalRoom = masterRoom + profileRoom;
    final deficit = (profileDefaultWidth * 2 - available).clamp(0.0, totalRoom);
    return (preferred - deficit * profileRoom / totalRoom).roundToDouble();
  }

  final void Function(bool mainVisible, bool threadVisible)?
  onPresentationChanged;

  /// Source MobileBottomBarStack overlays the bars on the content.
  final bool mobileNavigationFloating;

  /// Space the floating bar covers above the system inset (Web
  /// `.mobile-nav-clearance`, see `raftTabBarClearance`). Reported to the
  /// content as bottom padding so scroll views clear the capsule.
  final double mobileNavigationClearance;
  final double sidebarWidth, threadWidth;
  final void Function(double sidebarWidth, double threadWidth)?
  onPanelWidthsChanged;
  final String sidebarResizeLabel, threadResizeLabel;

  /// A separately owned docked panel reserves content width without changing
  /// the viewport breakpoint or remounting the rail, sidebar and editor.
  final double trailingExtent;

  // MainLayout and the overlay ThreadPanel use the pinned Web md/lg cuts.
  static const desktopMinWidth = RaftLayoutMetrics.desktopBreakpoint;
  static const threadMinWidth = RaftLayoutMetrics.threadOverlayBreakpoint;

  /// The single compact-layout predicate. Route presentation (platform page vs
  /// desktop dialog or docked detail), history projection and dismissal logic
  /// must all use it rather than the platform, so a narrow desktop window gets
  /// the same pages as a phone and never mixes the two models.
  static bool compactOf(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width < desktopMinWidth ||
        size.height < RaftLayoutMetrics.compactHeightBreakpoint;
  }

  /// Navigation placement inside the compact layout: true when the phone's
  /// root navigation is the left rail (wide foldable, landscape phone,
  /// 600-767 dp windows; see [RaftWindowClass]) rather than the bottom bar.
  /// Presentation only: routes and dialogs keep using [compactOf].
  ///
  /// [side] is the rail side to decide with (the hinge rule depends on it);
  /// without it the nearest [RaftRailSideScope] answers.
  static bool phoneRailOf(BuildContext context, {RaftRailSide? side}) {
    if (!compactOf(context)) return false;
    final size = MediaQuery.sizeOf(context);
    // Folds only matter once the window is rail-sized: a portrait phone must
    // not depend on `displayFeatures` at all (see RaftTextScaling).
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

typedef RaftDockedWorkspaceThread = ({Widget child, double width});

class _FoldedWorkspaceThread extends InheritedWidget {
  const _FoldedWorkspaceThread({
    required this.thread,
    required this.docked,
    required super.child,
  });
  final Widget? thread;
  final RaftDockedWorkspaceThread? docked;

  @override
  bool updateShouldNotify(_FoldedWorkspaceThread old) =>
      thread != old.thread || docked != old.docked;
}

/// How the thread slot is presented (read by the thread's own menu): beside
/// the conversation ([split]) and, then, whether the conversation is hidden
/// for focus mode ([focused]). Absent when the thread is a page of its own.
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

  /// The thread replaces the conversation inside a row with other columns.
  final bool foldedInSideRow;

  /// Switches focus mode; null where it is not offered (the thread is a page,
  /// no conversation to hide, or a profile panel is open).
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
  bool profileExpanded = false;
  final profileSlot = GlobalKey();
  // The navigation column keeps its state when it swaps sides.
  final railSlot = GlobalKey();
  final sidebarSlot = GlobalKey();

  /// Whether the thread and the profile share the right side (both columns)
  /// rather than the profile covering the thread.
  bool columns(double conversationWidth, double threadSize) =>
      widget.thread != null &&
      widget.profile != null &&
      conversationWidth - threadSize - profileWidth >= 320;

  /// Focus mode is in effect: a side thread, no profile panel beside it.
  bool focusedThread(bool split) =>
      split &&
      (widget.threadOnly || focusMode && widget.focusScope != null) &&
      widget.thread != null &&
      widget.profile == null;

  /// The person's choice (see [RaftAdaptiveWorkspace.focusScope]).
  bool focusMode = false;

  void toggleFocus() => setState(() => focusMode = !focusMode);

  Widget conversation({
    required bool split,
    bool foldInSideRow = false,
    bool dockInSideRow = false,
    double threadSize = 0,
    double conversationWidth = 0,
    double? profileSize,
  }) {
    final hasSide = widget.thread != null || widget.profile != null;
    final folded = hasSide && !split;
    final focused = focusedThread(split);
    final both = split && columns(conversationWidth, threadSize);
    final profileOverThread =
        widget.thread != null && widget.profile != null && !both;
    // Visibility keeps the same state owner, excludes hidden focus/semantics,
    // and exposes presentation admission independently of accepted row data.
    // A thread replaces the main conversation when folded; a profile overlay
    // only covers it (Web `absolute inset-0 z-30`), the chat stays mounted
    // and active underneath.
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
        // Read where the thread is mounted, not where it is built: folded in
        // the side row it hangs inside the conversation slot, and a pane
        // covering that slot covers it too. A cover is never cancelled from
        // the inside.
        child: Builder(
          builder: (context) => RaftCoveredPane(
            covered:
                widget.profile != null && !both || RaftCoveredPane.of(context),
            child: widget.thread!,
          ),
        ),
      ),
    );
    Widget profile() => KeyedSubtree(
      key: profileSlot,
      child: split && widget.thread == null
          ? Actions(
              actions: {
                if (profileExpanded)
                  DismissIntent: CallbackAction<DismissIntent>(
                    onInvoke: (_) => setState(() => profileExpanded = false),
                  ),
              },
              child: RaftPanelHeaderChrome(
                actions: [
                  raftProfileExpandAction(
                    context: context,
                    expanded: profileExpanded,
                    onPressed: () =>
                        setState(() => profileExpanded = !profileExpanded),
                  ),
                ],
                child: widget.profile!,
              ),
            )
          : widget.profile!,
    );
    Widget mainContent({required bool visible}) => Visibility(
      visible: visible,
      maintainState: true,
      child: _FoldedWorkspaceThread(
        thread: foldInSideRow ? thread() : null,
        docked: dockInSideRow && !focused
            ? (child: thread(), width: threadWidth)
            : null,
        child: RaftCoveredPane(
          covered:
              (folded && widget.profile != null) || RaftCoveredPane.of(context),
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
        // ThreadPanelRoot / ProfilePanel are attached Panels: their own left
        // border is the divider (dropped when folded).
        final border = RaftPanelEdge.leftFor(
          t,
          RaftPanelPresentation.attached,
        )!;
        // The panel's divider continues up under the status bar; its own
        // header (when flush) publishes the colour over the panel body.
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
              // The conversation stays mounted at its usual width but takes no
              // room: the thread panel fills the row.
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
                profileSize ?? profileWidth,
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
            else if (split && widget.thread != null && !dockInSideRow)
              panel(
                const Key('workspace-thread-panel'),
                threadSize,
                thread(),
                sideFrame: true,
              )
            else if (split && widget.profile != null)
              panel(
                const Key('workspace-profile-panel'),
                profileSize ?? profileWidth,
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
    // The stores also notify for changes on a card that leave its size alone.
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

  double clampProfile(double value) => value.clamp(
    RaftAdaptiveWorkspace.profileMinWidth,
    widget.profileWidthBounds.maxWidth,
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
    if (oldWidget.profileWidth != widget.profileWidth ||
        oldWidget.profileWidthBounds != widget.profileWidthBounds) {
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

  /// The rail slot of the desktop layout. Menus it opens (server switcher,
  /// notification centre) go toward the content.
  Widget navigationRail(RaftTokens t, double railWidth, bool onRight) {
    final rail = RaftRailEdgeScope(onRight: onRight, child: widget.rail);
    // Nothing sits between the rail and the content when the sidebar is away;
    // a rail on the right would have no divider facing the content (on the
    // left the content panel's own edge is that line).
    final divider = (onRight) && !widget.sidebarVisible
        ? Border(left: BorderSide(color: t.colors['line-muted']!))
        : null;
    return SizedBox(
      key: railSlot,
      width: railWidth,
      // The same chain with or without the line, so the rail keeps its state.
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

  /// The sidebar slot of the desktop layout: the visited sidebar keeps its
  /// fixed panel width while another route owns the content. Offstage
  /// consumes no width and excludes paint/hit tests/semantics; focus and
  /// tickers are gated separately. Initial hidden routes remain lazy. Hidden
  /// data widgets catch up atomically when shown, without rebuilding the
  /// inactive list on unrelated owner notifications.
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
                    // The sidebar colour and its divider continue up under
                    // the status bar.
                    color: color,
                    border: _opaqueOver(border, t.canvas),
                    child: Container(
                      key: const Key('workspace-sidebar-panel'),
                      width: sidebarWidth,
                      // CSS backgrounds cover the border box too. The inset
                      // Material alone leaves translucent seams on the page.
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
      final short =
          MediaQuery.sizeOf(context).height <
          RaftLayoutMetrics.compactHeightBreakpoint;
      if (width < RaftAdaptiveWorkspace.desktopMinWidth || short) {
        retainedSidebar = null;
        // Keep the content's parent chain stable when a detail hides the bar
        // or the theme switches between in-flow and floating navigation.
        final railed = widget.mobileRail != null;
        // Aspects, not `MediaQuery.of`: this builder re-creates the whole
        // conversation, so it must not depend on `viewInsets`, which changes
        // on every frame of the keyboard animation. The side padding equals
        // the side viewPadding (the keyboard only insets the bottom).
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
          // The rail paints under its side's system inset (cutout, side
          // navigation bar); its own SafeArea keeps the buttons clear of it.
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
      final railWidth = widget.railVisible
          ? RaftLayoutMetrics.railWidth(t, MediaQuery.sizeOf(context).height)
          : 0.0;
      final onRight = widget.navigationOnRight;
      final sidebarColor = t.colors['layer-sidebar'] ?? t.sidebar;
      // The divider always faces the content.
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
      final profileContentFloor = widget.profileWidthBounds.contentFloor;
      final canDockProfile =
          conversationWidth >=
          RaftAdaptiveWorkspace.profileMinWidth + profileContentFloor;
      final hasCompactMaster =
          profileContentFloor <
          RaftAdaptiveWorkspace.defaultProfileWidthBounds.contentFloor;
      // index.css thread-layout: real container680 + landscape or viewport xl.
      final sideThread =
          hasThread &&
          (widget.thread == null
              ? (hasCompactMaster ||
                        width >= RaftLayoutMetrics.threadOverlayBreakpoint) &&
                    canDockProfile
              : conversationWidth >= splitMin &&
                    (width >= RaftLayoutMetrics.threadPortraitSplitViewport ||
                        width > MediaQuery.sizeOf(context).height));
      final dockInSideRow =
          sideThread && sideRow != null && !RaftInteraction.of(context).touch;
      final profileMax = math.max(
        RaftAdaptiveWorkspace.profileMinWidth,
        math.min(
          widget.profileWidthBounds.maxWidth,
          conversationWidth - widget.profileWidthBounds.contentFloor,
        ),
      );
      if (widget.profile == null || !sideThread || widget.thread != null) {
        profileExpanded = false;
      }
      final profileSize = profileExpanded
          ? conversationWidth - 160
          : widget.thread == null
          ? math.min(
              hasCompactMaster
                  ? RaftAdaptiveWorkspace.fitDefaultProfileWidth(
                      available: conversationWidth,
                      preferred: profileWidth,
                    )
                  : profileWidth,
              profileMax,
            )
          : profileWidth;
      // Keep the main conversation usable while resizing a narrow window.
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
      // Before folding, the thread and the side columns share the deficit
      // in proportion to what each has above its content floor.
      final actualThread = sideFloor > 0 && sideThread && deficit > 0
          ? savedThread -
                deficit *
                    (savedThread - threadMin) /
                    (savedThread - threadMin + sideSaved - sideFloor)
          : savedThread;
      // Web resizers overlay panel boundaries; their hit area never consumes
      // conversation width (MainLayout's absolute w-2/-right-1 handles).
      return Stack(
        fit: StackFit.expand,
        children: [
          Row(
            // Physical order: the column sits on the left or the right edge
            // whatever the text direction.
            textDirection: TextDirection.ltr,
            children: [
              if (!onRight && widget.railVisible)
                navigationRail(t, railWidth, onRight),
              if (!onRight) navigationSidebar(t, sidebarColor, sidebarBorder),
              Expanded(
                child: RaftNavigationColumnScope(
                  onRight: onRight,
                  child: conversation(
                    split: sideThread,
                    foldInSideRow: !sideThread && sideFloor > 0,
                    dockInSideRow: dockInSideRow,
                    threadSize: actualThread,
                    conversationWidth: conversationWidth,
                    profileSize: profileSize,
                  ),
                ),
              ),
              SizedBox(width: widget.trailingExtent),
              if (onRight) navigationSidebar(t, sidebarColor, sidebarBorder),
              if (onRight && widget.railVisible)
                navigationRail(t, railWidth, onRight),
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
                min: 180,
                max: 320,
                seamLine: true,
                // A sidebar on the right grows when dragged left.
                reversed: onRight,
                onChanged: resizeSidebar,
              ),
            ),
          if (sideThread &&
              widget.thread != null &&
              !dockInSideRow &&
              !focusedThread(sideThread))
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
                min: threadMin,
                max: threadMax,
                seamLine: true,
                reversed: true,
                onChanged: (value) => resizeThread(value, threadMax),
              ),
            ),
          // The profile panel docked at the far edge (beside the thread, or
          // alone): its own edge is the handle.
          if (sideThread &&
              widget.profile != null &&
              (widget.thread == null ||
                  columns(conversationWidth, actualThread)))
            Positioned(
              right:
                  profileSize -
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
                value: profileSize,
                min: RaftAdaptiveWorkspace.profileMinWidth,
                max: profileExpanded ? profileSize : profileMax,
                seamLine: true,
                reversed: true,
                onChanged: (width) {
                  if (profileExpanded) setState(() => profileExpanded = false);
                  resizeProfile(math.min(width, profileMax));
                },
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
  /// MainLayout's overlaid w-2 hit strip consumes no panel layout width.
  static const double hitExtent = 8;
  const RaftPanelResizeHandle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.reversed = false,
    this.verticalKeys = false,
    this.keyboardStep = 16,
    this.keyboardLargeStep = 64,
    this.onReset,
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

  /// Web `ColumnResizeHandle` keys: Home / End go to the [min] / [max] width
  /// and a double click restores [defaultValue]; each is off when null.
  final double? min, max, defaultValue;
  final ValueChanged<double> onChanged;
  final bool reversed;
  final bool verticalKeys;
  final double keyboardStep, keyboardLargeStep;
  final VoidCallback? onReset;

  /// A drag began (Web's `handleResizeStart`).
  final VoidCallback? onChangeStart;

  /// A drag ended, or a keyboard / semantics step landed (Web persists the
  /// width on pointer up).
  final VoidCallback? onChangeEnd;

  /// The public page's PanelResizeHandle: a `w-px bg-foreground/25` rule
  /// (`group-hover:bg-foreground`) centred on the strip, always
  /// painted. The signed-in shell's resizers paint nothing.
  final bool hairline;

  /// On a column seam (Web ColumnResizeHandle SEAM_CLASS): nothing at rest, a
  /// 1px foreground-muted line on hover and while dragging. The line is the
  /// strip's pixel right of its centre ([seamOffset]), so a host puts the
  /// strip [seamOffset] left of the seam's pixel and the line lies on it.
  final bool seamLine;

  /// Where a [seamLine] handle's line lies in its [hitExtent] strip.
  static const double seamOffset = hitExtent / 2;

  @override
  State<RaftPanelResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<RaftPanelResizeHandle> {
  /// `bg-foreground/25 group-hover:bg-foreground`.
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
      increasedValue: '${(widget.value + widget.keyboardStep).round()} px',
      decreasedValue: '${(widget.value - widget.keyboardStep).round()} px',
      onIncrease: () => change(widget.keyboardStep),
      onDecrease: () => change(-widget.keyboardStep),
      child: Focus(
        onFocusChange: (value) => setState(() => focused = value),
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent || event is KeyRepeatEvent) {
            // Shift: the large step (Web KEYBOARD_STEP_LARGE).
            final step = HardwareKeyboard.instance.isShiftPressed
                ? widget.keyboardLargeStep
                : widget.keyboardStep;
            if (event.logicalKey ==
                (widget.verticalKeys
                    ? LogicalKeyboardKey.arrowUp
                    : LogicalKeyboardKey.arrowLeft)) {
              change(widget.reversed ? step : -step);
              return KeyEventResult.handled;
            }
            if (event.logicalKey ==
                (widget.verticalKeys
                    ? LogicalKeyboardKey.arrowDown
                    : LogicalKeyboardKey.arrowRight)) {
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
          // A row seam is drawn rotated; the platform cursor is not.
          cursor: widget.verticalKeys
              ? SystemMouseCursors.resizeRow
              : SystemMouseCursors.resizeColumn,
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
            onDoubleTap: widget.defaultValue == null && widget.onReset == null
                ? null
                : () {
                    if (widget.onReset != null) {
                      widget.onReset!();
                    } else {
                      change(widget.defaultValue! - widget.value);
                    }
                  },
            // A [seamLine] handle lights its seam on hover and drag (Web
            // SEAM_CLASS); the others paint nothing there, only the cursor
            // changes. A keyboard-focused seam is 2px in foreground ink.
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

/// One destination in the app rail. User-generated names remain untranslated.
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

  /// Source binary attention; numeric unread remains a separate library API.
  final bool attention, attentionInactiveOnly;

  /// LeftRail `onDoubleClick` (Activity: jump to the first unread). Mouse and
  /// trackpad only; a tap keeps selecting the destination.
  final VoidCallback? onDoubleClick;
}

/// The rail's last item, More (Web RailPlacesNav): the destinations past
/// [fixedCount] that don't fit the rail's height go into it, in order.
@immutable
class RaftRailOverflow {
  const RaftRailOverflow({
    required this.fixedCount,
    required this.more,
    this.onPlaceSlots,
    this.trailingCount = 0,
  });

  /// The leading destinations that always show (Search).
  final int fixedCount;

  /// The last destinations, after the places and before More, that always
  /// show (a Guest's Saved; Web RailPlacesNav `trailingCount`).
  final int trailingCount;

  /// Told, each layout, how many places the rail has room for after the
  /// fixed ones and before More (a drag asks whether a place would fit).
  final ValueChanged<int>? onPlaceSlots;

  /// More, given the destinations that didn't fit (none when all do).
  final Widget Function(List<RaftRailDestination> hidden) more;

  /// How many of [placeCount] places show when [slots] items fit: after the
  /// fixed ones, with More always last (railPlaceList.ts visiblePlaceCount).
  static int visiblePlaces(int placeCount, int slots, int fixedCount) =>
      (slots - fixedCount - 1).clamp(0, placeCount);

  /// Whole items of [extent] px, [gap] apart, in [available] px.
  static int slots(double available, double extent, double gap) {
    if (!available.isFinite || extent <= 0) return 1 << 30;
    final step = extent + math.max(0, gap);
    return math.max(0, ((available + math.max(0, gap)) / step).floor());
  }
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
    this.decor,
    this.thinDivider = false,
    this.phone = false,
    this.itemAreaKey,
    this.overflow,
    this.onDestinationMenu,
    this.wrapDestination,
    this.tooltips = true,
  });

  /// Wraps each destination's item (a host that drags it listens to its
  /// pointer and keys, and dims the one held).
  final Widget Function(RaftRailDestination destination, Widget item)?
  wrapDestination;

  /// The items' tooltips; off while a place is dragged (Web railDrag).
  final bool tooltips;

  /// Fit the destinations to the rail's height, the rest in More.
  final RaftRailOverflow? overflow;

  /// A destination's own menu: right click, or a touch long press.
  final void Function(RaftRailDestination destination, Offset globalPosition)?
  onDestinationMenu;

  /// Marks the scrolling destination list (hosts measure it, for example to
  /// exclude the rail from system back gestures).
  final GlobalKey? itemAreaKey;
  final List<RaftRailDestination> destinations;

  /// The rail stands in for the phone's bottom bar: touch buttons keep their
  /// full target (the compact visual density would shave 8 dp off).
  final bool phone;

  /// The global bar owns the workspace trigger and starts the navigation below it.
  final bool topBar;
  final String selected, workspaceName, workspaceTooltip;
  final ValueChanged<String> onSelected;
  final VoidCallback onWorkspace;

  /// Mounted Source server-switcher owns the complete header anchor.
  final Widget? workspaceHeader;
  final Widget? footer;

  /// The theme's rail strip (Web `frame-decor-rail`, AppRail nav `::after`):
  /// laid out at the bottom of the items area after the destinations, 48 wide
  /// and at most 112 tall, clipped from the top when the rail has less room.
  final Widget? decor;

  /// LeftRail's Activity caller uses a one-pixel border-right override.
  final bool thinDivider;

  ({List<RaftRailDestination> shown, Widget? more}) _fit(
    double available,
    double extent,
    double gap,
  ) {
    final overflow = this.overflow;
    if (overflow == null) return (shown: destinations, more: null);
    final fixed = math.min(overflow.fixedCount, destinations.length);
    final trailing = math.min(
      overflow.trailingCount,
      destinations.length - fixed,
    );
    final end = destinations.length - trailing;
    final slots = RaftRailOverflow.slots(available, extent, gap) - trailing;
    overflow.onPlaceSlots?.call(math.max(0, slots - fixed - 1));
    final count = RaftRailOverflow.visiblePlaces(end - fixed, slots, fixed);
    return (
      shown: [
        ...destinations.sublist(0, fixed + count),
        ...destinations.sublist(end),
      ],
      more: overflow.more(destinations.sublist(fixed + count, end)),
    );
  }

  Widget _menuTarget(
    BuildContext context,
    RaftRailDestination destination,
    Widget child,
  ) {
    final open = onDestinationMenu;
    if (open == null) return child;
    final touch = RaftInteraction.of(context).touch;
    return GestureDetector(
      onSecondaryTapDown: (details) =>
          open(destination, details.globalPosition),
      onLongPressStart: touch
          ? (details) => open(destination, details.globalPosition)
          : null,
      child: child,
    );
  }

  Widget _wrap(RaftRailDestination destination, Widget item) =>
      wrapDestination?.call(destination, item) ?? item;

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
    // A phone's 48 dp targets need the whole 56 dp column.
    final itemPadding = EdgeInsets.fromLTRB(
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
    );
    final gap = pointerFrame
        ? t.themeOverrides?.geometry['space.railItemGap'] ?? nav.rowGap ?? 0
        : t.size('space.railItemGap', fallback: nav.rowGap ?? 0);
    // Reserve the regular divider's inset on every route. Painting Activity's
    // thinner divider must not resize the rail or recenter any of its slots.

    // On the window's right edge (rail on the end side) the divider faces the
    // content, which is now on the left.

    final onRight = RaftRailEdgeScope.onRightOf(context);
    final divider = thinDivider
        ? recipe.border.copyWith(width: 1)
        : recipe.border;
    final railBorder = recipe.border.width == 0
        ? null
        : onRight
        ? Border(left: divider)
        : Border(right: divider);
    // The rail colour and its divider continue up under the status bar.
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
                  child: LayoutBuilder(
                    builder: (context, area) {
                      final fitted = _fit(
                        footerScrolls
                            ? double.infinity
                            : area.maxHeight - itemPadding.vertical,
                        visualSize,
                        gap,
                      );
                      final decorHeight = decor == null || footerScrolls
                          ? 0.0
                          : (area.maxHeight -
                                    itemPadding.vertical -
                                    (fitted.shown.length +
                                            (fitted.more != null ? 1 : 0)) *
                                        visualSize -
                                    math.max(
                                          0,
                                          fitted.shown.length +
                                              (fitted.more != null ? 1 : 0) -
                                              1,
                                        ) *
                                        gap)
                                .clamp(0.0, 112.0);
                      final items = SingleChildScrollView(
                        padding: itemPadding,
                        child: Column(
                          spacing: gap,
                          children: [
                            for (final d in fitted.shown)
                              KeyedSubtree(
                                // Keyed by place, so a moved item keeps its
                                // state (focus) wherever it goes.
                                key: ValueKey('rail-slot-${d.id}'),
                                child: _wrap(
                                  d,
                                  _menuTarget(
                                    context,
                                    d,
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
                                        showTooltip: tooltips,
                                        selected: selected == d.id,
                                        badge: d.unread > 0
                                            ? RaftRailUnreadCount(
                                                count: d.unread,
                                              )
                                            : null,
                                        attention:
                                            d.attention &&
                                            (!d.attentionInactiveOnly ||
                                                selected != d.id),
                                        onPressed: () {
                                          if (d.onDoubleClick != null &&
                                              RaftMouseDoubleClick
                                                  .secondClick) {
                                            return;
                                          }
                                          onSelected(d.id);
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ?fitted.more,
                            // Short phone windows (landscape): the footer scrolls
                            // with the list, so the list is never cut off above a
                            // pinned footer with its tail unreachable-looking.
                            if (footerScrolls && footer != null) footer!,
                          ],
                        ),
                      );
                      if (decor == null) return items;
                      return Column(
                        children: [
                          Expanded(child: items),
                          Center(
                            child: SizedBox(
                              width: 48,
                              height: decorHeight,
                              child: decorHeight <= 0
                                  ? const SizedBox.shrink()
                                  : ClipRect(
                                      child: OverflowBox(
                                        minWidth: 48,
                                        maxWidth: 48,
                                        minHeight: 112,
                                        maxHeight: 112,
                                        alignment: Alignment.bottomCenter,
                                        child: decor!,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      );
                    },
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

// The workspace marker is an identity avatar, not a Material tonal circle.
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

/// Numeric AppRailItemBadge slot. Product attention indicators are separate;
/// this component represents only an explicitly supplied positive count.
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

/// Phone layout: the conversation sits above the keyboard, the tab bar never
/// follows it. The host Scaffold must not resize for the keyboard
/// (`resizeToAvoidBottomInset: false`); this layout shrinks only the content
/// region. The bar stays at the bottom edge and the keyboard simply covers it.
///
/// Floating bars overlay the content; in-flow bars reserve their own height,
/// so the content only shrinks by the part of the keyboard that rises above
/// the bar.
///
/// With a [rail] (wide foldable, landscape phone) the rail takes the leading
/// edge at full height and the content region is what remains; [navigation]
/// then docks in flow at the bottom of that region. The content keeps its
/// `LayoutId` slot in both placements, so switching never remounts the pages.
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
    // The rail consumed its side's system inset.
    EdgeInsets withoutRailInset(EdgeInsets insets) => rail == null
        ? insets
        : railOnRight
        ? insets.copyWith(right: 0)
        : insets.copyWith(left: 0);
    // The content region ends above the keyboard (and above an in-flow bar), so
    // it no longer overlaps the system bar: padding keeps the engine value
    // (nav height at rest, 0 once the keyboard covers it), viewInsets are spent.
    // A floating bar overlays the content instead: report the space it covers
    // as padding, shrinking as the keyboard (which covers the bar) rises.
    final padding = inFlowBar
        ? 0.0
        : navigation != null
        ? math.max(0.0, clearance + media.viewPadding.bottom - keyboard)
        : media.padding.bottom;
    final content = MediaQuery(
      data: media.copyWith(
        viewInsets: media.viewInsets.copyWith(bottom: 0),
        padding: withoutRailInset(media.padding).copyWith(bottom: padding),
        // Stable system bar height at rest; spent once the keyboard covers it.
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

/// [border] with its sides composited over [backdrop]: a divider drawn outside
/// a column's own background sits on the page behind it, not on the column.
Border _opaqueOver(Border border, Color backdrop) => Border(
  left: border.left.copyWith(
    color: Color.alphaBlend(border.left.color, backdrop),
  ),
  right: border.right.copyWith(
    color: Color.alphaBlend(border.right.color, backdrop),
  ),
);
