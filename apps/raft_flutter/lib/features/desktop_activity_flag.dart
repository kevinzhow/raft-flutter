import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

class DesktopActivityFlag extends ChangeNotifier {
  DesktopActivityFlag(WorkspaceController w);

  bool masterDetail(double width) =>
      width >= RaftLayoutMetrics.desktopBreakpoint;
}
