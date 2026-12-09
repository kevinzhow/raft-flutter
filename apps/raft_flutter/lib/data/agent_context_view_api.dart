// Agent Context View API client (Web v1.45 agentContextViewStatus.ts,
// agentContextViewResult.ts, server routes/agents.ts):
// - GET /agents/:id/context-view/status
// - GET /agents/:id/messages/:messageId/context
// - GET /agents/:id/context-views?messageId=...
//
// Paths omit `/api` because RaftClient configures `baseUrl = '$origin/api'`.
// Every refusal (flag off, missing agent, other server, unauthorized caller) is
// a codeless HTTP 404 (`AGENT_CONTEXT_VIEW_NOT_FOUND`), mapped to `Gone`.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;
import 'package:raft_client/raft_client.dart'
    show RaftApiException, UploadCancellation;
import 'package:raft_ui/raft_ui.dart';

import 'workspace_controller.dart';

/// Standard authenticated JSON GET callback (e.g. `WorkspaceController.query`).
typedef AgentContextViewQuery =
    Future<dynamic> Function(String path, {Map<String, dynamic>? query});

/// Cancellable GET callback for the streamed context body.
///
/// May return either the raw JSON response text (`String`) or an already
/// decoded JSON value (`Map` / etc.).
typedef AgentContextViewRawGet =
    Future<Object?> Function(String path, {UploadCancellation? cancellation});

/// Outcome of `GET /agents/:id/context-view/status`.
@immutable
sealed class AgentContextViewStatusFetch {
  const AgentContextViewStatusFetch();
}

/// The server answered 200 with a valid [AgentContextViewStatus] payload.
final class AgentContextViewStatusLoaded extends AgentContextViewStatusFetch {
  const AgentContextViewStatusLoaded(this.status);

  final AgentContextViewStatus status;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewStatusLoaded && other.status == status;

  @override
  int get hashCode => Object.hash('loaded', status);
}

/// The server answered 404 (feature off, unknown agent, or viewer not allowed).
final class AgentContextViewStatusGone extends AgentContextViewStatusFetch {
  const AgentContextViewStatusGone();

  @override
  bool operator ==(Object other) => other is AgentContextViewStatusGone;

  @override
  int get hashCode => 'gone'.hashCode;
}

/// Any non-404 HTTP, network, or payload-parse failure.
final class AgentContextViewStatusFailed extends AgentContextViewStatusFetch {
  const AgentContextViewStatusFailed();

  @override
  bool operator ==(Object other) => other is AgentContextViewStatusFailed;

  @override
  int get hashCode => 'failed'.hashCode;
}

const _readFailedAnswer = AgentContextViewAnswerFailed(
  reason: AgentContextViewFailureReason.readFailed,
);

/// App-layer HTTP client for Agent Context View (`W45-15-15`).
///
/// Decoupled from [WorkspaceController] via injectable callbacks so store and
/// API unit tests can run without a live network stack.
class AgentContextViewApi {
  const AgentContextViewApi({required this.query, this.rawGet});

  /// Binds the API to a workspace session:
  /// - `status` and `context-views` use [WorkspaceController.query].
  /// - `messages/:messageId/context` uses `w.client.getStream` so the raw JSON
  ///   text is preserved verbatim and [UploadCancellation] aborts the HTTP
  ///   stream on the server.
  factory AgentContextViewApi.fromWorkspace(WorkspaceController w) {
    return AgentContextViewApi(
      query: (path, {query}) => w.query(path, query: query),
      rawGet: (path, {cancellation}) =>
          _readRawContextStream(w, path, cancellation: cancellation),
    );
  }

  final AgentContextViewQuery query;
  final AgentContextViewRawGet? rawGet;

  static String statusPath(String agentId) =>
      '/agents/${Uri.encodeComponent(agentId)}/context-view/status';

  static String contextPath(String agentId, String messageId) =>
      '/agents/${Uri.encodeComponent(agentId)}/messages/'
      '${Uri.encodeComponent(messageId)}/context';

  static String viewedByPath(String agentId) =>
      '/agents/${Uri.encodeComponent(agentId)}/context-views';

  /// `GET /agents/:id/context-view/status`.
  ///
  /// Never throws: HTTP 404 yields [AgentContextViewStatusGone]; any other
  /// HTTP/network/parse error yields [AgentContextViewStatusFailed].
  Future<AgentContextViewStatusFetch> fetchStatus(String agentId) async {
    try {
      final data = await query(statusPath(agentId));
      final status = parseAgentContextViewStatus(data);
      if (status == null) {
        return const AgentContextViewStatusFailed();
      }
      return AgentContextViewStatusLoaded(status);
    } on RaftApiException catch (error) {
      if (error.status == 404) {
        return const AgentContextViewStatusGone();
      }
      return const AgentContextViewStatusFailed();
    } catch (_) {
      return const AgentContextViewStatusFailed();
    }
  }

  /// `GET /agents/:id/messages/:messageId/context`.
  ///
  /// Never throws: HTTP 404 yields [AgentContextViewAnswerGone]; any other
  /// HTTP/network/stream error or malformed body yields
  /// [AgentContextViewAnswerFailed] with
  /// [AgentContextViewFailureReason.readFailed].
  Future<AgentContextViewAnswer> fetchContext(
    String agentId,
    String messageId, {
    UploadCancellation? cancellation,
  }) async {
    final path = contextPath(agentId, messageId);
    try {
      final Object? data = rawGet != null
          ? await rawGet!(path, cancellation: cancellation)
          : await query(path);
      if (data is String) {
        return parseAgentContextViewAnswer(data);
      }
      return readAgentContextViewAnswer(data);
    } on RaftApiException catch (error) {
      if (error.status == 404) {
        return const AgentContextViewAnswerGone();
      }
      return _readFailedAnswer;
    } catch (_) {
      return _readFailedAnswer;
    }
  }

  /// `GET /agents/:id/context-views?messageId=:messageId`.
  ///
  /// Silently returns `null` on any error or malformed payload (the audit list
  /// is a footnote to the context, never a reason it cannot be read).
  Future<List<AgentContextViewRecord>?> fetchViewedBy(
    String agentId, {
    required String messageId,
  }) async {
    try {
      final data = await query(
        viewedByPath(agentId),
        query: {'messageId': messageId},
      );
      return parseAgentContextViewRecords(data);
    } catch (_) {
      return null;
    }
  }

  static Future<String> _readRawContextStream(
    WorkspaceController w,
    String path, {
    UploadCancellation? cancellation,
  }) async {
    final body = await w.client.getStream(path, cancellation: cancellation);
    if (body.statusCode != 200) {
      await body.stream.drain<void>();
      throw RaftApiException.response(
        'Unexpected context view status.',
        status: body.statusCode,
      );
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in body.stream) {
      builder.add(chunk);
    }
    return utf8.decode(builder.takeBytes());
  }
}
