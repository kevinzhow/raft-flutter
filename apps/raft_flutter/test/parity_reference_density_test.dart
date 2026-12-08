import 'package:flutter_test/flutter_test.dart';

import 'parity/parity_harness.dart';

/// The capture density follows react-provider.spec.ts `touchContextFor`.
void main() {
  double official(Map<String, dynamic> viewport) => parityReferenceDensity(
    viewport,
    projectDeviceScaleFactor: officialProjectDeviceScaleFactor,
  );

  test('a phone-width case is drawn at its own density', () {
    expect(official({'width': 390, 'height': 844, 'density': 2}), 2);
    expect(official({'width': 743, 'height': 844, 'density': 1}), 1);
  });

  test('a wide case without a pointer keeps the project scale', () {
    expect(official({'width': 744, 'height': 900, 'density': 1}), 3);
    expect(official({'width': 1280, 'height': 900, 'density': 2}), 3);
  });

  test('a wide case that declares its pointer is drawn at its density', () {
    expect(
      official({
        'width': 1280,
        'height': 800,
        'density': 2,
        'pointer': 'coarse',
      }),
      2,
    );
    expect(
      official({'width': 1280, 'height': 800, 'density': 1, 'pointer': 'fine'}),
      1,
    );
  });

  test('a case without a density keeps the project scale', () {
    expect(official({'width': 390, 'height': 844}), 3);
    expect(official({'width': 390, 'height': 844, 'density': 0}), 3);
  });

  test('a driver without a project scale uses the case density', () {
    expect(
      parityReferenceDensity({
        'width': 1280,
        'height': 800,
        'density': 1,
      }, projectDeviceScaleFactor: null),
      1,
    );
    expect(
      parityReferenceDensity({
        'width': 1280,
        'height': 800,
      }, projectDeviceScaleFactor: null),
      1,
    );
  });

  test('a density that is not finite and positive is rejected', () {
    for (final density in [-1, double.nan, double.infinity]) {
      expect(
        () => official({'width': 390, 'height': 844, 'density': density}),
        throwsArgumentError,
        reason: '$density',
      );
    }
    expect(
      () => parityReferenceDensity({
        'width': 1280,
        'height': 800,
        'density': 0,
      }, projectDeviceScaleFactor: null),
      throwsArgumentError,
    );
  });
}
