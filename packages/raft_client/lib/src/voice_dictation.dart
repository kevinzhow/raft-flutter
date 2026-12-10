part of 'client.dart';

enum RaftDictationMode { tap, hold }

enum RaftDictationFeedbackTag {
  wrongWord('wrong_word'),
  badRefine('bad_refine'),
  tooSlow('too_slow'),
  cutOff('cut_off'),
  other('other');

  const RaftDictationFeedbackTag(this._wire);
  final String _wire;
}

typedef RaftDictationSample = ({String raw, String refined, String? sent});
typedef RaftDictationQuota = ({
  num usedSeconds,
  num limitSeconds,
  num remainingSeconds,
  String resetsAt,
});

sealed class RaftDictationEvent {
  const RaftDictationEvent();
}

final class RaftDictationReady extends RaftDictationEvent {
  const RaftDictationReady({
    required this.quota,
    required this.sessionId,
    required this.maxDuration,
  });

  final RaftDictationQuota quota;
  final String? sessionId;
  final Duration maxDuration;
}

final class RaftDictationSnapshot extends RaftDictationEvent {
  const RaftDictationSnapshot(this.text, this.stableLength, this.refined);

  final String text;

  /// Length of the stable prefix in UTF-16 code units.
  final int stableLength;
  final bool refined;
}

/// Native composer transport for the scoped Web v1.45 v2 wire protocol.
/// Capture and gesture policy belong to the caller.
extension RaftVoiceDictation on RaftClient {
  /// [capture] starts PCM16LE mono capture at 16 kHz before the permit request.
  /// Its subscription must release the recorder on cancellation, including when
  /// capture resolves after the session has already ended.
  ///
  /// [flushCapture] may emit remaining PCM before [RaftDictationSession.finish]
  /// sends the stop frame.
  /// Pass null as [mode] to defer the wire start until the caller settles it.
  /// [contactHints] must come from the current server's visible local data.
  RaftDictationSession startVoiceDictation({
    required bool Function() currentConversation,
    required FutureOr<Stream<Uint8List>> Function() capture,
    Future<void> Function()? flushCapture,
    RaftDictationMode? mode = RaftDictationMode.tap,
    String? channelId,
    String? language,
    Iterable<String> contactHints = const [],
  }) {
    final session = RaftDictationSession._(
      this,
      currentConversation,
      capture,
      flushCapture,
      mode,
    );
    unawaited(
      session._start(channelId, language, _dictationHints(contactHints)),
    );
    return session;
  }
}

final _dictationWhitespace = RegExp(r'\s+');
final _dictationControl = RegExp(r'[\p{Cc}\p{Cf}]', unicode: true);

List<String> _dictationHints(Iterable<String> candidates) {
  final hints = <String>[];
  final seen = <String>{};
  for (final candidate in candidates) {
    final hint = candidate
        .replaceAll(_dictationWhitespace, ' ')
        .replaceAll(_dictationControl, '')
        .replaceAll(_dictationWhitespace, ' ')
        .trim();
    if (hint.isEmpty || hint.runes.length > 64) continue;
    if (!seen.add(hint.toLowerCase())) continue;
    hints.add(hint);
    if (hints.length == 20) break;
  }
  return hints;
}

/// One permit, socket, and capture subscription. Pump its [events] beginning
/// at start. Cancel it when the composer loses ownership or the app backgrounds.
final class RaftDictationSession {
  RaftDictationSession._(
    this._client,
    this._currentConversation,
    this._capture,
    this._flushCapture,
    this._mode,
  ) : _authentication = _client.authenticationGeneration,
      _workspace = _client.generation,
      _server = _client.serverId,
      _principal = _client.user?.id;

  static const _sampleRate = 16000;
  static const _pcmBytesPerSecond = _sampleRate * 2;
  static const _maxEarlyAudioBytes = _pcmBytesPerSecond * 10;
  static const _earlyAudioFrameBytes = _pcmBytesPerSecond ~/ 10;
  static const _handshakeLimit = Duration(seconds: 10);
  static const _stopLimit = Duration(milliseconds: 10500);
  static const _closeLimit = Duration(seconds: 5);
  static final _channelId = RegExp(
    r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
    caseSensitive: false,
  );
  static final _languageSeparator = RegExp('[-_]');
  static const _languages = {
    'zh',
    'en',
    'ja',
    'ko',
    'es',
    'pt',
    'ru',
    'fr',
    'de',
  };

  final RaftClient _client;
  final bool Function() _currentConversation;
  final FutureOr<Stream<Uint8List>> Function() _capture;
  final Future<void> Function()? _flushCapture;
  final int _authentication, _workspace;
  final String? _server, _principal;
  final _opening = UploadCancellation();
  final _events = StreamController<RaftDictationEvent>();
  final _closed = Completer<bool>();
  final _earlyAudio = BytesBuilder();
  ws.WebSocket? _socket;
  StreamSubscription<ws.WebSocketEvent>? _incoming;
  StreamSubscription<Uint8List>? _audio;
  Timer? _deadline;
  RaftDictationReady? _permit;
  RaftDictationMode? _mode;
  bool _captureAcquired = false;
  bool _releaseRequested = false;
  bool _audioDrained = false;
  bool _startSent = false;
  bool _ready = false, _stopping = false, _settled = false, _cancelled = false;

  Stream<RaftDictationEvent> get events => _events.stream.transform(
    StreamTransformer.fromHandlers(
      handleData: (event, sink) {
        if (!_cancelled && _scopeIsCurrent) sink.add(event);
      },
      handleError: (error, stack, sink) {
        if (!_cancelled && _scopeIsCurrent) sink.addError(error, stack);
      },
    ),
  );
  Future<void> get closed => _closed.future;

  /// Whether the speech service acknowledged completion. A timeout, lost
  /// connection or cancelled capture cannot confirm the last provisional text.
  Future<bool> get completionConfirmed => _closed.future;
  bool get _scopeIsCurrent => _authorityIsCurrent && _currentConversation();

  bool get _authorityIsCurrent =>
      !_client._closed &&
      _client.signedIn &&
      _server?.isNotEmpty == true &&
      _principal?.isNotEmpty == true &&
      _client.serverId == _server &&
      _client.user?.id == _principal &&
      _client.authenticationGeneration == _authentication &&
      _client.generation == _workspace;

  bool _accepts() {
    if (_settled) return false;
    if (_scopeIsCurrent) return true;
    _terminate();
    return false;
  }

  Future<void> _start(
    String? channelId,
    String? language,
    List<String> contactHints,
  ) async {
    if (!_accepts()) return;
    _client._dictationSessions.add(this);
    try {
      final pending = _capture();
      final capture = pending is Future<Stream<Uint8List>>
          ? await pending
          : pending;
      if (!_accepts()) {
        unawaited(
          _close(capture.listen((_) {}, onError: (Object _) {}).cancel),
        );
        return;
      }
      _captureAcquired = true;
      final input = capture.listen(
        _sendAudio,
        onError: (Object _) => _captureFailed(),
        onDone: () {
          _audio = null;
          unawaited(finish());
        },
      );
      if (!_accepts()) {
        unawaited(_close(input.cancel));
        return;
      }
      _audio = input;
    } catch (_) {
      _captureFailed();
      return;
    }

    try {
      final channel = channelId?.trim();
      final primary = language
          ?.trim()
          .toLowerCase()
          .split(_languageSeparator)
          .first;
      final raw = await _client._request(
        'POST',
        '/voice/dictation/permits',
        data: {
          'v': 2,
          if (channel != null && _channelId.hasMatch(channel))
            'channelId': channel,
          if (_languages.contains(primary)) 'language': primary,
          if (contactHints.isNotEmpty) 'contactHints': contactHints,
        },
        cancellation: _opening,
        waitOut429: false,
        receiveTimeout: _handshakeLimit,
      );
      if (!_accepts()) return;
      final grant = _parsePermit(raw);
      _permit = grant.event;
      final socket = await proxiedWebSocketConnector(
        grant.uri,
        connectTimeout: _handshakeLimit,
        cancellation: _opening.cancelToken,
      );
      if (!_accepts()) {
        unawaited(_closeSocket(socket));
        return;
      }
      _socket = socket;
      _incoming = socket.events.listen(
        _receive,
        onError: (Object _) => _connectionLost(),
        onDone: _connectionLost,
      );
      _deadline = Timer(_handshakeLimit, _connectionLost);
      _sendStart();
    } on RaftApiException catch (error) {
      if (_accepts()) _terminate(failure: _permitFailure(error));
    } on FormatException {
      if (_accepts()) {
        _terminate(
          failure: const RaftApiException(
            'Dictation returned an invalid permit.',
          ),
        );
      }
    } catch (_) {
      if (_permit != null) {
        _connectionLost();
      } else if (_accepts()) {
        _terminate(
          failure: const RaftApiException('Voice dictation could not start.'),
        );
      }
    }
  }

  static RaftApiException _permitFailure(RaftApiException error) {
    if (error.staleScope) return error;
    final code = switch (error.code) {
      'voice_dictation_disabled' ||
      'dictation_rate_limited' ||
      'dictation_quota_exceeded' ||
      'voice_dictation_unavailable' ||
      'invalid_request' ||
      'quota_exceeded' ||
      'rate_limited' => null,
      _ when error.connectionFailure => 'connection_lost',
      _ when error.status == 404 => 'voice_dictation_disabled',
      _ when error.status == 429 => 'dictation_rate_limited',
      _ => null,
    };
    if (code == null) return error;
    return RaftApiException.response(
      error.message,
      status: error.status,
      body: {
        ...error.details,
        if (error.structured) 'error': error.message,
        'code': code,
      },
      retryAfter: error.retryAfter,
      connectionFailure: error.connectionFailure,
    );
  }

  /// Set the gesture mode once for a deferred session.
  void settleMode(RaftDictationMode mode) {
    if (!_accepts() || _mode != null) return;
    _mode = mode;
    _sendStart();
  }

  void _sendStart() {
    final socket = _socket;
    final mode = _mode;
    if (socket == null || mode == null || _startSent) return;
    _startSent = true;
    try {
      socket.sendText(
        jsonEncode({
          'deck': 'start',
          'v': 2,
          'sample_rate': _sampleRate,
          'mode': mode.name,
        }),
      );
    } catch (_) {
      _connectionLost();
    }
  }

  static ({Uri uri, RaftDictationReady event}) _parsePermit(dynamic body) {
    if (body is! Map) throw const FormatException();
    final permit = body['permit'];
    final uri = body['url'] is String ? Uri.tryParse(body['url']) : null;
    final expiresAt = body['expiresAt'] is String
        ? DateTime.tryParse(body['expiresAt'])
        : null;
    final duration = body['maxDurationSeconds'];
    final quota = body['quota'];
    if (permit is! String ||
        permit.isEmpty ||
        uri == null ||
        uri.scheme != 'wss' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        expiresAt == null ||
        duration is! num ||
        !duration.isFinite ||
        duration <= 0 ||
        quota is! Map ||
        !_nonnegative(quota['usedSeconds']) ||
        !_nonnegative(quota['limitSeconds']) ||
        !_nonnegative(quota['remainingSeconds']) ||
        quota['resetsAt'] is! String ||
        (quota['resetsAt'] as String).isEmpty) {
      throw const FormatException();
    }
    final sessionId = body['sessionId'];
    return (
      uri: uri.replace(
        queryParameters: {...uri.queryParametersAll, 'permit': permit},
      ),
      event: RaftDictationReady(
        quota: (
          usedSeconds: quota['usedSeconds'] as num,
          limitSeconds: quota['limitSeconds'] as num,
          remainingSeconds: quota['remainingSeconds'] as num,
          resetsAt: quota['resetsAt'] as String,
        ),
        maxDuration: Duration(
          milliseconds: (duration.clamp(0, 600) * 1000).ceil(),
        ),
        sessionId:
            sessionId is String &&
                sessionId.isNotEmpty &&
                sessionId.length <= 128
            ? sessionId
            : null,
      ),
    );
  }

  static bool _nonnegative(Object? value) =>
      value is num && value.isFinite && value >= 0;

  void _receive(ws.WebSocketEvent incoming) {
    if (!_accepts()) return;
    if (incoming is ws.CloseReceived) {
      _connectionLost();
      return;
    }
    if (incoming is! ws.TextDataReceived) return;
    final dynamic frame;
    try {
      frame = jsonDecode(incoming.text);
    } on FormatException {
      return;
    }
    if (frame is! Map) return;
    switch (frame['deck']) {
      case 'ready' when _startSent && !_ready:
        _ready = true;
        _deadline?.cancel();
        _deadline = Timer(_permit!.maxDuration, () => unawaited(finish()));
        _events.add(_permit!);
        final queued = _earlyAudio.takeBytes();
        for (
          var offset = 0;
          offset < queued.length;
          offset += _earlyAudioFrameBytes
        ) {
          if (!_accepts()) return;
          _writeAudio(
            Uint8List.sublistView(
              queued,
              offset,
              math.min(offset + _earlyAudioFrameBytes, queued.length),
            ),
          );
        }
        _sendStopIfReady();
      case 'text' when _ready && frame['text'] is String:
        final text = frame['text'] as String;
        final stable = frame['stable_len'];
        _events.add(
          RaftDictationSnapshot(
            text,
            stable is int ? stable.clamp(0, text.length) : text.length,
            frame['refined'] == true,
          ),
        );
      case 'done' when _ready:
        _terminate(confirmed: true);
      case 'error':
        if (_stopping) {
          _terminate();
        } else {
          final code = switch (frame['code']) {
            final String value => value.toLowerCase(),
            _ => '',
          };
          final reason = switch (code) {
            'session_limit_reached' || 'busy' => code,
            _ when code.contains('quota') => 'quota_exceeded',
            _ when code.contains('rate') => 'rate_limited',
            _ when code.contains('unavailable') || code.contains('upstream') =>
              'unavailable',
            _ => 'connection_lost',
          };
          // Ready exposes the permit's quota separately. A quota refusal
          // before Ready needs the same reset time on the error itself.
          final reset = _permit?.quota.resetsAt;
          _terminate(
            failure: RaftApiException.response(
              'Could not continue voice dictation.',
              body: {
                'code': reason,
                if (!_ready &&
                    reason == 'quota_exceeded' &&
                    reset != null &&
                    DateTime.tryParse(reset) != null)
                  'details': {'resetsAt': reset},
              },
            ),
          );
        }
    }
  }

  void _sendAudio(Uint8List bytes) {
    if (!_accepts() || _audioDrained || bytes.isEmpty) return;
    if (bytes.length.isOdd) {
      _captureFailed();
      return;
    }
    if (!_ready) {
      if (_earlyAudio.length + bytes.length > _maxEarlyAudioBytes) {
        _connectionLost();
        return;
      }
      _earlyAudio.add(bytes);
      return;
    }
    _writeAudio(bytes);
  }

  void _writeAudio(Uint8List bytes) {
    try {
      _socket!.sendBytes(bytes);
    } catch (_) {
      _connectionLost();
    }
  }

  void _captureFailed() {
    if (_accepts() && !_stopping) {
      _terminate(
        failure: const RaftApiException('Voice capture stopped unexpectedly.'),
      );
    }
  }

  void _connectionLost() {
    if (_accepts()) {
      _terminate(
        failure: _stopping
            ? null
            : RaftApiException.response(
                'The voice dictation connection was interrupted.',
                body: const {'code': 'connection_lost'},
                connectionFailure: true,
              ),
      );
    }
  }

  /// Flush captured PCM and then allow the final snapshot to drain once.
  /// A deferred gesture that has not chosen a mode uses tap on release.
  Future<void> finish() {
    if (!_accepts() || _releaseRequested) return closed;
    if (!_captureAcquired) {
      _terminate();
      return closed;
    }
    _releaseRequested = true;
    settleMode(RaftDictationMode.tap);
    unawaited(_finishCapture());
    return closed;
  }

  Future<void> _finishCapture() async {
    final flush = _flushCapture;
    if (_audio != null && flush != null) {
      await _close(flush);
    } else {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- A single explicit stop yields one turn to already enqueued PCM; no rescheduling.
      await Future<void>.delayed(Duration.zero);
    }
    if (!_accepts()) return;
    _audioDrained = true;
    final input = _audio;
    _audio = null;
    if (input != null) unawaited(_close(input.cancel));
    _sendStopIfReady();
  }

  void _sendStopIfReady() {
    if (!_accepts() || !_ready || !_audioDrained || _stopping) return;
    _stopping = true;
    _deadline?.cancel();
    _deadline = Timer(_stopLimit, _terminate);
    try {
      _socket!.sendText(jsonEncode({'deck': 'stop'}));
    } catch (_) {
      _terminate();
    }
  }

  /// Stop without issuing a graceful stop or accepting trailing snapshots.
  Future<void> cancel() {
    _cancelled = true;
    _terminate();
    return closed;
  }

  void _terminate({RaftApiException? failure, bool confirmed = false}) {
    if (_settled) return;
    _settled = true;
    _client._dictationSessions.remove(this);
    _opening.cancel();
    _deadline?.cancel();
    _earlyAudio.clear();
    final cancelInput = _audio?.cancel;
    final cancelIncoming = _incoming?.cancel;
    final socket = _socket;
    _audio = null;
    _incoming = null;
    _socket = null;
    if (failure != null) _events.addError(failure);
    unawaited(_events.close());
    unawaited(
      Future.wait([
        if (cancelInput != null) _close(cancelInput),
        if (cancelIncoming != null) _close(cancelIncoming),
        if (socket != null) _closeSocket(socket),
      ]).then((_) => _closed.complete(confirmed)),
    );
  }

  static Future<void> _closeSocket(ws.WebSocket socket) =>
      _close(() => socket.close());

  static Future<void> _close(Future<void> Function() action) async {
    try {
      await action().timeout(_closeLimit);
    } catch (_) {
      // The composer no longer owns this operation.
    }
  }

  /// Explicit bad-case feedback for this completed session's own permit.
  ///
  /// The caller supplies the current feedback flag, loaded config for this
  /// client, and current feedback target. The feedback target can outlive the
  /// live editor selection, but cannot cross an account or server change.
  /// A null config, privacy mode, disabled flag, or unconfirmed session returns
  /// false without submitting. A transcript needs separate [consent].
  Future<bool> submitBadCaseFeedback({
    required bool feedbackEnabled,
    required RaftClientConfig? deploymentConfig,
    required bool Function() feedbackTargetIsCurrent,
    bool consent = false,
    RaftDictationSample? sample,
    List<RaftDictationFeedbackTag> tags = const [],
    String? note,
  }) async {
    if (!feedbackEnabled ||
        deploymentConfig?.privacyModeKnown != true ||
        deploymentConfig?.privacyMode != false) {
      return false;
    }
    final id = _permit?.sessionId;
    if (!_ready ||
        id == null ||
        !_closed.isCompleted ||
        !await completionConfirmed) {
      return false;
    }

    bool current() => _authorityIsCurrent && feedbackTargetIsCurrent();
    if (!current()) throw const RaftApiException.staleScope();

    final trimmedNote = note?.trim();
    if ((trimmedNote?.length ?? 0) > 300 ||
        consent &&
            sample != null &&
            (sample.raw.length > 2000 ||
                sample.refined.length > 2000 ||
                (sample.sent?.length ?? 0) > 2000)) {
      throw const RaftApiException('Dictation feedback is too long.');
    }
    await _client._request(
      'POST',
      '/voice/dictation/feedback',
      data: {
        'sessionId': id,
        'rating': 'bad',
        if (tags.isNotEmpty)
          'tags': [for (final tag in tags.toSet()) tag._wire],
        if (trimmedNote?.isNotEmpty == true) 'note': trimmedNote,
        if (consent && sample != null)
          'sample': {
            'consent': true,
            'raw': sample.raw,
            'refined': sample.refined,
            if (sample.sent != null) 'sent': sample.sent,
          },
      },
      waitOut429: false,
      receiveTimeout: _handshakeLimit,
    );
    if (!current()) throw const RaftApiException.staleScope();
    return true;
  }
}
