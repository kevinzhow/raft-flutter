import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../data/workspace_controller.dart';
import '../desktop_detail_host.dart';
import '../desktop_navigation_policy.dart';
import '../panel_width_store.dart';
import 'computers_rack_view.dart';

class ComputersRackDesktopPage extends StatefulWidget {
  const ComputersRackDesktopPage({
    super.key,
    required this.controller,
    required this.target,
    required this.onSelected,
    this.detail,
  });
  final WorkspaceController controller;
  final DesktopContentTarget? target;
  final ValueChanged<DesktopContentTarget> onSelected;

  final Widget? detail;

  @override
  State<ComputersRackDesktopPage> createState() =>
      _ComputersRackDesktopPageState();
}

class _ComputersRackDesktopPageState extends State<ComputersRackDesktopPage> {
  double width = profilePanelWidth.value.clamp(
    profilePanelWidth.min,
    rackPanelMax,
  );

  static const rackPanelMax = 600.0;

  String? get selected => widget.target?.kind == DesktopContentKind.computer
      ? widget.target!.id
      : null;

  bool get panelOpen =>
      widget.detail != null &&
      (selected != null || widget.target?.kind == DesktopContentKind.agent);

  @override
  Widget build(BuildContext context) {
    final selected = this.selected;
    return DesktopDetailFocus(
      open: panelOpen,
      builder: (scope) => RaftRackSidePanelLayout(
        width: width,
        onResize: (value) => setState(
          () => width = value.clamp(profilePanelWidth.min, rackPanelMax),
        ),
        onResizeEnd: () => profilePanelWidth.save(width),
        resizeLabel: raftText(context, 'Resize profile'),
        resizeMin: profilePanelWidth.min,
        resizeMax: rackPanelMax,
        resizeDefault: profilePanelWidth.fallback,
        rack: ComputersRackView(
          controller: widget.controller,
          selectedId: selected,
          onOpenAgent: (id) => widget.onSelected(
            DesktopContentTarget(DesktopContentKind.agent, id),
          ),
          onOpenComputer: (row) {
            final id = row['id'];
            if (id is String) {
              widget.onSelected(
                DesktopContentTarget(DesktopContentKind.computer, id),
              );
            }
          },
        ),
        panel: panelOpen
            ? FocusScope(node: scope, child: widget.detail!)
            : null,
      ),
    );
  }
}
