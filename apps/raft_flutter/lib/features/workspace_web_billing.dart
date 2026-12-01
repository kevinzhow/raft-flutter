import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../platform/web_billing.dart' as web;

export '../platform/web_billing.dart' show WebBillingGate;

extension WorkspaceWebBilling on WorkspaceController {
  Future<bool> openWebBilling({String? gate}) => web.openWebBilling(
    coordinator: client.origin,
    slug: server?.string('slug'),
    gate: gate,
  );
}

Future<void> openWebBillingOrToast(
  BuildContext context,
  WorkspaceController w, {
  String? gate,
}) async {
  if (!await w.openWebBilling(gate: gate) && context.mounted) {
    showRaftToast(context, 'Could not open this address.');
  }
}
