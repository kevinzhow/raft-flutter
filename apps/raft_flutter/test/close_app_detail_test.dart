// Web 1.45 ConnectedAppDetail.tsx on the Apps page: × beside the list, Back
// over it, Escape, and the browser's Back (its history entry).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_detail_placement_test.dart' show mountAppsPage, openAppDetail;
import 'support/close_registry_apps.dart';
import 'support/close_runner.dart';
import 'support/close_surface.dart';

void main() {
  registerCloseTests(
    [appsSurfaces.firstWhere((surface) => surface.id == 'apps-app-detail')],
    {
      'apps-app-detail': (tester, size) async {
        await mountAppsPage(tester, size: size);
        await openAppDetail(tester, 'github');
        return SurfaceProbe(
          isOpen: () => find
              .byKey(const ValueKey('app-detail-panel'))
              .evaluate()
              .isNotEmpty,
          x: find.byKey(const ValueKey('app-detail-panel-close')),
          back: find.byKey(const ValueKey('app-detail-panel-back')),
        );
      },
    },
  );
}
