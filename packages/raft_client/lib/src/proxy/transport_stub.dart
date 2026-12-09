import 'dart:async';

import 'package:dio/dio.dart';
import 'package:socket_io_client/socket_io_client.dart' as sio;
import 'package:web_socket/web_socket.dart' as ws;

/// Platforms without dart:io (web) use the browser's networking and proxy.
// ignore: raft_lints/avoid_unproxied_network_client -- The proxy hook itself: web stub, the browser owns the transport.
Dio createProxiedDio(BaseOptions? options) => Dio(options);

Future<ws.WebSocket> proxiedWebSocketConnector(
  Uri uri, {
  Duration? connectTimeout,
  CancelToken? cancellation,
}) async {
  if (cancellation?.isCancelled == true) {
    throw ws.WebSocketException('WebSocket handshake cancelled.');
  }
  // The browser owns proxy selection and does not expose request headers.
  final pending = ws.WebSocket.connect(uri).onError<ws.WebSocketException>(
    (_, _) => throw ws.WebSocketException('WebSocket handshake failed.'),
  );
  final connecting = cancellation == null
      ? pending
      : Future.any([
          pending,
          cancellation.whenCancel.then<ws.WebSocket>(
            (_) =>
                throw ws.WebSocketException('WebSocket handshake cancelled.'),
          ),
        ]);
  try {
    return await (connectTimeout == null
        ? connecting
        : connecting.timeout(connectTimeout));
  } catch (_) {
    unawaited(
      pending.then((socket) => socket.close()).catchError((Object _) {}),
    );
    rethrow;
  }
}

sio.OptionBuilder applyProxyTransport(sio.OptionBuilder builder) => builder;
