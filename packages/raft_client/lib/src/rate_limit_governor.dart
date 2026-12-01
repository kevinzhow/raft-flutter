import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';

import 'server_rate_limits.dart';

enum RequestPriority { foreground, background }

class RateLimitedException implements Exception {
  const RateLimitedException(this.retryAfter, {this.limit});
  final Duration retryAfter;
  final String? limit;
  @override
  String toString() => 'Too many requests. Try again in a moment.';
}

class RateLimitWaitCancelled implements Exception {
  const RateLimitWaitCancelled();
}

Duration? retryAfterOf(Headers? headers, DateTime now) {
  if (headers == null) return null;
  final retry = headers.value('retry-after')?.trim();
  if (retry != null && retry.isNotEmpty) {
    final seconds = int.tryParse(retry);
    if (seconds != null) return Duration(seconds: seconds < 0 ? 0 : seconds);
    try {
      final wait = DateTime.parse(_httpDate(retry)).difference(now);
      return wait.isNegative ? Duration.zero : wait;
    } catch (_) {}
  }
  final reset = int.tryParse(headers.value('ratelimit-reset')?.trim() ?? '');
  return reset != null ? Duration(seconds: reset < 0 ? 0 : reset) : null;
}

const _months = {
  'jan': '01',
  'feb': '02',
  'mar': '03',
  'apr': '04',
  'may': '05',
  'jun': '06',
  'jul': '07',
  'aug': '08',
  'sep': '09',
  'oct': '10',
  'nov': '11',
  'dec': '12',
};

String _httpDate(String value) {
  final m = RegExp(
    r'^(?:\w{3}, )?(\d{1,2}) (\w{3}) (\d{4}) (\d{2}:\d{2}:\d{2}) GMT$',
  ).firstMatch(value);
  return m == null
      ? value
      : '${m[3]}-${_months[m[2]!.toLowerCase()]}-${m[1]!.padLeft(2, '0')}T${m[4]}Z';
}

Duration backoffDelay(
  int attempt, {
  Duration? hint,
  Duration base = const Duration(seconds: 1),
  Duration cap = const Duration(seconds: 60),
  math.Random? random,
}) {
  final rng = random ?? math.Random();
  if (hint != null) {
    final spread = math.min(
      5000,
      math.max(250, (hint.inMilliseconds * 0.25).round()),
    );
    return hint + Duration(milliseconds: rng.nextInt(spread + 1));
  }
  final ceiling = math.min(
    cap.inMilliseconds,
    base.inMilliseconds * (1 << math.min(attempt, 16)),
  );
  return Duration(milliseconds: 250 + rng.nextInt(math.max(1, ceiling)));
}

class RateLimitGovernor {
  RateLimitGovernor({
    DateTime Function()? now,
    Future<void> Function(Duration)? sleep,
    math.Random? random,
    this.foregroundShare = 0.75,
    this.backgroundShare = 0.4,
    this.maxWait = const Duration(seconds: 30),
    this.pacedLimits = const {'attachments', 'translation', 'auth'},
  }) : _now = now ?? DateTime.now,
       _sleep = sleep ?? ((d) => Future<void>.delayed(d)),
       random = random ?? math.Random();

  final DateTime Function() _now;
  final Future<void> Function(Duration) _sleep;
  final math.Random random;
  final double foregroundShare, backgroundShare;
  final Duration maxWait;
  final Set<String> pacedLimits;

  final Map<String, List<DateTime>> _sent = {};
  final Map<String, DateTime> _blockedUntil = {};
  final Map<String, ({int remaining, DateTime resetAt, int max})> _server = {};
  int limited = 0, paced = 0;

  DateTime now() => _now();

  Duration? blockedFor(String limitId) {
    final until = _blockedUntil[limitId];
    if (until == null) return null;
    final left = until.difference(_now());
    if (left <= Duration.zero) {
      _blockedUntil.remove(limitId);
      return null;
    }
    return left;
  }

  Duration _requiredWait(
    List<ServerRateLimit> limits,
    RequestPriority priority,
  ) {
    final t = _now();
    var wait = Duration.zero;
    for (final limit in limits) {
      final blocked = blockedFor(limit.id);
      if (blocked != null && blocked > wait) wait = blocked;
      if (!pacedLimits.contains(limit.id)) continue;
      final share = priority == RequestPriority.foreground
          ? foregroundShare
          : backgroundShare;
      final allowed = math.max(1, (limit.max * share).floor());
      final sent = _sent.putIfAbsent(limit.id, () => [])
        ..removeWhere((x) => t.difference(x) >= limit.window);
      if (sent.length >= allowed) {
        final free = sent[sent.length - allowed]
            .add(limit.window)
            .difference(t);
        if (free > wait) wait = free;
      }
      if (priority == RequestPriority.background) {
        final seen = _server[limit.id];
        if (seen != null &&
            t.isBefore(seen.resetAt) &&
            seen.remaining <= seen.max * 0.2) {
          final left = seen.resetAt.difference(t);
          if (left > wait) wait = left;
        }
      }
    }
    return wait;
  }

  Future<void> acquire(
    List<ServerRateLimit> limits,
    RequestPriority priority, {
    Future<void>? cancelled,
  }) async {
    if (limits.isEmpty) return;
    var waited = Duration.zero, gone = false;
    Future<void>? cancelSignal;
    if (cancelled != null) {
      cancelSignal = cancelled.then<void>(
        (_) => gone = true,
        onError: (Object _) => gone = true,
      );
      unawaited(cancelSignal);
      await Future<void>.value();
      if (gone) throw const RateLimitWaitCancelled();
    }
    while (true) {
      if (gone) throw const RateLimitWaitCancelled();
      final wait = _requiredWait(limits, priority);
      if (wait <= Duration.zero) break;
      if (priority == RequestPriority.background || waited + wait > maxWait) {
        limited++;
        throw RateLimitedException(wait, limit: limits.first.id);
      }
      paced++;
      final step = wait + Duration(milliseconds: random.nextInt(400));
      waited += step;
      await (cancelSignal == null
          ? _sleep(step)
          : Future.any<void>([_sleep(step), cancelSignal]));
      if (gone) throw const RateLimitWaitCancelled();
    }
    final t = _now();
    for (final limit in limits) {
      _sent.putIfAbsent(limit.id, () => [])
        ..removeWhere((x) => t.difference(x) >= limit.window)
        ..add(t);
    }
  }

  int debugTrackedSent(String limitId) => _sent[limitId]?.length ?? 0;

  void observe(List<ServerRateLimit> limits, Headers? headers) {
    if (headers == null || limits.isEmpty) return;
    final remaining = int.tryParse(headers.value('ratelimit-remaining') ?? '');
    final max = int.tryParse(headers.value('ratelimit-limit') ?? '');
    final reset = int.tryParse(headers.value('ratelimit-reset') ?? '');
    if (remaining == null || max == null || reset == null) return;
    for (final limit in limits) {
      if (limit.max == max) {
        _server[limit.id] = (
          remaining: remaining,
          resetAt: _now().add(Duration(seconds: reset)),
          max: max,
        );
      }
    }
  }

  void reset() {
    _sent.clear();
    _blockedUntil.clear();
    _server.clear();
    limited = 0;
    paced = 0;
  }

  void limitedBy(List<ServerRateLimit> limits, Duration retryAfter) {
    final until = _now().add(retryAfter);
    for (final limit in limits) {
      final current = _blockedUntil[limit.id];
      if (current == null || until.isAfter(current)) {
        _blockedUntil[limit.id] = until;
      }
    }
  }
}

class RateLimitInterceptor extends Interceptor {
  RateLimitInterceptor(this.governor, this.dio, {this.retries = 2});
  final RateLimitGovernor governor;
  final Dio dio;
  final int retries;
  static const _attempt = 'raft.rateLimitAttempt';

  static List<ServerRateLimit> _limits(RequestOptions o) =>
      o.uri.path.startsWith('/api/')
      ? ServerRateLimits.forRequest(o.method, o.uri.path.substring(4))
      : const [];

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final limits = _limits(options);
    if (limits.isNotEmpty) {
      try {
        await governor.acquire(
          limits,
          RequestPriority.foreground,
          cancelled: options.cancelToken?.whenCancel,
        );
      } on RateLimitWaitCancelled {
        return handler.reject(
          DioException.requestCancelled(
            requestOptions: options,
            reason: 'cancelled while waiting for the rate limiter',
          ),
          true,
        );
      } on RateLimitedException catch (limited) {
        return handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: options,
              statusCode: 429,
              headers: Headers.fromMap({
                'retry-after': ['${limited.retryAfter.inSeconds + 1}'],
              }),
            ),
            error: limited,
          ),
          true,
        );
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    governor.observe(_limits(response.requestOptions), response.headers);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions, limits = _limits(options);
    if (err.response?.statusCode != 429 || limits.isEmpty) {
      return handler.next(err);
    }
    final wait =
        retryAfterOf(err.response?.headers, governor.now()) ??
        const Duration(seconds: 5);
    if (err.error is! RateLimitedException) governor.limitedBy(limits, wait);
    final attempt = (options.extra[_attempt] as int?) ?? 0;
    if (attempt >= retries ||
        wait > governor.maxWait ||
        CancelToken.isCancel(err) ||
        options.cancelToken?.isCancelled == true) {
      return handler.next(err);
    }
    options.extra[_attempt] = attempt + 1;
    await Future<void>.delayed(
      backoffDelay(attempt, hint: wait, random: governor.random),
    );
    if (options.cancelToken?.isCancelled == true) return handler.next(err);
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (again) {
      handler.next(again);
    }
  }
}
