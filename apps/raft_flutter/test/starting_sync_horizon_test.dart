import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/message_history_events.dart';
import 'package:raft_flutter/data/sync_horizon.dart';
import 'package:raft_flutter/data/workspace_controller.dart';

const _wait = Duration(seconds: 4);
const _message = {
  'id': 'm42',
  'channelId': 'history',
  'seq': 42,
  'content': 'Fixture',
  'senderType': 'user',
  'senderId': 'bob',
};

class _LoopbackHttp extends HttpOverrides {}

void _wireTest(String name, Future<void> Function() run) =>
    test(name, () => HttpOverrides.runWithHttpOverrides(run, _LoopbackHttp()));

class _Wire {
  final HttpServer server;
  final frames = StreamController<String>.broadcast();
  final sockets = <WebSocket>[];
  final historyStarted = Completer<void>();
  final completeHistory = Completer<void>();
  final bool holdHistory;
  late final RaftClient client;
  WorkspaceController? _workspace;
  WorkspaceController get workspace => _workspace!;

  _Wire(this.server, this.holdHistory);

  static Future<_Wire> mount({bool holdHistory = false}) async {
    final wire = _Wire(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
      holdHistory,
    );
    wire.server.listen(wire.request);
    wire.client = RaftClient(
      origin: 'http://127.0.0.1:${wire.server.port}',
      sessionStore: MemorySessionStore(),
    );
    addTearDown(wire.close);
    await wire.client.login('fixture@example.invalid', 'fixture');
    wire.client.selectServer('s1');
    wire._workspace = WorkspaceController(wire.client);
    wire.workspace.server = RaftRecord({'id': 's1', 'role': 'owner'});
    wire.workspace.messageDomain.ledger.switchServer('s1');
    return wire;
  }

  Future<void> request(HttpRequest request) async {
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      final number = sockets.length;
      socket.add(
        '0${jsonEncode({'sid': 'engine-$number', 'upgrades': [], 'pingInterval': 25000, 'pingTimeout': 20000, 'maxPayload': 1000000})}',
      );
      socket.listen((frame) {
        if (frame is! String) return;
        if (frame.startsWith('40')) {
          socket.add('40${jsonEncode({'sid': 'socket-$number'})}');
        }
        if (!frames.isClosed) frames.add(frame);
      }, onError: (Object _) {});
      return;
    }
    final path = request.uri.path;
    if (path.endsWith('/messages/channel/history')) {
      if (!historyStarted.isCompleted) historyStarted.complete();
      if (holdHistory) await completeHistory.future;
    }
    final Object answer;
    if (path.endsWith('/auth/login')) {
      await request.drain<void>();
      answer = {
        'accessToken': 'fixture-only',
        'refreshToken': 'fixture-only',
        'user': {'id': 'alice'},
      };
    } else if (path.endsWith('/servers')) {
      answer = [
        {'id': 's1', 'role': 'owner'},
      ];
    } else if (path.endsWith('/messages/channel/history')) {
      answer = {
        'messages': [_message],
        'hasMore': false,
      };
    } else {
      answer = <String, Object>{};
    }
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(answer));
    await request.response.close();
  }

  String? get horizon => SyncHorizon.of(workspace.messageDomain.ledger);

  Future<String> connect() async {
    final frame = frames.stream
        .firstWhere((text) => text.contains('"sync:horizon"'))
        .timeout(_wait);
    client.connect();
    final decoded = RegExp(r'^42(\d+)(\[.*\])$').firstMatch(await frame)!;
    expect((jsonDecode(decoded[2]!) as List).first, 'sync:horizon');
    return decoded[1]!;
  }

  void emit(String name, Object? data) =>
      sockets.last.add('42${jsonEncode([name, data])}');

  Future<void> barrier() async {
    final seen = client.events.firstWhere(
      (event) => event.name == 'fixture:probe',
    );
    emit('fixture:probe', {});
    await seen.timeout(_wait);
  }

  Future<void> acknowledge(String id, String horizon) async {
    sockets.last.add(
      '43$id${jsonEncode([
        {'horizon': horizon},
      ])}',
    );
    await barrier();
  }

  Future<Map<String, Object?>> resume() async {
    final future = frames.stream
        .firstWhere((text) => text.startsWith('42["sync:resume"'))
        .timeout(_wait);
    await MessageHistoryEvents.resume(workspace);
    final response = jsonDecode((await future).substring(2)) as List;
    return Map<String, Object?>.from(response[1] as Map);
  }

  Future<void> loadProgress() async {
    final page = await client.messagePage('history').timeout(_wait);
    final ledger = workspace.messageDomain.ledger;
    ledger.ingest(
      (page['messages'] as List).map(
        (row) => Map<String, dynamic>.from(row as Map),
      ),
      expectedGeneration: ledger.generation,
    );
  }

  Future<void> close() async {
    if (!completeHistory.isCompleted) completeHistory.complete();
    _workspace?.dispose();
    await client.dispose();
    for (final socket in sockets) {
      await socket.close();
    }
    await server.close(force: true);
    await frames.close();
  }
}

void main() {
  _wireTest(
    'a socket horizon acknowledged before history is used on resume',
    () async {
      final wire = await _Wire.mount();
      await wire.acknowledge(await wire.connect(), '801');
      expect(wire.horizon, '801');
      await wire.loadProgress();
      expect(await wire.resume(), {'lastSeq': 42, 'sinceHorizon': '801'});
    },
  );

  _wireTest(
    'history starts while an older server is silent and a late ACK is ignored',
    () async {
      final wire = await _Wire.mount(holdHistory: true);
      final ask = await wire.connect();
      final page = wire.loadProgress();
      await wire.historyStarted.future.timeout(_wait);
      await wire.acknowledge(ask, '801');
      expect(wire.horizon, isNull);
      wire.completeHistory.complete();
      await page;
      expect(await wire.resume(), {'lastSeq': 42});
    },
  );

  _wireTest(
    'the startup ACK cannot replace a horizon from a resume response',
    () async {
      final wire = await _Wire.mount();
      final ask = await wire.connect();
      wire.emit('sync:resume:response', {
        'messages': [],
        'currentSeq': 0,
        'horizon': '902',
      });
      await wire.barrier();
      expect(wire.horizon, '902');
      await wire.acknowledge(ask, '801');
      expect(wire.horizon, '902');
    },
  );

  _wireTest('a ledger reset retires the pending startup ACK', () async {
    final wire = await _Wire.mount();
    final ask = await wire.connect();
    wire.workspace.messageDomain.ledger
      ..switchServer(null)
      ..switchServer('s1');
    await wire.acknowledge(ask, '801');
    expect(wire.horizon, isNull);
  });
}
