import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/app_private_network_access.dart';
import 'package:raft_flutter/data/app_private_network_access_controller.dart';
import 'package:raft_flutter/features/second_factor_step_up.dart';

Map<String, Object?> body([String? origin = 'https://example.com']) => {
  'app': {'name': 'App'},
  'ineligibleReason': null,
  'manifestOrigin': origin,
  'grant': null,
};

class Client implements RaftClient {
  int auth = 0;
  final calls = <Invocation>[];
  Future<dynamic> Function() answer = () async => body();
  @override
  int get authenticationGeneration => auth;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation);
    return answer();
  }
}

void main() {
  late Client client;
  late AppPrivateNetworkAccessController controller;
  int stepUps = 0;
  setUp(() {
    client = Client();
    stepUps = 0;
    controller = AppPrivateNetworkAccessController(
      client: client,
      stepUp: (request, {required reason, required accepts}) async {
        stepUps++;
        expect(reason, StepUpReason.privateNetwork);
        return request();
      },
    );
    controller.updateIdentity(
      client: client,
      appId: 'a',
      server: 's',
      account: 'u',
      role: 'admin',
    );
  });
  tearDown(() => controller.dispose());
  test('load, edit exact body, remove bypasses step up', () async {
    await controller.load();
    expect(controller.settled, true);
    await controller.allow('https://example.com', ['100.64.0.0/10']);
    expect(
      client.calls[1].namedArguments[#data],
      appPrivateNetworkAllowBody('https://example.com', ['100.64.0.0/10']),
    );
    await controller.remove();
    expect(stepUps, 1);
    expect(client.calls.map((c) => c.memberName), [#get, #request, #delete]);
  });
  test('400 preserves typed text and reports refusal outcome', () async {
    controller.setRangesText('100.64.0.0/10');
    client.answer = () async =>
        throw const RaftApiException('refused', status: 400);
    expect(
      await controller.allow('https://example.com', []),
      AppPrivateNetworkOutcome.rangesRefused,
    );
    expect(controller.rangesText, '100.64.0.0/10');
    expect(controller.busy, false);
  });
  for (final origin in [
    'https://new.example.com',
    'https://example.com',
    null,
  ]) {
    test('409 reload origin $origin requires explicit confirmation', () async {
      controller.setRangesText('typed');
      client.answer = () async {
        if (client.calls.last.memberName == #request) {
          throw const RaftApiException('conflict', status: 409);
        }
        return body(origin);
      };
      final result = await controller.allow('https://example.com', []);
      expect(
        result,
        origin != null && origin != 'https://example.com'
            ? AppPrivateNetworkOutcome.originChanged
            : AppPrivateNetworkOutcome.gone,
      );
      expect(client.calls.map((c) => c.memberName), [#request, #get]);
      expect(controller.rangesText, 'typed');
    });
  }
  for (final status in [403, 404]) {
    test('load $status hides', () async {
      await controller.load();
      client.answer = () async =>
          throw RaftApiException('hidden', status: status);
      await controller.load();
      expect(controller.view, null);
      expect(controller.settled, true);
    });
    test('409 reload $status hides', () async {
      await controller.load();
      controller.setRangesText('typed');
      client.answer = () async {
        if (client.calls.last.memberName == #request) {
          throw const RaftApiException('conflict', status: 409);
        }
        throw RaftApiException('hidden', status: status);
      };
      expect(
        await controller.allow('https://example.com', []),
        AppPrivateNetworkOutcome.gone,
      );
      expect(controller.view, null);
      expect(controller.rangesText, 'typed');
    });
    test('allow $status rethrows and preserves view and draft', () async {
      await controller.load();
      final previous = controller.view;
      controller.setRangesText('100.64.0.0/10');
      client.answer = () async =>
          throw RaftApiException('forbidden', status: status);
      await expectLater(
        controller.allow('https://example.com', ['100.64.0.0/10']),
        throwsA(
          isA<RaftApiException>().having((e) => e.status, 'status', status),
        ),
      );
      expect(controller.view, same(previous));
      expect(controller.rangesText, '100.64.0.0/10');
      expect(controller.busy, false);
    });
    test('remove $status rethrows and preserves view and draft', () async {
      await controller.load();
      final previous = controller.view;
      controller.setRangesText('100.64.0.0/10');
      client.answer = () async =>
          throw RaftApiException('forbidden', status: status);
      await expectLater(
        controller.remove(),
        throwsA(
          isA<RaftApiException>().having((e) => e.status, 'status', status),
        ),
      );
      expect(controller.view, same(previous));
      expect(controller.rangesText, '100.64.0.0/10');
      expect(controller.busy, false);
    });
  }
  for (final operation in ['load', 'allow', 'remove']) {
    test('$operation unreadable hides', () async {
      await controller.load();
      client.answer = () async => {};
      if (operation == 'load') await controller.load();
      if (operation == 'allow') {
        await controller.allow('https://example.com', []);
      }
      if (operation == 'remove') await controller.remove();
      expect(controller.view, null);
    });
    for (final change in [
      'app',
      'server',
      'account',
      'role',
      'auth',
      'dispose',
    ]) {
      test('$operation ignores late result after $change', () async {
        final pending = Completer<dynamic>();
        client.answer = () => pending.future;
        final future = operation == 'load'
            ? controller.load()
            : operation == 'remove'
            ? controller.remove()
            : controller.allow('https://example.com', []);
        if (change == 'auth') {
          client.auth++;
        } else if (change == 'dispose') {
          controller.dispose();
        } else {
          controller.updateIdentity(
            client: client,
            appId: change == 'app' ? 'b' : 'a',
            server: change == 'server' ? 's2' : 's',
            account: change == 'account' ? 'u2' : 'u',
            role: change == 'role' ? 'member' : 'admin',
          );
        }
        pending.complete(body());
        await future;
        expect(controller.view, null);
        // Avoid disposing the same notifier twice in tearDown.
        if (change == 'dispose') {
          controller = AppPrivateNetworkAccessController(
            client: client,
            stepUp: (r, {required reason, required accepts}) => r(),
          );
        }
      });
    }
  }
  test('cancel second step leaves view text and refusal unchanged', () async {
    await controller.load();
    final previous = controller.view;
    controller.setRangesText('draft');
    client.answer = () async => throw const SecondFactorStepUpCancelled();
    expect(
      await controller.allow('https://example.com', []),
      AppPrivateNetworkOutcome.cancelled,
    );
    expect(controller.view, same(previous));
    expect(controller.rangesText, 'draft');
    expect(controller.refusal, null);
    expect(controller.busy, false);
  });
  test(
    'load after auth change before updateIdentity does not leak prior session',
    () async {
      await controller.load();
      controller.setRangesText('100.64.0.0/10');
      client.answer = () async => throw RaftApiException.response(
        'Range must be private.',
        status: 400,
        body: const {'error': 'Range must be private.'},
      );
      await controller.allow('https://example.com', []);
      expect(controller.refusal, 'Range must be private.');
      client.calls.clear();

      client.auth++;
      expect(controller.view, null);
      expect(controller.settled, false);
      expect(controller.rangesText, '');
      expect(controller.refusal, null);

      await controller.load();
      expect(client.calls, isEmpty);
      expect(controller.view, null);
      expect(controller.settled, false);
      expect(controller.rangesText, '');
      expect(controller.refusal, null);

      controller.updateIdentity(
        client: client,
        appId: 'a',
        server: 's',
        account: 'u',
        role: 'admin',
      );
      client.answer = () async => body('https://fresh.example.com');
      await controller.load();
      expect(controller.view?.manifestOrigin, 'https://fresh.example.com');
      expect(controller.rangesText, '');
      expect(controller.refusal, null);
    },
  );
  test('in-flight load does not drop typing or block allow', () async {
    final pendingLoad = Completer<dynamic>();
    client.answer = () => pendingLoad.future;
    final loadFuture = controller.load();
    expect(controller.loading, true);
    expect(controller.busy, false);

    controller.setRangesText('100.64.0.0/10');
    expect(controller.rangesText, '100.64.0.0/10');

    client.answer = () async => body('https://allowed.example.com');
    expect(
      await controller.allow('https://example.com', ['100.64.0.0/10']),
      AppPrivateNetworkOutcome.allowed,
    );
    expect(controller.view?.manifestOrigin, 'https://allowed.example.com');
    expect(controller.loading, false);

    pendingLoad.complete(body('https://stale.example.com'));
    await loadFuture;
    expect(controller.view?.manifestOrigin, 'https://allowed.example.com');
  });
  test(
    'concurrent load during suspended step-up does not abort allow',
    () async {
      final stepUpGate = Completer<void>();
      final pendingLoad = Completer<dynamic>();
      bool? acceptsAfterLoad;
      controller.dispose();
      controller = AppPrivateNetworkAccessController(
        client: client,
        stepUp: (request, {required reason, required accepts}) async {
          await stepUpGate.future;
          acceptsAfterLoad = accepts();
          return request();
        },
      );
      controller.updateIdentity(
        client: client,
        appId: 'a',
        server: 's',
        account: 'u',
        role: 'admin',
      );

      client.answer = () async => body('https://after-allow.example.com');
      final allowFuture = controller.allow('https://example.com', [
        '100.64.0.0/10',
      ]);
      expect(controller.busy, true);

      client.answer = () => pendingLoad.future;
      final loadFuture = controller.load();

      client.answer = () async => body('https://after-allow.example.com');
      stepUpGate.complete();
      expect(await allowFuture, AppPrivateNetworkOutcome.allowed);
      expect(acceptsAfterLoad, true);
      expect(
        controller.view?.manifestOrigin,
        'https://after-allow.example.com',
      );

      pendingLoad.complete(body('https://stale-load.example.com'));
      await loadFuture;
      expect(
        controller.view?.manifestOrigin,
        'https://after-allow.example.com',
      );
      expect(controller.loading, false);
    },
  );
  test(
    'allow clears prior refusal on retry and 400 clears changedOrigin',
    () async {
      client.answer = () async {
        if (client.calls.last.memberName == #request) {
          throw const RaftApiException('conflict', status: 409);
        }
        return body('https://moved.example.com');
      };
      expect(
        await controller.allow('https://example.com', []),
        AppPrivateNetworkOutcome.originChanged,
      );
      expect(controller.changedOrigin, 'https://moved.example.com');

      client.answer = () async => throw RaftApiException.response(
        'Range is not private.',
        status: 400,
        body: const {'error': 'Range is not private.'},
      );
      expect(
        await controller.allow('https://moved.example.com', []),
        AppPrivateNetworkOutcome.rangesRefused,
      );
      expect(controller.refusal, 'Range is not private.');
      expect(controller.changedOrigin, null);

      final pending = Completer<dynamic>();
      client.answer = () => pending.future;
      final nextAllow = controller.allow('https://moved.example.com', []);
      expect(controller.refusal, null);
      pending.complete(body('https://moved.example.com'));
      expect(await nextAllow, AppPrivateNetworkOutcome.allowed);
    },
  );
  test('remove clears prior refusal and changedOrigin on success', () async {
    client.answer = () async => throw RaftApiException.response(
      'Range is not private.',
      status: 400,
      body: const {'error': 'Range is not private.'},
    );
    await controller.allow('https://example.com', []);
    expect(controller.refusal, 'Range is not private.');

    client.answer = () async => body();
    await controller.remove();
    expect(controller.refusal, null);
    expect(controller.changedOrigin, null);
  });
  test(
    '500 and network errors on allow and remove rethrow and keep draft',
    () async {
      await controller.load();
      final previous = controller.view;
      controller.setRangesText('100.64.0.0/10');
      client.answer = () async =>
          throw const RaftApiException('server down', status: 500);
      await expectLater(
        controller.allow('https://example.com', ['100.64.0.0/10']),
        throwsA(isA<RaftApiException>().having((e) => e.status, 'status', 500)),
      );
      expect(controller.view, same(previous));
      expect(controller.rangesText, '100.64.0.0/10');
      expect(controller.busy, false);

      client.answer = () async => throw StateError('offline');
      await expectLater(controller.remove(), throwsStateError);
      expect(controller.view, same(previous));
      expect(controller.rangesText, '100.64.0.0/10');
      expect(controller.busy, false);
    },
  );
  test(
    'concurrent allow and remove double-tap is ignored while mutating',
    () async {
      final pending = Completer<dynamic>();
      client.answer = () => pending.future;
      final first = controller.allow('https://example.com', ['100.64.0.0/10']);
      final second = controller.allow('https://example.com', ['100.64.0.0/10']);
      await controller.remove();
      expect(await second, AppPrivateNetworkOutcome.gone);
      expect(client.calls.length, 1);
      pending.complete(body());
      expect(await first, AppPrivateNetworkOutcome.allowed);
    },
  );
}
