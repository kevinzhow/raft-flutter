// The Computer page on a 360x800 phone at text scale 1.0 and 3.1: a long
// Attached by name gives way to its handle instead of overflowing.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mobile_computer_navigation_test.dart'
    show computer, fixture, loadComputerPageFonts;

void main() {
  for (final scale in [1.0, 3.1]) {
    testWidgets('a long Attached by name gives way to its handle on a '
        '360x800 phone at text scale $scale', (t) async {
      await loadComputerPageFonts(t);
      final f = fixture();
      f.overrides['GET /servers/a/machines'] = (_) => {
        'machines': [
          {
            ...computer,
            'creator': {
              'id': 'erin',
              'name': 'erin',
              'displayName': 'Erin from Operations',
            },
          },
        ],
      };
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await f.mount(
        t,
        'light',
        360,
        uri: Uri.parse('/s/alpha/computer/computer-a'),
      );
      addTearDown(() => f.close(t));
      t.view.physicalSize = const Size(360, 800);
      await f.flush(t);
      final link = find.byKey(const ValueKey('computer-creator-link'));
      await t.ensureVisible(link);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(t.getRect(link).right, lessThanOrEqualTo(360));
      expect(
        find.descendant(of: link, matching: find.text('@erin')),
        findsOneWidget,
      );
    });
  }
}
