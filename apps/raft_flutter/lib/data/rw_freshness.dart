import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

enum RwSurface { summary, unread, inbox, followed }

enum RwFreshness { fresh, stale, unavailable }

@immutable
class RwSurfaceState {
  const RwSurfaceState(
    this.freshness, {
    this.confirmed = false,
    this.retryAfter,
    this.code,
  });
  static const fresh = RwSurfaceState(RwFreshness.fresh);

  final RwFreshness freshness;

  final bool confirmed;

  final Duration? retryAfter;

  final String? code;

  bool get outOfDate => confirmed && freshness != RwFreshness.fresh;

  @override
  bool operator ==(Object other) =>
      other is RwSurfaceState &&
      other.freshness == freshness &&
      other.confirmed == confirmed &&
      other.retryAfter == retryAfter &&
      other.code == code;

  @override
  int get hashCode => Object.hash(freshness, confirmed, retryAfter, code);
}

class RwFreshnessStore extends ChangeNotifier {
  RwFreshnessStore(
    this.client, {
    Map<RwSurface, Future<void> Function()>? refetch,
    bool Function()? visible,
    Random? random,
  }) : visible = visible ?? _alwaysVisible,
       _random = random ?? Random() {
    if (refetch != null) _refetch.addAll(refetch);
    _serverId = client.serverId;
    _observer = InterceptorsWrapper(
      onResponse: (response, next) {
        _answered(response.requestOptions, response);
        next.next(response);
      },
      onError: (error, next) {
        _failed(error);
        next.next(error);
      },
    );
    client.http.interceptors.add(_observer);
    _events = client.events.listen(_event);
  }

  static final _owners = Expando<RwFreshnessStore>();

  static RwFreshnessStore acquire(RaftClient client) {
    final store = _owners[client] ??= RwFreshnessStore(client);
    store._holds++;
    return store;
  }

  int _holds = 0;

  void release() {
    if (_disposed || --_holds > 0) return;
    if (identical(_owners[client], this)) _owners[client] = null;
    dispose();
  }

  static RwFreshnessStore? peek(RaftClient client) => _owners[client];

  static bool _alwaysVisible() => true;

  static const paths = {
    '/servers/unread-summary': RwSurface.summary,
    '/channels/unread': RwSurface.unread,
    '/channels/inbox': RwSurface.inbox,
    '/channels/threads/followed': RwSurface.followed,
  };

  static const backoff = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 20),
    Duration(seconds: 40),
    Duration(seconds: 60),
  ];
  static const maxDelay = Duration(seconds: 60);
  static const reconnectSpread = Duration(seconds: 5);
  static const _nudgeCoalesce = Duration(seconds: 2);
  static const _unavailableCodes = {
    'rw_overloaded',
    'rw_unconfigured',
    'rw_read_failed',
  };

  static Duration recoveryDelay(int attempt, Duration? retryAfter) {
    if (attempt == 0) {
      final first = retryAfter ?? backoff.first;
      return first > maxDelay ? maxDelay : first;
    }
    return backoff[min(attempt - 1, backoff.length - 1)];
  }

  final RaftClient client;

  bool Function() visible;
  final Random _random;
  final _refetch = <RwSurface, Future<void> Function()>{};
  late final Interceptor _observer;
  StreamSubscription<RaftEvent>? _events;
  String? _serverId;
  bool _disposed = false;
  DateTime? _lastNudge;
  Timer? _reconnect;
  final _surfaces = <RwSurface, RwSurfaceState>{
    for (final s in RwSurface.values) s: RwSurfaceState.fresh,
  };
  final _attempts = <RwSurface, int>{};
  final _timers = <RwSurface, Timer>{};
  final _inFlight = <RwSurface>{};
  int _watchers = 0;

  void watch() {
    if (_disposed || _watchers++ > 0) return;
    for (final s in RwSurface.values) {
      _schedule(s);
    }
  }

  void unwatch() {
    if (_disposed || --_watchers > 0) return;
    _watchers = 0;
    _reconnect?.cancel();
    _reconnect = null;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }

  final _retrying = <RwSurface>{};

  RwSurfaceState operator [](RwSurface surface) => _surfaces[surface]!;

  bool outOfDate(Iterable<RwSurface> of) => of.any((s) => this[s].outOfDate);

  bool unconfigured(Iterable<RwSurface> of) => of.any(
    (s) =>
        this[s].freshness == RwFreshness.unavailable &&
        this[s].code == 'rw_unconfigured',
  );

  void register(RwSurface surface, Future<void> Function() refetch) =>
      _refetch[surface] = refetch;

  void unregister(RwSurface surface, Future<void> Function() refetch) {
    if (_refetch[surface] == refetch) _refetch.remove(surface);
  }

  static RwSurface? surfaceOf(RequestOptions request) =>
      request.method == 'GET' ? paths[request.path] : null;

  bool _current(RequestOptions request) {
    final surface = surfaceOf(request);
    if (surface == null || surface == RwSurface.summary) return true;
    final server = request.headers['X-Server-Id'];
    return server == null || server == client.serverId;
  }

  void _answered(RequestOptions request, Response response) {
    final surface = surfaceOf(request);
    if (_disposed || surface == null || !_current(request)) return;
    _syncServer();
    _retrying.remove(surface);
    final stale = response.headers.value('x-raft-stale');
    _set(
      surface,
      stale != null && stale.isNotEmpty
          ? RwSurfaceState(
              RwFreshness.stale,
              confirmed: true,
              retryAfter: retryAfterOf(response.headers, DateTime.now()),
            )
          : const RwSurfaceState(RwFreshness.fresh, confirmed: true),
    );
  }

  void _failed(DioException error) {
    final request = error.requestOptions;
    final surface = surfaceOf(request);
    if (_disposed || surface == null || !_current(request)) return;
    if (error.type == DioExceptionType.cancel) return;
    _syncServer();
    final response = error.response;
    final status = response?.statusCode;
    final body = response?.data;
    final code = body is Map && _unavailableCodes.contains(body['code'])
        ? body['code'] as String
        : null;
    if (status == 503 &&
        code == 'rw_overloaded' &&
        body is Map &&
        body['retryable'] == true &&
        RaftClient.rwOverloadRetriedPaths.contains(request.path) &&
        _retrying.add(surface)) {
      return;
    }
    _retrying.remove(surface);
    final unavailable = status == null
        ? error.type == DioExceptionType.connectionError ||
              error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.sendTimeout
        : status >= 500;
    if (!unavailable) return;
    _set(
      surface,
      RwSurfaceState(
        RwFreshness.unavailable,
        confirmed: true,
        retryAfter: retryAfterOf(response?.headers, DateTime.now()),
        code: code,
      ),
    );
  }

  void _syncServer() {
    if (_serverId == client.serverId) return;
    _serverId = client.serverId;
    var changed = false;
    for (final s in const [
      RwSurface.unread,
      RwSurface.inbox,
      RwSurface.followed,
    ]) {
      _cancel(s);
      _retrying.remove(s);
      if (_surfaces[s] != RwSurfaceState.fresh) {
        _surfaces[s] = RwSurfaceState.fresh;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void _set(RwSurface surface, RwSurfaceState next) {
    if (_surfaces[surface] == next) {
      _schedule(surface);
      return;
    }
    _surfaces[surface] = next;
    _schedule(surface);
    notifyListeners();
  }

  void _event(RaftEvent event) {
    if (_disposed || _watchers == 0 || event.name != 'rooms:joined') return;
    _reconnect ??= Timer(
      Duration(
        milliseconds: (_random.nextDouble() * reconnectSpread.inMilliseconds)
            .round()
            .clamp(1, reconnectSpread.inMilliseconds),
      ),
      () {
        _reconnect = null;
        nudge(const [RwSurface.summary, RwSurface.followed]);
      },
    );
  }

  void nudge([Iterable<RwSurface> surfaces = RwSurface.values]) {
    if (_disposed) return;
    final now = DateTime.now();
    final last = _lastNudge;
    if (last != null && now.difference(last) < _nudgeCoalesce) return;
    _lastNudge = now;
    for (final s in surfaces) {
      if (this[s].outOfDate) _run(s);
    }
  }

  void _schedule(RwSurface surface) {
    if (_disposed) return;
    if (!this[surface].outOfDate) {
      _cancel(surface);
      return;
    }
    if (_watchers == 0 ||
        _timers.containsKey(surface) ||
        _inFlight.contains(surface)) {
      return;
    }
    final attempt = _attempts[surface] ?? 0;
    final base = recoveryDelay(attempt, this[surface].retryAfter);
    final jittered = Duration(
      milliseconds: min(
        maxDelay.inMilliseconds,
        (base.inMilliseconds * (0.8 + 0.4 * _random.nextDouble())).round(),
      ),
    );
    _timers[surface] = Timer(
      jittered < const Duration(milliseconds: 1)
          ? const Duration(milliseconds: 1)
          : jittered,
      () {
        _timers.remove(surface);
        if (!visible()) return;
        _run(surface);
      },
    );
  }

  void _run(RwSurface surface) {
    _timers.remove(surface)?.cancel();
    if (_inFlight.contains(surface)) return;
    final refetch = _refetch[surface];
    if (refetch == null) return;
    _inFlight.add(surface);
    _attempts[surface] = (_attempts[surface] ?? 0) + 1;
    unawaited(
      Future<void>.sync(refetch).catchError((_) {}).whenComplete(() {
        _inFlight.remove(surface);
        _schedule(surface);
      }),
    );
  }

  void _cancel(RwSurface surface) {
    _timers.remove(surface)?.cancel();
    _attempts.remove(surface);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    client.http.interceptors.remove(_observer);
    unawaited(_events?.cancel());
    _reconnect?.cancel();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    super.dispose();
  }
}
