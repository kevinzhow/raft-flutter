import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

/// The resource owner's authority fence also owns its form route. A listener
/// closes it even when no further interaction or rebuild occurs in the form.
Future<V?> showScopedResourceDialog<V>(
  BuildContext context, {
  required Listenable authorityChanges,
  required bool Function() accepts,
  required WidgetBuilder builder,
  Set<ModalRoute<dynamic>>? routes,
  bool modal = false,
  bool form = false,
}) async {
  if (!accepts()) return null;
  ModalRoute<dynamic>? owned;
  void revoke() {
    if (accepts()) return;
    final route = owned;
    if (route?.isActive == true) route!.navigator?.removeRoute(route);
  }

  authorityChanges.addListener(revoke);
  try {
    return await showRaftWindow<V>(
      context,
      (context) {
        owned = ModalRoute.of(context);
        if (owned != null) routes?.add(owned!);
        if (!accepts()) {
          WidgetsBinding.instance.addPostFrameCallback((_) => revoke());
          return const SizedBox.shrink();
        }
        return builder(context);
      },
      modal: modal,
      form: form,
    );
  } finally {
    authorityChanges.removeListener(revoke);
    routes?.remove(owned);
  }
}
