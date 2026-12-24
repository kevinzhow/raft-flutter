import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:uuid/uuid.dart';
import 'package:web_socket/web_socket.dart' as ws;

import 'account_deletion.dart';
import 'account_link.dart';
import 'client_config.dart';
import 'hidden_history.dart';
import 'legal_acceptance.dart';
import 'models.dart';
import 'rate_limit_governor.dart';
import 'request_meter.dart';
import 'runtime_form.dart' show runtimeFormRequestQuery;
import 'second_factor.dart';
import 'server_rate_limits.dart';
import 'proxy/transport_stub.dart'
    if (dart.library.io) 'proxy/transport_io.dart';
import 'session_policy.dart';
import 'verification_return_path.dart';

part 'channel_read_dispatch.dart';
part 'get_cache.dart';
part 'get_cache_policy.dart';
part 'shared_session.dart';
part 'voice_dictation.dart';
part 'voice_dictionary.dart';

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

/// Refusal code the server answers for retired older MCP writes while
/// `mcp_account_model` is on (Web `MCP_LEGACY_WRITE_RETIRED_CODE`).
const mcpLegacyWriteRetiredCode = 'managed_mcp_legacy_write_retired';

/// Event emitted on [RaftClient.events] whenever an authorized request is
/// refused with 409 [mcpLegacyWriteRetiredCode]; its payload carries
/// `{'path': path}`.
const mcpLegacyWriteRetiredEventName = 'mcp:legacy-write-retired';

class RaftApiException implements Exception {
  const RaftApiException(this.message, {this.status, this.retryAfter})
    : details = const {},
      structured = false,
      connectionFailure = false,
      staleScope = false;

  /// The request was fenced because the account or workspace it was started
  /// under changed (a server switch, a deletion, a sign-out) before it
  /// finished. It did not fail: its result is simply no longer wanted, so no
  /// surface should present it as an error.
  const RaftApiException.staleScope([
    this.message = 'The account or server changed.',
  ]) : status = null,
       retryAfter = null,
       details = const {},
       structured = false,
       connectionFailure = false,
       staleScope = true;
  RaftApiException.response(
    this.message, {
    this.status,
    Map? body,
    this.retryAfter,
    this.connectionFailure = false,
  }) : details = _errorDetails(body, status),
       structured = body != null && body['error'] is String,
       staleScope = false;

  final bool staleScope;

  /// The transport reported a connection failure, disconnect, or timeout.
  final bool connectionFailure;

  /// The server (or this client's own pacing) answered 429: the request was
  /// not processed and may be repeated after [retryAfter].
  bool get rateLimited => status == 429;

  /// How long the server asked to wait (`Retry-After` / `RateLimit-Reset`).
  final Duration? retryAfter;

  /// The response carried the Raft server's JSON error object. A status with
  /// no such body (an HTML page, an empty reply) came from a proxy, a WAF or a
  /// captive portal, not from the server's auth layer.
  final bool structured;

  /// Allow-listed structured receipts; never part of the printable error.
  final Map<String, dynamic> details;
  final String message;
  final int? status;

  /// The server's machine-readable `code`, when it sent a string one (Web
  /// `getApiErrorResponse`).
  String? get code => switch (details['code']) {
    final String code when code.isNotEmpty => code,
    _ => null,
  };
  @override
  String toString() => message;
}

/// A refusal to a request that asked for a file arrives as bytes, because the
/// response type is honoured for failures too: its JSON body is read back, so
/// a refused download says why like any other refusal (Web `withJsonRefusal`).
Object? _refusalBody(Object? body) {
  if (body is! List<int> || body.isEmpty) return body;
  try {
    final decoded = jsonDecode(utf8.decode(body));
    return decoded is Map ? decoded : body;
  } catch (_) {
    // Not JSON (the bytes of something else): the refusal stays unworded.
    return body;
  }
}

/// The most of a refusal's body read off a streamed answer.
const _refusalBodyLimit = 64 * 1024;

/// The first [limit] bytes of [stream] (a little more when the last chunk
/// passes it); the rest is not read.
Future<Uint8List> _readUpTo(Stream<List<int>> stream, int limit) async {
  final read = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    read.add(chunk);
    if (read.length >= limit) break;
  }
  return read.takeBytes();
}

final _messagePath = RegExp(r'^/messages/[^/]+$');

/// A message edit refused by the server's own limit on one person's edits
/// (30 a minute, `rate_limited`; server 1.63 messageMutationService.ts), not
/// by the message limiter: closing that bucket would hold back every message
/// send for the wait.
bool _ownEditLimit(String method, String path, Object? body) =>
    method == 'PATCH' &&
    _messagePath.hasMatch(path) &&
    body is Map &&
    body['code'] == 'rate_limited';

/// A 401 whose body says the password sent with the request was wrong.
bool _passwordIncorrect(Object? body) =>
    body is Map && body['code'] == 'password_incorrect';

Map<String, dynamic> _errorDetails(Map? body, int? status) {
  const keys = {
    'code',
    // im_bridge_link_changed (409): `reason: connection_changed` says the
    // changed conversation's connection changed, so its access is confirmed
    // again before the link is changed (Web isImBridgeConnectionChanged).
    'reason',
    'retryable',
    // Contract errors of the direct-upload routes: the wait the server asked
    // for (UPLOAD_OBJECT_NOT_FOUND, UPLOAD_VERIFICATION_IN_PROGRESS).
    'retryAfterMs',
    // data_export_cooldown (429): the wait in the body, which the dialog says
    // the end of ("You can ask again on ...").
    'retryAfterSeconds',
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
    // RAIL_PLACES_VERSION_CONFLICT / MOBILE_PLACES_VERSION_CONFLICT (409):
    // the list another client of the same person saved, which the rail shows
    // instead of asking again. Place keys and App names only.
    'placesVersion',
    'places',
    'desktopPlaces',
    'mobilePlacesVersion',
    'mobilePlaces',
    // Joint-invite rejections (`joint_invitee_not_found`, ...): the target
    // server slug and the exact invitee the server refused, which the create
    // dialog localizes into its own sentence. Plain strings only.
    'targetServerSlug',
    'invitee',
    // agreement_required / agreement_changed: the community agreement the
    // caller must accept before joining (a public guest join, a community
    // server or an invite); public text, not a credential.
    'agreement',
    // Form-validation issues (`[{code, pointer}]`); the pointer names the
    // field that failed (runtime form v2 create / edit).
    'issues',
    'errorCode',
    // account_link_required: the pending "sign in and connect" handle and
    // what it is for (`pendingLinkToken`, `provider`, `email`, `expiresAt`,
    // `signInMethods`); LEGAL_ACCEPTANCE_REQUIRED / TERMS_CHANGED: the
    // current terms (`legal`). Short-lived handles and public text only.
    'pendingLinkToken',
    'provider',
    'email',
    'expiresAt',
    'signInMethods',
    'legal',
    // A cloud agent's provider refused a GitHub connection step: its own
    // plain-text reason (`providerMessage`), shown as "The provider refused:".
    'providerMessage',
    // Its code and status (a server from before the `details` envelope writes
    // them at the top level), shown only by Copy details; and the 502
    // partial disconnect's word that a copy of the credential can only be
    // revoked on GitHub.
    'providerCode',
    'providerStatus',
    'revokeOnGithub',
    // Agent migration start refusals: which computer lacks which runtime
    // (COMPUTER_CAPABILITY_INSUFFICIENT) or needs a Raft Computer update
    // (MIGRATION_RESUMABLE_CAPABILITY_REQUIRED); the view validates the shape.
    'details',
    // OAuth refusals (`invalid_scope`): the server's own sentence, which Web's
    // Login with Raft page shows instead of the short error code.
    'error_description',
    // Two-step verification refusals: when a lock ends (`lockedUntil`) and
    // which factors can answer a step-up (`methods`). No secrets.
    'lockedUntil',
    'methods',
    // A lost task edit race (PATCH /tasks/:id 409): the revision to save
    // against next (Web TaskHeadEditor `staleRevisionOf`).
    'currentRevision',
    // APP_PERMISSIONS_CHANGED (an app install, 409): the app's current login
    // scopes, data groups and prompt-text revision, which the next install
    // confirms (Web `appPermissionsChangedCurrentSet`). Public app metadata.
    'current_scopes',
    'current_groups',
    'current_text_revision_id',
    'current_text',
    // Approve update's 409: the card-button endpoint as it stands now
    // (`{current, allowed, state}`, Web `appActionEndpointChangedCurrent`).
    'current_action_endpoint',
    // An installed App's agent-access change refused because the agents it
    // changes moved since the preview (PUT .../agent-access, 409): the fresh
    // preview to confirm instead. Modes and agent ids only.
    'preview',
    // Account deletion (routes/accountDeletion.ts): the 403 `scheduledFor`,
    // and the 409 `sole_owner_servers` list of servers to hand over first.
    'scheduledFor',
    'servers',
    // others_agents_on_computer (revoke-computer-key, 409): other people's
    // agents on the Computer, each with its owner and reminder times, which
    // Delete Computer lists with Notify owner (Web othersAgentsApi.ts).
    'agents',
    // The context route's `history_limited` 404: the message behind the plan's
    // history cutoff (ids, names and short previews the viewer may read).
    'hiddenTarget',
    // Message edit and delete refusals (server 1.63 routes/messageMutations.ts):
    // a revision conflict's current revision and text (the person's own
    // message, which the editor offers in place of theirs), and a window
    // refusal's length.
    'bodyRevision',
    'content',
    'mutationWindowMs',
  };
  dynamic freeze(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.unmodifiable({
        for (final entry in value.entries)
          if (entry.key is String) entry.key as String: freeze(entry.value),
      });
    }
    if (value is List) return List<dynamic>.unmodifiable(value.map(freeze));
    return value;
  }

  Map<String, dynamic> receipt(dynamic value, Set<String> receiptKeys) =>
      value is Map
      ? {
          for (final key in receiptKeys)
            if (value.containsKey(key)) key: value[key],
        }
      : {};
  final alreadyExecuted =
      status == 409 && body?['errorCode'] == 'ALREADY_EXECUTED';
  final completedCard = body?['metadata'];
  dynamic selected(String key) {
    final value = body![key];
    if (key == 'errorCode') {
      return value == 'FORM_INVALID' || alreadyExecuted ? value : null;
    }
    if (const {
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
      'content',
    }.contains(key)) {
      return value is String ? value : null;
    }
    if (key == 'bodyRevision') {
      return value is String || value is int ? value : null;
    }
    if (key == 'mutationWindowMs') return value is num ? value : null;
    if (key == 'providerStatus') return value is int ? value : null;
    if (key == 'retryAfterSeconds') return value is num ? value : null;
    if (key == 'revokeOnGithub') return value == true ? true : null;
    if (key == 'methods') {
      return [
        if (value is List)
          for (final method in value)
            if (method is String) method,
      ];
    }
    if (key == 'signInMethods') {
      return {
        ...receipt(value, {'password'}),
        'providers': [
          if (value is Map && value['providers'] is List)
            for (final p in value['providers'] as List)
              if (p is String) p,
        ],
      };
    }
    if (key == 'legal') {
      return receipt(value, {
        'termsVersion',
        'privacyVersion',
        'termsUrl',
        'privacyUrl',
      });
    }
    if (key == 'uploadScope')
      return receipt(value, {
        'sessionIds',
        'transferIntentIds',
        'reservationIds',
      });
    if (key == 'issues') {
      final actionCardForm = body['errorCode'] == 'FORM_INVALID';
      return [
        if (value is List)
          for (final issue in actionCardForm ? value.take(24) : value)
            if (issue is Map)
              receipt(
                issue,
                actionCardForm
                    ? {'code', 'field', 'message'}
                    : {'code', 'pointer'},
              ),
      ];
    }
    if (key == 'agreement') {
      return receipt(value, {'id', 'title', 'bodyMarkdown', 'version'});
    }
    if (key == 'preview') {
      if (value is! Map) return null;
      return {
        for (final mode in const ['mode', 'currentMode'])
          if (value[mode] is String) mode: value[mode],
        for (final list in const [
          'turningOff',
          'stayingOn',
          'turningOn',
          'stayingOff',
        ])
          list: [
            if (value[list] is List)
              for (final id in value[list] as List)
                if (id is String) id,
          ],
      };
    }
    if (key == 'servers') {
      return [
        if (value is List)
          for (final server in value)
            if (server is Map)
              receipt(server, {'id', 'name', 'slug', 'memberCount'}),
      ];
    }
    if (key == 'agents') {
      return [
        if (value is List)
          for (final agent in value)
            if (agent is Map)
              {
                ...receipt(agent, {
                  'id',
                  'name',
                  'ownerNotifiedAt',
                  'ownerNextNotifyAt',
                  'personalAssistant',
                }),
                if (agent['owner'] is Map)
                  'owner': receipt(agent['owner'], {'id', 'name'}),
                // others_agents_on_computers (account deletion, 409): where
                // each one is.
                if (agent['server'] is Map)
                  'server': receipt(agent['server'], {'id', 'name', 'slug'}),
                if (agent['computer'] is Map)
                  'computer': receipt(agent['computer'], {'id', 'name'}),
              },
      ];
    }
    if (key == 'conversionCommand')
      return receipt(value, {
        'id',
        'kind',
        'status',
        'jobId',
        'error',
        'createdAt',
      });
    if (key == 'conversionJob') {
      final job = receipt(value, {
        'id',
        'status',
        'phase',
        'canCancel',
        'progress',
        'error',
      });
      if (job['progress'] is Map)
        job['progress'] = receipt(job['progress'], {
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
      final progress = job['progress'];
      if (progress is Map && progress['uploadScope'] is Map)
        progress['uploadScope'] = receipt(progress['uploadScope'], {
          'sessionIds',
          'transferIntentIds',
          'reservationIds',
        });
      return job;
    }
    return value;
  }

  return Map<String, dynamic>.unmodifiable({
    for (final key in keys)
      if (body?.containsKey(key) == true) key: freeze(selected(key)),
    if (alreadyExecuted &&
        completedCard is Map &&
        completedCard['kind'] == 'action-card' &&
        completedCard['state'] == 'executed')
      'metadata': freeze(completedCard),
    if (status == 404 &&
        body?['code'] == 'history_limited' &&
        body?['canonicalTarget'] is Map)
      'canonicalTarget': freeze({
        for (final key in const [
          'kind',
          'channelId',
          'threadChannelId',
          'threadParentMessageId',
          'messageId',
        ])
          if (body!['canonicalTarget'][key] is String)
            key: body['canonicalTarget'][key],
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
    for (final callback in callbacks) {
      callback();
    }
  }

  /// Runs [callback] when this is cancelled (at once when it already is):
  /// a transfer derived from this one is cancelled together with it.
  void whenCancelled(void Function() callback) {
    if (cancelled) {
      callback();
    } else {
      _onCancelled.add(callback);
    }
  }

  /// For a transfer the client does not send itself (a presigned storage PUT).
  CancelToken get cancelToken => _token;
}

/// [RaftClient.emitSocketEventWithAck] got no acknowledgement: `not_connected`,
/// `stale` (the connection or account changed) or `timeout`.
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

  /// Set only when the server sent the event with an acknowledgement
  /// (socket.io `emit(..., callback)`, e.g. `notification:desktop` to a
  /// desktop that reports `ackAlerts`). Calling it sends [data] back to the
  /// server once; later calls are ignored. Null for every other event.
  final void Function(Object? data)? ack;

  /// The event socket.io's `onAny` hands over. An event sent with an ack
  /// arrives as `(name, [payload, ackFn])` (or `(name, ackFn)` without a
  /// payload): the payload is unwrapped and the callback kept as [ack]. Any
  /// other shape (no ack) is passed through unchanged.
  factory RaftEvent.fromSocket(String name, [dynamic data]) {
    if (data is Function) {
      return RaftEvent(name, null, ack: _socketAck(data));
    }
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
    // Every Dio interceptor costs the request an event-loop turn, so the
    // counter is attached only when a tool or test asked for it before the
    // client was built.
    if (RequestMeter.instance.enabled) {
      http.interceptors.add(RequestMeter.instance.interceptor());
    }
  }

  /// Waits between background attempts to confirm a session the server could
  /// not be asked about (network down, 5xx, a proxy's 4xx). The last entry
  /// repeats. An empty list disables automatic retries.
  static const defaultRecoveryBackoff = <Duration>[
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];
  static const _refreshCooldown = Duration(seconds: 3);

  /// 429 answers a request waits out (honouring `Retry-After`) before the
  /// caller sees the error.
  static const rateLimitRetries = 2;

  /// Reads served from RisingWave that Web retries once when the server
  /// answers 503 `rw_overloaded` (Web `getWithRwOverloadRetry`).
  static const rwOverloadRetriedPaths = {
    '/channels/unread',
    '/channels/inbox',
    '/channels/threads/followed',
    '/servers/unread-summary',
  };
  static const rwOverloadDefaultRetryAfter = Duration(seconds: 2);
  static const rwOverloadMaxRetryAfter = Duration(seconds: 10);
  final Map<String, ({Future<dynamic> flight, DateTime at})> _singleFlight = {};
  final _getCache = _GetCache();

  /// A read already in flight is joined only while it is this young: one that
  /// has stalled longer is not shared with a fresh attempt (a retry must not
  /// wait on the stall it is retrying).
  Duration singleFlightWindow = const Duration(seconds: 4);

  /// Admission control for the server's rate-limited routes.
  final RateLimitGovernor governor;
  final Future<void> Function(Duration) _sleep;

  /// GETs answered from an identical request already in flight.
  int singleFlightJoins = 0;
  int rateLimitRetriesSent = 0;
  static const _proactiveRefreshSpacing = Duration(seconds: 60);

  final String origin;
  final String clientKind;
  final SessionStore sessionStore;
  final SharedSessionAuthority? sharedSessionAuthority;
  StreamSubscription<SharedSessionSnapshot?>? _sharedSubscription;
  SharedSessionSnapshot? _sharedSnapshot;
  bool _sharedRevoked = false;

  /// Receives a structured, token-free record of every sign-out and every
  /// credential failure that kept the session.
  final SessionAuditSink? auditSink;

  /// A background guest must never sign the account out: when the server
  /// rejects its credentials it only stops; the foreground meets the same
  /// rejection on its own and ends the session with the user in front of it.
  final bool allowSessionEnd;

  /// The device's IANA timezone, reported once per signed-in account when the
  /// server exposes the observation fields (Web `reportBrowserTimezoneObservation`).
  /// Null disables the report.
  final Future<String?> Function()? timezoneProbe;
  String? _timezoneReportedFor;
  final List<Duration> recoveryBackoff;
  final Dio http;
  Session? _session;
  RaftRecord? _user;
  RaftRecord? get user => _user;
  set user(RaftRecord? next) {
    final principalChanged = _user?.id != next?.id;
    _user = next;
    if (principalChanged) {
      _getCache.clear();
      _workspaceEnded();
    }
  }

  /// Server v1.24 enterprise SSO enforcement: a Server that requires its
  /// single sign-on refuses every request of this session with 403
  /// `SSO_REQUIRED` (and the socket handshake with `SSO_REQUIRED`). Web sends
  /// the person to that Server's SSO sign-in (utils/ssoSignIn.ts); this
  /// client has no SSO sign-in, so it records the server's sentence here and
  /// emits `auth:sso-required` once for the app to say so and offer signing
  /// out (the one route the server still accepts).
  String? ssoRequired;
  static const ssoRequiredText =
      'Your organization requires you to sign in with its single sign-on.';

  void _noteSsoRequired(String message) {
    if (ssoRequired != null) return;
    ssoRequired = message.isEmpty ? ssoRequiredText : message;
    _audit('sso_required', 'refused');
    _emit(RaftEvent('auth:sso-required', {'message': ssoRequired}));
  }

  /// A scheduled account deletion (403 `account_deletion_pending`): the app
  /// shows its own page in place of the shell. See account_deletion.dart.
  final accountDeletion = AccountDeletionGate();

  void _accountDeletionChanged() {
    // The socket is refused too; don't let it keep reconnecting behind the page.
    if (accountDeletion.active) suspendConnection();
    _emit(const RaftEvent(accountDeletionEventName, null));
  }

  String? _serverId;
  String? get serverId => _serverId;
  set serverId(String? next) {
    if (next == _serverId) return;
    _serverId = next;
    _getCache.clear();
    _workspaceEnded();
  }

  int _workspaceEpoch = 0;
  int get _generation => _workspaceEpoch;
  set _generation(int next) {
    _workspaceEpoch = next;
    _workspaceEnded();
  }

  int _authenticationEpoch = 0;
  int get _authenticationGeneration => _authenticationEpoch;
  set _authenticationGeneration(int next) {
    _getCache.clear();
    _authenticationEpoch = next;
    _workspaceEnded();
  }

  final _dictationSessions = <RaftDictationSession>{};
  final _workspaceEnding = <void Function()>{};

  /// Runs [callback] once, as the workspace it was registered in ends: the
  /// server, the person signed in or [generation] changes (a server switch,
  /// a sign-in or sign-out, this client disposed), when dictation ends too.
  /// Returns the function that stops it.
  void Function() whenWorkspaceEnds(void Function() callback) {
    _workspaceEnding.add(callback);
    return () => _workspaceEnding.remove(callback);
  }

  void _workspaceEnded() {
    for (final session in _dictationSessions.toList()) {
      unawaited(session.cancel());
    }
    _runOnce(_workspaceEnding);
  }

  int get generation => _generation;

  static final _messageHistoryPath = RegExp(
    r'^/messages/(?:channel/[^/?]+|context/[^/?]+|sync)(?:\?|$)',
  );
  int? _messageProgressGeneration;

  /// A request that can advance the message cursor has started in this
  /// workspace generation. A later socket horizon cannot precede that request.
  bool get messageProgressRequested =>
      _messageProgressGeneration == _generation;

  /// Account authority lifetime, independent of the selected workspace.
  int get authenticationGeneration => _authenticationGeneration;
  bool get signedIn => _session != null;
  io.Socket? _socket;
  Future<void>? _refreshing;
  Timer? _authRetry;
  Future<void> _persistence = Future<void>.value();
  // Session writes queued or running. [dispose] waits for them only while this
  // is non-zero: awaiting an already completed [_persistence] adds nothing in
  // production, but in a widget test (client created in the FakeAsync zone) the
  // continuation is a microtask of that zone and a tear-down that awaits
  // `dispose()` would never resume.
  int _persisting = 0;
  Future<void>? _credentialsReady;
  Future<void>? _disposing;
  bool _closed = false;
  final _events = StreamController<RaftEvent>.broadcast();
  Stream<RaftEvent> get events => _events.stream;
  bool get connected => _socket?.connected ?? false;

  /// The id the server knows this connection by (socket.io `socket.id`),
  /// or null while it is not connected. `POST /notifications/test` names the
  /// desktop socket to deliver to with it.
  String? get socketId {
    final socket = _socket;
    return socket != null && socket.connected ? socket.id : null;
  }

  /// Sends [event] with [payload] on the live connection (for example
  /// `presence:activity`). Never queued: false, and nothing is sent, while
  /// the socket is not connected; the caller re-sends on the next
  /// `connected` event.
  bool emitSocketEvent(String event, [Object? payload]) {
    final socket = _socket;
    if (_closed || socket == null || !socket.connected) return false;
    socket.emit(event, payload);
    return true;
  }

  /// Sends [event] with [payload] and waits for the server's acknowledgement
  /// (socket.io `emitWithAck`, Web `socket.timeout(ms).emitWithAck(...)`):
  /// completes with the acknowledgement's data (its single argument, or the
  /// list of them). Throws [RaftSocketAckException] when the socket is not
  /// connected, the connection is replaced or closed before the answer, or
  /// no answer arrives within [timeout]. Never queued.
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

  bool restoredOffline = false;

  /// The session is kept but the server has not confirmed it recently
  /// (transient refresh/account-check failure). Cleared when it does.
  bool sessionDegraded = false;

  /// Why the last session ended, or null if none ended since [restore].
  SessionEndReason? lastEndReason;
  Timer? _recoveryTimer;
  Duration? _recoveryHint;
  int _recoveryAttempt = 0;
  int _socketRetries = 0;
  DateTime? _lastRotatedAt;
  ({DateTime at, RaftApiException error})? _refreshFailure;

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
    } catch (_) {
      // Diagnostics must never affect authentication.
    }
  }

  void _emit(RaftEvent event) {
    if (const {
      'account:updated',
      'auth:sso-required',
      accountDeletionEventName,
    }.contains(event.name)) {
      _getCache.clear();
    }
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

  /// Settles when the stored session restored by [restore] has been checked
  /// against `/auth/me` (accepted, offline, or ended).
  Future<void> get sessionValidated => _sessionValidated;
  Future<void> _sessionValidated = Future<void>.value();

  /// Restores the stored session. With [cachedFirst] and a session that
  /// carries the last accepted account record, [user] is that record at once
  /// so the app can paint its local cache without a network round trip; the
  /// account is then revalidated in the background. A changed record emits
  /// `account:updated` (the app fences a different principal), a rejected
  /// session ends with `session:ended`, and an unreachable server leaves the
  /// session in [restoredOffline].
  ///
  /// [credentialsReady] settles when a background guest holding the session
  /// has stopped (it never throws and is bounded by the caller). Display,
  /// requests and the socket do not wait for it. Credential rotation and
  /// stored-session writes do, and then continue from the latest stored record.
  /// [onLocalSession] reports whether an accepted local account is available,
  /// before waiting for ownership or the network.
  Future<bool> restore({
    bool cachedFirst = false,
    Future<void>? credentialsReady,
    void Function(bool cached)? onLocalSession,
  }) async {
    if (sharedSessionAuthority != null) {
      return _restoreSharedSession(cachedFirst, onLocalSession);
    }
    final authentication = ++_authenticationGeneration;
    _generation++;
    lastEndReason = null;
    final Session? stored;
    try {
      stored = await sessionStore.read(origin);
    } catch (e) {
      // Not "no stored credentials": the Keystore/Keychain failed or the
      // record is unreadable. Nothing is deleted; the caller retries.
      _audit(
        'restore_failed',
        'storage_read',
        detail: e.runtimeType.toString(),
      );
      throw SessionRestoreException(
        SessionRestoreFailureKind.storage,
        cause: e,
      );
    }
    if (authentication != _authenticationGeneration || _closed) return false;
    _session = stored;
    if (credentialsReady == null) {
      _credentialsReady = null;
    } else {
      late final Future<void> handoff;
      handoff = _reloadOwnedCredentials(
        credentialsReady,
        authentication,
        stored,
        () {
          if (identical(_credentialsReady, handoff)) _credentialsReady = null;
        },
      );
      _credentialsReady = handoff;
    }
    final cached = cachedFirst && _session?.cachedUser != null;
    onLocalSession?.call(cached);
    if (cached) {
      user = RaftRecord(Map<String, dynamic>.from(_session!.cachedUser!));
      _sessionValidated = _validateRestoredSession(authentication);
      return true;
    }
    if (authentication != _authenticationGeneration ||
        _closed ||
        _session == null) {
      return false;
    }
    try {
      user = RaftRecord(Map<String, dynamic>.from(await get('/auth/me')));
      _reportTimezone();
      // A guest handoff may have replaced or removed the stored session.
      final s = _session;
      if (s == null || _closed || authentication != _authenticationGeneration) {
        return false;
      }
      _session = Session(
        accessToken: s.accessToken,
        refreshToken: s.refreshToken,
        installationId: s.installationId,
        refreshAttemptId: s.refreshAttemptId,
        cachedUser: user!.json,
      );
      // The credentials are accepted; a failed write only loses the cached
      // account record, never the session.
      final saved = _persist(_session).catchError((Object e) {
        _audit('store_error', 'write_failed', detail: e.runtimeType.toString());
      });
      if (_credentialsReady == null) {
        await saved;
      } else {
        // The write waits for the guest to stop; restore must not.
        unawaited(saved);
      }
    } catch (e) {
      final s = _session;
      if (s == null || _closed || authentication != _authenticationGeneration) {
        // Ended (a definitive rejection already signed out) or superseded.
        return false;
      }
      if (e is RaftApiException && accountDeletion.pending) {
        // Scheduled for deletion: every API but the deletion's own answers
        // 403, /auth/me too. The sign-in is good; the app shows the pending
        // page, which needs no account record.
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
        detail: e is RaftApiException ? null : e.runtimeType.toString(),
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

  // A background guest may rotate or reject the stored session while the UI
  // paints its cache and sends requests. Never rotate credentials or write the
  // initial snapshot until the guest has stopped and the latest complete
  // credential record is read.
  Future<void> _reloadOwnedCredentials(
    Future<void> ready,
    int authentication,
    Session? snapshot,
    void Function() clearReady,
  ) async {
    try {
      try {
        await ready;
      } catch (_) {
        // A failed handoff signal must not poison the session: carry on from
        // the stored record, which the fenced guest can no longer change.
      }
      if (_closed || authentication != _authenticationGeneration) return;
      final Session? latest;
      try {
        latest = await sessionStore.read(origin);
      } catch (e) {
        // A transient storage error must neither escape uncaught nor leave
        // _credentialsReady permanently rejected (blocking refresh/logout).
        _audit(
          'store_error',
          'handoff_read_failed',
          detail: e.runtimeType.toString(),
        );
        return;
      }
      if (_closed || authentication != _authenticationGeneration) return;
      final principal = snapshot?.cachedUser?['id'];
      if (latest == null && snapshot != null ||
          principal != null &&
              latest != null &&
              latest.cachedUser != null &&
              latest.cachedUser!['id'] != principal) {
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
        // Do not overwrite a different principal's newly stored session.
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
          ? Session(
              accessToken: latest.accessToken,
              refreshToken: latest.refreshToken,
              installationId: latest.installationId,
              refreshAttemptId: latest.refreshAttemptId,
              cachedUser: current.cachedUser,
            )
          : latest;
      _session = merged;
      clearReady();
      if (userUpdated) {
        unawaited(
          _persist(merged).catchError((Object e) {
            _audit(
              'store_error',
              'write_failed',
              detail: e.runtimeType.toString(),
            );
          }),
        );
      }
    } finally {
      clearReady();
    }
  }

  Future<void> _validateRestoredSession(int authentication) async {
    await _validateOnce(authentication);
  }

  /// One `/auth/me` check of the held session. True when the question is
  /// settled (accepted, or definitively rejected and signed out); false when
  /// the server could not answer, in which case the session is kept and a
  /// retry is scheduled.
  Future<bool> _validateOnce(int authentication) async {
    bool current() => !_closed && authentication == _authenticationGeneration;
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
      _session = Session(
        accessToken: s.accessToken,
        refreshToken: s.refreshToken,
        installationId: s.installationId,
        refreshAttemptId: s.refreshAttemptId,
        cachedUser: next.json,
      );
      // Validation (and what waits on it) must not wait for a guest to stop:
      // the write is applied once the handoff has settled.
      final saved = _persist(_session).catchError((Object _) {});
      if (_credentialsReady == null) await saved;
      if (changed && current()) {
        _emit(const RaftEvent('account:updated', null));
      }
      if (recovered && current()) {
        _audit('recovered', 'account_confirmed');
        _emit(const RaftEvent('session:recovered', null));
      }
      return true;
    } catch (e) {
      if (!current() || _session == null) return true;
      if (e is RaftApiException &&
          credentialVerdict(e) == SessionVerdict.endSession) {
        // The server said the account or session is gone (a failed refresh
        // already signed out above).
        await _endSession(
          SessionEndReason.accountRejected,
          e,
          endpoint: '/auth/me',
        );
        return true;
      }
      // Offline, 5xx, 429, a proxy's 4xx, a body that is not an account:
      // keep the cached account and its credentials, try again later.
      _audit(
        'session_kept',
        'account_check_failed',
        status: e is RaftApiException ? e.status : null,
        endpoint: '/auth/me',
        detail: e is RaftApiException ? null : e.runtimeType.toString(),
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
    // Many devices that lost the network together must not return together:
    // spread each wait by +-20 %. A server that said how long to wait
    // (Retry-After on a 429) is not asked earlier than that.
    delay = Duration(
      milliseconds:
          (delay.inMilliseconds * (0.8 + 0.4 * governor.random.nextDouble()))
              .round(),
    );
    final hint = _recoveryHint;
    _recoveryHint = null;
    if (hint != null && hint > delay) delay = hint;
    _recoveryAttempt++;
    final authentication = _authenticationGeneration;
    _recoveryTimer = Timer(delay, () {
      _recoveryTimer = null;
      if (_closed || authentication != _authenticationGeneration) return;
      unawaited(_validateOnce(authentication));
    });
  }

  /// Asks the server about a kept-but-unconfirmed session now (the app calls
  /// this on resume and from a manual retry). Settles true when confirmed or
  /// definitively rejected, false when the server still cannot answer.
  Future<bool> retrySession() async {
    if (_closed || _session == null) return true;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _refreshFailure = null;
    return _validateOnce(_authenticationGeneration);
  }

  /// [link] finishes a pending "sign in and connect": the password sign-in
  /// also connects the social provider, or fails without a session.
  Future<void> login(
    String email,
    String password, {
    AccountLinkContinuation? link,
  }) async {
    final authGeneration = ++_authenticationGeneration;
    final result = await request(
      'POST',
      '/auth/login',
      data: {
        'email': email,
        'password': password,
        if (link != null) 'pendingLinkToken': link.token,
      },
      authorized: false,
    );
    if (_closed || authGeneration != _authenticationGeneration) {
      throw const RaftApiException(
        'The authentication attempt is no longer active.',
      );
    }
    final challenge = SecondFactorChallenge.read(result);
    if (challenge != null) {
      throw SecondFactorRequired(challenge, email: email, link: link);
    }
    await _adoptSignIn(result, link);
  }

  /// The second step of a sign-in that answered [SecondFactorRequired]: an
  /// authenticator [code] or a [backupCode], or [recovery] to finish a ready
  /// email reset (the challenge lists `recovery`). Answers like the first step
  /// would have without two-step verification, so the session is adopted the
  /// same way (Web `verifySecondFactorSignIn`).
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
    final authGeneration = ++_authenticationGeneration;
    final result = await request(
      'POST',
      '/auth/second-factor/verify',
      data: {
        'challenge': pending.challenge.challenge,
        if (code != null) 'code': code,
        if (backupCode != null) 'backupCode': backupCode,
        if (recovery) 'recovery': true,
        if (pending.codeVerifier != null) 'codeVerifier': pending.codeVerifier,
      },
      authorized: false,
    );
    if (_closed || authGeneration != _authenticationGeneration) {
      throw const RaftApiException(
        'The authentication attempt is no longer active.',
      );
    }
    await _adoptSignIn(result, pending.link);
  }

  /// Marks this sign-in as having passed the second step for the next ten
  /// minutes, so a write refused with 403 `second_factor_step_up_required`
  /// can be sent again (Web `stepUpThisSignIn`).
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

  /// A sign-in answer with tokens becomes this client's session. An answer
  /// without them (a shape this client cannot read) fails the sign-in with a
  /// typed error instead of a cast error.
  Future<void> _adoptSignIn(
    dynamic result,
    AccountLinkContinuation? link,
  ) async {
    final unconfirmed = accountLinkNotCompleted(result, link);
    if (unconfirmed != null) throw unconfirmed;
    final session = result is Map ? Session.tryFromJson(result) : null;
    if (session == null || result['user'] is! Map) {
      throw const RaftApiException('Sign-in failed');
    }
    _session = session;
    user = RaftRecord(Map<String, dynamic>.from(result['user']));
    // Scheduled for deletion: the pending page before any boot request
    // answers 403 (Web `applyPasswordSignIn`).
    accountDeletion.noteSignIn(result['accountDeletion']);
    _generation++;
    await _persist(_session);
    _reportTimezone();
  }

  /// Registration requires the caller to collect explicit agreement first.
  Future<void> register(
    String email,
    String password, {
    required bool acceptTerms,
    String legalAcceptanceSource = 'signup',
    LegalVersions legal = LegalVersions.current,
    Uri? verificationReturnTo,
  }) async {
    if (!acceptTerms)
      throw const RaftApiException(
        'Accept the terms and privacy policy to create an account.',
      );
    final authGeneration = ++_authenticationGeneration;
    final landing = raftVerificationReturnPath(
      verificationReturnTo?.toString(),
    );
    final result = await request(
      'POST',
      '/auth/register',
      authorized: false,
      data: {
        'email': email,
        'password': password,
        'acceptTerms': true,
        'termsVersion': legal.termsVersion,
        'privacyVersion': legal.privacyVersion,
        'legalAcceptanceSource': legalAcceptanceSource,
        if (landing != null) 'returnTo': landing.toString(),
      },
    );
    if (_closed || authGeneration != _authenticationGeneration)
      throw const RaftApiException(
        'The authentication attempt is no longer active.',
      );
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
    final authGeneration = ++_authenticationGeneration;
    final result = await request(
      'POST',
      '/auth/mobile/oauth/complete',
      authorized: false,
      data: {
        'code': code,
        'codeVerifier': codeVerifier,
        if (link != null) 'pendingLinkToken': link.token,
        if (acceptTerms) 'acceptTerms': true,
        if (acceptTerms) 'termsVersion': legal.termsVersion,
        if (acceptTerms) 'privacyVersion': legal.privacyVersion,
        if (acceptTerms) 'legalAcceptanceSource': 'oauth',
      },
    );
    if (_closed || authGeneration != _authenticationGeneration)
      throw const RaftApiException(
        'The authentication attempt is no longer active.',
      );
    final challenge = SecondFactorChallenge.read(result);
    if (challenge != null) {
      throw SecondFactorRequired(
        challenge,
        codeVerifier: codeVerifier,
        link: link,
      );
    }
    await _adoptSignIn(result, link);
  }

  /// Signs out on the user's behalf and revokes the refresh token on the
  /// server. Involuntary sign-outs go through [_endSession] instead and never
  /// revoke: the server already said the credentials are dead, and revoking
  /// with a stale token would revoke the family a newer owner is using.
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
    // A requested deletion signed every sign-in out at the server: whatever
    // still asks gets a 401, which must not replace the confirmation with the
    // sign-in page. OK signs out.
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

  final _sessionEnding = <void Function()>{};

  /// Runs [callback] once, as this session starts to end (signed out, or this
  /// client disposed), before its credentials are cleared, so a write it
  /// still owes can go with them ([requestLeaving]; Web sends the message
  /// deletes waiting for their Undo before a sign-out clears the token).
  /// Returns the function that stops it.
  void Function() whenSessionEnds(void Function() callback) {
    _sessionEnding.add(callback);
    return () => _sessionEnding.remove(callback);
  }

  /// Runs the [whenSessionEnds] callbacks before the credentials are cleared,
  /// each once: a sign-out that retires a shared session reaches this twice,
  /// and a sign-out followed by dispose again.
  void _endingSession() => _runOnce(_sessionEnding);

  static void _runOnce(Set<void Function()> callbacks) {
    final running = [...callbacks];
    callbacks.clear();
    for (final callback in running) {
      try {
        callback();
      } catch (error, stack) {
        // Reported, and the sign-out or switch goes on.
        Zone.current.handleUncaughtError(error, stack);
      }
    }
  }

  Future<void> _signOut({
    Future<Session?>? revocationSession,
    required bool revoke,
  }) async {
    _endingSession();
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
    Session? revoked = old;
    if (revocationSession == null) {
      if (revoke) {
        await _persist(null);
      } else {
        // The credentials are already dead; a storage failure must not keep
        // the signed-out state from reaching the app.
        await _persist(null).catchError((Object e) {
          _audit(
            'store_error',
            'clear_failed',
            detail: e.runtimeType.toString(),
          );
        });
      }
    } else {
      // Attach both waits immediately: a failed handoff must not leave an
      // unobserved persistence or revocation-record failure.
      revoked = (await Future.wait<Session?>([
        revocationSession,
        _persist(null).then((_) => null),
      ])).first;
    }
    Future<dynamic>? revocation;
    if (revoke && revoked != null) {
      revocation = request(
        'POST',
        '/auth/logout',
        data: {'refreshToken': revoked.refreshToken},
        authorized: false,
      );
    }
    _emit(const RaftEvent('session:ended', null));
    if (revocation != null) {
      try {
        await revocation;
      } catch (_) {
        /* Local logout remains effective offline. */
      }
    }
  }

  void selectServer(String? id) {
    if (serverId == id) return;
    _generation++;
    serverId = id;
    _socket?.dispose();
    _socket = null;
  }

  /// A successful server exit can itself revoke its socket membership before
  /// the HTTP response arrives. Accept that acknowledgement for this exact
  /// server, while retaining the authentication-generation fence.
  Future<dynamic> exitServer(String id, {bool delete = false}) => request(
    delete ? 'DELETE' : 'POST',
    '/servers/$id${delete ? '' : '/leave'}',
    acceptServerExit: true,
  );

  /// Tells the server which timezone this device observes: background
  /// analytics enrichment, never a sign-in blocker. Older servers (no
  /// `firstObservedTimezone` on the account) are not asked.
  void _reportTimezone() {
    final probe = timezoneProbe, current = user;
    if (probe == null || current == null || _closed) return;
    if (!current.json.containsKey('firstObservedTimezone')) return;
    final id = current.id;
    if (_timezoneReportedFor == id) return;
    _timezoneReportedFor = id;
    unawaited(_postTimezone(probe, id));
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
        const keys = {
          'firstObservedTimezone',
          'firstObservedTimezoneAt',
          'lastObservedTimezone',
          'lastObservedTimezoneAt',
        };
        user = RaftRecord({
          ...current.json,
          for (final key in keys)
            if (result.containsKey(key)) key: result[key],
        });
      }
    } catch (_) {
      // Observation is analytics enrichment; the next account check retries.
      if (_timezoneReportedFor == id) _timezoneReportedFor = null;
    }
  }

  Future<void> reloadUser() async {
    if (sharedSessionAuthority case final authority?) {
      final next = await authority.synchronizeUser();
      if (!_acceptSharedSession(next))
        throw const RaftApiException.staleScope();
      return;
    }
    await _adoptUser(
      RaftRecord(Map<String, dynamic>.from(await get('/auth/me'))),
    );
  }

  /// Replaces the signed-in user with [json], the user an account route
  /// answered with (Web `useAuthStore.setState({ user: data })` after
  /// `PUT /auth/me/avatar-recipe`), without asking `/auth/me` again. Under a
  /// shared session the authority owns the user, so it is read back.
  Future<void> replaceUser(Map<String, dynamic> json) async {
    if (sharedSessionAuthority != null) return reloadUser();
    await _adoptUser(RaftRecord(Map<String, dynamic>.from(json)));
  }

  Future<void> _adoptUser(RaftRecord next) async {
    final s = _session;
    if (s == null) return;
    user = next;
    _session = Session(
      accessToken: s.accessToken,
      refreshToken: s.refreshToken,
      installationId: s.installationId,
      refreshAttemptId: s.refreshAttemptId,
      cachedUser: next.json,
    );
    await _persist(_session);
    _emit(const RaftEvent('account:updated', null));
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      request('GET', path, query: query);

  /// A retained response for immediate display under the current authority.
  /// Callers must still perform the normal read to revalidate it.
  Object? peekGet(String path, {Map<String, dynamic>? query}) {
    final entry = _retainedGet(_retainedKey(path, query));
    return entry == null ? null : _cloneJson(entry.data);
  }

  _GetKey? _retainedKey(String path, Map<String, dynamic>? query) {
    if (sharedSessionAuthority != null || Zone.current[_freshKey] == true) {
      return null;
    }
    return _getKey(path, query, currentRequestHeaders, workspaceScoped: true);
  }

  _GetEntry? _retainedGet(_GetKey? key) => key == null
      ? null
      : _getCache.peek(key, key.policy.age, governor.now(), stale: true);

  /// Publishes a retained display snapshot synchronously and then publishes
  /// the revalidated value only if it changed. The caller owns its UI lifetime.
  /// A failed refresh leaves transient/offline content in place. Authority
  /// failures still reach the caller so it can retire the displayed data.
  Future<void> observeGet(
    String path, {
    Map<String, dynamic>? query,
    required void Function(dynamic) onData,
    Future<dynamic> Function()? read,
  }) async {
    final authentication = _authenticationGeneration;
    final workspace = _generation;
    final key = _retainedKey(path, query);
    final prior = _retainedGet(key);
    final observation = _getCache.observe(key);
    try {
      if (prior != null) onData(_cloneJson(prior.data));
      final request = read ?? () => get(path, query: query);
      final current = prior == null
          ? await request()
          : await runBackground(() => runRevalidating(request));
      if (_closed ||
          _authenticationGeneration != authentication ||
          _generation != workspace) {
        throw const RaftApiException.staleScope();
      }
      if (observation?.invalidated != true &&
          (prior == null || !_equalReadJson(prior.data, current))) {
        onData(current);
      }
    } on RaftApiException catch (error) {
      final status = error.status;
      if (prior != null &&
          !error.staleScope &&
          (status == null || status == 408 || status == 429 || status >= 500)) {
        return;
      }
      rethrow;
    } finally {
      _getCache.unobserve(observation);
    }
  }

  /// Read an account-owned resource without attaching the active workspace.
  Future<dynamic> getForAccount(String path, {Map<String, dynamic>? query}) =>
      _request('GET', path, query: query, workspaceScoped: false);

  /// Signs out one other account session, or all others if [familyId] is null.
  /// A device reported lost also revokes the credentials it approved.
  Future<dynamic> revokeAccountDeviceSessions({
    String? familyId,
    required bool lostDevice,
  }) {
    final data = {'reason': lostDevice ? 'lost_device' : 'sign_out'};
    if (familyId == null) {
      return _accountRequest('POST', '/me/sessions/revoke-others', data: data);
    }
    return _accountRequest(
      'DELETE',
      '/me/sessions/${Uri.encodeComponent(familyId)}',
      data: data,
    );
  }

  /// A write to an account-owned resource, with no workspace attached: the
  /// person's own data export is theirs, not a server's, so a server switch
  /// while it is in flight must not fence it (Web sends no `X-Server-Id` on
  /// /me/data-exports).
  Future<dynamic> requestForAccount(
    String method,
    String path, {
    dynamic data,
    bool waitOut429 = true,
  }) => _request(
    method,
    path,
    data: data,
    workspaceScoped: false,
    waitOut429: waitOut429,
  );

  /// Read a picker directory without changing the active workspace. Authentication
  /// changes still fence the response and refresh/retry preserves this server.
  Future<dynamic> getForServer(
    String server,
    String path, {
    Map<String, dynamic>? query,
  }) => _request(
    'GET',
    path,
    query: query,
    workspaceScoped: false,
    headers: {'X-Server-Id': server},
  );

  /// A write addressed to [server] while the active workspace stays as it is
  /// (an install on a server the person picked, not the one they are in).
  Future<dynamic> postForServer(String server, String path, {dynamic data}) =>
      _request(
        'POST',
        path,
        data: data,
        workspaceScoped: false,
        headers: {'X-Server-Id': server},
      );

  /// Any write addressed to [server] while the active workspace stays as it
  /// is (Delete Account hands over, or archives an agent of, another server).
  Future<dynamic> requestForServer(
    String method,
    String server,
    String path, {
    dynamic data,
    bool waitOut429 = true,
  }) => _request(
    method,
    path,
    data: data,
    workspaceScoped: false,
    headers: {'X-Server-Id': server},
    waitOut429: waitOut429,
  );

  /// A write that goes as the session ends (Web's keepalive request): its
  /// token and server ([server], else the current one) are read now, so a
  /// sign-out that follows at once doesn't retire it, and nothing after it
  /// refreshes or retries it. Without a session it goes unauthorized and the
  /// server refuses it. [dispose] lets it finish first, for [leavingGrace].
  Future<dynamic> requestLeaving(String method, String path, {String? server}) {
    final token = _session?.accessToken, target = server ?? serverId;
    final sent = _request(
      method,
      path,
      authorized: false,
      workspaceScoped: false,
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'X-Server-Id': ?target,
      },
    );
    late final Future<void> settled;
    settled = sent
        .then<void>((_) {}, onError: (Object _) {})
        .whenComplete(() => _leaving.remove(settled));
    _leaving.add(settled);
    return sent;
  }

  /// How long [dispose] waits for writes sent by [requestLeaving] before it
  /// closes the connections under them.
  static const leavingGrace = Duration(seconds: 5);
  final _leaving = <Future<void>>{};

  Future<dynamic> post(String path, {dynamic data}) =>
      request('POST', path, data: data);

  /// [post] whose 429 comes back at once (see [_request]): a press the
  /// person repeats themselves.
  Future<dynamic> postNoWait(String path, {dynamic data}) =>
      _request('POST', path, data: data, waitOut429: false);

  /// [waitOut429] false: a 429 comes back at once (see [_request]).
  Future<dynamic> patch(String path, {dynamic data, bool waitOut429 = true}) =>
      waitOut429
      ? request('PATCH', path, data: data)
      : _request('PATCH', path, data: data, waitOut429: false);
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

  /// An account-level request: fenced by the authentication generation only,
  /// so a concurrent server switch does not retire it.
  Future<dynamic> _accountRequest(String method, String path, {Object? data}) =>
      _request(method, path, data: data, workspaceScoped: false);

  static const _priorityKey = #raftRequestPriority;

  /// The priority requests started in this zone carry (foreground unless
  /// inside [runBackground]).
  static RequestPriority get currentPriority =>
      Zone.current[_priorityKey] as RequestPriority? ??
      RequestPriority.foreground;

  /// The [ResponseType] the requests started in this zone ask for, when not
  /// JSON (bytes for [getBytes], a stream for [postStream]).
  static const _responseTypeKey = #raftResponseType;

  /// Requests started in this zone answer a redirect instead of following
  /// it ([getStream] follows it itself).
  static const _ownRedirectsKey = #raftOwnRedirects;

  /// An authenticated read of a binary response (an image the server holds
  /// behind the session, not behind a signed link). Failures are the usual
  /// [RaftApiException]s; the error body is not decoded.
  Future<Uint8List> getBytes(String path) => _readBytes(() => get(path));

  Future<Uint8List> getPublicBytes(String path) =>
      _readBytes(() => request('GET', path, authorized: false));

  /// A write whose answer may be a large file: the answer comes as a stream,
  /// read as it arrives and never held whole, with no limit on how long it
  /// may take (a data export part is up to 1 GiB). [cancellation] stops it,
  /// also while it is being read. The answer's own headers say what it is.
  /// [forServer] attaches that server's `X-Server-Id`; without it the write
  /// carries no workspace. A refusal is the usual [RaftApiException].
  Future<ResponseBody> postStream(
    String path, {
    dynamic data,
    String? forServer,
    bool waitOut429 = true,
    UploadCancellation? cancellation,
  }) => _stream(
    () => _request(
      'POST',
      path,
      data: data,
      workspaceScoped: false,
      headers: forServer == null ? null : {'X-Server-Id': forServer},
      waitOut429: waitOut429,
      cancellation: cancellation,
      receiveTimeout: Duration.zero,
    ),
    cancellation,
  );

  /// An authenticated read whose answer may be a large file (an Artifact's
  /// file): the answer comes as a stream with its status and headers, never
  /// held whole. [headers] go with the request, so a download can ask for
  /// the rest of a file (`Range`) and see a 206. [cancellation] stops it,
  /// also while it is being read; a stall of [receiveTimeout] fails it. A
  /// refusal (a 416 included) is the usual [RaftApiException].
  ///
  /// A redirect within the Raft origin is followed with the session; one to
  /// another origin (presigned storage) is followed with [headers] only, so
  /// neither the access token nor `X-Server-Id` leaves the Raft origin.
  Future<ResponseBody> getStream(
    String path, {
    Map<String, String>? headers,
    UploadCancellation? cancellation,
    Duration receiveTimeout = const Duration(seconds: 45),
  }) async {
    final raft = Uri.parse(origin);
    var target = path;
    for (var hop = 0; ; hop++) {
      final answer = await _stream(
        () => runZoned(
          () => _request(
            'GET',
            target,
            headers: headers,
            cancellation: cancellation,
            receiveTimeout: receiveTimeout,
          ),
          zoneValues: {_ownRedirectsKey: true},
        ),
        cancellation,
      );
      final location = answer.headers['location']?.firstOrNull;
      if (answer.statusCode < 300 || answer.statusCode >= 400) return answer;
      unawaited(answer.stream.listen(null).cancel());
      if (location == null || hop >= 4) {
        throw RaftApiException.response(
          'The request failed. Try again.',
          status: answer.statusCode,
        );
      }
      final api = http.options.baseUrl;
      final from = Uri.parse(target.startsWith('/') ? '$api$target' : target);
      final next = from.resolve(location);
      if (!next.isScheme('http') && !next.isScheme('https')) {
        throw RaftApiException.response(
          'The request failed. Try again.',
          status: answer.statusCode,
        );
      }
      if (next.scheme != raft.scheme ||
          next.host != raft.host ||
          next.port != raft.port) {
        return _stream(
          () async => (await http.getUri<ResponseBody>(
            next,
            cancelToken: cancellation?._token,
            options: Options(
              headers: headers,
              receiveTimeout: receiveTimeout,
              responseType: ResponseType.stream,
            ),
          )).data,
          cancellation,
        );
      }
      final address = next.toString();
      target = address.startsWith('$api/')
          ? address.substring(api.length)
          : address;
    }
  }

  Future<ResponseBody> _stream(
    Future<dynamic> Function() send,
    UploadCancellation? cancellation,
  ) async {
    final result = await runZoned(
      send,
      zoneValues: {_responseTypeKey: ResponseType.stream},
    );
    if (result is! ResponseBody) {
      throw const RaftApiException('The server did not return a file.');
    }
    final subscription = cancellation;
    if (subscription == null) return result;
    // Stopped while the answer is still coming: end the stream there, so
    // the rest is not fetched for nobody.
    final source = result.stream;
    late final StreamController<Uint8List> out;
    StreamSubscription<Uint8List>? reading;
    out = StreamController<Uint8List>(
      onListen: () => reading = source.listen(
        out.add,
        onError: out.addError,
        onDone: out.close,
      ),
      onPause: () => reading?.pause(),
      onResume: () => reading?.resume(),
      onCancel: () => reading?.cancel(),
    );
    subscription.whenCancelled(() {
      unawaited(reading?.cancel());
      if (!out.isClosed) {
        out.addError(const RaftApiException('The download was stopped.'));
        unawaited(out.close());
      }
    });
    return ResponseBody(
      out.stream,
      result.statusCode,
      headers: result.headers,
      statusMessage: result.statusMessage,
      isRedirect: result.isRedirect,
    );
  }

  Future<Uint8List> _readBytes(Future<dynamic> Function() read) async {
    final result = await runZoned(
      read,
      zoneValues: {_responseTypeKey: ResponseType.bytes},
    );
    if (result is Uint8List) return result;
    if (result is List<int>) return Uint8List.fromList(result);
    throw const RaftApiException('The server did not return a file.');
  }

  static const _headersKey = #raftRequestHeaders;

  /// Runs [body] so that every request it starts carries [headers] (an
  /// explicit `headers:` argument of the request wins). For per-surface
  /// headers such as `Accept-Language` on the runtime form reads; subclasses
  /// and fakes of the client need no change.
  static T runWithHeaders<T>(Map<String, String> headers, T Function() body) =>
      runZoned(
        body,
        zoneValues: {
          _headersKey: {...currentRequestHeaders, ...headers},
        },
      );

  /// The headers [runWithHeaders] applies to requests started right here.
  static Map<String, String> get currentRequestHeaders =>
      Zone.current[_headersKey] as Map<String, String>? ?? const {};

  static const _sharedKey = #raftSharedReads;
  static const _freshKey = #raftFreshRead;
  static const _revalidateKey = #raftRevalidateRead;

  /// Permission checks and sync reconciliation explicitly requiring a
  /// current server decision bypass response reuse and in-flight joining.
  static T runFresh<T>(T Function() body) =>
      runZoned(body, zoneValues: {_freshKey: true});

  static T runRevalidating<T>(T Function() body) =>
      runZoned(body, zoneValues: {_revalidateKey: true});

  /// Runs [body] so that identical GETs started inside it while one is in
  /// flight (same path, query, server, principal and credentials, started
  /// less than [singleFlightWindow] ago) share one HTTP request. For reads
  /// that do not depend on anything the caller fences on; a write sent in
  /// between ends the sharing (read-after-write).
  static T runShared<T>(T Function() body) =>
      runZoned(body, zoneValues: {_sharedKey: true});

  /// Runs [body] so that every request it starts is background work:
  /// prefetch, warming, periodic polls and post-reconnect refreshes. They
  /// yield to the user's own requests when a rate limit is near and are never
  /// retried after a 429. Subclasses and fakes of the client need no change.
  static T runBackground<T>(T Function() body) =>
      runZoned(body, zoneValues: {_priorityKey: RequestPriority.background});

  _GetKey? _getKey(
    String path,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers, {
    required bool workspaceScoped,
  }) {
    final principal = user?.id;
    if (_closed ||
        _session == null ||
        principal == null ||
        principal.isEmpty ||
        ssoRequired != null ||
        accountDeletion.active ||
        Zone.current[_responseTypeKey] != null ||
        !path.startsWith('/') ||
        path.startsWith('//')) {
      return null;
    }
    final supplied = {
      for (final header in {...http.options.headers, ...?headers}.entries)
        header.key.toLowerCase(): header.value,
    };
    if (supplied.keys.any(
      (name) => !const {
        'content-type',
        'accept-language',
        'x-server-id',
      }.contains(name),
    )) {
      return null;
    }
    final url = Options(method: 'GET')
        .compose(http.options, path, queryParameters: query)
        .uri;
    if (url.origin != Uri.parse(origin).origin ||
        url.pathSegments.any(
          (part) => part.contains('/') || part.contains('\\') || part.isEmpty,
        )) {
      return null;
    }
    final policy = _getPolicy(url);
    if (policy == null) return null;
    return (
      principal: principal,
      server: _readServer(headers, workspaceScoped),
      method: 'GET',
      url: url,
      language: supplied['accept-language']?.toString(),
      workspaceScoped: workspaceScoped,
      policy: policy,
    );
  }

  String? _readServer(Map<String, dynamic>? headers, bool workspaceScoped) {
    if (workspaceScoped && serverId != null) return serverId;
    return _serverHeader(headers) ?? _serverHeader(http.options.headers);
  }

  static String? _serverHeader(Map<String, dynamic>? headers) {
    if (headers == null) return null;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'x-server-id') {
        return entry.value?.toString();
      }
    }
    return null;
  }

  bool Function(_GetKey) _affectedReads(String? server, _ReadEffect effect) =>
      (key) =>
          (server == null || key.server == null || key.server == server) &&
          effect(key.policy);

  void _invalidateReads(String? server, _ReadEffect effect) =>
      _getCache.invalidate(_affectedReads(server, effect));

  /// Also used for events recovered by a replay transport. Call before
  /// publishing the event to presentation listeners.
  void invalidateReadsForEvent(RaftEvent event) {
    final effect = _realtimeEffect(event);
    final namedServer = _readId(event.payload, 'serverId');
    _invalidateReads(serverId, effect);
    if (namedServer != null && namedServer != serverId) {
      _invalidateReads(namedServer, effect);
    }
  }

  void invalidateServerReads(String server) {
    _invalidateReads(server, _allReads);
    _singleFlight.clear();
  }

  void invalidateChannelRosterReads(String channel) {
    _invalidateReads(
      serverId,
      (policy) =>
          policy.family == _ReadFamily.roster && policy.channel == channel,
    );
  }

  void checkServerReadAuthority(RaftRecord? previous, RaftRecord? next) {
    if (previous != null &&
        (next?.id != previous.id ||
            next?.string('role') != previous.string('role'))) {
      invalidateServerReads(previous.id);
    }
  }

  /// Admission, single-flight and the 429 wait around [_send].
  ///
  /// * Identical GETs in flight at the same moment (same path, query, server
  ///   and credentials) share one HTTP request; every extra caller receives
  ///   its own copy of the decoded body.
  /// * The server's rate-limited routes are paced by [governor]; a background
  ///   request that would have to wait is refused at once.
  /// * A 429 is answered by waiting `Retry-After` (plus jitter) and asking
  ///   again, at most [rateLimitRetries] times and never longer than the
  ///   governor's `maxWait`; after that the caller sees a
  ///   [RaftApiException] with `rateLimited` and `retryAfter`. A route whose
  ///   429 is a refusal to show rather than a pace to wait out passes
  ///   [waitOut429] false and sees it at once. A 429 never ends a session.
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
    bool waitOut429 = true,
    RequestPriority? priority,
  }) {
    final level = priority ?? RaftClient.currentPriority;
    final scoped = currentRequestHeaders;
    if (scoped.isNotEmpty) headers = {...scoped, ...?headers};
    // Runtime-form reads and create/save advertise the client capabilities
    // (Web `runtimeFormV2ClientCapabilityParams`): one place for create and edit.
    query = runtimeFormRequestQuery(method, path, data, query);
    Future<dynamic> transmit([void Function(Response<dynamic>)? onResponse]) =>
        _sendPaced(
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
          workspaceScoped: workspaceScoped,
          waitOut429: waitOut429,
          priority: level,
          onResponse: onResponse,
        );
    Future<T> withSession<T>(Future<T> Function() run) {
      if (!authorized || sharedSessionAuthority == null) return run();
      final authentication = _authenticationGeneration, workspace = _generation;
      return _ensureSharedSession().then((_) {
        if (authentication != _authenticationGeneration ||
            workspaceScoped && workspace != _generation) {
          throw const RaftApiException.staleScope();
        }
        return run();
      });
    }

    Future<dynamic> send([void Function(Response<dynamic>)? onResponse]) =>
        withSession(() => transmit(onResponse));

    final ordinaryGet =
        method == 'GET' &&
        data == null &&
        cancellation == null &&
        onSendProgress == null &&
        receiveTimeout == null &&
        !retried;
    final readKey = ordinaryGet && authorized
        ? _getKey(path, query, headers, workspaceScoped: workspaceScoped)
        : null;
    if (readKey != null) {
      if (Zone.current[_freshKey] == true) {
        _getCache.invalidate((key) => key == readKey);
        return send();
      }
      return withSession(() {
        final cached = Zone.current[_revalidateKey] == true
            ? null
            : _getCache.peek(readKey, readKey.policy.age, governor.now());
        if (cached != null) return Future.value(_cloneJson(cached.data));
        return _getCache.fetch(
          readKey,
          governor.now,
          singleFlightWindow,
          transmit,
          () => singleFlightJoins++,
        );
      });
    }

    // Identical reads share one request only where the caller says it is
    // safe ([runShared]): the client cannot see the caller's authority (role,
    // channel membership, ...), and a read started after such a change must
    // not be answered by one started before it.
    final shared =
        ordinaryGet &&
        Zone.current[_freshKey] != true &&
        Zone.current[_sharedKey] == true;
    if (!shared) {
      if (method == 'GET') return send();
      // Read-after-write: a read started once a write has been sent must not
      // join a read that began before it (it would return the old state).
      _singleFlight.clear();
      if (!authorized ||
          !const {'POST', 'PUT', 'PATCH', 'DELETE'}.contains(method)) {
        return send().whenComplete(_singleFlight.clear);
      }
      final affected = _affectedReads(
        _readServer(headers, workspaceScoped),
        _writeEffect(Uri.parse(path), data),
      );
      final finishWrite = _getCache.beginWrite(affected);
      return send((response) {
        final status = response.statusCode;
        if (status != null && status >= 200 && status < 300) {
          _getCache.invalidate(affected);
        }
      }).whenComplete(() {
        finishWrite();
        _singleFlight.clear();
      });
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
    late final Future<dynamic> flight;
    flight = send();
    _singleFlight[key] = (flight: flight, at: governor.now());
    // Whoever started it observes the error; joiners get their own copy of it
    // through [pending.then] above, so the entry must never go unhandled.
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
    bool waitOut429 = true,
    RequestPriority priority = RequestPriority.foreground,
    void Function(Response<dynamic>)? onResponse,
  }) async {
    final limits = ServerRateLimits.forRequest(method, path);
    final authentication = _authenticationGeneration;
    final workspace = workspaceScoped ? _generation : 0;
    // Credential and session endpoints are answered at once (the person typing
    // decides to retry; the session check has its own recovery timer, which
    // honours Retry-After); nothing else waits behind a closed account bucket.
    final waits = authorized && !path.startsWith('/auth/');
    var overloadRetried = false;
    for (var attempt = 0; ; attempt++) {
      try {
        if (limits.isNotEmpty) {
          if (cancellation?.cancelled == true) {
            throw const RaftApiException('The request was cancelled.');
          }
          try {
            await governor.acquire(
              limits,
              waits ? priority : RequestPriority.background,
              cancelled: cancellation?._token.whenCancel,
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
          if (cancellation?.cancelled == true) {
            throw const RaftApiException('The request was cancelled.');
          }
          if (authorized &&
              (_closed ||
                  authentication != _authenticationGeneration ||
                  workspace != (workspaceScoped ? _generation : 0))) {
            throw const RaftApiException.staleScope();
          }
        }
        return await _send(
          method,
          path,
          data: data is FormData ? data.clone() : data,
          query: query,
          authorized: authorized,
          retried: retried,
          cancellation: cancellation,
          onSendProgress: onSendProgress,
          headers: headers,
          acceptServerExit: acceptServerExit,
          receiveTimeout: receiveTimeout,
          workspaceScoped: workspaceScoped,
          onResponse: onResponse,
        );
      } on RaftApiException catch (e) {
        final wait = e.retryAfter;
        if (!overloadRetried &&
            e.status == 503 &&
            wait != null &&
            method == 'GET' &&
            rwOverloadRetriedPaths.contains(path) &&
            cancellation?.cancelled != true) {
          // Web getWithRwOverloadRetry: these reads come from RisingWave. A
          // first load after a saturated pool has nothing to keep, so retry
          // once after the server's hint; more would add load while it is behind.
          overloadRetried = true;
          await _sleep(wait);
          if (_closed ||
              authentication != _authenticationGeneration ||
              workspace != (workspaceScoped ? _generation : 0)) {
            throw const RaftApiException.staleScope();
          }
          continue;
        }
        if (e.status != 429 ||
            !waits ||
            !waitOut429 ||
            wait == null ||
            attempt >= rateLimitRetries ||
            priority == RequestPriority.background ||
            wait > governor.maxWait ||
            cancellation?.cancelled == true) {
          rethrow;
        }
        rateLimitRetriesSent++;
        await _sleep(
          backoffDelay(attempt, hint: wait, random: governor.random),
        );
        if (_closed ||
            authentication != _authenticationGeneration ||
            workspace != (workspaceScoped ? _generation : 0)) {
          throw const RaftApiException.staleScope();
        }
      }
    }
  }

  static dynamic _cloneJson(dynamic value) {
    if (value is Map) {
      return <String, dynamic>{
        for (final e in value.entries) '${e.key}': _cloneJson(e.value),
      };
    }
    if (value is List) return [for (final e in value) _cloneJson(e)];
    return value;
  }

  /// One HTTP exchange: the credential fence, the access-token refresh and a
  /// single retry after it. Rate-limit admission, single-flight and the 429
  /// wait live in [_request], around this.
  Future<dynamic> _send(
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
    void Function(Response<dynamic>)? onResponse,
  }) async {
    final authentication = _authenticationGeneration;
    int generation() => workspaceScoped ? _generation : 0;
    final requestGeneration = generation();
    final exit =
        acceptServerExit &&
        serverId != null &&
        (method == 'DELETE' && path == '/servers/$serverId' ||
            method == 'POST' && path == '/servers/$serverId/leave');
    if (authorized) {
      // Never waits for another engine: the foreground owns the session. A
      // guest handoff only gates credential rotation (see [refresh]).
      if (_closed ||
          authentication != _authenticationGeneration ||
          requestGeneration != generation()) {
        throw const RaftApiException.staleScope();
      }
    }
    final sentAccessToken = authorized ? _session?.accessToken : null;
    final requestHeaders = <String, dynamic>{
      ...?headers,
      if (authorized && _session != null)
        'Authorization': 'Bearer ${_session!.accessToken}',
      if (authorized && workspaceScoped && serverId != null)
        'X-Server-Id': serverId,
    };
    if (authorized &&
        workspaceScoped &&
        !messageProgressRequested &&
        (method == 'GET' && _messageHistoryPath.hasMatch(path) ||
            method == 'POST' && path == '/v2/messages')) {
      _messageProgressGeneration = _generation;
    }
    try {
      // Evaluating this call hands a channel read to the adapter before the
      // await yields. Other requests keep Dio's own chain.
      final Response<dynamic> response =
          _channelReadStaysOnThisTurn(
            http,
            method,
            path,
            data: data,
            onSendProgress: onSendProgress,
          )
          ? await _dispatchChannelRead(
              http,
              method: method,
              path: path,
              data: data,
              query: query,
              headers: requestHeaders,
              receiveTimeout: receiveTimeout,
              cancelToken: cancellation?._token,
            )
          : await http.request<dynamic>(
              path,
              data: data,
              queryParameters: query,
              cancelToken: cancellation?._token,
              onSendProgress: onSendProgress,
              options: Options(
                method: method,
                receiveTimeout: receiveTimeout,
                headers: requestHeaders,
                responseType: Zone.current[_responseTypeKey] as ResponseType?,
                followRedirects: Zone.current[_ownRedirectsKey] == true
                    ? false
                    : null,
                validateStatus: Zone.current[_ownRedirectsKey] == true
                    ? (status) =>
                          status != null && status >= 200 && status < 400
                    : null,
              ),
            );
      governor.observe(
        ServerRateLimits.forRequest(method, path),
        response.headers,
      );
      if (authorized &&
          (authentication != _authenticationGeneration ||
              requestGeneration != generation() && !exit))
        throw const RaftApiException.staleScope(
          'The account or server changed. Try again.',
        );
      onResponse?.call(response);
      return response.data;
    } on DioException catch (e) {
      // A refusal to a streamed request arrives as a stream: read its (small)
      // body, so it is worded like any other refusal and the connection is
      // let go.
      final refused = e.response;
      if (refused != null && refused.data is ResponseBody) {
        refused.data = await _readUpTo(
          (refused.data as ResponseBody).stream,
          _refusalBodyLimit,
        );
      }
      if (authorized &&
          (authentication != _authenticationGeneration ||
              requestGeneration != generation() && !exit)) {
        throw const RaftApiException.staleScope(
          'The account or server changed. Try again.',
        );
      }
      if (e.response?.statusCode == 401 &&
          authorized &&
          !retried &&
          // A wrong password sent inline (POST /me/account/deletion) is a 401
          // about that password, not this sign-in: refreshing and resending
          // it would count the attempt twice (Web api/client.ts).
          !_passwordIncorrect(e.response?.data) &&
          (!path.startsWith('/auth/') || path == '/auth/me') &&
          _session != null) {
        if (requestGeneration != generation() ||
            authentication != _authenticationGeneration) {
          throw const RaftApiException.staleScope();
        }
        // Another caller may already have rotated the credentials while this
        // request was in flight: retry with them instead of rotating again.
        if (_session?.accessToken == sentAccessToken) {
          final recent = _refreshFailure;
          if (recent != null &&
              DateTime.now().difference(recent.at) < _refreshCooldown) {
            // The server just failed to answer a refresh: do not hammer it
            // with every request that meets an expired access token.
            throw recent.error;
          }
          await refresh();
        }
        if (requestGeneration != generation() ||
            authentication != _authenticationGeneration)
          throw const RaftApiException.staleScope();
        return _send(
          method,
          path,
          data: data is FormData ? data.clone() : data,
          query: query,
          retried: true,
          cancellation: cancellation,
          onSendProgress: onSendProgress,
          headers: headers,
          acceptServerExit: acceptServerExit,
          receiveTimeout: receiveTimeout,
          workspaceScoped: workspaceScoped,
          onResponse: onResponse,
        );
      }
      final body = _refusalBody(e.response?.data);
      final status = e.response?.statusCode;
      Duration? retryAfter;
      if (status == 429) {
        final asked = retryAfterOf(e.response?.headers, governor.now());
        if (_ownEditLimit(method, path, body)) {
          // Only the server's own wait: Web words one it didn't name as a
          // minute (useMessageEditor.tsx:254).
          retryAfter = asked;
        } else {
          // Every client request that meets a 429 closes that limiter for
          // the wait the server asked for, whoever sent it.
          retryAfter = asked ?? const Duration(seconds: 5);
          governor.limitedBy(
            ServerRateLimits.forRequest(method, path),
            retryAfter,
          );
        }
      } else {
        governor.observe(
          ServerRateLimits.forRequest(method, path),
          e.response?.headers,
        );
        if (status == 503 &&
            body is Map &&
            body['code'] == 'rw_overloaded' &&
            body['retryable'] == true) {
          // Web overloadRetry.rwOverloadRetryDelayMs: the server's hint, 2 s
          // when it sent none, never more than 10 s.
          final hint = retryAfterOf(e.response?.headers, governor.now());
          retryAfter = hint == null
              ? rwOverloadDefaultRetryAfter
              : hint > rwOverloadMaxRetryAfter
              ? rwOverloadMaxRetryAfter
              : hint;
        }
      }
      if (authorized &&
          status == 403 &&
          body is Map &&
          body['code'] == 'SSO_REQUIRED') {
        _noteSsoRequired('${body['error'] ?? ''}');
      }
      if (authorized) accountDeletion.noteRefusal(status, body);
      if (authorized &&
          status == 409 &&
          requestGeneration == generation() &&
          authentication == _authenticationGeneration &&
          body is Map &&
          (body['code'] == mcpLegacyWriteRetiredCode ||
              (body['code'] == null &&
                  body['error'] == mcpLegacyWriteRetiredCode))) {
        _emit(RaftEvent(mcpLegacyWriteRetiredEventName, {'path': path}));
      }
      throw RaftApiException.response(
        body is Map
            ? (body['error'] ?? body['message'] ?? 'Request failed').toString()
            : e.type == DioExceptionType.connectionError
            ? 'Cannot connect to the Raft server.'
            : 'The request failed. Try again.',
        status: status,
        body: body is Map ? body : null,
        retryAfter: retryAfter,
        connectionFailure:
            e.response == null &&
            switch (e.type) {
              DioExceptionType.connectionError ||
              DioExceptionType.connectionTimeout ||
              DioExceptionType.sendTimeout ||
              DioExceptionType.receiveTimeout ||
              DioExceptionType.badCertificate => true,
              _ => false,
            },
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
    final authentication = _authenticationGeneration;
    final before = _session;
    // Rotation is the only step that must not overlap a guest's rotation:
    // wait (bounded by the owner) until the guest has stopped, then continue
    // from the latest stored credentials and its pending refresh attempt.
    if (_credentialsReady != null) await _credentialsReady;
    if (_closed || authentication != _authenticationGeneration) {
      throw const RaftApiException('The account changed.');
    }
    final adopted = _session;
    if (before != null &&
        adopted != null &&
        adopted.accessToken != before.accessToken &&
        adopted.refreshAttemptId == null &&
        !_accessNeedsRefresh) {
      // The guest already rotated; the caller retries with its credentials.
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
    final authentication = _authenticationGeneration;
    final initial = _session;
    if (initial == null) {
      throw const RaftApiException('Sign in again.', status: 401);
    }
    var old = initial;
    bool stillCurrent(Session expected) =>
        !_closed &&
        authentication == _authenticationGeneration &&
        _sameCredentials(_session, expected);
    try {
      if (old.refreshAttemptId == null) {
        final withAttempt = old.withAttempt(
          'arf_${const Uuid().v4().replaceAll('-', '').substring(0, 16)}',
        );
        _session = withAttempt;
        old = withAttempt;
        await _persist(withAttempt);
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
      final access = value is Map ? value['accessToken'] : null;
      final refresh = value is Map ? value['refreshToken'] : null;
      if (access is! String ||
          access.isEmpty ||
          refresh is! String ||
          refresh.isEmpty) {
        // A 200 that is not a token pair (captive portal, proxy page).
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
      if (!_closed &&
          authentication == _authenticationGeneration &&
          _sameCredentials(_session, refreshed)) {
        _socket?.auth = _authenticateSocket;
        // Consumers may re-read accepted credentials only after rotation.
        // The event deliberately contains neither access nor refresh tokens.
        if (refreshed.accessToken != old.accessToken) {
          _emit(const RaftEvent('session:credentials-updated', null));
        }
      }
    } on RaftApiException catch (e) {
      if (!stillCurrent(old)) rethrow;
      if (credentialVerdict(e) == SessionVerdict.endSession) {
        // Another owner may have rotated the token first (single-use
        // rotation): adopt its record instead of treating that as rejection.
        if (await _adoptRotatedElsewhere(old, authentication)) return;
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
      // Storage or decoding failures while rotating never sign out.
      _audit(
        'session_kept',
        'refresh_local_error',
        endpoint: '/auth/refresh',
        detail: e.runtimeType.toString(),
      );
      rethrow;
    }
  }

  Future<bool> _adoptRotatedElsewhere(Session old, int authentication) async {
    final Session? latest;
    try {
      latest = await sessionStore.read(origin);
    } catch (_) {
      return false;
    }
    if (_closed ||
        authentication != _authenticationGeneration ||
        !_sameCredentials(_session, old)) {
      return false;
    }
    if (latest == null || latest.refreshToken == old.refreshToken) {
      return false;
    }
    final principal = old.cachedUser?['id'];
    final stored = latest.cachedUser?['id'];
    if (principal != null && stored != null && principal != stored) {
      return false;
    }
    final currentUser = _session?.cachedUser;
    final cachedUser = !identical(currentUser, old.cachedUser)
        ? currentUser
        : latest.cachedUser ?? currentUser;
    _session = Session(
      accessToken: latest.accessToken,
      refreshToken: latest.refreshToken,
      installationId: latest.installationId,
      refreshAttemptId: latest.refreshAttemptId,
      cachedUser: cachedUser,
    );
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

  /// The `sub` of the access token: the account it belongs to.
  String get _tokenSubject {
    try {
      final payload = jsonDecode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize(_session!.accessToken.split('.')[1]),
          ),
        ),
      );
      return payload['sub'] is String ? payload['sub'] as String : '';
    } catch (_) {
      return '';
    }
  }

  bool get _accessNeedsRefresh {
    try {
      final payload = jsonDecode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize(_session!.accessToken.split('.')[1]),
          ),
        ),
      );
      final exp = payload['exp'];
      return exp is num &&
          exp <= DateTime.now().millisecondsSinceEpoch / 1000 + 30;
    } catch (_) {
      return false;
    }
  }

  void _authenticateSocket(void Function(Map) callback) async {
    final generation = _generation;
    try {
      if (sharedSessionAuthority != null) await _ensureSharedSession();
      // A device clock that is ahead makes every token look expired: do not
      // rotate on each socket handshake because of it.
      final last = _lastRotatedAt;
      final recentlyRotated =
          last != null &&
          DateTime.now().difference(last) < _proactiveRefreshSpacing;
      if (_accessNeedsRefresh && !recentlyRotated) await refresh();
    } catch (_) {
      /* Retry policy keeps transient failures distinct from logout. */
    }
    if (_session != null && generation == _generation) callback(_socketAuth);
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
      if (epoch != _generation) return;
      final decoded = RaftEvent.fromSocket(event, payload);
      invalidateReadsForEvent(decoded);
      _emit(decoded);
    });
    socket.onConnect((_) {
      if (epoch != _generation) return;
      _getCache.clear();
      _socketRetries = 0;
      _emit(const RaftEvent('connected', null));
    });
    socket.onDisconnect((reason) {
      if (epoch != _generation) return;
      _emit(const RaftEvent('disconnected', null));
      // The server ended the connection (sign-out elsewhere, membership
      // change, restart): socket.io does not reconnect by itself. Connect
      // again; a revoked session is then told apart by the handshake, which
      // asks the refresh endpoint, not by this event.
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
      final lower = text.toLowerCase();
      if (text.contains('SSO_REQUIRED')) {
        // Refused until this session signs in with the Server's SSO: no
        // retry, the app says so (Web socketBridge connectRejected).
        _noteSsoRequired('');
        return;
      }
      if (lower.contains('token')) {
        // "Invalid or expired token" / "Invalid token type": ask the refresh
        // endpoint. Only its definitive answer can end the session.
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
        // "Authentication changed; reconnect required" / "Authentication
        // required": a reconnect re-reads the credentials.
        _audit('socket_auth', 'reconnect_required', detail: text);
        if (_session != null) _scheduleSocketRetry(socket, epoch);
      }
    });
    socket.io.on('reconnect_attempt', (_) {
      socket.auth = _authenticateSocket;
    });
    socket.connect();
  }

  /// Web `scheduleServerDisconnectReconnect`: a deploy drains every socket at
  /// once, so the first reconnect after a server-initiated disconnect is
  /// spread over 1-5 s (0.5x to 2.5x the first backoff step) instead of every
  /// client returning at the same instant.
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

  void resume(BigInt seq) {
    _emitResume({'lastSeq': seq.toInt()});
  }

  /// `sync:resume` of a round's first resume (server v1.24 syncResume.ts):
  /// [sinceHorizon] is the `horizon` the previous round's answer carried, so
  /// the server also sends messages that committed late behind it. Without a
  /// horizon it is the plain [resume].
  void resumeSince(BigInt seq, String? sinceHorizon) {
    if (sinceHorizon == null) return resume(seq);
    _emitResume({'lastSeq': seq.toInt(), 'sinceHorizon': sinceHorizon});
  }

  void _emitResume(Map<String, Object> payload) {
    final socket = _socket;
    if (socket == null) return;
    _messageProgressGeneration = _generation;
    socket.emit('sync:resume', payload);
  }

  /// Pause the live transport while preserving credentials and history.
  void suspendConnection() {
    _authRetry?.cancel();
    _socket?.disconnect();
  }

  void recoverConnection(BigInt seq) {
    if (connected) {
      resume(seq);
    } else {
      connect();
    }
  }

  void joinChannel(String channelId) =>
      _socket?.emit('join:channel', channelId);

  /// Web ThreadPanel: a closed thread leaves its room.
  void leaveChannel(String channelId) =>
      _socket?.emit('leave:channel', channelId);

  /// This deployment's client config ([RaftClientConfig]). Read without
  /// credentials or a server; any failure (an older server's 404, a timeout,
  /// an odd answer) is [RaftClientConfig.fallback], never an error.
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

  Future<List<RaftRecord>> servers() async => (await get('/servers') as List)
      .map((e) => RaftRecord(Map<String, dynamic>.from(e)))
      .toList();

  /// The account's server directory read as an account-level fact: a
  /// concurrent server switch does not retire it (authentication still does).
  Future<List<RaftRecord>> accountServers() async =>
      (await _accountRequest('GET', '/servers') as List)
          .map((e) => RaftRecord(Map<String, dynamic>.from(e)))
          .toList();

  /// Account-wide unread summary survives a selected-server switch while
  /// retaining the account request's principal and authentication fences.
  Future<dynamic> accountUnreadSummary() =>
      runRevalidating(() => _accountRequest('GET', '/servers/unread-summary'));

  Future<List<RaftChannel>> channels({bool dm = false}) async => (await get(
    dm ? '/channels/dm' : '/channels',
    query: dm ? null : {'archived': 'include'},
  ) as List).map((e) => RaftChannel(Map<String, dynamic>.from(e))).toList();

  /// What the plan's history cutoff hides, as the message pages and a jump's
  /// context 404 reported it (Web `useHiddenHistoryStore`).
  final hiddenHistory = HiddenHistoryStore();

  /// The query of `GET /messages/channel/:id` as Web sends it
  /// (`store/channelPageQuery.ts`). [messagePage] and [peekMessagePage] share
  /// it so a retained page is found under the same cache key it was stored by.
  static Map<String, Object> messagePageQuery({
    int limit = 50,
    BigInt? before,
    BigInt? after,
  }) => {
    'limit': limit,
    'threadPreviewChars': 200,
    if (before != null) 'before': before.toString(),
    if (after != null) 'after': after.toString(),
  };

  /// The retained [messagePage] for [id], without a request.
  Object? peekMessagePage(String id, {int limit = 50}) =>
      peekGet('/messages/channel/$id', query: messagePageQuery(limit: limit));

  Future<Map<String, dynamic>> messagePage(
    String id, {
    BigInt? before,
    BigInt? after,
    int limit = 50,
  }) async {
    final page = Map<String, dynamic>.from(
      await get(
        '/messages/channel/$id',
        query: messagePageQuery(limit: limit, before: before, after: after),
      ),
    );
    hiddenHistory.recordPage(id, page);
    return page;
  }

  /// `GET /messages/context/:target`. A target behind the cutoff answers 404
  /// `history_limited` with the hidden target's preview, kept for the paywall.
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

  /// The Content-Type of an upload's file part: what a browser sends for the
  /// picked file (Web's `FormData` carries `File.type`); without it dio says
  /// `application/octet-stream`, and the server cannot tell it is a picture.
  static DioMediaType? _partType(String? mimeType) {
    if (mimeType == null || mimeType.isEmpty) return null;
    try {
      return DioMediaType.parse(mimeType);
    } on Object {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> upload(
    String channelId,
    Uint8List bytes,
    String filename, {
    UploadCancellation? cancellation,
    void Function(int, int)? onProgress,
    String? mimeType,
  }) async {
    final form = FormData.fromMap({
      'channelId': channelId,
      'files': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: _partType(mimeType),
      ),
    });
    final result = await request(
      'POST',
      '/attachments/upload',
      data: form,
      // Like Web's upload request, wait for server-side file processing rather
      // than inheriting the ordinary API's 30s response timer. The connection
      // timeout, network errors and explicit cancellation still apply.
      receiveTimeout: Duration.zero,
      cancellation: cancellation,
      onSendProgress: onProgress,
    );
    return (result['attachments'] as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// A new stream is opened for each attempt, including an auth refresh retry.
  /// Platform files remain in private storage rather than being copied to bytes.
  Future<List<Map<String, dynamic>>> uploadStream(
    String channelId,
    Stream<List<int>> Function() openRead,
    int length,
    String filename, {
    UploadCancellation? cancellation,
    void Function(int, int)? onProgress,
    String? mimeType,
  }) async {
    final result = await request(
      'POST',
      '/attachments/upload',
      data: FormData.fromMap({
        'channelId': channelId,
        'files': MultipartFile.fromStream(
          openRead,
          length,
          filename: filename,
          contentType: _partType(mimeType),
        ),
      }),
      receiveTimeout: Duration.zero,
      cancellation: cancellation,
      onSendProgress: onProgress,
    );
    return (result['attachments'] as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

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

  /// [send] plus the wrapped receipt fields of `POST /v2/messages`
  /// (`pendingMentionActions`, `unresolvedMentionHandles`,
  /// `deliveryWarnings`); an unwrapped body yields an empty receipt.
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
          'mentions': [
            for (final mention in mentions) Map<String, dynamic>.from(mention),
          ],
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
    // This client's session ends with it (a desktop window's own share; the
    // other windows keep theirs): what waits on that goes while the
    // credentials are still here.
    _endingSession();
    _closed = true;
    final dictationClosed = _dictationSessions.isEmpty
        ? null
        : Future.wait(_dictationSessions.map((session) => session.closed));
    unawaited(_sharedSubscription?.cancel());
    _generation++;
    _authenticationGeneration++;
    _session = null;
    user = null;
    _authRetry?.cancel();
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _socket?.dispose();
    if (_leaving.isNotEmpty) {
      await Future.wait(_leaving).timeout(leavingGrace, onTimeout: () => []);
    }
    http.close(force: true);
    if (_persisting > 0) await _persistence.catchError((Object _) {});
    await _events.close();
    if (dictationClosed != null) await dictationClosed;
  }
}
