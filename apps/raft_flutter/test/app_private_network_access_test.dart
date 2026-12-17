import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';

import 'package:raft_flutter/data/app_private_network_access.dart';

const origin = 'https://taskboard.tail1234.ts.net';
Map<String, Object?> access({
  String? reason,
  String? manifest = origin,
  Object? grant,
}) => {
  'app': {'name': 'Taskboard'},
  'ineligibleReason': reason,
  'manifestOrigin': manifest,
  'grant': grant,
};
Map<String, Object?> grant({bool inForce = true}) => {
  'origin': origin,
  'addressRanges': ['100.64.0.0/10'],
  'inForce': inForce,
  'updatedAt': '2026-12-01T10:00:00.000Z',
  'updatedBy': {'id': 'u-1', 'name': 'Ada'},
};

class _Client implements RaftClient {
  final calls = <Invocation>[];
  Object? error;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation);
    return error != null
        ? Future<dynamic>.error(error!)
        : Future<dynamic>.value(access());
  }
}

void main() {
  test('API uses RaftClient GET PUT DELETE with no delete body', () async {
    final client = _Client();
    final api = AppPrivateNetworkAccessApi(client);
    expect((await api.read('app-1'))!.state, AppPrivateNetworkState.off);
    await api.allow('app-1', origin, ['100.64.0.0/10']);
    await api.remove('app-1');
    expect(client.calls.map((c) => c.memberName), [#get, #request, #delete]);
    expect(client.calls[1].positionalArguments, [
      'PUT',
      appPrivateNetworkAccessPath('app-1'),
    ]);
    expect(
      client.calls[1].namedArguments[#data],
      appPrivateNetworkAllowBody(origin, ['100.64.0.0/10']),
    );
    expect(client.calls[2].namedArguments[#data], null);
    client.error = const RaftApiException('step up', status: 403);
    await expectLater(
      api.allow('app-1', origin, []),
      throwsA(same(client.error)),
    );
  });
  for (final (body, state) in [
    (access(), AppPrivateNetworkState.off),
    (access(manifest: null), AppPrivateNetworkState.noManifest),
    (access(reason: 'disabled'), AppPrivateNetworkState.ineligible),
    (access(grant: grant()), AppPrivateNetworkState.allowed),
    (access(grant: grant(inForce: false)), AppPrivateNetworkState.notInForce),
  ]) {
    test(
      'state $state',
      () => expect(AppPrivateNetworkAccess.parse(body)!.state, state),
    );
  }
  for (final reason in ['disabled', 'not_server_private', 'future', '']) {
    test('reason "$reason" including grant precedence', () {
      final view = AppPrivateNetworkAccess.parse(
        access(reason: reason, grant: grant(inForce: false)),
      )!;
      expect(view.canAllow, false);
      expect(
        view.ineligibleReason,
        reason == 'disabled'
            ? AppPrivateNetworkReason.disabled
            : AppPrivateNetworkReason.notServerPrivate,
      );
      expect(
        view.staleReason,
        reason == 'disabled'
            ? AppPrivateNetworkStaleReason.disabled
            : AppPrivateNetworkStaleReason.notServerPrivate,
      );
      expect(view.state, AppPrivateNetworkState.notInForce);
    });
  }
  test('origin and stale reasons', () {
    expect(
      AppPrivateNetworkAccess.parse(access())!.staleReason,
      AppPrivateNetworkStaleReason.originMoved,
    );
    expect(
      AppPrivateNetworkAccess.parse(access(manifest: null))!.staleReason,
      AppPrivateNetworkStaleReason.noManifest,
    );
    final view = AppPrivateNetworkAccess.parse(access(grant: grant()))!;
    expect(view.grant!.updatedBy, (id: 'u-1', name: 'Ada'));
    expect(view.grant!.addressRanges, ['100.64.0.0/10']);
    expect(view.grant!.origin, origin);
    expect(view.canAllow, true);
  });
  final malformed = <Object?>[
    null,
    [],
    {},
    ...[
      for (final key in ['ineligibleReason', 'manifestOrigin', 'grant'])
        (access()..remove(key)),
    ],
    access()..['app'] = {'name': 1},
    access()..['ineligibleReason'] = 1,
    access(manifest: ''),
    access()..['manifestOrigin'] = false,
    access(grant: {}),
    ...[
      for (final key in [
        'origin',
        'addressRanges',
        'inForce',
        'updatedAt',
        'updatedBy',
      ])
        access(grant: grant()..remove(key)),
    ],
    access(grant: grant()..['updatedBy'] = {'id': 'u'}),
    access(grant: grant()..['addressRanges'] = [1]),
    access(grant: grant()..['inForce'] = 'true'),
  ];
  for (var i = 0; i < malformed.length; i++) {
    test(
      'unreadable $i',
      () => expect(AppPrivateNetworkAccess.parse(malformed[i]), null),
    );
  }
  test('schema accepts empty range list, raw timestamp, nullable author, whitespace origin and extra fields', () {
    expect(
      AppPrivateNetworkAccess.parse(
        access(
          manifest: ' ',
          grant: grant()
            ..['addressRanges'] = []
            ..['updatedAt'] = ''
            ..['updatedBy'] = null,
        ),
      ),
      isNotNull,
    );
  });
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
  test('request path and exact body', () {
    expect(
      appPrivateNetworkAccessPath('app-1'),
      '/integrations/clients/app-1/private-network-access',
    );
    expect(appPrivateNetworkAllowBody(origin, ['100.64.0.0/10']), {
      'origin': origin,
      'addressRanges': ['100.64.0.0/10'],
    });
  });
  for (final (status, result) in [
    (400, AppPrivateNetworkFailure.rangesRefused),
    (409, AppPrivateNetworkFailure.reload),
    (403, AppPrivateNetworkFailure.hidden),
    (404, AppPrivateNetworkFailure.hidden),
    (500, AppPrivateNetworkFailure.other),
  ]) {
    test(
      'error $status',
      () => expect(
        appPrivateNetworkFailure(RaftApiException('failed', status: status)),
        result,
      ),
    );
  }
  test('refusal sentence and legacy code', () {
    expect(
      appPrivateNetworkRefusal(
        RaftApiException.response(
          'Range is outside private space.',
          status: 400,
          body: {'error': 'Range is outside private space.'},
        ),
      ),
      'Range is outside private space.',
    );
    expect(
      appPrivateNetworkRefusal(
        RaftApiException.response(
          'INVALID_RANGE',
          status: 400,
          body: {'error': 'INVALID_RANGE'},
        ),
      ),
      null,
    );
  });
  test('409 reload decisions', () {
    expect(
      appPrivateNetworkChangedOrigin(
        AppPrivateNetworkAccess.parse(access(manifest: 'https://new.example')),
        origin,
      ),
      'https://new.example',
    );
    for (final view in [
      null,
      AppPrivateNetworkAccess.parse(access()),
      AppPrivateNetworkAccess.parse(access(manifest: null)),
      AppPrivateNetworkAccess.parse(
        access(reason: 'disabled', manifest: 'https://new.example'),
      ),
    ]) {
      expect(appPrivateNetworkChangedOrigin(view, origin), null);
    }
  });
}
