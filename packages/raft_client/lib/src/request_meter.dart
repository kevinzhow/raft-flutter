import 'dart:collection';

import 'package:dio/dio.dart';

import 'server_rate_limits.dart';

class MeteredRequest {
  MeteredRequest({
    required this.at,
    required this.method,
    required this.route,
    required this.key,
    required this.limits,
    required this.host,
  });
  final DateTime at;
  final String method, route, key, host;
  final List<String> limits;
  int? status, retryAfter;
  bool completed = false;
  String get label => '$method $route';
}

class RequestMeter {
  RequestMeter({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  static final RequestMeter instance = RequestMeter();

  DateTime Function() _clock;
  bool enabled = false;
  final List<MeteredRequest> _requests = [];

  set clock(DateTime Function() value) => _clock = value;
  DateTime now() => _clock();
  List<MeteredRequest> get requests => UnmodifiableListView(_requests);

  void enable({DateTime Function()? clock}) {
    enabled = true;
    if (clock != null) _clock = clock;
  }

  void disable() => enabled = false;
  void reset() => _requests.clear();
  Interceptor interceptor() => _MeterInterceptor(this);

  MeteredRequest? begin(RequestOptions options) {
    if (!enabled) return null;
    final uri = options.uri, path = uri.path;
    final query = uri.queryParameters.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final apiPath = path.startsWith('/api/') ? path.substring(4) : path;
    final method = options.method.toUpperCase();
    final request = MeteredRequest(
      at: _clock(),
      method: method,
      route: routeTemplate(path),
      key:
          '$method $path?${query.map((e) => '${e.key}=${e.value}').join('&')}'
          '${_bodyShape(options.data)}',
      limits: [
        for (final l in ServerRateLimits.forRequest(options.method, apiPath))
          l.id,
      ],
      host: uri.host,
    );
    _requests.add(request);
    return request;
  }

  static String _bodyShape(Object? data) {
    if (data is! Map && data is! List) return '';
    String norm(Object? v) => v is Map
        ? '{${(v.entries.map((e) => '${e.key}:${norm(e.value)}').toList()..sort()).join(',')}}'
        : v is List
        ? '[${v.map(norm).join(',')}]'
        : '$v';
    return '#${norm(data).hashCode}';
  }

  Map<String, int> countsByRoute() {
    final counts = <String, int>{};
    for (final r in _requests) {
      counts.update(r.label, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  int peakInWindow(String limitId, {Duration? window}) {
    final span =
        window ??
        ServerRateLimits.byId(limitId)?.window ??
        const Duration(minutes: 1);
    final times = [
      for (final r in _requests)
        if (r.limits.contains(limitId)) r.at,
    ];
    var peak = 0, start = 0;
    for (var end = 0; end < times.length; end++) {
      while (times[end].difference(times[start]) >= span) {
        start++;
      }
      if (end - start + 1 > peak) peak = end - start + 1;
    }
    return peak;
  }

  int countFor(String limitId) =>
      _requests.where((r) => r.limits.contains(limitId)).length;

  Map<String, int> duplicates({Duration within = const Duration(seconds: 5)}) {
    final last = <String, DateTime>{}, extra = <String, int>{};
    for (final r in _requests) {
      final before = last[r.key];
      if (before != null && r.at.difference(before) < within) {
        extra.update(r.key, (n) => n + 1, ifAbsent: () => 1);
      }
      last[r.key] = r.at;
    }
    return extra;
  }

  int get rateLimited => _requests.where((r) => r.status == 429).length;
}

class _MeterInterceptor extends Interceptor {
  _MeterInterceptor(this.meter);
  final RequestMeter meter;
  static const _slot = 'raft.meter';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (meter.begin(options) case final record?) options.extra[_slot] = record;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.requestOptions.extra[_slot] case final MeteredRequest r) {
      r
        ..status = response.statusCode
        ..completed = true;
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.requestOptions.extra[_slot] case final MeteredRequest r) {
      r
        ..status = err.response?.statusCode ?? 0
        ..completed = true
        ..retryAfter = int.tryParse(
          err.response?.headers.value('retry-after') ?? '',
        );
    }
    handler.next(err);
  }
}
