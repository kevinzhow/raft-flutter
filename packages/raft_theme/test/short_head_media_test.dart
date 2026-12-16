import 'package:flutter_test/flutter_test.dart';
import 'package:raft_theme/recipes.dart';

void main() {
  test('short head uses window height or narrow width and device height', () {
    const atom = 'any:height<=600|width<768&device-height<=699.98';
    bool check(double width, double height, double? screen) =>
        RaftRecipeStates({}, width, height, null, screen).matches(atom);
    expect(check(1000, 600, 900), isTrue);
    expect(check(1000, 601, 667), isFalse);
    expect(check(767, 601, 699.98), isTrue);
    expect(check(768, 601, 667), isFalse);
    expect(check(767, 601, 700), isFalse);
    expect(check(767, 601, null), isFalse);
    expect(
      const RaftRecipeStates(
        {},
        767,
        601,
      ).copyWith(deviceHeight: 667).matches(atom),
      isTrue,
    );
  });
}
