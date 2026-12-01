import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:uuid/uuid.dart';

import 'account_deletion.dart';
import 'account_link.dart';
import 'client_config.dart';
import 'hidden_history.dart';
import 'legal_acceptance.dart';
import 'models.dart';
import 'proxy/transport_stub.dart'
    if (dart.library.io) 'proxy/transport_io.dart';
import 'rate_limit_governor.dart';
import 'request_meter.dart';
import 'runtime_form.dart' show runtimeFormRequestQuery;
import 'second_factor.dart';
import 'server_rate_limits.dart';
import 'session_policy.dart';
import 'wire_helpers.dart';

part 'channel_read_dispatch.dart';
part 'shared_session.dart';

abstract interface class SessionStore {
  Future<Session?> read(String origin);
  Future<void> write(String origin, Session? session);
}

class MemorySessionStore implements SessionStore {
  final Map<String, Session> _sessions = {};
  @override
  Future<Session?> read(String origin) async => _sessions[origin];
  @override
  Future<void> write(String origin, Session? session) async {
    if (session == null) {
      _sessions.remove(origin);
    } else {
      _sessions[origin] = session;
    }
  }
}

class RaftApiException implements Exception {
  const RaftApiException(this.message, {this.status, this.retryAfter})
    : details = const {},
      structured = false,
      staleScope = false;

  const RaftApiException.staleScope([
    this.message = 'The account or server changed.',
  ]) : status = null,
       retryAfter = null,
       details = const {},
       structured = false,
       staleScope = true;

  RaftApiException.response(
    this.message, {
    this.status,
    Map? body,
    this.retryAfter,
  }) : details = _errorDetails(body, status),
       structured = body != null && body['error'] is String,
       staleScope = false;

  final bool staleScope, structured;
  bool get rateLimited => status == 429;
  final Duration? retryAfter;
  final Map<String, dynamic> details;
  final String message;
  final int? status;
  String? get code => nonEmpty(details['code']);
  @override
  String toString() => message;
}

bool _passwordIncorrect(Object? body) =>
    body is Map && body['code'] == 'password_incorrect';

const _errorDetailKeys = {
  'code',
  'retryable',
  'retryAfterMs',
  'conversionJob',
  'conversionCommand',
  'serverId',
  'limitSide',
  'limitServerId',
  'uploadScope',
  'uploadCount',
  'archivedChannelId',
  'archivedChannelName',
  'archivedChannelType',
  'canUnarchiveArchivedChannel',
  'targetServerSlug',
  'invitee',
  'agreement',
  'issues',
  'errorCode',
  'pendingLinkToken',
  'provider',
  'email',
  'expiresAt',
  'signInMethods',
  'legal',
  'providerMessage',
  'providerCode',
  'providerStatus',
  'revokeOnGithub',
  'details',
  'error_description',
  'lockedUntil',
  'methods',
  'currentRevision',
  'current_scopes',
  'current_groups',
  'current_text_revision_id',
  'current_text',
  'scheduledFor',
  'servers',
  'agents',
  'hiddenTarget',
};
const _stringDetailKeys = {
  'targetServerSlug',
  'invitee',
  'pendingLinkToken',
  'provider',
  'email',
  'expiresAt',
  'providerMessage',
  'providerCode',
  'error_description',
  'lockedUntil',
  'scheduledFor',
};
const _uploadScopeKeys = {'sessionIds', 'transferIntentIds', 'reservationIds'};

Map<String, dynamic> _errorDetails(Map? body, int? status) {
  dynamic freeze(dynamic v) => v is Map
      ? Map<String, dynamic>.unmodifiable({
          for (final e in v.entries)
            if (e.key is String) e.key as String: freeze(e.value),
        })
      : v is List
      ? List<dynamic>.unmodifiable(v.map(freeze))
      : v;

  dynamic selected(String key) {
    final v = body![key];
    if (_stringDetailKeys.contains(key)) return str(v);
    return switch (key) {
      'errorCode' => v == 'FORM_INVALID' ? v : null,
      'providerStatus' => v is int ? v : null,
      'revokeOnGithub' => v == true ? true : null,
      'methods' => strList(v),
      'signInMethods' => {
        ...pickKeys(v, const {'password'}),
        'providers': strList(v is Map ? v['providers'] : null),
      },
      'legal' => pickKeys(v, const {
        'termsVersion',
        'privacyVersion',
        'termsUrl',
        'privacyUrl',
      }),
      'uploadScope' => pickKeys(v, _uploadScopeKeys),
      'agreement' => pickKeys(v, const {
        'id',
        'title',
        'bodyMarkdown',
        'version',
      }),
      'conversionCommand' => pickKeys(v, const {
        'id',
        'kind',
        'status',
        'jobId',
        'error',
        'createdAt',
      }),
      'servers' => [
        for (final s in mapList(v))
          pickKeys(s, const {'id', 'name', 'slug', 'memberCount'}),
      ],
      'issues' => () {
        final form = body['errorCode'] == 'FORM_INVALID';
        final rows = v is List ? (form ? v.take(24) : v) : const [];
        final k = form
            ? const {'code', 'field', 'message'}
            : const {'code', 'pointer'};
        return [
          for (final i in rows)
            if (i is Map) pickKeys(i, k),
        ];
      }(),
      'agents' => [
        for (final a in mapList(v))
          {
            ...pickKeys(a, const {
              'id',
              'name',
              'ownerNotifiedAt',
              'ownerNextNotifyAt',
              'personalAssistant',
            }),
            if (a['owner'] is Map)
              'owner': pickKeys(a['owner'], const {'id', 'name'}),
            if (a['server'] is Map)
              'server': pickKeys(a['server'], const {'id', 'name', 'slug'}),
            if (a['computer'] is Map)
              'computer': pickKeys(a['computer'], const {'id', 'name'}),
          },
      ],
      'conversionJob' => () {
        final job = pickKeys(v, const {
          'id',
          'status',
          'phase',
          'canCancel',
          'progress',
          'error',
        });
        if (job['progress'] is Map) {
          final p = pickKeys(job['progress'], const {
            'rollbackState',
            'retryState',
            'errorCode',
            'failedAt',
            'relockedAt',
            'canonicalCopyStarted',
            'audienceCutoverAt',
            'uploadCount',
            'uploadScope',
          });
          if (p['uploadScope'] is Map) {
            p['uploadScope'] = pickKeys(p['uploadScope'], _uploadScopeKeys);
          }
          job['progress'] = p;
        }
        return job;
      }(),
      _ => v,
    };
  }

  return Map<String, dynamic>.unmodifiable({
    for (final k in _errorDetailKeys)
      if (body?.containsKey(k) == true) k: freeze(selected(k)),
    if (status == 404 &&
        body?['code'] == 'history_limited' &&
        body?['canonicalTarget'] is Map)
      'canonicalTarget': freeze({
        for (final k in const [
          'kind',
          'channelId',
          'threadChannelId',
          'threadParentMessageId',
          'messageId',
        ])
          if (body!['canonicalTarget'][k] is String)
            k: body['canonicalTarget'][k],
      }),
  });
}

class UploadCancellation {
  final CancelToken _token = CancelToken();
  final _onCancelled = <void Function()>[];
  bool get cancelled => _token.isCancelled;
  void cancel() {
    if (cancelled) return;
    _token.cancel('User cancelled upload');
    final callbacks = [..._onCancelled];
    _onCancelled.clear();
    for (final cb in callbacks) {
      cb();
    }
  }

  void whenCancelled(void Function() callback) =>
      cancelled ? callback() : _onCancelled.add(callback);
  CancelToken get cancelToken => _token;
}

class RaftSocketAckException implements Exception {
  const RaftSocketAckException(this.reason);
  final String reason;
  @override
  String toString() => 'RaftSocketAckException($reason)';
}

class RaftEvent {
  const RaftEvent(this.name, this.payload, {this.ack});
  final String name;
  final dynamic payload;
  final void Function(Object? data)? ack;

  factory RaftEvent.fromSocket(String name, [dynamic data]) {
    if (data is Function) return RaftEvent(name, null, ack: _socketAck(data));
    if (data is List && data.isNotEmpty && data.last is Function) {
      final rest = data.sublist(0, data.length - 1);
      return RaftEvent(
        name,
        rest.length == 1 ? rest.single : rest,
        ack: _socketAck(data.last as Function),
      );
    }
    return RaftEvent(name, data);
  }

  static void Function(Object? data) _socketAck(Function callback) {
    var sent = false;
    return (Object? data) {
      if (sent) return;
      sent = true;
      Function.apply(callback, [data]);
    };
  }
}

typedef _ReqOpts = ({
  dynamic data,
  Map<String, dynamic>? query,
  bool authorized,
  bool retried,
  UploadCancellation? cancellation,
  void Function(int, int)? onSendProgress,
  Map<String, dynamic>? headers,
  bool acceptServerExit,
  Duration? receiveTimeout,
  bool workspaceScoped,
});

/// Human API transport; refresh rotation is shared by HTTP and socket recovery.
class RaftClient {
  RaftClient({
    required String origin,
    required this.sessionStore,
    this.clientKind = 'web',
    Dio? transport,
    this.auditSink,
    this.allowSessionEnd = true,
    this.recoveryBackoff = defaultRecoveryBackoff,
    RateLimitGovernor? governor,
    Future<void> Function(Duration)? sleep,
    this.timezoneProbe,
    this.sharedSessionAuthority,
  }) : governor = governor ?? RateLimitGovernor(),
       _sleep = sleep ?? ((d) => Future<void>.delayed(d)),
       origin = origin.replaceFirst(RegExp(r'/$'), ''),
       http =
           transport ??
           createProxiedDio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 30),
             ),
           ) {
    http.options.baseUrl = '${this.origin}/api';
    accountDeletion.addListener(_accountDeletionChanged);
    _sharedSubscription = sharedSessionAuthority?.changes.listen(
      _acceptSharedSession,
    );
    if (RequestMeter.instance.enabled) {
      http.interceptors.add(RequestMeter.instance.interceptor());
    }
  }

  static const defaultRecoveryBackoff = <Duration>[
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];
  static const _refreshCooldown = Duration(seconds: 3);
  static const rateLimitRetries = 2;
  static const rwOverloadRetriedPaths = {
    '/channels/unread',
    '/channels/inbox',
    '/channels/threads/followed',
    '/servers/unread-summary',
  };
  static const rwOverloadDefaultRetryAfter = Duration(seconds: 2);
  static const rwOverloadMaxRetryAfter = Duration(seconds: 10);
  static const _proactiveRefreshSpacing = Duration(seconds: 60);
  static const ssoRequiredText =
      'Your organization requires you to sign in with its single sign-on.';

  final Map<String, ({Future<dynamic> flight, DateTime at})> _singleFlight = {};
  Duration singleFlightWindow = const Duration(seconds: 4);
  final RateLimitGovernor governor;
  final Future<void> Function(Duration) _sleep;
  int singleFlightJoins = 0;
  int rateLimitRetriesSent = 0;

  final String origin, clientKind;
  final SessionStore sessionStore;
  final SharedSessionAuthority? sharedSessionAuthority;
  StreamSubscription<SharedSessionSnapshot?>? _sharedSubscription;
  SharedSessionSnapshot? _sharedSnapshot;
  bool _sharedRevoked = false;
  final SessionAuditSink? auditSink;
  final bool allowSessionEnd;
  final Future<String?> Function()? timezoneProbe;
  String? _timezoneReportedFor;
  final List<Duration> recoveryBackoff;
  final Dio http;
  Session? _session;
  RaftRecord? user;
  String? ssoRequired;
  final accountDeletion = AccountDeletionGate();
  final hiddenHistory = HiddenHistoryStore();
  String? serverId;
  int _generation = 0, _authenticationGeneration = 0;
  int get generation => _generation;
  int get authenticationGeneration => _authenticationGeneration;
  bool get signedIn => _session != null;
  io.Socket? _socket;
  Future<void>? _refreshing, _credentialsReady, _disposing;
  Timer? _authRetry, _recoveryTimer;
  Future<void> _persistence = Future<void>.value();
  int _persisting = 0;
  bool _closed = false;
  final _events = StreamController<RaftEvent>.broadcast();
  Stream<RaftEvent> get events => _events.stream;
  bool get connected => _socket?.connected ?? false;
  String? get socketId =>
      _socket != null && _socket!.connected ? _socket!.id : null;
  bool restoredOffline = false, sessionDegraded = false;
  SessionEndReason? lastEndReason;
  Duration? _recoveryHint;
  int _recoveryAttempt = 0, _socketRetries = 0;
  DateTime? _lastRotatedAt;
  ({DateTime at, RaftApiException error})? _refreshFailure;
  Future<void> get sessionValidated => _sessionValidated;
  Future<void> _sessionValidated = Future<void>.value();

  void _noteSsoRequired(String message) {
    if (ssoRequired != null) return;
    ssoRequired = message.isEmpty ? ssoRequiredText : message;
    _audit('sso_required', 'refused');
    _emit(RaftEvent('auth:sso-required', {'message': ssoRequired}));
  }

  void _accountDeletionChanged() {
    if (accountDeletion.active) suspendConnection();
    _emit(const RaftEvent(accountDeletionEventName, null));
  }

  bool emitSocketEvent(String event, [Object? payload]) {
    final socket = _socket;
    if (_closed || socket == null || !socket.connected) return false;
    socket.emit(event, payload);
    return true;
  }

  Future<Object?> emitSocketEventWithAck(
    String event, [
    Object? payload,
    Duration timeout = const Duration(seconds: 10),
  ]) {
    final socket = _socket;
    if (_closed || socket == null || !socket.connected) {
      return Future.error(const RaftSocketAckException('not_connected'));
    }
    final epoch = _generation;
    final answer = Completer<Object?>();
    socket.emitWithAck(
      event,
      payload,
      ack: ([Object? first, Object? second, Object? third]) {
        if (answer.isCompleted) return;
        if (epoch != _generation || _closed) {
          answer.completeError(const RaftSocketAckException('stale'));
          return;
        }
        final rest = [?second, ?third];
        answer.complete(rest.isEmpty ? first : [first, ...rest]);
      },
    );
    return answer.future.timeout(
      timeout,
      onTimeout: () => throw const RaftSocketAckException('timeout'),
    );
  }

  void _audit(
    String kind,
    String reason, {
    int? status,
    String? endpoint,
    String? detail,
  }) {
    try {
      auditSink?.record(
        SessionAuditEvent(
          kind,
          reason,
          status: status,
          endpoint: endpoint,
          detail: detail == null ? null : sanitizeAuditDetail(detail),
        ),
      );
    } catch (_) {}
  }

  void _emit(RaftEvent event) {
    if (!_closed) _events.add(event);
  }

  Future<void> _persist(Session? expected) {
    if (sharedSessionAuthority != null) return Future<void>.value();
    _persisting++;
    final pending = _persistence.catchError((Object _) {}).then((_) async {
      try {
        if (_credentialsReady != null) await _credentialsReady;
        if (!_closed && _session == expected) {
          await sessionStore.write(origin, expected);
        }
      } finally {
        _persisting--;
      }
    });
    _persistence = pending;
    return pending;
  }

  Future<bool> restore({
    bool cachedFirst = false,
    Future<void>? credentialsReady,
    void Function(bool cached)? onLocalSession,
  }) async {
    if (sharedSessionAuthority != null) {
      return _restoreSharedSession(cachedFirst, onLocalSession);
    }
    final auth = ++_authenticationGeneration;
    _generation++;
    lastEndReason = null;
    final Session? stored;
    try {
      stored = await sessionStore.read(origin);
    } catch (e) {
      _audit('restore_failed', 'storage_read', detail: '${e.runtimeType}');
      throw SessionRestoreException(
        SessionRestoreFailureKind.storage,
        cause: e,
      );
    }
    if (auth != _authenticationGeneration || _closed) return false;
    _session = stored;
    if (credentialsReady == null) {
      _credentialsReady = null;
    } else {
      late final Future<void> handoff;
      handoff = _reloadOwnedCredentials(credentialsReady, auth, stored, () {
        if (identical(_credentialsReady, handoff)) _credentialsReady = null;
      });
      _credentialsReady = handoff;
    }
    final cached = cachedFirst && _session?.cachedUser != null;
    onLocalSession?.call(cached);
    if (cached) {
      user = RaftRecord(Map<String, dynamic>.from(_session!.cachedUser!));
      _sessionValidated = _validateRestoredSession(auth);
      return true;
    }
    if (auth != _authenticationGeneration || _closed || _session == null) {
      return false;
    }
    try {
      user = RaftRecord(Map<String, dynamic>.from(await get('/auth/me')));
      _reportTimezone();
      final s = _session;
      if (s == null || _closed || auth != _authenticationGeneration) {
        return false;
      }
      _session = s.withCachedUser(user!.json);
      final saved = _persist(_session).catchError((Object e) {
        _audit('store_error', 'write_failed', detail: '${e.runtimeType}');
      });
      if (_credentialsReady == null) {
        await saved;
      } else {
        unawaited(saved);
      }
    } catch (e) {
      final s = _session;
      if (s == null || _closed || auth != _authenticationGeneration) {
        return false;
      }
      if (e is RaftApiException && accountDeletion.pending) {
        user = RaftRecord(
          Map<String, dynamic>.from(s.cachedUser ?? {'id': _tokenSubject}),
        );
        return true;
      }
      if (e is RaftApiException &&
          credentialVerdict(e) == SessionVerdict.endSession) {
        await _endSession(
          SessionEndReason.accountRejected,
          e,
          endpoint: '/auth/me',
        );
        return false;
      }
      final status = e is RaftApiException ? e.status : null;
      _audit(
        'restore_failed',
        'account_check_failed',
        status: status,
        endpoint: '/auth/me',
        detail: e is RaftApiException ? null : '${e.runtimeType}',
      );
      if (s.cachedUser != null) {
        user = RaftRecord(Map<String, dynamic>.from(s.cachedUser!));
        restoredOffline = true;
        _markDegraded();
        _scheduleRecovery();
        return true;
      }
      throw SessionRestoreException(
        e is RaftApiException &&
                (status == null ||
                    status >= 500 ||
                    status == 408 ||
                    status == 429)
            ? SessionRestoreFailureKind.network
            : SessionRestoreFailureKind.unexpected,
        status: status,
        cause: e,
      );
    }
    return true;
  }

  Future<void> _reloadOwnedCredentials(
    Future<void> ready,
    int auth,
    Session? snapshot,
    void Function() clearReady,
  ) async {
    try {
      try {
        await ready;
      } catch (_) {}
      if (_closed || auth != _authenticationGeneration) return;
      final Session? latest;
      try {
        latest = await sessionStore.read(origin);
      } catch (e) {
        _audit(
          'store_error',
          'handoff_read_failed',
          detail: '${e.runtimeType}',
        );
        return;
      }
      if (_closed || auth != _authenticationGeneration) return;
      final principal = snapshot?.cachedUser?['id'];
      if (latest == null && snapshot != null ||
          principal != null &&
              latest?.cachedUser != null &&
              latest!.cachedUser!['id'] != principal) {
        _session = null;
        user = null;
        serverId = null;
        _authenticationGeneration++;
        _generation++;
        _socket?.dispose();
        _socket = null;
        final reason = latest == null
            ? SessionEndReason.storeCleared
            : SessionEndReason.principalChanged;
        lastEndReason = reason;
        _audit('session_end', reason.code, endpoint: 'handoff');
        _emit(const RaftEvent('session:ended', null));
        return;
      }
      if (latest == null) {
        _session = null;
        return;
      }
      final current = _session;
      final userUpdated =
          current != null &&
          !identical(current, snapshot) &&
          current.cachedUser != null;
      final merged = userUpdated
          ? latest.withCachedUser(current.cachedUser)
          : latest;
      _session = merged;
      clearReady();
      if (userUpdated) {
        unawaited(
          _persist(merged).catchError((Object e) {
            _audit('store_error', 'write_failed', detail: '${e.runtimeType}');
          }),
        );
      }
    } finally {
      clearReady();
    }
  }

  Future<void> _validateRestoredSession(int auth) => _validateOnce(auth);

  Future<bool> _validateOnce(int auth) async {
    bool current() => !_closed && auth == _authenticationGeneration;
    try {
      if (!current() || _session == null) return true;
      final next = RaftRecord(
        Map<String, dynamic>.from(await _accountRequest('GET', '/auth/me')),
      );
      final s = _session;
      if (!current() || s == null) return true;
      final changed = jsonEncode(next.json) != jsonEncode(user?.json);
      user = next;
      _reportTimezone();
      final recovered = restoredOffline || sessionDegraded;
      restoredOffline = false;
      _markHealthy();
      _session = s.withCachedUser(next.json);
      final saved = _persist(_session).catchError((Object _) {});
      if (_credentialsReady == null) await saved;
      if (changed && current()) _emit(const RaftEvent('account:updated', null));
      if (recovered && current()) {
        _audit('recovered', 'account_confirmed');
        _emit(const RaftEvent('session:recovered', null));
      }
      return true;
    } catch (e) {
      if (!current() || _session == null) return true;
      if (e is RaftApiException &&
          credentialVerdict(e) == SessionVerdict.endSession) {
        await _endSession(
          SessionEndReason.accountRejected,
          e,
          endpoint: '/auth/me',
        );
        return true;
      }
      _audit(
        'session_kept',
        'account_check_failed',
        status: e is RaftApiException ? e.status : null,
        endpoint: '/auth/me',
        detail: e is RaftApiException ? null : '${e.runtimeType}',
      );
      restoredOffline = true;
      _markDegraded();
      if (e is RaftApiException && e.rateLimited) _recoveryHint = e.retryAfter;
      _scheduleRecovery();
      return false;
    }
  }

  void _markDegraded() {
    if (sessionDegraded) return;
    sessionDegraded = true;
    _emit(const RaftEvent('session:degraded', null));
  }

  void _markHealthy() {
    sessionDegraded = false;
    _recoveryAttempt = 0;
    _refreshFailure = null;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
  }

  void _scheduleRecovery() {
    if (_closed ||
        accountDeletion.active ||
        _session == null ||
        recoveryBackoff.isEmpty ||
        _recoveryTimer != null) {
      return;
    }
    var delay =
        recoveryBackoff[math.min(_recoveryAttempt, recoveryBackoff.length - 1)];
    delay = Duration(
      milliseconds:
          (delay.inMilliseconds * (0.8 + 0.4 * governor.random.nextDouble()))
              .round(),
    );
    final hint = _recoveryHint;
    _recoveryHint = null;
    if (hint != null && hint > delay) delay = hint;
    _recoveryAttempt++;
    final auth = _authenticationGeneration;
    _recoveryTimer = Timer(delay, () {
      _recoveryTimer = null;
      if (!_closed && auth == _authenticationGeneration) {
        unawaited(_validateOnce(auth));
      }
    });
  }

  Future<bool> retrySession() async {
    if (_closed || _session == null) return true;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _refreshFailure = null;
    return _validateOnce(_authenticationGeneration);
  }

  Future<dynamic> _authPost(String path, Map<String, dynamic> data) async {
    final auth = ++_authenticationGeneration;
    final result = await request('POST', path, data: data, authorized: false);
    if (_closed || auth != _authenticationGeneration) {
      throw const RaftApiException(
        'The authentication attempt is no longer active.',
      );
    }
    return result;
  }

  Future<void> login(
    String email,
    String password, {
    AccountLinkContinuation? link,
  }) async {
    final result = await _authPost('/auth/login', {
      'email': email,
      'password': password,
      if (link != null) 'pendingLinkToken': link.token,
    });
    if (SecondFactorChallenge.read(result) case final challenge?) {
      throw SecondFactorRequired(challenge, email: email, link: link);
    }
    await _adoptSignIn(result, link);
  }

  Future<void> verifySecondFactor(
    SecondFactorRequired pending, {
    String? code,
    String? backupCode,
    bool recovery = false,
  }) async {
    if ([code != null, backupCode != null, recovery].where((a) => a).length !=
        1) {
      throw ArgumentError(
        'Answer with exactly one of code, backupCode, recovery.',
      );
    }
    final result = await _authPost('/auth/second-factor/verify', {
      'challenge': pending.challenge.challenge,
      if (code != null) 'code': code,
      if (backupCode != null) 'backupCode': backupCode,
      if (recovery) 'recovery': true,
      if (pending.codeVerifier != null) 'codeVerifier': pending.codeVerifier,
    });
    await _adoptSignIn(result, pending.link);
  }

  Future<void> stepUpSecondFactor({String? code, String? backupCode}) async {
    if ((code == null) == (backupCode == null)) {
      throw ArgumentError('Answer with exactly one of code or backupCode.');
    }
    await request(
      'POST',
      '/auth/second-factor/step-up',
      data: {
        if (code != null) 'code': code,
        if (backupCode != null) 'backupCode': backupCode,
      },
    );
  }

  Future<void> _adoptSignIn(
    dynamic result,
    AccountLinkContinuation? link,
  ) async {
    if (accountLinkNotCompleted(result, link) case final err?) throw err;
    final session = result is Map ? Session.tryFromJson(result) : null;
    if (session == null || result['user'] is! Map) {
      throw const RaftApiException('Sign-in failed');
    }
    _session = session;
    user = RaftRecord(Map<String, dynamic>.from(result['user']));
    accountDeletion.noteSignIn(result['accountDeletion']);
    _generation++;
    await _persist(_session);
    _reportTimezone();
  }

  Future<void> register(
    String email,
    String password, {
    required bool acceptTerms,
    String legalAcceptanceSource = 'signup',
    LegalVersions legal = LegalVersions.current,
  }) async {
    if (!acceptTerms) {
      throw const RaftApiException(
        'Accept the terms and privacy policy to create an account.',
      );
    }
    final result = await _authPost('/auth/register', {
      'email': email,
      'password': password,
      'acceptTerms': true,
      'termsVersion': legal.termsVersion,
      'privacyVersion': legal.privacyVersion,
      'legalAcceptanceSource': legalAcceptanceSource,
    });
    _session = Session.fromJson(Map<String, dynamic>.from(result));
    user = RaftRecord(Map<String, dynamic>.from(result['user']));
    _generation++;
    await _persist(_session);
    _reportTimezone();
  }

  Future<void> completeMobileOAuth(
    String code,
    String codeVerifier, {
    bool acceptTerms = false,
    LegalVersions legal = LegalVersions.current,
    AccountLinkContinuation? link,
  }) async {
    final result = await _authPost('/auth/mobile/oauth/complete', {
      'code': code,
      'codeVerifier': codeVerifier,
      if (link != null) 'pendingLinkToken': link.token,
      if (acceptTerms) ...{
        'acceptTerms': true,
        'termsVersion': legal.termsVersion,
        'privacyVersion': legal.privacyVersion,
        'legalAcceptanceSource': 'oauth',
      },
    });
    if (SecondFactorChallenge.read(result) case final challenge?) {
      throw SecondFactorRequired(
        challenge,
        codeVerifier: codeVerifier,
        link: link,
      );
    }
    await _adoptSignIn(result, link);
  }

  Future<void> logout({
    Future<Session?>? revocationSession,
    SessionEndReason reason = SessionEndReason.userRequested,
  }) {
    lastEndReason = reason;
    _audit('session_end', reason.code);
    return _signOut(revocationSession: revocationSession, revoke: true);
  }

  Future<void> _endSession(
    SessionEndReason reason,
    Object? cause, {
    String? endpoint,
  }) async {
    final status = cause is RaftApiException ? cause.status : null;
    if (!allowSessionEnd || accountDeletion.requested) {
      _audit(
        'session_end_suppressed',
        reason.code,
        status: status,
        endpoint: endpoint,
      );
      return;
    }
    lastEndReason = reason;
    _audit('session_end', reason.code, status: status, endpoint: endpoint);
    await _signOut(revoke: false);
  }

  Future<void> _signOut({
    Future<Session?>? revocationSession,
    required bool revoke,
  }) async {
    if (sharedSessionAuthority case final authority?) {
      _retireSharedSession();
      await authority.end(lastEndReason ?? SessionEndReason.userRequested);
      return;
    }
    final old = _session;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _authRetry?.cancel();
    accountDeletion.clear();
    sessionDegraded = false;
    restoredOffline = false;
    _recoveryAttempt = 0;
    _refreshFailure = null;
    _lastRotatedAt = null;
    _authenticationGeneration++;
    _session = null;
    user = null;
    serverId = null;
    _generation++;
    _socket?.dispose();
    _socket = null;
    var revoked = old;
    if (revocationSession != null) {
      revoked = (await Future.wait<Session?>([
        revocationSession,
        _persist(null).then((_) => null),
      ])).first;
    } else if (revoke) {
      await _persist(null);
    } else {
      await _persist(null).catchError((Object e) {
        _audit('store_error', 'clear_failed', detail: '${e.runtimeType}');
      });
    }
    final revocation = revoke && revoked != null
        ? request(
            'POST',
            '/auth/logout',
            data: {'refreshToken': revoked.refreshToken},
            authorized: false,
          )
        : null;
    _emit(const RaftEvent('session:ended', null));
    if (revocation != null) {
      try {
        await revocation;
      } catch (_) {}
    }
  }

  void selectServer(String? id) {
    if (serverId == id) return;
    _generation++;
    serverId = id;
    _socket?.dispose();
    _socket = null;
  }

  Future<dynamic> exitServer(String id, {bool delete = false}) => request(
    delete ? 'DELETE' : 'POST',
    '/servers/$id${delete ? '' : '/leave'}',
    acceptServerExit: true,
  );

  void _reportTimezone() {
    final probe = timezoneProbe, current = user;
    if (probe == null ||
        current == null ||
        _closed ||
        !current.json.containsKey('firstObservedTimezone') ||
        _timezoneReportedFor == current.id) {
      return;
    }
    _timezoneReportedFor = current.id;
    unawaited(_postTimezone(probe, current.id));
  }

  Future<void> _postTimezone(
    Future<String?> Function() probe,
    String id,
  ) async {
    try {
      final zone = (await probe())?.trim();
      if (zone == null || zone.isEmpty || _closed || user?.id != id) {
        _timezoneReportedFor = null;
        return;
      }
      final result = await request(
        'POST',
        '/auth/me/timezone-observation',
        data: {'timezone': zone},
      );
      final current = user;
      if (result is Map && !_closed && current != null && current.id == id) {
        user = RaftRecord({
          ...current.json,
          ...pickKeys(result, const {
            'firstObservedTimezone',
            'firstObservedTimezoneAt',
            'lastObservedTimezone',
            'lastObservedTimezoneAt',
          }),
        });
      }
    } catch (_) {
      if (_timezoneReportedFor == id) _timezoneReportedFor = null;
    }
  }

  Future<void> reloadUser() async {
    if (sharedSessionAuthority case final authority?) {
      if (!_acceptSharedSession(await authority.synchronizeUser())) {
        throw const RaftApiException.staleScope();
      }
      return;
    }
    await _adoptUser(
      RaftRecord(Map<String, dynamic>.from(await get('/auth/me'))),
    );
  }

  Future<void> replaceUser(Map<String, dynamic> json) async {
    if (sharedSessionAuthority != null) return reloadUser();
    await _adoptUser(RaftRecord(Map<String, dynamic>.from(json)));
  }

  Future<void> _adoptUser(RaftRecord next) async {
    final s = _session;
    if (s == null) return;
    user = next;
    _session = s.withCachedUser(next.json);
    await _persist(_session);
    _emit(const RaftEvent('account:updated', null));
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      request('GET', path, query: query);
  Future<dynamic> getForAccount(String path) => _accountRequest('GET', path);
  Future<dynamic> getForServer(
    String server,
    String path, {
    Map<String, dynamic>? query,
  }) => requestForServer('GET', server, path, query: query);
  Future<dynamic> postForServer(String server, String path, {dynamic data}) =>
      requestForServer('POST', server, path, data: data);
  Future<dynamic> requestForServer(
    String method,
    String server,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
  }) => _request(
    method,
    path,
    data: data,
    query: query,
    workspaceScoped: false,
    headers: {'X-Server-Id': server},
  );
  Future<dynamic> post(String path, {dynamic data}) =>
      request('POST', path, data: data);
  Future<dynamic> patch(String path, {dynamic data}) =>
      request('PATCH', path, data: data);
  Future<dynamic> delete(String path, {dynamic data}) =>
      request('DELETE', path, data: data);
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) => _request(
    method,
    path,
    data: data,
    query: query,
    authorized: authorized,
    retried: retried,
    cancellation: cancellation,
    onSendProgress: onSendProgress,
    headers: headers,
    acceptServerExit: acceptServerExit,
    receiveTimeout: receiveTimeout,
  );

  Future<dynamic> _accountRequest(String method, String path) =>
      _request(method, path, workspaceScoped: false);

  static const _priorityKey = #raftRequestPriority;
  static const _bytesKey = #raftResponseBytes;
  static const _headersKey = #raftRequestHeaders;
  static const _sharedKey = #raftSharedReads;

  static RequestPriority get currentPriority =>
      Zone.current[_priorityKey] as RequestPriority? ??
      RequestPriority.foreground;

  Future<Uint8List> getBytes(String path) => _readBytes(() => get(path));
  Future<Uint8List> getPublicBytes(String path) =>
      _readBytes(() => request('GET', path, authorized: false));

  Future<Uint8List> _readBytes(Future<dynamic> Function() read) async {
    final result = await runZoned(read, zoneValues: {_bytesKey: true});
    if (result is Uint8List) return result;
    if (result is List<int>) return Uint8List.fromList(result);
    throw const RaftApiException('The server did not return a file.');
  }

  static T runWithHeaders<T>(Map<String, String> headers, T Function() body) =>
      runZoned(
        body,
        zoneValues: {
          _headersKey: {...currentRequestHeaders, ...headers},
        },
      );
  static Map<String, String> get currentRequestHeaders =>
      Zone.current[_headersKey] as Map<String, String>? ?? const {};
  static T runShared<T>(T Function() body) =>
      runZoned(body, zoneValues: {_sharedKey: true});
  static T runBackground<T>(T Function() body) =>
      runZoned(body, zoneValues: {_priorityKey: RequestPriority.background});

  bool _scopeStale(int auth, int workspace, bool workspaceScoped) =>
      _closed ||
      auth != _authenticationGeneration ||
      workspace != (workspaceScoped ? _generation : 0);

  Future<dynamic> _request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
    bool workspaceScoped = true,
    RequestPriority? priority,
  }) {
    final level = priority ?? RaftClient.currentPriority;
    final scoped = currentRequestHeaders;
    if (scoped.isNotEmpty) headers = {...scoped, ...?headers};
    query = runtimeFormRequestQuery(method, path, data, query);
    final opts = (
      data: data,
      query: query,
      authorized: authorized,
      retried: retried,
      cancellation: cancellation,
      onSendProgress: onSendProgress,
      headers: headers,
      acceptServerExit: acceptServerExit,
      receiveTimeout: receiveTimeout,
      workspaceScoped: workspaceScoped,
    );
    Future<dynamic> send() {
      if (!authorized || sharedSessionAuthority == null) {
        return _sendPaced(method, path, opts, level);
      }
      final auth = _authenticationGeneration, ws = _generation;
      return _ensureSharedSession().then((_) {
        if (auth != _authenticationGeneration ||
            workspaceScoped && ws != _generation) {
          throw const RaftApiException.staleScope();
        }
        return _sendPaced(method, path, opts, level);
      });
    }

    final shared =
        method == 'GET' &&
        cancellation == null &&
        onSendProgress == null &&
        !retried &&
        Zone.current[_sharedKey] == true;
    if (!shared) {
      if (method == 'GET') return send();
      _singleFlight.clear();
      return send().whenComplete(_singleFlight.clear);
    }
    final query_ = query == null || query.isEmpty
        ? ''
        : (query.entries.map((e) => '${e.key}=${e.value}').toList()..sort())
              .join('&');
    final key = [
      workspaceScoped ? _generation : 0,
      _authenticationGeneration,
      user?.id,
      authorized,
      workspaceScoped ? serverId : headers?['X-Server-Id'],
      headers?['Accept-Language'],
      path,
      query_,
    ].join('|');
    final pending = _singleFlight[key];
    if (pending != null &&
        governor.now().difference(pending.at) < singleFlightWindow) {
      singleFlightJoins++;
      return pending.flight.then(_cloneJson);
    }
    final flight = send();
    _singleFlight[key] = (flight: flight, at: governor.now());
    flight
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() {
          if (identical(_singleFlight[key]?.flight, flight)) {
            _singleFlight.remove(key);
          }
        });
    return flight;
  }

  Future<dynamic> _sendPaced(
    String method,
    String path,
    _ReqOpts o,
    RequestPriority priority,
  ) async {
    final limits = ServerRateLimits.forRequest(method, path);
    final auth = _authenticationGeneration;
    final ws = o.workspaceScoped ? _generation : 0;
    final waits = o.authorized && !path.startsWith('/auth/');
    var overloadRetried = false;
    for (var attempt = 0; ; attempt++) {
      try {
        if (limits.isNotEmpty) {
          if (o.cancellation?.cancelled == true) {
            throw const RaftApiException('The request was cancelled.');
          }
          try {
            await governor.acquire(
              limits,
              waits ? priority : RequestPriority.background,
              cancelled: o.cancellation?._token.whenCancel,
            );
          } on RateLimitWaitCancelled {
            throw const RaftApiException('The request was cancelled.');
          } on RateLimitedException catch (limited) {
            throw RaftApiException(
              limited.toString(),
              status: 429,
              retryAfter: limited.retryAfter,
            );
          }
          if (o.cancellation?.cancelled == true) {
            throw const RaftApiException('The request was cancelled.');
          }
          if (o.authorized && _scopeStale(auth, ws, o.workspaceScoped)) {
            throw const RaftApiException.staleScope();
          }
        }
        return await _send(
          method,
          path,
          o.data is FormData ? (o.data as FormData).clone() : o.data,
          o,
        );
      } on RaftApiException catch (e) {
        final wait = e.retryAfter;
        if (!overloadRetried &&
            e.status == 503 &&
            wait != null &&
            method == 'GET' &&
            rwOverloadRetriedPaths.contains(path) &&
            o.cancellation?.cancelled != true) {
          overloadRetried = true;
          await _sleep(wait);
          if (_scopeStale(auth, ws, o.workspaceScoped)) {
            throw const RaftApiException.staleScope();
          }
          continue;
        }
        if (e.status != 429 ||
            !waits ||
            wait == null ||
            attempt >= rateLimitRetries ||
            priority == RequestPriority.background ||
            wait > governor.maxWait ||
            o.cancellation?.cancelled == true) {
          rethrow;
        }
        rateLimitRetriesSent++;
        await _sleep(
          backoffDelay(attempt, hint: wait, random: governor.random),
        );
        if (_scopeStale(auth, ws, o.workspaceScoped)) {
          throw const RaftApiException.staleScope();
        }
      }
    }
  }

  static dynamic _cloneJson(dynamic v) => v is Map
      ? <String, dynamic>{
          for (final e in v.entries) '${e.key}': _cloneJson(e.value),
        }
      : v is List
      ? [for (final e in v) _cloneJson(e)]
      : v;

  Future<dynamic> _send(
    String method,
    String path,
    dynamic data,
    _ReqOpts o, {
    bool? retried,
  }) async {
    final isRetried = retried ?? o.retried;
    final auth = _authenticationGeneration;
    int gen() => o.workspaceScoped ? _generation : 0;
    final reqGen = gen();
    final exit =
        o.acceptServerExit &&
        serverId != null &&
        (method == 'DELETE' && path == '/servers/$serverId' ||
            method == 'POST' && path == '/servers/$serverId/leave');
    if (o.authorized &&
        (_closed || auth != _authenticationGeneration || reqGen != gen())) {
      throw const RaftApiException.staleScope();
    }
    final sentAccessToken = o.authorized ? _session?.accessToken : null;
    final requestHeaders = <String, dynamic>{
      ...?o.headers,
      if (o.authorized && _session != null)
        'Authorization': 'Bearer ${_session!.accessToken}',
      if (o.authorized && o.workspaceScoped && serverId != null)
        'X-Server-Id': serverId,
    };
    bool changedScope() =>
        o.authorized &&
        (auth != _authenticationGeneration || reqGen != gen() && !exit);
    try {
      final response =
          _channelReadStaysOnThisTurn(
            http,
            method,
            path,
            data: data,
            onSendProgress: o.onSendProgress,
          )
          ? await _dispatchChannelRead(
              http,
              method: method,
              path: path,
              data: data,
              query: o.query,
              headers: requestHeaders,
              receiveTimeout: o.receiveTimeout,
              cancelToken: o.cancellation?._token,
            )
          : await http.request<dynamic>(
              path,
              data: data,
              queryParameters: o.query,
              cancelToken: o.cancellation?._token,
              onSendProgress: o.onSendProgress,
              options: Options(
                method: method,
                receiveTimeout: o.receiveTimeout,
                headers: requestHeaders,
                responseType: Zone.current[_bytesKey] == true
                    ? ResponseType.bytes
                    : null,
              ),
            );
      governor.observe(
        ServerRateLimits.forRequest(method, path),
        response.headers,
      );
      if (changedScope()) {
        throw const RaftApiException.staleScope(
          'The account or server changed. Try again.',
        );
      }
      return response.data;
    } on DioException catch (e) {
      if (changedScope()) {
        throw const RaftApiException.staleScope(
          'The account or server changed. Try again.',
        );
      }
      if (e.response?.statusCode == 401 &&
          o.authorized &&
          !isRetried &&
          !_passwordIncorrect(e.response?.data) &&
          (!path.startsWith('/auth/') || path == '/auth/me') &&
          _session != null) {
        if (reqGen != gen() || auth != _authenticationGeneration) {
          throw const RaftApiException.staleScope();
        }
        if (_session?.accessToken == sentAccessToken) {
          final recent = _refreshFailure;
          if (recent != null &&
              DateTime.now().difference(recent.at) < _refreshCooldown) {
            throw recent.error;
          }
          await refresh();
        }
        if (reqGen != gen() || auth != _authenticationGeneration) {
          throw const RaftApiException.staleScope();
        }
        return _send(
          method,
          path,
          data is FormData ? data.clone() : data,
          o,
          retried: true,
        );
      }
      final body = e.response?.data, status = e.response?.statusCode;
      Duration? retryAfter;
      final limits = ServerRateLimits.forRequest(method, path);
      if (status == 429) {
        retryAfter =
            retryAfterOf(e.response?.headers, governor.now()) ??
            const Duration(seconds: 5);
        governor.limitedBy(limits, retryAfter);
      } else {
        governor.observe(limits, e.response?.headers);
        if (status == 503 &&
            body is Map &&
            body['code'] == 'rw_overloaded' &&
            body['retryable'] == true) {
          final hint = retryAfterOf(e.response?.headers, governor.now());
          retryAfter = hint == null
              ? rwOverloadDefaultRetryAfter
              : hint > rwOverloadMaxRetryAfter
              ? rwOverloadMaxRetryAfter
              : hint;
        }
      }
      if (o.authorized &&
          status == 403 &&
          body is Map &&
          body['code'] == 'SSO_REQUIRED') {
        _noteSsoRequired('${body['error'] ?? ''}');
      }
      if (o.authorized) accountDeletion.noteRefusal(status, body);
      throw RaftApiException.response(
        body is Map
            ? (body['error'] ?? body['message'] ?? 'Request failed').toString()
            : e.type == DioExceptionType.connectionError
            ? 'Cannot connect to the Raft server.'
            : 'The request failed. Try again.',
        status: status,
        body: body is Map ? body : null,
        retryAfter: retryAfter,
      );
    }
  }

  Future<void> refresh() async {
    if (sharedSessionAuthority != null) {
      await (_refreshing ??= _refreshSharedSession().whenComplete(
        () => _refreshing = null,
      ));
      return;
    }
    final auth = _authenticationGeneration, before = _session;
    if (_credentialsReady != null) await _credentialsReady;
    if (_closed || auth != _authenticationGeneration) {
      throw const RaftApiException('The account changed.');
    }
    final adopted = _session;
    if (before != null &&
        adopted != null &&
        adopted.accessToken != before.accessToken &&
        adopted.refreshAttemptId == null &&
        !_accessNeedsRefresh) {
      return;
    }
    await (_refreshing ??= _rotate().whenComplete(() => _refreshing = null));
  }

  bool _sameCredentials(Session? current, Session expected) =>
      current != null &&
      current.accessToken == expected.accessToken &&
      current.refreshToken == expected.refreshToken &&
      current.installationId == expected.installationId &&
      current.refreshAttemptId == expected.refreshAttemptId;

  Future<void> _rotate() async {
    final auth = _authenticationGeneration, initial = _session;
    if (initial == null) {
      throw const RaftApiException('Sign in again.', status: 401);
    }
    var old = initial;
    bool stillCurrent(Session expected) =>
        !_closed &&
        auth == _authenticationGeneration &&
        _sameCredentials(_session, expected);
    try {
      if (old.refreshAttemptId == null) {
        old = old.withAttempt(
          'arf_${const Uuid().v4().replaceAll('-', '').substring(0, 16)}',
        );
        _session = old;
        await _persist(old);
      }
      if (!stillCurrent(old)) return;
      final value = await request(
        'POST',
        '/auth/refresh',
        data: {'refreshToken': old.refreshToken},
        authorized: false,
        headers: {
          'X-Slock-Auth-Refresh-Attempt-Id': old.refreshAttemptId,
          'X-Slock-Auth-Installation-Id': old.installationId,
        },
      );
      if (!stillCurrent(old)) return;
      final access = value is Map ? nonEmpty(value['accessToken']) : null;
      final refresh = value is Map ? nonEmpty(value['refreshToken']) : null;
      if (access == null || refresh == null) {
        throw const RaftApiException(
          'The refresh response was not recognized.',
        );
      }
      final current = _session!;
      final refreshed = Session(
        accessToken: access,
        refreshToken: refresh,
        installationId: current.installationId,
        cachedUser: current.cachedUser ?? old.cachedUser,
      );
      _session = refreshed;
      _lastRotatedAt = DateTime.now();
      _refreshFailure = null;
      if (sessionDegraded && !restoredOffline) _markHealthy();
      await _persist(refreshed);
      if (stillCurrent(refreshed)) {
        _socket?.auth = _authenticateSocket;
        if (refreshed.accessToken != old.accessToken) {
          _emit(const RaftEvent('session:credentials-updated', null));
        }
      }
    } on RaftApiException catch (e) {
      if (!stillCurrent(old)) rethrow;
      if (credentialVerdict(e) == SessionVerdict.endSession) {
        if (await _adoptRotatedElsewhere(old, auth)) return;
        await _endSession(
          SessionEndReason.refreshRejected,
          e,
          endpoint: '/auth/refresh',
        );
      } else {
        _refreshFailure = (at: DateTime.now(), error: e);
        _audit(
          'session_kept',
          'refresh_failed',
          status: e.status,
          endpoint: '/auth/refresh',
          detail: e.status == null ? e.message : null,
        );
        _markDegraded();
        _scheduleRecovery();
      }
      rethrow;
    } catch (e) {
      _audit(
        'session_kept',
        'refresh_local_error',
        endpoint: '/auth/refresh',
        detail: '${e.runtimeType}',
      );
      rethrow;
    }
  }

  Future<bool> _adoptRotatedElsewhere(Session old, int auth) async {
    final Session? latest;
    try {
      latest = await sessionStore.read(origin);
    } catch (_) {
      return false;
    }
    if (_closed ||
        auth != _authenticationGeneration ||
        !_sameCredentials(_session, old) ||
        latest == null ||
        latest.refreshToken == old.refreshToken) {
      return false;
    }
    final principal = old.cachedUser?['id'], stored = latest.cachedUser?['id'];
    if (principal != null && stored != null && principal != stored) {
      return false;
    }
    final currentUser = _session?.cachedUser;
    final cachedUser = !identical(currentUser, old.cachedUser)
        ? currentUser
        : latest.cachedUser ?? currentUser;
    _session = latest.withCachedUser(cachedUser);
    _audit(
      'session_kept',
      'adopted_rotated_credentials',
      endpoint: '/auth/refresh',
    );
    _emit(const RaftEvent('session:credentials-updated', null));
    return true;
  }

  Map<String, dynamic> get _socketAuth => {
    'token': _session?.accessToken,
    'serverId': serverId,
    'clientKind': clientKind,
  };

  Map<String, dynamic>? _jwtPayload() {
    try {
      final raw = jsonDecode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize(_session!.accessToken.split('.')[1]),
          ),
        ),
      );
      return asMap(raw);
    } catch (_) {
      return null;
    }
  }

  String get _tokenSubject => textOf(_jwtPayload()?['sub']);

  bool get _accessNeedsRefresh {
    final exp = _jwtPayload()?['exp'];
    return exp is num &&
        exp <= DateTime.now().millisecondsSinceEpoch / 1000 + 30;
  }

  void _authenticateSocket(void Function(Map) callback) async {
    final gen = _generation;
    try {
      if (sharedSessionAuthority != null) await _ensureSharedSession();
      final last = _lastRotatedAt;
      final recentlyRotated =
          last != null &&
          DateTime.now().difference(last) < _proactiveRefreshSpacing;
      if (_accessNeedsRefresh && !recentlyRotated) await refresh();
    } catch (_) {}
    if (_session != null && gen == _generation) callback(_socketAuth);
  }

  void connect() => _connectOwned();

  void _connectOwned() {
    if (_closed ||
        _session == null ||
        serverId == null ||
        accountDeletion.active) {
      return;
    }
    _socket?.dispose();
    final epoch = _generation;
    // ignore: raft_lints/avoid_unproxied_network_client -- The socket.io client; applyProxyTransport() wires it through the proxy hook (proxy_hook_guard_test).
    final socket = io.io(
      origin,
      applyProxyTransport(io.OptionBuilder().setTransports(['websocket']))
          .disableAutoConnect()
          .enableForceNew()
          .setAuthFn(_authenticateSocket)
          .build(),
    );
    _socket = socket;
    socket.onAny((String event, [dynamic payload]) {
      if (epoch == _generation) _emit(RaftEvent.fromSocket(event, payload));
    });
    socket.onConnect((_) {
      if (epoch != _generation) return;
      _socketRetries = 0;
      _emit(const RaftEvent('connected', null));
    });
    socket.onDisconnect((reason) {
      if (epoch != _generation) return;
      _emit(const RaftEvent('disconnected', null));
      if (reason == 'io server disconnect' && _session != null) {
        _scheduleSocketRetry(
          socket,
          epoch,
          delay: serverDisconnectReconnectDelay(),
        );
      }
    });
    socket.onConnectError((error) async {
      if (epoch != _generation) return;
      final text = error.toString();
      _emit(
        RaftEvent('connection:error', {
          'notServerMember': text.contains('Not a member of this server'),
        }),
      );
      if (text.contains('SSO_REQUIRED')) {
        _noteSsoRequired('');
        return;
      }
      final lower = text.toLowerCase();
      if (lower.contains('token')) {
        _audit('socket_auth', 'token_rejected', detail: text);
        try {
          await refresh();
          if (epoch == _generation && _session != null) {
            socket.auth = _authenticateSocket;
            if (_socketRetries == 0) {
              _socketRetries++;
              socket.connect();
            } else {
              _scheduleSocketRetry(socket, epoch);
            }
          }
        } catch (_) {
          if (_session != null && epoch == _generation) {
            _scheduleSocketRetry(socket, epoch);
          }
        }
      } else if (lower.contains('authentication')) {
        _audit('socket_auth', 'reconnect_required', detail: text);
        if (_session != null) _scheduleSocketRetry(socket, epoch);
      }
    });
    socket.io.on('reconnect_attempt', (_) => socket.auth = _authenticateSocket);
    socket.connect();
  }

  Duration serverDisconnectReconnectDelay() {
    final base = recoveryBackoff.isEmpty
        ? const Duration(seconds: 2)
        : recoveryBackoff.first;
    return Duration(
      microseconds:
          (base.inMicroseconds * (0.5 + 2 * governor.random.nextDouble()))
              .round(),
    );
  }

  void _scheduleSocketRetry(io.Socket socket, int epoch, {Duration? delay}) {
    _authRetry?.cancel();
    delay ??= recoveryBackoff.isEmpty
        ? const Duration(seconds: 2)
        : recoveryBackoff[math.min(_socketRetries, recoveryBackoff.length - 1)];
    _socketRetries++;
    _authRetry = Timer(delay, () {
      if (_closed ||
          epoch != _generation ||
          _session == null ||
          accountDeletion.active) {
        return;
      }
      socket.auth = _authenticateSocket;
      socket.connect();
    });
  }

  void resume(BigInt seq) =>
      _socket?.emit('sync:resume', {'lastSeq': seq.toInt()});

  void resumeSince(BigInt seq, String? sinceHorizon) {
    if (sinceHorizon == null) return resume(seq);
    _socket?.emit('sync:resume', {
      'lastSeq': seq.toInt(),
      'sinceHorizon': sinceHorizon,
    });
  }

  void suspendConnection() {
    _authRetry?.cancel();
    _socket?.disconnect();
  }

  void recoverConnection(BigInt seq) => connected ? resume(seq) : connect();
  void joinChannel(String channelId) =>
      _socket?.emit('join:channel', channelId);
  void leaveChannel(String channelId) =>
      _socket?.emit('leave:channel', channelId);

  Future<RaftClientConfig> clientConfig() async {
    try {
      return RaftClientConfig.fromJson(
        await _request(
          'GET',
          '/public/client-config',
          authorized: false,
          workspaceScoped: false,
          receiveTimeout: RaftClientConfig.timeout,
        ).timeout(RaftClientConfig.timeout),
      );
    } catch (_) {
      return RaftClientConfig.fallback;
    }
  }

  Future<List<RaftRecord>> servers() async => [
    for (final e in await get('/servers') as List)
      RaftRecord(Map<String, dynamic>.from(e)),
  ];

  Future<List<RaftRecord>> accountServers() async => [
    for (final e in await _accountRequest('GET', '/servers') as List)
      RaftRecord(Map<String, dynamic>.from(e)),
  ];

  Future<dynamic> accountUnreadSummary() =>
      _accountRequest('GET', '/servers/unread-summary');

  Future<List<RaftChannel>> channels({bool dm = false}) async => [
    for (final e in await get(
      dm ? '/channels/dm' : '/channels',
      query: dm ? null : {'archived': 'include'},
    ) as List)
      RaftChannel(Map<String, dynamic>.from(e)),
  ];

  Future<Map<String, dynamic>> messagePage(
    String id, {
    BigInt? before,
    BigInt? after,
    int limit = 50,
  }) async {
    final page = Map<String, dynamic>.from(
      await get(
        '/messages/channel/$id',
        query: {
          'limit': limit,
          if (before != null) 'before': '$before',
          if (after != null) 'after': '$after',
        },
      ),
    );
    hiddenHistory.recordPage(id, page);
    return page;
  }

  Future<Map<String, dynamic>> messageContext(String id, String target) async {
    try {
      final page = Map<String, dynamic>.from(
        await get('/messages/context/$target', query: {'channelId': id}),
      );
      hiddenHistory
        ..recordPage(id, page)
        ..clearTarget(id);
      return page;
    } on RaftApiException catch (e) {
      final hidden = HiddenTarget.fromError(e);
      if (hidden != null) {
        hiddenHistory.recordTarget(id, hidden);
      } else {
        hiddenHistory.clearTarget(id);
      }
      rethrow;
    }
  }

  String newRandomId() => const Uuid().v4();

  static DioMediaType? _partType(String? mimeType) {
    if (mimeType == null || mimeType.isEmpty) return null;
    try {
      return DioMediaType.parse(mimeType);
    } on Object {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _uploadPart(
    String channelId,
    MultipartFile file, {
    UploadCancellation? cancellation,
    void Function(int, int)? onProgress,
  }) async {
    final result = await request(
      'POST',
      '/attachments/upload',
      data: FormData.fromMap({'channelId': channelId, 'files': file}),
      receiveTimeout: Duration.zero,
      cancellation: cancellation,
      onSendProgress: onProgress,
    );
    return mapList(result['attachments']);
  }

  Future<List<Map<String, dynamic>>> upload(
    String channelId,
    Uint8List bytes,
    String filename, {
    UploadCancellation? cancellation,
    void Function(int, int)? onProgress,
    String? mimeType,
  }) => _uploadPart(
    channelId,
    MultipartFile.fromBytes(
      bytes,
      filename: filename,
      contentType: _partType(mimeType),
    ),
    cancellation: cancellation,
    onProgress: onProgress,
  );

  Future<List<Map<String, dynamic>>> uploadStream(
    String channelId,
    Stream<List<int>> Function() openRead,
    int length,
    String filename, {
    UploadCancellation? cancellation,
    void Function(int, int)? onProgress,
    String? mimeType,
  }) => _uploadPart(
    channelId,
    MultipartFile.fromStream(
      openRead,
      length,
      filename: filename,
      contentType: _partType(mimeType),
    ),
    cancellation: cancellation,
    onProgress: onProgress,
  );

  Future<RaftMessage> send(
    String channelId,
    String content, {
    List<String>? attachments,
    List<Map<String, dynamic>>? mentions,
    String? randomId,
    bool asTask = false,
    String? timezone,
  }) async => (await sendWithReceipt(
    channelId,
    content,
    attachments: attachments,
    mentions: mentions,
    randomId: randomId,
    asTask: asTask,
    timezone: timezone,
  )).message;

  Future<({RaftMessage message, Map<String, dynamic> receipt})> sendWithReceipt(
    String channelId,
    String content, {
    List<String>? attachments,
    List<Map<String, dynamic>>? mentions,
    String? randomId,
    bool asTask = false,
    String? timezone,
  }) async {
    final value = await post(
      '/v2/messages',
      data: {
        'channelId': channelId,
        'content': content,
        if (timezone != null) 'timezone': timezone,
        if (asTask) 'asTask': true,
        'randomId': randomId ?? const Uuid().v4(),
        if (attachments != null) 'attachmentIds': attachments,
        if (mentions != null)
          'mentions': [for (final m in mentions) Map<String, dynamic>.from(m)],
      },
    );
    final wrapped = value is Map && value['message'] is Map;
    return (
      message: RaftMessage(
        Map<String, dynamic>.from(value['message'] ?? value),
      ),
      receipt: wrapped
          ? Map<String, dynamic>.from(value)
          : const <String, dynamic>{},
    );
  }

  Future<void> dispose() => _disposing ??= _dispose();

  Future<void> _dispose() async {
    _closed = true;
    unawaited(_sharedSubscription?.cancel());
    _generation++;
    _authenticationGeneration++;
    _session = null;
    user = null;
    _authRetry?.cancel();
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _socket?.dispose();
    http.close(force: true);
    if (_persisting > 0) await _persistence.catchError((Object _) {});
    await _events.close();
  }
}
