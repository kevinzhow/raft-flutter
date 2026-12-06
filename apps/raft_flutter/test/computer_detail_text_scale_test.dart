// The Computer page on a phone at large text: a long Attached by or Owner
// name gives way first, then its handle, instead of overflowing.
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
  _longHandleCases();
}

/// A person with a long display name and a long handle (Web `@{name}`).
const _long = <String, dynamic>{
  'id': 'alexander',
  'name': 'alexander_bartholomew_ops',
  'displayName': 'Alexander Bartholomew from Operations',
};

/// The page of a Computer attached ([attached]) or owned by [_long], on a
/// [width] phone at text scale [scale].
Future<void> _openLong(
  WidgetTester t,
  double width,
  double scale, {
  required bool attached,
}) async {
  await loadComputerPageFonts(t);
  final f = fixture();
  f.overrides['GET /servers/a/machines'] = (_) => {
    'machines': [
      {
        ...computer,
        if (attached) 'creator': _long,
        if (!attached) ...{'ownerUserId': _long['id'], 'owner': _long},
      },
    ],
  };
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await f.mount(
    t,
    'light',
    width,
    uri: Uri.parse('/s/alpha/computer/computer-a'),
  );
  addTearDown(() => f.close(t));
  t.view.physicalSize = Size(width, 800);
  await f.flush(t);
}

void _longHandleCases() {
  for (final width in [360.0, 390.0]) {
    for (final scale in [1.0, 1.5, 2.0, 3.1]) {
      testWidgets('a long Attached by handle gives way too on a ${width}x800 '
          'phone at text scale $scale', (t) async {
        await _openLong(t, width, scale, attached: true);
        final link = find.byKey(const ValueKey('computer-creator-link'));
        await t.ensureVisible(link);
        await t.pump();
        expect(t.takeException(), isNull);
        expect(t.getRect(link).right, lessThanOrEqualTo(width));
      });

      testWidgets('a long Owner handle gives way too on a ${width}x800 phone '
          'at text scale $scale', (t) async {
        await _openLong(t, width, scale, attached: false);
        final owner = find.byKey(const ValueKey('computer-owner'));
        await t.ensureVisible(owner);
        await t.pump();
        expect(t.takeException(), isNull);
        expect(t.getRect(owner).right, lessThanOrEqualTo(width));
      });
    }
  }
}
