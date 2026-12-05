// Web 1.45 features/apps/connected-apps/appDetailHost.ts and
// ConnectedAppDetail.tsx: where an App's details open. The Apps page is a
// host: a column beside the list, or, where the page's region can't hold the
// list's 360px and the details' 360px side by side, a layer over the list
// with Back. Without a host (Settings › Applications) they are a centred
// dialog, [RaftConnectedAppDetailCard]'s own.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'adaptive_workspace.dart' show RaftAdaptiveWorkspace;
import 'design_primitives.dart';
import 'icons.dart';
import 'panel_layout.dart' show RaftPanelAction, RaftPanelHeaderBar;
import 'raft/ui_tokens.dart';
import 'settings_applications.dart';
import 'side_panel_frame.dart';
import 'space.dart';
import 'theme.dart';

enum RaftAppDetailPlacement { beside, cover, dialog }

/// The list's 360 plus the details' 360 (rowPlan ROW_PAIR_WIDTH).
const _pairWidth = 720.0;

/// Beside the list from the desktop breakpoint while the page's [region]
/// holds both; under it they cover the list. No host: the dialog.
RaftAppDetailPlacement raftAppDetailPlacement({
  required bool hosted,
  required double window,
  required double region,
}) => !hosted
    ? RaftAppDetailPlacement.dialog
    : window >= RaftLayoutMetrics.desktopBreakpoint && region >= _pairWidth
    ? RaftAppDetailPlacement.beside
    : RaftAppDetailPlacement.cover;

/// The page's details as they stand now; a detail card under it draws the
/// panel instead of its dialog.
class RaftAppDetailHost extends InheritedWidget {
  const RaftAppDetailHost({
    super.key,
    required this.placement,
    required super.child,
  });

  final RaftAppDetailPlacement placement;

  static RaftAppDetailPlacement? placementOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RaftAppDetailHost>()
      ?.placement;

  @override
  bool updateShouldNotify(RaftAppDetailHost oldWidget) =>
      placement != oldWidget.placement;
}

/// The Apps page's list and its open App's details: beside it at the detail
/// column's width (400, fitted to the region as the profile column is), or
/// over it, the list kept mounted under them and out of reach.
class RaftAppDetailLayout extends StatelessWidget {
  const RaftAppDetailLayout({
    super.key,
    required this.list,
    required this.placement,
    this.detail,
  });

  final Widget list;
  final Widget? detail;

  /// [RaftAppDetailPlacement.beside] or [RaftAppDetailPlacement.cover].
  final RaftAppDetailPlacement placement;

  @override
  Widget build(BuildContext context) {
    final open = detail;
    final beside = placement == RaftAppDetailPlacement.beside;
    final covered = open != null && !beside;
    final shown = KeyedSubtree(
      key: const ValueKey('app-detail-list'),
      child: Offstage(
        offstage: covered,
        child: ExcludeFocus(
          excluding: covered,
          child: TickerMode(enabled: !covered, child: list),
        ),
      ),
    );
    if (open == null) return shown;
    final panel = RaftAppDetailHost(
      placement: placement,
      child: RaftSidePanelFrame(
        placement: beside
            ? RaftSidePanelPlacement.docked
            : RaftSidePanelPlacement.overlay,
        child: open,
      ),
    );
    if (!beside) {
      return Stack(
        fit: StackFit.expand,
        children: [
          shown,
          KeyedSubtree(key: const ValueKey('app-detail-cover'), child: panel),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, size) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: shown),
          SizedBox(
            key: const ValueKey('app-detail-column'),
            width: RaftAdaptiveWorkspace.fitDefaultProfileWidth(
              available: size.maxWidth,
              preferred: RaftAdaptiveWorkspace.profileDefaultWidth,
            ),
            child: panel,
          ),
        ],
      ),
    );
  }
}

/// The details as the page shows them: the App's logo and name with Close
/// (beside the list) or Back (over it), then the identity [head], the
/// sections and the [footer]'s actions, scrolling under the head. Focus
/// moves in when it opens; Escape with focus inside closes it.
class RaftAppDetailPanel extends StatefulWidget {
  const RaftAppDetailPanel({
    super.key,
    required this.placement,
    required this.head,
    required this.onClose,
    required this.closeLabel,
    required this.children,
    this.footer = const [],
  });

  final RaftAppDetailPlacement placement;
  final RaftConnectedAppDetailHead head;
  final VoidCallback onClose;
  final String closeLabel;
  final List<Widget> children;
  final List<Widget> footer;

  @override
  State<RaftAppDetailPanel> createState() => _RaftAppDetailPanelState();
}

class _RaftAppDetailPanelState extends State<RaftAppDetailPanel> {
  final focus = FocusScopeNode(debugLabel: 'app-detail-panel');

  @override
  void initState() {
    super.initState();
    // Its own scope: something inside that asks for focus as it opens (the
    // bot row an add link opened) still gets it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final head = widget.head;
    final beside = widget.placement == RaftAppDetailPlacement.beside;
    final inset = t.desktop ? RaftSpace.x4 : RaftSpace.x5;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: FocusScope(
        node: focus,
        child: Semantics(
          key: const ValueKey('app-detail-panel'),
          container: true,
          explicitChildNodes: true,
          label: head.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RaftPanelHeaderBar(
                title: head.name,
                background: t.ui.layerCanvas,
                iconSlot: RaftAppLogo(
                  initials: head.initials,
                  logoUrl: head.logoUrl,
                  size: RaftAppLogoSize.sm,
                ),
                iconAlwaysVisible: true,
                onBack: beside ? null : widget.onClose,
                backKey: const ValueKey('app-detail-panel-back'),
                actions: [
                  if (beside)
                    RaftPanelAction(
                      key: const ValueKey('app-detail-panel-close'),
                      glyph: RaftGlyph.x,
                      tooltip: widget.closeLabel,
                      onPressed: widget.onClose,
                      minHitExtent: RaftMetrics.touchTarget,
                    ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(inset, RaftSpace.x3, inset, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: RaftSpace.x5,
                    children: [
                      head,
                      ...widget.children,
                      if (widget.footer.isNotEmpty)
                        Wrap(
                          key: const ValueKey('connected-app-detail-footer'),
                          alignment: WrapAlignment.end,
                          spacing: RaftSpace.x2,
                          runSpacing: RaftSpace.x2,
                          children: widget.footer,
                        ),
                    ],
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
