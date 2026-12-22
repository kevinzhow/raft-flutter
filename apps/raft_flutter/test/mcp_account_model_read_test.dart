import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/mcp_account_model_read.dart';

RaftApiException _offError() => RaftApiException.response(
  'The account model is off.',
  status: 404,
  body: {'code': 'managed_mcp_account_model_off'},
);

void main() {
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    sessionStore: MemorySessionStore(),
  );

  test('flag off keeps the read off and never fetches', () async {
    var fetched = 0;
    final controller = McpModelReadController<String>(
      client: client,
      serverId: 's1',
      key: 'app-1',
      fetcher: () async {
        fetched++;
        return 'data';
      },
      flagOn: (_, _, _) async => false,
    );
    await controller.start();
    expect(controller.read, isA<McpModelReadOff<String>>());
    expect(fetched, 0);
    await controller.reload();
    expect(fetched, 0);
    expect(controller.read, isA<McpModelReadOff<String>>());
    controller.dispose();
  });

  test('flag on reads loading then ready; reload reads again', () async {
    var value = 'one';
    final states = <String>[];
    final controller = McpModelReadController<String>(
      client: client,
      serverId: 's1',
      key: 'app-1',
      fetcher: () async => value,
      flagOn: (_, _, _) async => true,
    );
    controller.addListener(
      () => states.add(controller.read.runtimeType.toString()),
    );
    await controller.start();
    expect(controller.read, isA<McpModelReadReady<String>>());
    expect((controller.read as McpModelReadReady<String>).data, 'one');
    expect(states, contains('McpModelReadLoading<String>'));

    value = 'two';
    await controller.reload();
    expect((controller.read as McpModelReadReady<String>).data, 'two');
    controller.dispose();
  });

  test('a failed re-read keeps the answer on screen', () async {
    var fail = false;
    final controller = McpModelReadController<String>(
      client: client,
      serverId: 's1',
      key: 'app-1',
      fetcher: () async {
        if (fail) throw Exception('network');
        return 'kept';
      },
      flagOn: (_, _, _) async => true,
    );
    await controller.start();
    fail = true;
    await controller.reload();
    expect(controller.read, isA<McpModelReadReady<String>>());
    expect((controller.read as McpModelReadReady<String>).data, 'kept');
    controller.dispose();
  });

  test('a first read failure is an error; reload can recover', () async {
    var fail = true;
    final controller = McpModelReadController<String>(
      client: client,
      serverId: 's1',
      key: 'app-1',
      fetcher: () async {
        if (fail) throw Exception('boom');
        return 'ok';
      },
      flagOn: (_, _, _) async => true,
    );
    await controller.start();
    expect(controller.read, isA<McpModelReadError<String>>());
    fail = false;
    await controller.reload();
    expect((controller.read as McpModelReadReady<String>).data, 'ok');
    controller.dispose();
  });

  test('404 managed_mcp_account_model_off turns the read off', () async {
    final controller = McpModelReadController<String>(
      client: client,
      serverId: 's1',
      key: 'app-1',
      fetcher: () async => throw _offError(),
      flagOn: (_, _, _) async => true,
    );
    await controller.start();
    expect(controller.read, isA<McpModelReadOff<String>>());
    controller.dispose();
  });

  test('an answer for an older key is dropped when the key changes', () async {
    final first = Completer<String>();
    var call = 0;
    final controller = McpModelReadController<String>(
      client: client,
      serverId: 's1',
      key: 'app-1',
      fetcher: () {
        call++;
        return call == 1 ? first.future : Future.value('second');
      },
      flagOn: (_, _, _) async => true,
    );
    unawaited(controller.start());
    await Future<void>.delayed(Duration.zero);
    await controller.update(key: 'app-2');
    expect((controller.read as McpModelReadReady<String>).data, 'second');
    first.complete('stale');
    await Future<void>.delayed(Duration.zero);
    expect((controller.read as McpModelReadReady<String>).data, 'second');
    controller.dispose();
  });

  test(
    'flag evaluation key is mcp_account_model for the controller server',
    () async {
      final seen = <(String, String)>[];
      final controller = McpModelReadController<String>(
        client: client,
        serverId: 's9',
        key: 'app-1',
        fetcher: () async => 'ok',
        flagOn: (_, serverId, key) async {
          seen.add((serverId, key));
          return true;
        },
      );
      await controller.start();
      expect(seen.single, ('s9', 'mcp_account_model'));
      controller.dispose();
    },
  );
}
