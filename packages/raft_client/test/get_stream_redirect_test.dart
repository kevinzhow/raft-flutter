// #398: an authenticated streamed read (an Artifact's file) that the server
// redirects to another origin (presigned storage) must not take the Raft
// credentials there: no Authorization and no X-Server-Id.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer api;
  late HttpServer storage;
  late RaftClient client;
  final seen = <String, Map<String, String?>>{};

  Map<String, String?> headersOf(HttpRequest request) => {
    'authorization': request.headers.value('authorization'),
    'x-server-id': request.headers.value('x-server-id'),
    'range': request.headers.value('range'),
  };

  Future<void> file(HttpRequest request) async {
    request.response
      ..statusCode = 206
      ..headers.set('content-range', 'bytes 2-4/5')
      ..contentLength = 3
      ..add([3, 4, 5]);
    await request.response.close();
  }

  setUp(() async {
    seen.clear();
    storage = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    storage.listen((request) async {
      seen['storage ${request.uri.path}'] = headersOf(request);
      await file(request);
    });
    api = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    api.listen((request) async {
      final path = request.uri.path;
      seen['api $path'] = headersOf(request);
      final response = request.response;
      if (path == '/api/auth/me') {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode({'id': 'u', 'name': 'person'}));
      } else if (path == '/api/artifacts/a1/files/away.bin') {
        response
          ..statusCode = 302
          ..headers.set(
            'location',
            'http://127.0.0.1:${storage.port}/presigned/f.bin',
          );
      } else if (path == '/api/artifacts/a1/files/here.bin') {
        response
          ..statusCode = 302
          ..headers.set('location', '/api/artifacts/a1/files/f.bin');
      } else if (path == '/api/artifacts/a1/files/f.bin') {
        return file(request);
      } else {
        response.statusCode = 404;
      }
      await response.close();
    });
    final origin = 'http://127.0.0.1:${api.port}';
    final store = MemorySessionStore();
    await store.write(
      origin,
      Session(accessToken: 'access', refreshToken: 'refresh'),
    );
    client = RaftClient(origin: origin, sessionStore: store, transport: Dio());
    await client.restore();
    client.selectServer('srv-1');
  });
  tearDown(() async {
    client.dispose();
    await api.close(force: true);
    await storage.close(force: true);
  });

  Future<List<int>> read(ResponseBody body) async => [
    for (final chunk in await body.stream.toList()) ...chunk,
  ];

  test('a redirect to another origin carries no Raft credentials', () async {
    final body = await client.getStream(
      '/artifacts/a1/files/away.bin',
      headers: {'range': 'bytes=2-'},
    );
    expect(body.statusCode, 206);
    expect(await read(body), [3, 4, 5]);
    expect(seen['api /api/artifacts/a1/files/away.bin'], {
      'authorization': 'Bearer access',
      'x-server-id': 'srv-1',
      'range': 'bytes=2-',
    });
    expect(seen['storage /presigned/f.bin'], {
      'authorization': null,
      'x-server-id': null,
      'range': 'bytes=2-',
    });
  });

  test('a redirect within the Raft origin keeps the credentials', () async {
    final body = await client.getStream(
      '/artifacts/a1/files/here.bin',
      headers: {'range': 'bytes=2-'},
    );
    expect(body.statusCode, 206);
    expect(await read(body), [3, 4, 5]);
    expect(seen['api /api/artifacts/a1/files/f.bin'], {
      'authorization': 'Bearer access',
      'x-server-id': 'srv-1',
      'range': 'bytes=2-',
    });
  });
}
