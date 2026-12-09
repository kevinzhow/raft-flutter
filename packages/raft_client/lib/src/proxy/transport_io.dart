import 'dart:async';
import 'dart:io' as io;

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:socket_io_client/socket_io_client.dart' as sio;
import 'package:web_socket/io_web_socket.dart';
import 'package:web_socket/web_socket.dart' as ws;

import 'system_proxy.dart';

/// Waits (bounded) for a PAC answer before the first request to a host.
class ProxyReadyInterceptor extends Interceptor {
  ProxyReadyInterceptor([SystemProxy? proxy]) : _proxy = proxy;
  final SystemProxy? _proxy;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    await (_proxy ?? SystemProxy.instance).ready(options.uri);
    handler.next(options);
  }
}

/// A [Dio] whose connections follow [SystemProxy]. Every app `Dio` is built
/// here (`proxy_hook_guard_test` fails on a bare `Dio()` in `lib/`).
Dio createProxiedDio(
  BaseOptions? options, {
  void Function(io.HttpClient client)? configure,
  SystemProxy? proxy,
}) {
  // ignore: raft_lints/avoid_unproxied_network_client -- The proxy hook itself: builds the Dio, its IOHttpClientAdapter and the socket.io WebSocket around SystemProxy.createHttpClient.
  final dio = Dio(options);
  // ignore: raft_lints/avoid_unproxied_network_client -- The proxy hook itself: builds the Dio, its IOHttpClientAdapter and the socket.io WebSocket around SystemProxy.createHttpClient.
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = (proxy ?? SystemProxy.instance).createHttpClient();
      configure?.call(client);
      return client;
    },
  );
  dio.interceptors.add(ProxyReadyInterceptor(proxy));
  return dio;
}

/// socket.io's WebSocket transport, connected through [SystemProxy]
/// (`dart:io` `WebSocket.connect(customClient:)`). `ws:`/`wss:` are matched
/// against `http:`/`https:` proxy rules, as dart:io does.
Future<ws.WebSocket> proxiedWebSocketConnector(
  Uri uri, {
  Iterable<String>? protocols,
  Map<String, String>? headers,
  SystemProxy? proxy,
  Duration? connectTimeout,
  CancelToken? cancellation,
}) async {
  void checkCancellation() {
    if (cancellation?.isCancelled == true) {
      throw ws.WebSocketException('WebSocket handshake cancelled.');
    }
  }

  checkCancellation();
  final service = proxy ?? SystemProxy.instance;
  await service.ready(
    uri.replace(scheme: uri.scheme == 'wss' ? 'https' : 'http'),
  );
  checkCancellation();
  final client = service.createHttpClient();
  var upgrading = true;
  unawaited(
    cancellation?.whenCancel.then((_) {
      if (upgrading) client.close(force: true);
    }),
  );
  Future<io.WebSocket>? pending;
  try {
    // ignore: raft_lints/avoid_unproxied_network_client -- The proxy hook itself: builds the Dio, its IOHttpClientAdapter and the socket.io WebSocket around SystemProxy.createHttpClient.
    pending = io.WebSocket.connect(
      uri.toString(),
      protocols: protocols,
      headers: headers,
      customClient: client,
    );
    final socket = await (connectTimeout == null
        ? pending
        : pending.timeout(connectTimeout));
    checkCancellation();
    // The socket owns its connection; the client only existed to dial it.
    unawaited(
      socket.done
          .then((_) {}, onError: (Object _) {})
          .whenComplete(() => client.close(force: true)),
    );
    return IOWebSocket.fromWebSocket(socket);
  } catch (error) {
    // The upgrade can finish after timeout and detach from the HTTP client.
    unawaited(
      pending
          ?.then<void>((socket) async {
            await socket.close();
          })
          .catchError((Object _) {}),
    );
    client.close(force: true);
    checkCancellation();
    if (error is io.WebSocketException || error is io.HttpException) {
      throw ws.WebSocketException('WebSocket handshake failed.');
    }
    rethrow;
  } finally {
    upgrading = false;
  }
}

/// Adds the proxy-aware connector to socket.io options.
sio.OptionBuilder applyProxyTransport(sio.OptionBuilder builder) =>
    builder.setWebSocketConnector(proxiedWebSocketConnector);
