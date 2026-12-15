import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';

import 'conversation_window.dart' show ConversationWindowScope;
import 'message_history.dart';
import 'message_history_pages.dart';
import 'message_window_snapshot.dart';
import 'workspace_message_windows.dart';
import 'workspace_messages.dart';

typedef ReceivedQuoteAuthority = ({
  ConversationWindowScope window,
  MessageWindowAuthority viewer,
  int generation,
  String storageId,
});

/// One presented server row. Viewer data is absent from the underlying JSON.
class _ReceivedQuoteCarrier extends RaftMessage {
  _ReceivedQuoteCarrier(super.value, this.scope, this.quotes, {this.liveRead});
  final ReceivedQuoteAuthority scope;
  final Map<int, ReceivedMessageQuote> quotes;
  final Object? liveRead;
}

/// A message or passage quote verified for the viewer by the channel page.
class ReceivedMessageQuote {
  const ReceivedMessageQuote({
    required this.blockIndex,
    required this.messageId,
    required this.authorName,
    required this.authorType,
    required this.createdAt,
    required this.isPartial,
    required this.excerpt,
  });

  final int blockIndex;
  final String messageId, authorName, authorType;
  final DateTime createdAt;
  final bool isPartial;
  final String excerpt;

  static Map<int, ReceivedMessageQuote> read(String body, Map wire) {
    final parts = RaftQuoteDraft.parse(body).parts
        .whereType<RaftQuoteReference>();
    final verified = <int, ReceivedMessageQuote>{};
    for (final (index, reference)
        in parts.take(RaftQuoteDraft.maxQuotes).indexed) {
      final entry = wire['$index'];
      if (entry case {
        'messageId': final String id,
        'shortId': final String short,
        'isPartial': final bool isPartial,
        'author': {'name': final String name, 'type': final String type},
        'createdAt': final String timestamp,
      }) {
        if (id.length != 36 ||
            raftQuoteShortId(id) != short ||
            (reference.messageId.length == 36
                ? reference.messageId.toLowerCase() != id.toLowerCase()
                : raftQuoteShortId(reference.messageId) != short)) {
          continue;
        }
        final createdAt = DateTime.tryParse(timestamp);
        if (createdAt == null) continue;
        verified[index] = ReceivedMessageQuote(
          blockIndex: index,
          messageId: id,
          authorName: name,
          authorType: type,
          createdAt: createdAt,
          isPartial: isPartial,
          excerpt: reference.excerpt,
        );
      }
    }
    return Map.unmodifiable(verified);
  }
}

enum ReceivedQuoteJump { opened, unavailable, failed, stale }

typedef ReceivedQuoteFocus = void Function(
  bool local,
  ReceivedQuotePassage? passage,
);

/// The ephemeral passage from a successful jump, bound to its target version
/// and destination authority. The Markdown renderer must still locate it.
class ReceivedQuotePassage {
  const ReceivedQuotePassage._(
    this.channelId,
    this.messageId,
    this._scope,
    this._navigationRevision,
    this._targetVersion,
    this._excerpt,
  );

  final String channelId, messageId, _excerpt;
  final ReceivedQuoteAuthority _scope;
  final int _navigationRevision;
  final Object _targetVersion;

  String? excerptFor(
    WorkspaceMessages m,
    RaftMessage message, {
    bool thread = false,
  }) {
    if (thread != (_scope.window.parentMessageId != null) ||
        message.id != messageId ||
        message.channelId != channelId ||
        message.retracted ||
        m.presentation.navigationRevision != _navigationRevision ||
        !_presentsReceivedQuoteScope(m, _scope) ||
        receivedQuoteAuthority(m, _scope.storageId) != _scope) {
      return null;
    }
    final canonical = _quoteTarget(m, _scope, messageId);
    return canonical != null &&
            _carrierVersion(canonical) == _targetVersion &&
            _carrierVersion(message.json) == _targetVersion
        ? _excerpt
        : null;
  }
}

/// The carrier version covered by a single viewer-scoped response.
Object _carrierVersion(Map<String, dynamic> row) => (
  row['content'],
  row['seq']?.toString(),
  row['createdAt'],
  row['updatedAt'],
  row['deletedAt'],
);

/// Removes the viewer projection before the page enters the ordinary history
/// pipeline. The caller may hold the proof only for the current admission.
Map<String, dynamic> takeReceivedQuotes(
  Map<String, dynamic> page, {
  void Function(Map<String, dynamic> row, Map wire)? capture,
}) {
  final rows = page['messages'];
  if (rows is! List ||
      !rows.any((row) => row is Map && row.containsKey('resolvedQuotes'))) {
    return page;
  }
  return {
    ...page,
    'messages': [
      for (final row in rows)
        if (row is Map && row.containsKey('resolvedQuotes'))
          _stripReceivedQuotes(Map<String, dynamic>.from(row), capture)
        else
          row,
    ],
  };
}

Map<String, dynamic> _stripReceivedQuotes(
  Map<String, dynamic> row,
  void Function(Map<String, dynamic> row, Map wire)? capture,
) {
  final wire = row.remove('resolvedQuotes');
  if (capture != null && wire is Map && wire.isNotEmpty) capture(row, wire);
  return row;
}

/// Ephemeral viewer metadata captured from one fresh page response.
class ReceivedQuoteTail {
  ReceivedQuoteTail(this.channelId);
  final String channelId;
  final _quotes = <String, (Object, Map<int, ReceivedMessageQuote>)>{};

  Map<String, dynamic> capture(Map<String, dynamic> page) {
    _quotes.clear();
    return takeReceivedQuotes(
      page,
      capture: (row, wire) {
        if (row
            case {
              'id': final String id,
              'channelId': final String owner,
              'content': final String body,
            }
            when owner == channelId && row['deletedAt'] == null) {
          final quotes = ReceivedMessageQuote.read(body, wire);
          if (quotes.isNotEmpty) {
            _quotes[id] = (_carrierVersion(row), quotes);
          }
        }
      },
    );
  }

  void admit(
    WorkspaceMessages workspace,
    ReceivedQuoteAuthority scope,
    Map<String, dynamic> page,
  ) {
    if (_quotes.isEmpty ||
        receivedQuoteAuthority(workspace, channelId) != scope) {
      return;
    }
    final windows = workspace.messageWindows;
    for (final row in acceptedWindowRows(page['messages'], channelId)) {
      final id = row['id'] as String, proof = _quotes[id];
      final canonical = workspace.ledger.message(channelId, id);
      if (proof != null &&
          canonical != null &&
          proof.$1 == _carrierVersion(row) &&
          proof.$1 == _carrierVersion(canonical) &&
          windows.containsVisible(channelId, id)) {
        windows.presented(
          canonical,
          _ReceivedQuoteCarrier(canonical, scope, proof.$2),
        );
      }
    }
  }
}

bool supportsReceivedQuoteTail(RaftChannel? channel) =>
    channel != null &&
    channel.joined &&
    const {'channel', 'private', 'joint', 'dm'}.contains(channel.type);

/// A send reply carries viewer metadata separately from the room broadcast.
void acceptSentMessage(WorkspaceMessages m, RaftMessage message) {
  final channelId = message.channelId, messageId = message.id;
  final previous = m.ledger.message(channelId, messageId);
  m.messageWindows.acceptRows(liveWindowWrite, channelId, [
    Map.of(message.json)..remove('resolvedQuotes'),
  ]);
  hydrateLiveReceivedQuote(
    m,
    channelId,
    messageId,
    previous,
    sent: message.json,
  );
}

/// Attach viewer proofs only to the current presentation. Identical deliveries
/// retain existing quotes and the identity of any in-flight viewer read.
void hydrateLiveReceivedQuote(
  WorkspaceMessages m,
  String channelId,
  String messageId,
  Map<String, dynamic>? previous, {
  Map<String, dynamic>? sent,
}) {
  final row = m.ledger.message(channelId, messageId);
  if (row == null || row['deletedAt'] != null) return;
  final body = row['content'];
  if (body is! String || !body.contains('msg=')) return;

  final scope = receivedQuoteAuthority(m, channelId);
  if (scope == null ||
      !_retainsReceivedQuote(m, channelId, messageId) ||
      !_presentsReceivedQuoteScope(m, scope)) {
    return;
  }
  final windows = m.messageWindows;
  final prior = previous == null ? null : windows.presented(previous);
  final carried =
      prior is _ReceivedQuoteCarrier &&
          prior.scope == scope &&
          _carrierVersion(prior.json) == _carrierVersion(row)
      ? prior
      : null;
  final wire = sent?['resolvedQuotes'];
  final verified =
      wire is Map &&
          wire.isNotEmpty &&
          _carrierVersion(sent!) == _carrierVersion(row)
      ? ReceivedMessageQuote.read(body, wire)
      : const <int, ReceivedMessageQuote>{};
  if (verified.isNotEmpty || carried != null) {
    windows.presented(
      row,
      _ReceivedQuoteCarrier(
        row,
        scope,
        verified.isNotEmpty ? verified : carried!.quotes,
        liveRead: carried?.liveRead,
      ),
    );
    return;
  }
  if (previous != null ||
      messageId.length != 36 ||
      raftQuoteShortId(messageId) == null ||
      RaftQuoteDraft.parse(body).quoteCount == 0) {
    return;
  }
  final pending = _ReceivedQuoteCarrier(
    row,
    scope,
    const {},
    liveRead: Object(),
  );
  windows.presented(row, pending);
  unawaited(_resolveLiveReceivedQuote(m, pending));
}

/// Web `refreshQuotesNaming`: the loaded replies that quote [messageId] ask
/// the server again for their quotes (`GET /messages/:id/resolved-quotes`),
/// whose answer says what each quote shows now — in its conversation, and, for
/// a thread root, in its thread, where a reply may quote the root it hangs
/// under. Same-conversation quotes only, so only those rows are looked at.
void refreshReceivedQuotesNaming(
  WorkspaceMessages m,
  String channelId,
  String messageId, {
  String? threadChannelId,
}) {
  final windows = m.messageWindows;
  final conversations = <String>{
    channelId,
    if (threadChannelId != null && threadChannelId != channelId)
      threadChannelId,
  };
  for (final conversation in conversations) {
    for (final row in m.ledger.messages(conversation)) {
      final id = row['id'], body = row['content'];
      if (id is! String ||
          id == messageId ||
          body is! String ||
          !body.contains('msg=')) {
        continue;
      }
      if (!RaftQuoteDraft.parse(body).parts
          .whereType<RaftQuoteReference>()
          .any((quote) => _quoteNames(quote.messageId, messageId))) {
        continue;
      }
      // The held proof was read for the words this message had; dropping it
      // puts the row back to a plain blockquote until the new answer lands.
      windows.presented(row, RaftMessage(row));
      hydrateLiveReceivedQuote(m, conversation, id, null);
    }
  }
}

/// Web `quoteRefNames`: a quote's reference is the whole id or its short form.
bool _quoteNames(String reference, String messageId) {
  final id = messageId.toLowerCase(), named = reference.toLowerCase();
  return named == id || named.length == 8 && id.startsWith(named);
}

Future<void> _resolveLiveReceivedQuote(
  WorkspaceMessages m,
  _ReceivedQuoteCarrier pending,
) async {
  final channelId = pending.channelId, messageId = pending.id;
  final dynamic response;
  try {
    response = await m.transport.client.get(
      '/messages/${Uri.encodeComponent(messageId)}/resolved-quotes',
    );
  } catch (_) {
    // A failed viewer read leaves the original plain blockquote in place.
    return;
  }
  if (response case {'resolvedQuotes': final Map wire} when wire.isNotEmpty) {
    final windows = m.messageWindows;
    final row = m.ledger.message(channelId, messageId);
    if (row == null ||
        _carrierVersion(row) != _carrierVersion(pending.json) ||
        receivedQuoteAuthority(m, channelId) != pending.scope ||
        !_retainsReceivedQuote(m, channelId, messageId) ||
        !_presentsReceivedQuoteScope(m, pending.scope)) {
      return;
    }
    final current = windows.presented(row);
    if (current is! _ReceivedQuoteCarrier ||
        current.liveRead != pending.liveRead) {
      return;
    }
    final quotes = ReceivedMessageQuote.read(pending.content, wire);
    if (quotes.isEmpty) return;
    windows.presented(
      row,
      _ReceivedQuoteCarrier(
        row,
        pending.scope,
        quotes,
        liveRead: pending.liveRead,
      ),
    );
    m.context.changed();
  }
}

bool _presentsReceivedQuoteScope(
  WorkspaceMessages m,
  ReceivedQuoteAuthority scope,
) => m.presentation.presentationActive && m.windowLayout(scope.window).$2;

bool _retainsReceivedQuote(WorkspaceMessages m, String id, String messageId) {
  final windows = m.messageWindows;
  return windows.containsVisible(id, messageId) &&
      windows.retainsContextRows(id) &&
      !windows.isDiskOnly(id);
}

ReceivedQuoteAuthority? receivedQuoteAuthority(WorkspaceMessages m, String id) {
  if (m.source != null) return null;
  final thread = m.state.threadChannelId == id ? m.threadIdentity : null;
  final channel = thread == null
      ? m.presentation.channel
      : m.threadSourceChannel;
  if (channel == null ||
      (thread == null
          ? channel.id != id || !supportsReceivedQuoteTail(channel)
          : thread.taskId != null ||
                !const {'channel', 'private'}.contains(channel.type) ||
                !channel.joined)) {
    return null;
  }
  final window = (
    channelId: channel.id,
    parentMessageId: thread?.parentMessageId,
  );
  final viewer = m.windowAuthorityFor(window);
  return viewer == null
      ? null
      : (
          window: window,
          viewer: viewer,
          generation: thread == null ? m.channelGeneration : m.threadGeneration,
          storageId: id,
        );
}

Map<String, dynamic>? _quoteTarget(
  WorkspaceMessages m,
  ReceivedQuoteAuthority scope,
  String messageId,
) {
  if (messageId != scope.window.parentMessageId) {
    return m.ledger.message(scope.storageId, messageId);
  }
  return m.ledger.message(scope.window.channelId, messageId) ??
      m.presentedThreadParent?.json;
}

Map<int, ReceivedMessageQuote> receivedQuotes(
  WorkspaceMessages m,
  RaftMessage carrier,
) {
  if (carrier is! _ReceivedQuoteCarrier) return const {};
  final id = carrier.channelId;
  final row = m.ledger.message(id, carrier.id);
  final windows = m.messageWindows;
  return row != null &&
          identical(windows.presented(row), carrier) &&
          _retainsReceivedQuote(m, id, carrier.id) &&
          carrier.scope == receivedQuoteAuthority(m, id)
      ? carrier.quotes
      : const {};
}

Future<ReceivedQuoteJump> jumpToReceivedQuote(
  WorkspaceMessages m,
  RaftMessage carrier,
  ReceivedMessageQuote quote, {
  ReceivedQuoteFocus? onFocus,
}) async {
  final id = carrier.channelId;
  final windows = m.messageWindows;
  final scope = receivedQuoteAuthority(m, id);
  if (scope == null) return ReceivedQuoteJump.stale;
  final thread = scope.window.parentMessageId != null;
  bool visible() =>
      receivedQuoteAuthority(m, id) == scope &&
      _presentsReceivedQuoteScope(m, scope);
  bool verified() =>
      identical(receivedQuotes(m, carrier)[quote.blockIndex], quote);
  if (!visible() || !verified()) return ReceivedQuoteJump.stale;
  final target = quote.messageId;
  final root = target == scope.window.parentMessageId;
  final initial = _quoteTarget(m, scope, target);
  bool targetRemoved() {
    final held = _quoteTarget(m, scope, target);
    return held == null ? initial != null : held['deletedAt'] != null;
  }

  void focus(bool local) {
    m.state.highlightedMessageId = target;
    final row = _quoteTarget(m, scope, target);
    onFocus?.call(
      local,
      quote.isPartial && row != null
          ? ReceivedQuotePassage._(
              root ? scope.window.channelId : id,
              target,
              scope,
              m.presentation.navigationRevision,
              _carrierVersion(row),
              quote.excerpt,
            )
          : null,
    );
  }

  if (root && m.presentedThreadParent?.id != target) {
    return ReceivedQuoteJump.unavailable;
  }
  if (root || (thread ? m.presentsReply(target) : m.presentsMessage(target))) {
    if (targetRemoved()) return ReceivedQuoteJump.unavailable;
    focus(true);
    m.context.changed();
    return ReceivedQuoteJump.opened;
  }

  final request = m.windowRequest(
    id,
    thread: thread,
    checkNavigation: true,
    allowed: visible,
  );
  bool current() =>
      request.current &&
      identical(windows.activeContextVisit?.request, request) &&
      m.device.writable &&
      verified();
  bool hasTarget(Map<String, dynamic> page) => acceptedWindowRows(
    page['messages'],
    id,
  ).any((row) => row['id'] == target && row['deletedAt'] == null);
  windows.beginContextVisit((
    channelId: id,
    request: request,
    retainRows: true,
  ));
  try {
    final quotePage = thread ? ReceivedQuoteTail(id) : null;
    final page = await MessageHistoryPages.context(
      m,
      request,
      id,
      target,
      thread: thread,
      receivedQuote: true,
      captureFreshResponse: quotePage?.capture,
    );
    if (!current()) return ReceivedQuoteJump.stale;
    final wire = page is MessageHistoryPage ? page.remotePage ?? page : page;
    final canonical = wire['canonicalTarget'];
    bool matchesCanonical(Map targetRow) =>
        targetRow['messageId'] == target &&
        targetRow['channelId'] == scope.window.channelId &&
        (thread
            ? targetRow['kind'] == 'thread' &&
                  targetRow['threadChannelId'] == id &&
                  targetRow['threadParentMessageId'] ==
                      scope.window.parentMessageId
            : targetRow['kind'] == 'channel');
    if (wire['channelId'] != id ||
        wire['targetMessageId'] != target ||
        (canonical != null &&
            (canonical is! Map || !matchesCanonical(canonical))) ||
        !hasTarget(wire) ||
        !hasTarget(page) ||
        targetRemoved()) {
      return ReceivedQuoteJump.unavailable;
    }
    final prepared = await MessageHistoryPages.recordQuoteContext(
      m,
      page,
      current: current,
    );
    if (!current()) return ReceivedQuoteJump.stale;
    if (prepared == null) return ReceivedQuoteJump.failed;
    if (!hasTarget(prepared) || targetRemoved()) {
      return ReceivedQuoteJump.unavailable;
    }
    final accepted = thread
        ? _acceptReceivedQuoteThreadContext(m, request, scope, prepared)
        : m.acceptContextPage(request, id, prepared);
    if (page is MessageHistoryPage) {
      m.state.messageSync.replaceBodies(id, accepted);
    }
    quotePage?.admit(m, scope, prepared);
    focus(false);
    windows.finishContextVisit(request);
    m.context.changed();
    await m.entries.markRead(id);
    return ReceivedQuoteJump.opened;
  } catch (error) {
    if (!current()) return ReceivedQuoteJump.stale;
    return error is RaftApiException &&
            (error.status == 403 || error.status == 404)
        ? ReceivedQuoteJump.unavailable
        : ReceivedQuoteJump.failed;
  } finally {
    windows.finishContextVisit(request);
  }
}

List<Map<String, dynamic>> _acceptReceivedQuoteThreadContext(
  WorkspaceMessages m,
  MessageWindowRequest request,
  ReceivedQuoteAuthority scope,
  Map<String, dynamic> page,
) {
  final windows = m.messageWindows;
  final id = scope.storageId, root = scope.window.parentMessageId!;
  final parentId = scope.window.channelId;
  final boundary = windows.acceptThreadPage(
    request,
    id,
    page,
    focused: true,
    retainOlder: false,
    retainedHasMore: false,
  );
  m.state.threadHasMore = boundary.more;
  m.state.threadHistoryLimited = boundary.limited;
  final held = windows.matchingThread(
    parentId,
    root,
    m.replyToken(parentId),
    m.threadResourceAuthority(parentId),
  );
  if (held != null) {
    windows.cacheThread(
      request,
      root,
      held.withBoundary(more: boundary.more, context: true),
    );
  }
  windows.setContextMode(request, id, page['hasNewer'] == true);
  return acceptedWindowRows(page['messages'], id);
}
