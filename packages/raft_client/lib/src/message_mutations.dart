// Editing and deleting your own message, and Delete for me (#proj-chat:#55
// and #65, behind `message_edit_delete_v0`; server 1.63
// routes/messageMutations.ts and services/messageMutationService.ts). Web's
// components/message/messageMutationClient.ts is this module's source: the
// answers are parsed here, at the boundary, so callers read typed results and
// one closed set of refusals. The paths and codes live only here.
//
// The server answers 404 `message_not_found` on every route while the flag is
// off for the server. A PATCH or DELETE answer's `readBefore` (how many agents
// read the message before it changed) is not read: Web shows it nowhere.

import 'client.dart';
import 'models.dart';

/// How many times one message can be edited (the server's v0 rule; past it
/// the server refuses with `edit_limit_reached`).
const messageEditLimit = 10;

/// Why the server refused an edit, a delete or a hide. Every code the 1.63
/// server sends on these routes has its own value, and anything else
/// (another code, a server error, no connection, an answer this client cannot
/// read) is [unknown].
enum MessageMutationRefusal {
  /// The flag is off, the message is not yours, not visible, or behind the
  /// history window.
  notFound('message_not_found'),

  /// A system line, a card, an assistant's message, an encrypted body: only
  /// the server knows.
  editUnavailable('edit_unavailable'),

  /// Edit only: you can no longer post in the conversation.
  channelReadOnly('channel_read_only'),
  messageDeleted('message_deleted'),

  /// Carries [MessageMutationException.mutationWindow].
  windowExpired('message_mutation_window_expired'),
  editLimitReached('edit_limit_reached'),

  /// Carries [MessageMutationException.current].
  revisionConflict('message_revision_conflict'),

  /// Too many edits a minute. Carries [MessageMutationException.retryAfter].
  rateLimited('rate_limited'),

  // Sent by the server, but Web words these as the generic failure.
  invalidRequest('invalid_request'),
  idempotencyConflict('idempotency_conflict'),
  channelConversionInProgress('channel_conversion_in_progress'),

  /// Named by Web; the 1.63 server never sends it.
  assistantMutationForbidden('assistant_mutation_forbidden'),
  unknown(null);

  const MessageMutationRefusal(this.code);

  /// The server's `code`; null for [unknown].
  final String? code;

  static MessageMutationRefusal of(String? code) =>
      code == null ? unknown : _byCode[code] ?? unknown;

  static final _byCode = {
    for (final refusal in values)
      if (refusal.code != null) refusal.code!: refusal,
  };
}

/// The message as the server holds it now.
typedef MessageBodySnapshot = ({String content, BigInt bodyRevision});

/// Begin edit's answer: the text and revision to edit from, and when the
/// window closes.
typedef MessageEditStart = ({
  String content,
  BigInt bodyRevision,
  DateTime mutableUntil,
});

/// A saved edit: the new revision and when it was made.
typedef MessageEditSaved = ({BigInt bodyRevision, DateTime editedAt});

/// The server's `{messageId, channelId, hidden: true}` and, for a thread root
/// that keeps its replies, `hiddenForMe: true`: the answer to Delete for me
/// and the `message:hidden` event alike.
typedef HiddenForMe = ({String messageId, String channelId, bool hiddenForMe});

/// Web `readHiddenForMe`: a hide's own shape, else null. Anything short of
/// `hidden: true` with both ids is not a hide.
HiddenForMe? readHiddenForMe(Object? payload) {
  if (payload is! Map || payload['hidden'] != true) return null;
  final messageId = payload['messageId'], channelId = payload['channelId'];
  if (messageId is! String ||
      messageId.isEmpty ||
      channelId is! String ||
      channelId.isEmpty) {
    return null;
  }
  return (
    messageId: messageId,
    channelId: channelId,
    hiddenForMe: payload['hiddenForMe'] == true,
  );
}

class MessageMutationException implements Exception {
  const MessageMutationException(
    this.refusal, {
    this.status,
    this.current,
    this.retryAfter,
    this.mutationWindow,
  });

  factory MessageMutationException._refused(RaftApiException error) {
    final refusal = MessageMutationRefusal.of(error.code);
    final details = error.details;
    final revision = readBodyRevision(details['bodyRevision']);
    final content = details['content'];
    final window = details['mutationWindowMs'];
    return MessageMutationException(
      refusal,
      status: error.status,
      current: revision != null && content is String
          ? (content: content, bodyRevision: revision)
          : null,
      retryAfter: refusal == MessageMutationRefusal.rateLimited
          ? error.retryAfter
          : null,
      mutationWindow: window is num && window > 0
          ? Duration(milliseconds: window.round())
          : null,
    );
  }

  final MessageMutationRefusal refusal;

  /// The HTTP status, or null when there was no answer (or none readable).
  final int? status;

  /// A revision conflict's current text and revision.
  final MessageBodySnapshot? current;

  /// How long to wait before saving again, for [MessageMutationRefusal.rateLimited].
  final Duration? retryAfter;

  /// The server's window, for [MessageMutationRefusal.windowExpired].
  final Duration? mutationWindow;

  @override
  String toString() => 'MessageMutationException(${refusal.name}, $status)';
}

String _messagePath(String messageId) =>
    '/messages/${Uri.encodeComponent(messageId)}';

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

extension MessageMutations on RaftClient {
  /// GET `/messages/:id/edit`: begin editing your own message.
  Future<MessageEditStart> beginEdit(String messageId) => _mutate(
    () => get('${_messagePath(messageId)}/edit'),
    (body) => switch ((
      body['content'],
      readBodyRevision(body['bodyRevision']),
      _time(body['mutableUntil']),
    )) {
      (final String content, final BigInt revision, final DateTime until) => (
        content: content,
        bodyRevision: revision,
        mutableUntil: until,
      ),
      _ => null,
    },
  );

  /// PATCH `/messages/:id`: save an edit made from [expectedRevision].
  /// [requestId] makes a retry of the same save safe (the server answers it
  /// again rather than editing twice). Too many edits comes back at once,
  /// however short its wait: the edit says "Save again in N seconds".
  Future<MessageEditSaved> saveEdit(
    String messageId, {
    required String content,
    required BigInt expectedRevision,
    required String requestId,
  }) => _mutate(
    () => patch(
      _messagePath(messageId),
      data: {
        'content': content,
        'expectedRevision': '$expectedRevision',
        'requestId': requestId,
      },
      waitOut429: false,
    ),
    (body) => switch ((
      readBodyRevision(body['bodyRevision']),
      _time(body['editedAt']),
    )) {
      (final BigInt revision, final DateTime editedAt) => (
        bodyRevision: revision,
        editedAt: editedAt,
      ),
      _ => null,
    },
  );

  /// DELETE `/messages/:id`: delete your own message for everyone. With
  /// [serverId] the request names the server the delete was made on, whatever
  /// server is current by the time it is sent. [leaving]: it goes as the
  /// session ends ([RaftClient.requestLeaving]).
  Future<({DateTime deletedAt})> deleteForEveryone(
    String messageId, {
    String? serverId,
    bool leaving = false,
  }) => _mutate(
    () => _write('DELETE', _messagePath(messageId), serverId, leaving),
    (body) => switch (_time(body['deletedAt'])) {
      final DateTime deletedAt => (deletedAt: deletedAt),
      null => null,
    },
  );

  /// PUT `/messages/:id/hidden`: Delete for me. There is no unhide.
  Future<HiddenForMe> hideForMe(
    String messageId, {
    String? serverId,
    bool leaving = false,
  }) => _mutate(
    () => _write('PUT', '${_messagePath(messageId)}/hidden', serverId, leaving),
    readHiddenForMe,
  );

  /// An empty [serverId] names no server, so the current one goes (Web
  /// `onServer` sends one only when it is truthy).
  Future<dynamic> _write(
    String method,
    String path,
    String? serverId,
    bool leaving,
  ) {
    final server = serverId == null || serverId.isEmpty ? null : serverId;
    return leaving
        ? requestLeaving(method, path, server: server)
        : server == null
        ? request(method, path)
        : requestForServer(method, server, path);
  }

  /// Sends, and reads the answer with [read] (null: not an answer this
  /// client knows, so a failure rather than a guess). A request fenced by a
  /// sign-out or server switch stays [RaftApiException.staleScope]: nobody
  /// wants its result.
  Future<T> _mutate<T>(
    Future<dynamic> Function() send,
    T? Function(Map body) read,
  ) async {
    final Object? body;
    try {
      body = await send();
    } on RaftApiException catch (error) {
      if (error.staleScope) rethrow;
      throw MessageMutationException._refused(error);
    }
    final value = body is Map ? read(body) : null;
    if (value == null) {
      throw const MessageMutationException(MessageMutationRefusal.unknown);
    }
    return value;
  }
}
