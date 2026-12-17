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
  for (final operation in ['load', 'allow', 'remove']) {
    for (final status in [403, 404]) {
      test('$operation $status hides', () async {
        await controller.load();
        client.answer = () async =>
            throw RaftApiException('hidden', status: status);
        if (operation == 'load') await controller.load();
        if (operation == 'allow') {
          await controller.allow('https://example.com', []);
        }
        if (operation == 'remove') await controller.remove();
        expect(controller.view, null);
      });
    }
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
}
