part of 'client.dart';

final _channelReadPath = RegExp(r'^/channels/[^/]+/read$');

/// Runs `POST /channels/:id/read` interceptors synchronously into the adapter
/// so a live-message turn enters the adapter before yielding.
bool _channelReadStaysOnThisTurn(
  Dio http,
  String method,
  String path, {
  required dynamic data,
  required void Function(int, int)? onSendProgress,
}) =>
    method == 'POST' &&
    onSendProgress == null &&
    data is! FormData &&
    data is! Stream &&
    _channelReadPath.hasMatch(path) &&
    !http.interceptors.any((i) => i is QueuedInterceptor);

Future<Response<dynamic>> _dispatchChannelRead(
  Dio http, {
  required String method,
  required String path,
  required dynamic data,
  required Map<String, dynamic>? query,
  required Map<String, dynamic> headers,
  required Duration? receiveTimeout,
  required CancelToken? cancelToken,
}) {
  if (cancelToken?.cancelError case final err?) return Future.error(err);
  final options =
      Options(
        method: method,
        receiveTimeout: receiveTimeout,
        headers: headers,
      ).compose(
        http.options,
        path,
        data: data,
        queryParameters: query,
        cancelToken: cancelToken,
        sourceStackTrace: StackTrace.current,
      );
  return _ChannelReadChain(http, http.interceptors.toList()).open(options);
}

class _ChannelReadChain {
  _ChannelReadChain(this._http, this._interceptors);
  final Dio _http;
  final List<Interceptor> _interceptors;

  Future<Response<dynamic>> open(RequestOptions options) {
    final prepared = _prepare(options, 0);
    return prepared is Future
        ? (prepared as Future<Object?>).then(_afterPrepare)
        : _afterPrepare(prepared);
  }

  Object? _prepare(RequestOptions options, int index) {
    for (var i = index; i < _interceptors.length; i++) {
      final step = _ReadStep();
      Object? result;
      try {
        final dynamic fn = _interceptors[i].onRequest;
        result = fn(options, step);
      } catch (e, s) {
        if (!step.isCompleted) step.reject(_asDio(e, s, options));
      }
      final settled = step.settled;
      if (!step.isCompleted) {
        _observe(result, options, (e) {
          if (!step.isCompleted) step.reject(e);
        });
        return settled.then((_) {
          final b = _branch(step);
          return b is RequestOptions ? _prepare(b, i + 1) : b;
        });
      }
      final b = _branch(step);
      if (b is! RequestOptions) return b;
      options = b;
    }
    return options;
  }

  Object? _branch(_ReadStep step) => switch (step.outcome) {
    final RequestOptions o => o,
    final Response r => (response: r, error: null, follow: step.follow),
    final DioException e => (response: null, error: e, follow: step.follow),
    _ => throw StateError('A read interceptor finished without a request.'),
  };

  Future<Response<dynamic>> _afterPrepare(Object? prepared) {
    if (prepared case (
      response: final Response<dynamic>? res,
      error: final DioException? err,
      follow: final bool follow,
    )) {
      if (res != null) return follow ? _responses(res) : Future.value(res);
      return follow ? _errors(err!) : Future.error(err!);
    }
    if (prepared is! RequestOptions) {
      return Future.error(
        StateError('Read dispatch stopped without a request.'),
      );
    }
    if (prepared.cancelToken?.cancelError case final err?)
      return Future.error(err);
    Future<ResponseBody> pending;
    try {
      pending = _http.httpClientAdapter.fetch(
        prepared,
        _body(prepared),
        prepared.cancelToken?.whenCancel,
      );
    } catch (e, s) {
      pending = Future.error(_asDio(e, s, prepared));
    }
    return _finish(prepared, pending);
  }

  Future<Response<dynamic>> _finish(
    RequestOptions options,
    Future<ResponseBody> pending,
  ) async {
    try {
      return await _responses(await _decode(options, pending));
    } catch (e, s) {
      return _errors(e is DioException ? e : _asDio(e, s, options));
    }
  }

  Future<Response<dynamic>> _decode(
    RequestOptions options,
    Future<ResponseBody> pending,
  ) async {
    final body = await pending;
    final headers = Headers.fromMap(
      body.headers,
      preserveHeaderCase: options.preserveHeaderCase,
    );
    body.headers = headers.map;
    final response = Response<dynamic>(
      headers: headers,
      requestOptions: options,
      redirects: body.redirects ?? const [],
      isRedirect: body.isRedirect,
      statusCode: body.statusCode,
      statusMessage: body.statusMessage,
      extra: body.extra,
    );
    final ok = options.validateStatus(body.statusCode);
    if (ok || options.receiveDataWhenStatusError) {
      var data = await _http.transformer.transformResponse(options, body);
      if (data is String &&
          data.isEmpty &&
          options.responseType == ResponseType.json) {
        data = null;
      }
      response.data = data;
    } else {
      await body.stream.drain<void>();
    }
    if (!ok) {
      throw DioException.badResponse(
        statusCode: body.statusCode,
        requestOptions: options,
        response: response,
      );
    }
    return response;
  }

  Future<Response<dynamic>> _responses(Response<dynamic> response) async {
    for (final interceptor in _interceptors) {
      final step = _ResponseStep();
      Object? result;
      try {
        final dynamic fn = interceptor.onResponse;
        result = fn(response, step);
      } catch (e, s) {
        if (!step.isCompleted)
          step.reject(_asDio(e, s, response.requestOptions));
      }
      final settled = step.settled;
      if (!step.isCompleted) {
        _observe(result, response.requestOptions, (e) {
          if (!step.isCompleted) step.reject(e);
        });
        await settled;
      }
      final out = step.outcome;
      if (out is Response) {
        if (step.stop) return out;
        response = out;
        continue;
      }
      final err = out is DioException
          ? out
          : _asDio(
              out ?? 'missing response',
              StackTrace.current,
              response.requestOptions,
            );
      if (step.stop) throw err;
      return _errors(err);
    }
    return response;
  }

  Future<Response<dynamic>> _errors(DioException error) async {
    for (final interceptor in _interceptors) {
      final step = _ErrorStep();
      Object? result;
      try {
        final dynamic fn = interceptor.onError;
        result = fn(error, step);
      } catch (e, s) {
        if (!step.isCompleted) step.next(_asDio(e, s, error.requestOptions));
      }
      final settled = step.settled;
      if (!step.isCompleted) {
        _observe(result, error.requestOptions, (e) {
          if (!step.isCompleted) step.next(e);
        });
        await settled;
      }
      final out = step.outcome;
      if (out is Response) return out;
      if (out is DioException) {
        if (step.stop) throw out;
        error = out;
        continue;
      }
      throw error;
    }
    throw error;
  }
}

class _ReadStep extends RequestInterceptorHandler {
  Object? outcome;
  bool follow = false;
  Future<void> get settled =>
      future.then((_) {}, onError: (Object _, StackTrace _) {});
  @override
  void next(RequestOptions o) {
    outcome = o;
    super.next(o);
  }

  @override
  void resolve(Response<dynamic> r, [bool f = false]) {
    outcome = r;
    follow = f;
    super.resolve(r, f);
  }

  @override
  void reject(DioException e, [bool f = false]) {
    outcome = e;
    follow = f;
    super.reject(e, f);
  }
}

class _ResponseStep extends ResponseInterceptorHandler {
  Object? outcome;
  bool stop = false;
  Future<void> get settled =>
      future.then((_) {}, onError: (Object _, StackTrace _) {});
  @override
  void next(Response<dynamic> r) {
    outcome = r;
    super.next(r);
  }

  @override
  void resolve(Response<dynamic> r) {
    outcome = r;
    stop = true;
    super.resolve(r);
  }

  @override
  void reject(DioException e, [bool f = false]) {
    outcome = e;
    stop = !f;
    super.reject(e, f);
  }
}

class _ErrorStep extends ErrorInterceptorHandler {
  Object? outcome;
  bool stop = false;
  Future<void> get settled =>
      future.then((_) {}, onError: (Object _, StackTrace _) {});
  @override
  void next(DioException e) {
    outcome = e;
    super.next(e);
  }

  @override
  void resolve(Response<dynamic> r) {
    outcome = r;
    super.resolve(r);
  }

  @override
  void reject(DioException e, [bool f = false]) {
    outcome = e;
    stop = !f;
    super.reject(e, f);
  }
}

Stream<Uint8List>? _body(RequestOptions options) {
  if (options.data == null) return null;
  final encoded = Transformer.defaultTransformRequest(options, jsonEncode);
  if (encoded is! String) {
    throw StateError('A channel read body has to encode before the next turn.');
  }
  final bytes = Uint8List.fromList(utf8.encode(encoded));
  options.headers[Headers.contentLengthHeader] = '${bytes.length}';
  return Stream.value(bytes);
}

void _observe(
  Object? result,
  RequestOptions options,
  void Function(DioException) fail,
) {
  if (result is! Future) return;
  unawaited(
    result.then(
      (_) {},
      onError: (Object e, StackTrace s) => fail(_asDio(e, s, options)),
    ),
  );
}

DioException _asDio(Object error, StackTrace stack, RequestOptions options) =>
    error is DioException
    ? error
    : DioException(requestOptions: options, error: error, stackTrace: stack);
