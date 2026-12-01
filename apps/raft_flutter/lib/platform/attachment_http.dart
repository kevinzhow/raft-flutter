import 'dart:io';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart'
    show RateLimitGovernor, RateLimitInterceptor, RequestMeter;
import 'package:raft_client/system_proxy.dart';

class AttachmentHttp {
  AttachmentHttp._();

  static const idleTimeout = Duration(seconds: 60);
  static const maxConnectionsPerHost = 8;

  static final RateLimitGovernor governor = RateLimitGovernor();

  static Dio? _shared;

  static Dio get shared => _shared ??= create();

  static Dio create({void Function(HttpClient)? configure}) {
    final dio = createProxiedDio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ),
      configure: (client) {
        client
          ..idleTimeout = idleTimeout
          ..maxConnectionsPerHost = maxConnectionsPerHost;
        configure?.call(client);
      },
    );
    if (RequestMeter.instance.enabled) {
      dio.interceptors.add(RequestMeter.instance.interceptor());
    }
    dio.interceptors.add(RateLimitInterceptor(governor, dio));
    return dio;
  }

  static void close() {
    _shared?.close(force: false);
    _shared = null;
  }

  static void debugReplace(Dio? dio) {
    _shared = dio;
  }
}
