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
}) {
  // The browser owns proxy selection and does not expose request headers.
  final pending = ws.WebSocket.connect(uri);
  if (connectTimeout == null) return pending;
  return pending.timeout(
    connectTimeout,
    onTimeout: () {
      unawaited(
        pending.then((socket) => socket.close()).catchError((Object _) {}),
      );
      throw TimeoutException('WebSocket connection timed out.');
    },
  );
}

sio.OptionBuilder applyProxyTransport(sio.OptionBuilder builder) => builder;
