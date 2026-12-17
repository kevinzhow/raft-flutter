import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/app_private_network_access.dart';

/// Typed address ranges (Web appPrivateNetworkAccess.ts readTypedRanges): the
/// client checks shape only; private-use and host bits are server rules.
void main() {
  test('split deduplicate preserve spelling and order', () {
    expect(
      readAppPrivateNetworkTypedRanges(
        ' 100.64.0.0/10,\n100.64.0.0/10\tFD00::/8\u00a0fd00::/8\ufeff',
      ).ranges,
      ['100.64.0.0/10', 'FD00::/8', 'fd00::/8'],
    );
    expect(
      readAppPrivateNetworkTypedRanges(List.filled(9, '10.0.0.0/8').join(','))
          .ok,
      true,
    );
  });
  test('empty and maximum before invalid entry', () {
    expect(
      readAppPrivateNetworkTypedRanges(' ,\n').problem,
      AppPrivateNetworkRangeProblem.empty,
    );
    expect(
      readAppPrivateNetworkTypedRanges(
        List.generate(8, (i) => '10.$i.0.0/16').join(' '),
      ).ok,
      true,
    );
    expect(
      readAppPrivateNetworkTypedRanges(
        List.generate(9, (i) => 'bad$i').join(' '),
      ).problem,
      AppPrivateNetworkRangeProblem.tooMany,
    );
  });
  for (final value in [
    'tailnet',
    '010.0.0.0/8',
    '256.0.0.0/8',
    '10.0.0.0/33',
    '::/129',
    '::/01',
    ':::/8',
    '1::2::3/8',
    '[fc00::]/7',
    'fe80::%eth0/64',
    '1:2:3:4:5:6:7/8',
    '::/8/9',
    '::ffff:010.0.0.1/128',
  ]) {
    test('invalid $value', () {
      final result = readAppPrivateNetworkTypedRanges(value);
      expect(result.problem, AppPrivateNetworkRangeProblem.notARange);
      expect(result.value, value);
    });
  }
  for (final value in [
    '8.8.8.0/24',
    '100.64.1.5/10',
    '0.0.0.0/0',
    '::/0',
    '::ffff:127.0.0.1/128',
    '1:2:3:4:5:6:192.168.1.1/128',
    'fc00::1/7',
  ]) {
    test(
      'server authority $value',
      () => expect(readAppPrivateNetworkTypedRanges(value).ok, true),
    );
  }
}
