import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';
import 'desktop_navigation_policy.dart';
import 'fleet_views.dart';
import 'member_profile_view.dart';

const desktopDetailKeys = <Key>[
  ValueKey('desktop-profile-detail'),
  ValueKey('computers-rack-side-panel'),
];

bool takeDetailFieldEscape() {
  if (!_detailFieldHasFocus()) return false;
  FocusManager.instance.primaryFocus?.unfocus();
  return true;
}

bool _detailFieldHasFocus() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  var inField = context.widget is EditableText;
  var inDetail = false;
  context.visitAncestorElements((e) {
    if (e.widget is EditableText) inField = true;
    if (desktopDetailKeys.contains(e.widget.key)) inDetail = true;
    return !inDetail;
  });
  return inField && inDetail;
}

class DesktopDetailFocus extends StatefulWidget {
  const DesktopDetailFocus({
    super.key,
    required this.open,
    required this.builder,
  });
  final bool open;
  final Widget Function(FocusScopeNode scope) builder;

  @override
  State<DesktopDetailFocus> createState() => _DesktopDetailFocusState();
}

class _DesktopDetailFocusState extends State<DesktopDetailFocus> {
  final scope = FocusScopeNode(debugLabel: 'desktop-detail');
  FocusNode? opener;

  @override
  void initState() {
    super.initState();
    if (widget.open) _enter();
  }

  @override
  void didUpdateWidget(DesktopDetailFocus old) {
    super.didUpdateWidget(old);
    if (!old.open && widget.open) {
      opener = FocusManager.instance.primaryFocus;
      _enter();
    } else if (old.open && !widget.open) {
      final back = opener;
      opener = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && back != null && back.context != null) {
          back.requestFocus();
        }
      });
    }
  }

  void _enter() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !widget.open) return;
    scope.requestFocus();
    scope.nextFocus();
  });

  @override
  void dispose() {
    scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(scope);
}

Widget? desktopProfileDetail({
  required WorkspaceController w,
  required Key key,
  required DesktopContentTarget target,
  required bool wide,
  required bool slot,
  required VoidCallback close,
  required VoidCallback dismiss,
  required Future<void> Function() message,
  required void Function(String id) openAgent,
}) {
  if (target.kind == DesktopContentKind.human) {
    return MemberProfileView(
      key: key,
      controller: w,
      userId: target.id,
      onClose: close,
      onBack: !wide
          ? dismiss
          : slot
          ? close
          : null,
      showClose: !slot,
      onMessage: message,
    );
  }
  if (target.kind != DesktopContentKind.agent &&
      target.kind != DesktopContentKind.computer) {
    return null;
  }
  final computer = target.kind == DesktopContentKind.computer;
  return FleetDetail(
    key: key,
    controller: w,
    computers: computer,
    initial:
        (computer
            ? w.services.entityDirectory.computer(target.id)
            : w.services.entityDirectory.agent(target.id)) ??
        {'id': target.id},
    onClose: !wide && computer ? dismiss : close,
    backAlways: slot && !computer,
    closeAction: !slot,
    onOpenAgent: openAgent,
  );
}
