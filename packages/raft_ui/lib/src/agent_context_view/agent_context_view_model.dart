import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable, listEquals, mapEquals;

/// Default days a Computer retains the send index and captured requests.
const int agentContextViewDefaultRetentionDays = 30;

/// Upper bound on an uncompressed context-view result body (32 MiB).
const int agentContextViewMaxBytes = 32 * 1024 * 1024;

const int _maxSafeInteger =
    9007199254740991; // 2^53 - 1 (JS Number.MAX_SAFE_INTEGER)

/// Secret kinds caught by Raft's diagnostic redaction (`diagnosticRedaction.ts`).
enum DiagnosticRedactionKind {
  privateKey('private_key'),
  raftKey('raft_key'),
  bearer('bearer'),
  authorization('authorization'),
  vendorKey('vendor_key'),
  githubToken('github_token'),
  awsKey('aws_key'),
  googleApiKey('google_api_key'),
  xaiKey('xai_key'),
  jwt('jwt'),
  secretAssignment('secret_assignment'),
  hexBlob('hex_blob'),
  urlQuery('url_query'),
  urlCredentials('url_credentials');

  const DiagnosticRedactionKind(this.wire);

  final String wire;

  static DiagnosticRedactionKind? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, DiagnosticRedactionKind> _byWire = {
    for (final kind in values) kind.wire: kind,
  };
}

/// Wire failure reasons for an Agent Context View request (`agentContextView.ts`).
enum AgentContextViewFailureReason {
  offline('offline', daemonProduced: false),
  oldDaemon('old_daemon', daemonProduced: false),
  agentMoved('agent_moved', daemonProduced: true),
  notFound('not_found', daemonProduced: true),
  expired('expired', daemonProduced: false),
  unsupportedRuntime('unsupported_runtime', daemonProduced: true),
  tooLarge('too_large', daemonProduced: true),
  readFailed('read_failed', daemonProduced: true),
  noComputer('no_computer', daemonProduced: false),
  contextMismatch('context_mismatch', daemonProduced: true),
  mediaRemoved('media_removed', daemonProduced: true),
  newerSessionFormat('newer_session_format', daemonProduced: true),
  notRecorded('not_recorded', daemonProduced: true);

  const AgentContextViewFailureReason(
    this.wire, {
    required this.daemonProduced,
  });

  final String wire;
  final bool daemonProduced;

  static AgentContextViewFailureReason? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewFailureReason> _byWire = {
    for (final reason in values) reason.wire: reason,
  };
}

/// Why a view failed with [AgentContextViewFailureReason.tooLarge].
enum AgentContextViewTooLargeCause {
  sessionFile('session_file'),
  request('request'),
  restoreLimit('restore_limit');

  const AgentContextViewTooLargeCause(this.wire);

  final String wire;

  static AgentContextViewTooLargeCause? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewTooLargeCause> _byWire = {
    for (final cause in values) cause.wire: cause,
  };
}

/// Role of a message in a restored model request.
enum AgentContextViewMessageRole {
  system('system'),
  user('user'),
  assistant('assistant'),
  tool('tool');

  const AgentContextViewMessageRole(this.wire);

  final String wire;

  static AgentContextViewMessageRole? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewMessageRole> _byWire = {
    for (final role in values) role.wire: role,
  };
}

/// Where a context view was restored from.
enum AgentContextViewSourceKind {
  native('native'),
  captured('captured');

  const AgentContextViewSourceKind(this.wire);

  final String wire;

  static AgentContextViewSourceKind? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewSourceKind> _byWire = {
    for (final kind in values) kind.wire: kind,
  };
}

/// How far a restore was proven against the session's own record.
enum AgentContextViewVerification {
  verified('verified'),
  countMatched('count_matched');

  const AgentContextViewVerification(this.wire);

  final String wire;

  static AgentContextViewVerification? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewVerification> _byWire = {
    for (final state in values) state.wire: state,
  };
}

/// Why `GET /api/agents/:id/context-view/status` reports `unavailable`.
enum AgentContextViewStatusReason {
  noComputer('no_computer'),
  offline('offline'),
  oldDaemon('old_daemon'),
  unsupportedRuntime('unsupported_runtime'),
  noSession('no_session'),

  /// A reason added by a newer Server or daemon that this build does not know yet.
  unknown('unknown');

  const AgentContextViewStatusReason(this.wire);

  final String wire;

  static AgentContextViewStatusReason? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewStatusReason> _byWire = {
    for (final reason in values)
      if (reason != unknown) reason.wire: reason,
  };
}

/// Banner failure reasons shown in the panel body (`agentContextViewState.ts`).
enum AgentContextViewBannerReason {
  offline(canRetry: true),
  oldDaemon(canRetry: false),
  statusFailed(canRetry: true),
  agentMoved(canRetry: true),
  notFound(canRetry: false),
  expired(canRetry: true),
  tooLarge(canRetry: false),
  readFailed(canRetry: true),
  contextMismatch(canRetry: false),
  mediaRemoved(canRetry: false),
  newerSessionFormat(canRetry: false),
  notRecorded(canRetry: false);

  const AgentContextViewBannerReason({required this.canRetry});

  /// Whether offering Retry can help for this reason.
  final bool canRetry;
}

/// Non-failure conclusion states shown as an empty state (`agentContextViewState.ts`).
enum AgentContextViewEmptyReason { unsupportedRuntime, noSession, noComputer }

/// Outcome of one audited view attempt (`agentContextViewStatus.ts`).
enum AgentContextViewOutcome {
  ok('ok'),
  offline('offline'),
  oldDaemon('old_daemon'),
  agentMoved('agent_moved'),
  notFound('not_found'),
  expired('expired'),
  unsupportedRuntime('unsupported_runtime'),
  tooLarge('too_large'),
  readFailed('read_failed'),
  noComputer('no_computer'),
  contextMismatch('context_mismatch'),
  mediaRemoved('media_removed'),
  newerSessionFormat('newer_session_format'),
  notRecorded('not_recorded'),
  refused('refused'),
  cancelled('cancelled'),

  /// An outcome added by a newer Server that this build does not know yet.
  unknown('unknown');

  const AgentContextViewOutcome(this.wire);

  final String wire;

  static AgentContextViewOutcome? fromWire(Object? value) {
    if (value is! String) return null;
    return _byWire[value];
  }

  static final Map<String, AgentContextViewOutcome> _byWire = {
    for (final outcome in values)
      if (outcome != unknown) outcome.wire: outcome,
  };
}

/// An entity identified by `{id, name}` (Computer, owner, viewer, granter).
@immutable
final class AgentContextViewNamed {
  const AgentContextViewNamed({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewNamed && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// One part of a restored message.
@immutable
sealed class AgentContextViewPart {
  const AgentContextViewPart();
}

final class AgentContextViewTextPart extends AgentContextViewPart {
  const AgentContextViewTextPart(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewTextPart && other.text == text;

  @override
  int get hashCode => Object.hash('text', text);
}

final class AgentContextViewThinkingPart extends AgentContextViewPart {
  const AgentContextViewThinkingPart(this.text);

  /// Null when the runtime kept only an encrypted or provider-redacted block.
  final String? text;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewThinkingPart && other.text == text;

  @override
  int get hashCode => Object.hash('thinking', text);
}

final class AgentContextViewToolUsePart extends AgentContextViewPart {
  const AgentContextViewToolUsePart({
    required this.toolName,
    required this.toolUseId,
    required this.input,
  });

  final String toolName;
  final String? toolUseId;
  final Object? input;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewToolUsePart &&
      other.toolName == toolName &&
      other.toolUseId == toolUseId &&
      _jsonDeepEquals(other.input, input);

  @override
  int get hashCode =>
      Object.hash('tool_use', toolName, toolUseId, _jsonDeepHash(input));
}

final class AgentContextViewToolResultPart extends AgentContextViewPart {
  const AgentContextViewToolResultPart({
    required this.toolName,
    required this.toolUseId,
    required this.output,
    required this.isError,
  });

  final String? toolName;
  final String? toolUseId;
  final String output;
  final bool isError;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewToolResultPart &&
      other.toolName == toolName &&
      other.toolUseId == toolUseId &&
      other.output == output &&
      other.isError == isError;

  @override
  int get hashCode =>
      Object.hash('tool_result', toolName, toolUseId, output, isError);
}

final class AgentContextViewImagePart extends AgentContextViewPart {
  const AgentContextViewImagePart({
    required this.mediaType,
    required this.sizeBytes,
  });

  final String? mediaType;
  final int? sizeBytes;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewImagePart &&
      other.mediaType == mediaType &&
      other.sizeBytes == sizeBytes;

  @override
  int get hashCode => Object.hash('image', mediaType, sizeBytes);
}

final class AgentContextViewCompactionPart extends AgentContextViewPart {
  const AgentContextViewCompactionPart(this.text);

  /// Null when the compacted summary is encrypted.
  final String? text;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewCompactionPart && other.text == text;

  @override
  int get hashCode => Object.hash('compaction', text);
}

/// Placeholder for a newer daemon's part kind so part indexes remain stable.
final class AgentContextViewUnknownPart extends AgentContextViewPart {
  const AgentContextViewUnknownPart(this.originalKind);

  final String originalKind;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewUnknownPart &&
      other.originalKind == originalKind;

  @override
  int get hashCode => Object.hash('unknown', originalKind);
}

/// One message in the restored request.
@immutable
final class AgentContextViewMessage {
  const AgentContextViewMessage({required this.role, required this.parts});

  final AgentContextViewMessageRole role;
  final List<AgentContextViewPart> parts;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewMessage &&
      other.role == role &&
      listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(role, Object.hashAll(parts));
}

/// One system prompt block.
@immutable
final class AgentContextViewSystemBlock {
  const AgentContextViewSystemBlock({required this.text});

  final String text;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewSystemBlock && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

/// One tool declared to the model.
@immutable
final class AgentContextViewTool {
  const AgentContextViewTool({
    required this.name,
    required this.description,
    required this.inputSchema,
  });

  final String name;
  final String description;
  final Object? inputSchema;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewTool &&
      other.name == name &&
      other.description == description &&
      _jsonDeepEquals(other.inputSchema, inputSchema);

  @override
  int get hashCode =>
      Object.hash(name, description, _jsonDeepHash(inputSchema));
}

/// Locates the `tool_use` part that produced the Raft message.
@immutable
final class AgentContextViewTrigger {
  const AgentContextViewTrigger({
    required this.messageIndex,
    required this.partIndex,
    required this.toolUseId,
  });

  final int messageIndex;
  final int partIndex;
  final String? toolUseId;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewTrigger &&
      other.messageIndex == messageIndex &&
      other.partIndex == partIndex &&
      other.toolUseId == toolUseId;

  @override
  int get hashCode => Object.hash(messageIndex, partIndex, toolUseId);
}

/// Summary carried when history compaction happened before the request.
@immutable
sealed class AgentContextViewCompactionSummary {
  const AgentContextViewCompactionSummary();
}

final class AgentContextViewCompactionTextSummary
    extends AgentContextViewCompactionSummary {
  const AgentContextViewCompactionTextSummary(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewCompactionTextSummary && other.text == text;

  @override
  int get hashCode => Object.hash('text', text);
}

final class AgentContextViewCompactionEncryptedSummary
    extends AgentContextViewCompactionSummary {
  const AgentContextViewCompactionEncryptedSummary();

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewCompactionEncryptedSummary;

  @override
  int get hashCode => 'encrypted'.hashCode;
}

/// Whether the runtime compacted history before this request.
@immutable
sealed class AgentContextViewCompaction {
  const AgentContextViewCompaction();

  bool get happened;
}

final class AgentContextViewNoCompaction extends AgentContextViewCompaction {
  const AgentContextViewNoCompaction();

  @override
  bool get happened => false;

  @override
  bool operator ==(Object other) => other is AgentContextViewNoCompaction;

  @override
  int get hashCode => false.hashCode;
}

final class AgentContextViewCompacted extends AgentContextViewCompaction {
  const AgentContextViewCompacted({required this.summary});

  /// Null when compaction happened but no summary was retained.
  final AgentContextViewCompactionSummary? summary;

  @override
  bool get happened => true;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewCompacted && other.summary == summary;

  @override
  int get hashCode => Object.hash(true, summary);
}

/// Provenance of the restored context.
@immutable
final class AgentContextViewSource {
  const AgentContextViewSource({
    required this.kind,
    required this.format,
    required this.version,
  });

  final AgentContextViewSourceKind kind;
  final String format;
  final String? version;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewSource &&
      other.kind == kind &&
      other.format == format &&
      other.version == version;

  @override
  int get hashCode => Object.hash(kind, format, version);
}

/// Provider-reported token counts for the request.
@immutable
final class AgentContextViewTokens {
  const AgentContextViewTokens({
    required this.input,
    required this.cacheRead,
    required this.total,
  });

  final int? input;
  final int? cacheRead;
  final int? total;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewTokens &&
      other.input == input &&
      other.cacheRead == cacheRead &&
      other.total == total;

  @override
  int get hashCode => Object.hash(input, cacheRead, total);
}

/// Restored context of the model request that produced one Raft message.
@immutable
final class AgentContextView {
  const AgentContextView({
    required this.runtime,
    required this.model,
    required this.sessionId,
    required this.requestAt,
    required this.messageId,
    required this.tokens,
    required this.system,
    required this.tools,
    required this.messages,
    required this.compaction,
    required this.trigger,
    required this.redactions,
    required this.source,
    this.verification,
  });

  final String runtime;
  final String? model;
  final String sessionId;
  final String? requestAt;
  final String messageId;
  final AgentContextViewTokens tokens;
  final List<AgentContextViewSystemBlock> system;
  final List<AgentContextViewTool> tools;
  final List<AgentContextViewMessage> messages;
  final AgentContextViewCompaction compaction;
  final AgentContextViewTrigger? trigger;
  final Map<DiagnosticRedactionKind, int> redactions;
  final AgentContextViewSource source;
  final AgentContextViewVerification? verification;

  @override
  bool operator ==(Object other) =>
      other is AgentContextView &&
      other.runtime == runtime &&
      other.model == model &&
      other.sessionId == sessionId &&
      other.requestAt == requestAt &&
      other.messageId == messageId &&
      other.tokens == tokens &&
      listEquals(other.system, system) &&
      listEquals(other.tools, tools) &&
      listEquals(other.messages, messages) &&
      other.compaction == compaction &&
      other.trigger == trigger &&
      mapEquals(other.redactions, redactions) &&
      other.source == source &&
      other.verification == verification;

  @override
  int get hashCode => Object.hash(
    runtime,
    model,
    sessionId,
    requestAt,
    messageId,
    tokens,
    Object.hashAll(system),
    Object.hashAll(tools),
    Object.hashAll(messages),
    compaction,
    trigger,
    Object.hashAllUnordered(
      redactions.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    source,
    verification,
  );
}

/// Result of [parseAgentContextView].
@immutable
sealed class AgentContextViewParseResult {
  const AgentContextViewParseResult();
}

final class AgentContextViewParseOk extends AgentContextViewParseResult {
  const AgentContextViewParseOk(this.context);

  final AgentContextView context;
}

final class AgentContextViewParseError extends AgentContextViewParseResult {
  const AgentContextViewParseError(this.error);

  final String error;
}

/// Result of fetching `GET /api/agents/:id/messages/:messageId/context`
/// (`agentContextViewResult.ts`).
@immutable
sealed class AgentContextViewAnswer {
  const AgentContextViewAnswer();
}

final class AgentContextViewAnswerLoading extends AgentContextViewAnswer {
  const AgentContextViewAnswerLoading();

  @override
  bool operator ==(Object other) => other is AgentContextViewAnswerLoading;

  @override
  int get hashCode => 'loading'.hashCode;
}

final class AgentContextViewAnswerGone extends AgentContextViewAnswer {
  const AgentContextViewAnswerGone();

  @override
  bool operator ==(Object other) => other is AgentContextViewAnswerGone;

  @override
  int get hashCode => 'gone'.hashCode;
}

final class AgentContextViewAnswerOk extends AgentContextViewAnswer {
  const AgentContextViewAnswerOk({required this.context, required this.raw});

  final AgentContextView context;

  /// Pretty-printed raw `context` JSON as received (unknown fields preserved).
  final String raw;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewAnswerOk &&
      other.context == context &&
      other.raw == raw;

  @override
  int get hashCode => Object.hash('ok', context, raw);
}

final class AgentContextViewAnswerFailed extends AgentContextViewAnswer {
  const AgentContextViewAnswerFailed({
    required this.reason,
    this.tooLargeCause,
    this.computer,
    this.computerOwner,
  });

  final AgentContextViewFailureReason reason;
  final AgentContextViewTooLargeCause? tooLargeCause;
  final AgentContextViewNamed? computer;
  final AgentContextViewNamed? computerOwner;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewAnswerFailed &&
      other.reason == reason &&
      other.tooLargeCause == tooLargeCause &&
      other.computer == computer &&
      other.computerOwner == computerOwner;

  @override
  int get hashCode =>
      Object.hash('failed', reason, tooLargeCause, computer, computerOwner);
}

/// Response of `GET /api/agents/:id/context-view/status`.
@immutable
sealed class AgentContextViewStatus {
  const AgentContextViewStatus({
    required this.runtime,
    required this.computer,
    required this.computerOwner,
    required this.retainedSince,
    required this.retentionDays,
  });

  final String runtime;
  final AgentContextViewNamed? computer;
  final AgentContextViewNamed? computerOwner;
  final String? retainedSince;
  final int retentionDays;
}

final class AgentContextViewStatusAvailable extends AgentContextViewStatus {
  const AgentContextViewStatusAvailable({
    required super.runtime,
    required super.computer,
    required super.computerOwner,
    required super.retainedSince,
    required super.retentionDays,
  });

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewStatusAvailable &&
      other.runtime == runtime &&
      other.computer == computer &&
      other.computerOwner == computerOwner &&
      other.retainedSince == retainedSince &&
      other.retentionDays == retentionDays;

  @override
  int get hashCode => Object.hash(
    'available',
    runtime,
    computer,
    computerOwner,
    retainedSince,
    retentionDays,
  );
}

final class AgentContextViewStatusUnavailable extends AgentContextViewStatus {
  const AgentContextViewStatusUnavailable({
    required super.runtime,
    required super.computer,
    required super.computerOwner,
    required super.retainedSince,
    required super.retentionDays,
    required this.reason,
    this.rawReason,
  });

  final AgentContextViewStatusReason reason;

  /// Original wire `reason` string when [reason] is
  /// [AgentContextViewStatusReason.unknown].
  final String? rawReason;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewStatusUnavailable &&
      other.runtime == runtime &&
      other.computer == computer &&
      other.computerOwner == computerOwner &&
      other.retainedSince == retainedSince &&
      other.retentionDays == retentionDays &&
      other.reason == reason &&
      other.rawReason == rawReason;

  @override
  int get hashCode => Object.hash(
    'unavailable',
    runtime,
    computer,
    computerOwner,
    retainedSince,
    retentionDays,
    reason,
    rawReason,
  );
}

/// Client-side status entry for one agent (`agentContextViewStatus.ts`).
@immutable
sealed class AgentContextViewStatusEntry {
  const AgentContextViewStatusEntry();
}

final class AgentContextViewStatusEntryLoading
    extends AgentContextViewStatusEntry {
  const AgentContextViewStatusEntryLoading();
}

final class AgentContextViewStatusEntryGone
    extends AgentContextViewStatusEntry {
  const AgentContextViewStatusEntryGone();
}

final class AgentContextViewStatusEntryFailed
    extends AgentContextViewStatusEntry {
  const AgentContextViewStatusEntryFailed();
}

final class AgentContextViewStatusEntryLoaded
    extends AgentContextViewStatusEntry {
  const AgentContextViewStatusEntryLoaded(this.status);

  final AgentContextViewStatus status;
}

/// Derived UI body state (`agentContextViewState.ts`).
@immutable
sealed class AgentContextViewBodyState {
  const AgentContextViewBodyState();
}

final class AgentContextViewBodyLoading extends AgentContextViewBodyState {
  const AgentContextViewBodyLoading();

  @override
  bool operator ==(Object other) => other is AgentContextViewBodyLoading;

  @override
  int get hashCode => 'loading'.hashCode;
}

final class AgentContextViewBodyGone extends AgentContextViewBodyState {
  const AgentContextViewBodyGone();

  @override
  bool operator ==(Object other) => other is AgentContextViewBodyGone;

  @override
  int get hashCode => 'gone'.hashCode;
}

final class AgentContextViewBodyContent extends AgentContextViewBodyState {
  const AgentContextViewBodyContent(this.context);

  final AgentContextView context;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewBodyContent && other.context == context;

  @override
  int get hashCode => Object.hash('content', context);
}

final class AgentContextViewBodyBanner extends AgentContextViewBodyState {
  const AgentContextViewBodyBanner({
    required this.reason,
    required this.retry,
    this.tooLargeCause,
  });

  final AgentContextViewBannerReason reason;
  final bool retry;
  final AgentContextViewTooLargeCause? tooLargeCause;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewBodyBanner &&
      other.reason == reason &&
      other.retry == retry &&
      other.tooLargeCause == tooLargeCause;

  @override
  int get hashCode => Object.hash('banner', reason, retry, tooLargeCause);
}

final class AgentContextViewBodyEmpty extends AgentContextViewBodyState {
  const AgentContextViewBodyEmpty(this.reason);

  final AgentContextViewEmptyReason reason;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewBodyEmpty && other.reason == reason;

  @override
  int get hashCode => Object.hash('empty', reason);
}

/// Query metadata attached to an agent-initiated view audit record.
@immutable
sealed class AgentContextViewQueryRecord {
  const AgentContextViewQueryRecord();
}

final class AgentContextViewSearchQueryRecord
    extends AgentContextViewQueryRecord {
  const AgentContextViewSearchQueryRecord({
    required this.query,
    required this.matches,
  });

  final String query;
  final int? matches;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewSearchQueryRecord &&
      other.query == query &&
      other.matches == matches;

  @override
  int get hashCode => Object.hash('search', query, matches);
}

final class AgentContextViewReadQueryRecord
    extends AgentContextViewQueryRecord {
  const AgentContextViewReadQueryRecord({required this.around});

  final String around;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewReadQueryRecord && other.around == around;

  @override
  int get hashCode => Object.hash('read', around);
}

/// Grant reference on a cross-agent view audit record.
@immutable
final class AgentContextViewGrantRecord {
  const AgentContextViewGrantRecord({required this.id, required this.granter});

  final String id;
  final AgentContextViewNamed? granter;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewGrantRecord &&
      other.id == id &&
      other.granter == granter;

  @override
  int get hashCode => Object.hash(id, granter);
}

/// One audited view attempt (`GET /api/agents/:id/context-views`).
@immutable
final class AgentContextViewRecord {
  const AgentContextViewRecord({
    required this.viewer,
    required this.at,
    required this.outcome,
    this.isAgentViewer = false,
    this.query,
    this.grant,
  });

  final AgentContextViewNamed? viewer;
  final String at;
  final AgentContextViewOutcome outcome;
  final bool isAgentViewer;
  final AgentContextViewQueryRecord? query;
  final AgentContextViewGrantRecord? grant;

  @override
  bool operator ==(Object other) =>
      other is AgentContextViewRecord &&
      other.viewer == viewer &&
      other.at == at &&
      other.outcome == outcome &&
      other.isAgentViewer == isAgentViewer &&
      other.query == query &&
      other.grant == grant;

  @override
  int get hashCode =>
      Object.hash(viewer, at, outcome, isAgentViewer, query, grant);
}

/// Derives what the panel body displays from status and view answer
/// (`agentContextViewState.ts`).
AgentContextViewBodyState agentContextViewBodyState(
  AgentContextViewStatusEntry? entry, [
  AgentContextViewAnswer? answer,
]) {
  return switch (entry) {
    null ||
    AgentContextViewStatusEntryLoading() => const AgentContextViewBodyLoading(),
    AgentContextViewStatusEntryGone() => const AgentContextViewBodyGone(),
    AgentContextViewStatusEntryFailed() => const AgentContextViewBodyBanner(
      reason: AgentContextViewBannerReason.statusFailed,
      retry: true,
    ),
    AgentContextViewStatusEntryLoaded(:final status) => switch (status) {
      AgentContextViewStatusUnavailable(:final reason) => _statusReasonState(
        reason,
      ),
      AgentContextViewStatusAvailable() => switch (answer) {
        null ||
        AgentContextViewAnswerLoading() => const AgentContextViewBodyLoading(),
        AgentContextViewAnswerGone() => const AgentContextViewBodyGone(),
        AgentContextViewAnswerOk(:final context) => AgentContextViewBodyContent(
          context,
        ),
        AgentContextViewAnswerFailed(:final reason, :final tooLargeCause) =>
          _failureReasonState(reason, tooLargeCause: tooLargeCause),
      },
    },
  };
}

AgentContextViewBodyState _statusReasonState(
  AgentContextViewStatusReason reason,
) {
  return switch (reason) {
    AgentContextViewStatusReason.unsupportedRuntime =>
      const AgentContextViewBodyEmpty(
        AgentContextViewEmptyReason.unsupportedRuntime,
      ),
    AgentContextViewStatusReason.noSession => const AgentContextViewBodyEmpty(
      AgentContextViewEmptyReason.noSession,
    ),
    AgentContextViewStatusReason.noComputer => const AgentContextViewBodyEmpty(
      AgentContextViewEmptyReason.noComputer,
    ),
    AgentContextViewStatusReason.offline => AgentContextViewBodyBanner(
      reason: AgentContextViewBannerReason.offline,
      retry: AgentContextViewBannerReason.offline.canRetry,
    ),
    AgentContextViewStatusReason.oldDaemon => AgentContextViewBodyBanner(
      reason: AgentContextViewBannerReason.oldDaemon,
      retry: AgentContextViewBannerReason.oldDaemon.canRetry,
    ),
    // A reason this build doesn't know yet (newer Server or daemon):
    // read_failed banner with Retry (`agentContextViewState.ts:75-76`).
    AgentContextViewStatusReason.unknown => _banner(
      AgentContextViewBannerReason.readFailed,
    ),
  };
}

AgentContextViewBodyState _failureReasonState(
  AgentContextViewFailureReason reason, {
  AgentContextViewTooLargeCause? tooLargeCause,
}) {
  return switch (reason) {
    AgentContextViewFailureReason.unsupportedRuntime =>
      const AgentContextViewBodyEmpty(
        AgentContextViewEmptyReason.unsupportedRuntime,
      ),
    AgentContextViewFailureReason.noComputer => const AgentContextViewBodyEmpty(
      AgentContextViewEmptyReason.noComputer,
    ),
    AgentContextViewFailureReason.offline => _banner(
      AgentContextViewBannerReason.offline,
    ),
    AgentContextViewFailureReason.oldDaemon => _banner(
      AgentContextViewBannerReason.oldDaemon,
    ),
    AgentContextViewFailureReason.agentMoved => _banner(
      AgentContextViewBannerReason.agentMoved,
    ),
    AgentContextViewFailureReason.notFound => _banner(
      AgentContextViewBannerReason.notFound,
    ),
    AgentContextViewFailureReason.expired => _banner(
      AgentContextViewBannerReason.expired,
    ),
    AgentContextViewFailureReason.tooLarge => AgentContextViewBodyBanner(
      reason: AgentContextViewBannerReason.tooLarge,
      retry: AgentContextViewBannerReason.tooLarge.canRetry,
      tooLargeCause: tooLargeCause,
    ),
    AgentContextViewFailureReason.readFailed => _banner(
      AgentContextViewBannerReason.readFailed,
    ),
    AgentContextViewFailureReason.contextMismatch => _banner(
      AgentContextViewBannerReason.contextMismatch,
    ),
    AgentContextViewFailureReason.mediaRemoved => _banner(
      AgentContextViewBannerReason.mediaRemoved,
    ),
    AgentContextViewFailureReason.newerSessionFormat => _banner(
      AgentContextViewBannerReason.newerSessionFormat,
    ),
    AgentContextViewFailureReason.notRecorded => _banner(
      AgentContextViewBannerReason.notRecorded,
    ),
  };
}

AgentContextViewBodyBanner _banner(AgentContextViewBannerReason reason) =>
    AgentContextViewBodyBanner(reason: reason, retry: reason.canRetry);

// ---------------------------------------------------------------------------
// Parsers

const _readFailedAnswer = AgentContextViewAnswerFailed(
  reason: AgentContextViewFailureReason.readFailed,
);

const _prettyJson = JsonEncoder.withIndent('  ');

final _isoTimePrefix = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2}))?',
);

bool _isJsonObject(Object? value) {
  if (value is! Map) return false;
  for (final key in value.keys) {
    if (key is! String) return false;
  }
  return true;
}

bool _isNonEmptyString(Object? value) => value is String && value.isNotEmpty;

int? _readCount(Object? value) {
  if (value is int) {
    return value >= 0 && value <= _maxSafeInteger ? value : null;
  }
  if (value is double &&
      value.isFinite &&
      value >= 0 &&
      value <= _maxSafeInteger &&
      value == value.truncateToDouble()) {
    return value.toInt();
  }
  return null;
}

bool _isIsoTime(Object? value) {
  if (value is! String || value.length > 64) return false;
  final match = _isoTimePrefix.firstMatch(value);
  if (match == null) return false;
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = match.group(6) != null ? int.parse(match.group(6)!) : 0;
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour > 24 ||
      minute > 59 ||
      second > 59) {
    return false;
  }
  return DateTime.tryParse(value) != null;
}

/// Whether [value] is a valid JSON value nested at most [maxDepth] deep.
bool isAgentContextJsonValue(Object? value, {int maxDepth = 64}) {
  if (value == null || value is String || value is bool) return true;
  if (value is num) return value.isFinite;
  if (maxDepth <= 0) return false;
  if (value is List) {
    for (final item in value) {
      if (!isAgentContextJsonValue(item, maxDepth: maxDepth - 1)) return false;
    }
    return true;
  }
  if (value is Map) {
    for (final entry in value.entries) {
      if (entry.key is! String) return false;
      if (!isAgentContextJsonValue(entry.value, maxDepth: maxDepth - 1)) {
        return false;
      }
    }
    return true;
  }
  return false;
}

final class _ParseFailure implements Exception {
  const _ParseFailure(this.path);
  final String path;
}

Never _fail(String path) => throw _ParseFailure(path);

String? _readNullableStringField(
  Map<Object?, Object?> map,
  String key,
  String path,
) {
  if (!map.containsKey(key)) _fail(path);
  final value = map[key];
  if (value == null) return null;
  if (value is String) return value;
  _fail(path);
}

int? _readNullableCountField(
  Map<Object?, Object?> map,
  String key,
  String path,
) {
  if (!map.containsKey(key)) _fail(path);
  final value = map[key];
  if (value == null) return null;
  final count = _readCount(value);
  if (count == null) _fail(path);
  return count;
}

String? _readNullableIsoTimeField(
  Map<Object?, Object?> map,
  String key,
  String path,
) {
  if (!map.containsKey(key)) _fail(path);
  final value = map[key];
  if (value == null) return null;
  if (_isIsoTime(value)) return value as String;
  _fail(path);
}

String _clamp64(String value) =>
    value.length > 64 ? value.substring(0, 64) : value;

AgentContextViewPart _parsePart(Object? raw, String path) {
  if (!_isJsonObject(raw)) _fail('$path.kind');
  final map = raw! as Map<Object?, Object?>;
  final kind = map['kind'];
  if (!_isNonEmptyString(kind)) _fail('$path.kind');
  switch (kind as String) {
    case 'text':
      final text = map['text'];
      if (text is! String) _fail('$path.text');
      return AgentContextViewTextPart(text);
    case 'thinking':
      final text = _readNullableStringField(map, 'text', '$path.text');
      return AgentContextViewThinkingPart(text);
    case 'tool_use':
      final toolName = map['toolName'];
      if (!_isNonEmptyString(toolName)) _fail('$path.toolName');
      final toolUseId = _readNullableStringField(
        map,
        'toolUseId',
        '$path.toolUseId',
      );
      if (!map.containsKey('input') || !isAgentContextJsonValue(map['input'])) {
        _fail('$path.input');
      }
      return AgentContextViewToolUsePart(
        toolName: toolName as String,
        toolUseId: toolUseId,
        input: map['input'],
      );
    case 'tool_result':
      final toolName = _readNullableStringField(
        map,
        'toolName',
        '$path.toolName',
      );
      final toolUseId = _readNullableStringField(
        map,
        'toolUseId',
        '$path.toolUseId',
      );
      final output = map['output'];
      if (output is! String) _fail('$path.output');
      final isError = map['isError'];
      if (isError is! bool) _fail('$path.isError');
      return AgentContextViewToolResultPart(
        toolName: toolName,
        toolUseId: toolUseId,
        output: output,
        isError: isError,
      );
    case 'image':
      final mediaType = _readNullableStringField(
        map,
        'mediaType',
        '$path.mediaType',
      );
      final sizeBytes = _readNullableCountField(
        map,
        'sizeBytes',
        '$path.sizeBytes',
      );
      // Only type and size cross this contract; any raw image payload is refused.
      if (map.containsKey('data') ||
          map.containsKey('bytes') ||
          map.containsKey('base64')) {
        _fail('$path.data');
      }
      return AgentContextViewImagePart(
        mediaType: mediaType,
        sizeBytes: sizeBytes,
      );
    case 'compaction':
      final text = _readNullableStringField(map, 'text', '$path.text');
      return AgentContextViewCompactionPart(text);
    default:
      return AgentContextViewUnknownPart(_clamp64(kind));
  }
}

AgentContextViewCompaction _parseCompaction(Object? raw) {
  if (!_isJsonObject(raw)) _fail('context.compaction.happened');
  final map = raw! as Map<Object?, Object?>;
  final happened = map['happened'];
  if (happened is! bool) _fail('context.compaction.happened');
  if (!happened) return const AgentContextViewNoCompaction();
  if (!map.containsKey('summary')) _fail('context.compaction.summary');
  final summary = map['summary'];
  if (summary == null) return const AgentContextViewCompacted(summary: null);
  if (_isJsonObject(summary)) {
    final summaryMap = summary as Map<Object?, Object?>;
    if (summaryMap['kind'] == 'encrypted') {
      return const AgentContextViewCompacted(
        summary: AgentContextViewCompactionEncryptedSummary(),
      );
    }
    if (summaryMap['kind'] == 'text' && summaryMap['text'] is String) {
      return AgentContextViewCompacted(
        summary: AgentContextViewCompactionTextSummary(
          summaryMap['text']! as String,
        ),
      );
    }
  }
  _fail('context.compaction.summary');
}

Map<DiagnosticRedactionKind, int> _parseRedactions(Object? raw) {
  if (!_isJsonObject(raw)) _fail('context.redactions');
  final map = raw! as Map<Object?, Object?>;
  final counts = <DiagnosticRedactionKind, int>{};
  for (final entry in map.entries) {
    final kind = entry.key! as String;
    final count = _readCount(entry.value);
    if (count == null) _fail('context.redactions.${_clamp64(kind)}');
    final known = DiagnosticRedactionKind.fromWire(kind);
    if (known != null && count > 0) {
      counts[known] = count;
    }
  }
  return Map<DiagnosticRedactionKind, int>.unmodifiable(counts);
}

AgentContextView _parseContext(Object? raw) {
  if (!_isJsonObject(raw)) _fail('context');
  final map = raw! as Map<Object?, Object?>;

  final runtime = map['runtime'];
  if (!_isNonEmptyString(runtime)) _fail('context.runtime');
  final model = _readNullableStringField(map, 'model', 'context.model');
  final sessionId = map['sessionId'];
  if (!_isNonEmptyString(sessionId)) _fail('context.sessionId');
  final requestAt = _readNullableIsoTimeField(
    map,
    'requestAt',
    'context.requestAt',
  );
  final messageId = map['messageId'];
  if (!_isNonEmptyString(messageId)) _fail('context.messageId');

  final tokensRaw = map['tokens'];
  if (!_isJsonObject(tokensRaw)) _fail('context.tokens');
  final tokensMap = tokensRaw! as Map<Object?, Object?>;
  final inputTokens = _readNullableCountField(
    tokensMap,
    'input',
    'context.tokens.input',
  );
  final cacheReadTokens = _readNullableCountField(
    tokensMap,
    'cacheRead',
    'context.tokens.cacheRead',
  );
  final totalTokens = _readNullableCountField(
    tokensMap,
    'total',
    'context.tokens.total',
  );

  final systemRaw = map['system'];
  if (systemRaw is! List) _fail('context.system');
  final system = <AgentContextViewSystemBlock>[];
  for (var index = 0; index < systemRaw.length; index++) {
    final entry = systemRaw[index];
    if (!_isJsonObject(entry) ||
        (entry! as Map<Object?, Object?>)['text'] is! String) {
      _fail('context.system[$index].text');
    }
    system.add(
      AgentContextViewSystemBlock(
        text: (entry as Map<Object?, Object?>)['text']! as String,
      ),
    );
  }

  final toolsRaw = map['tools'];
  if (toolsRaw is! List) _fail('context.tools');
  final tools = <AgentContextViewTool>[];
  for (var index = 0; index < toolsRaw.length; index++) {
    final path = 'context.tools[$index]';
    final entry = toolsRaw[index];
    if (!_isJsonObject(entry)) _fail('$path.name');
    final toolMap = entry! as Map<Object?, Object?>;
    final name = toolMap['name'];
    if (!_isNonEmptyString(name)) _fail('$path.name');
    final description = toolMap['description'];
    if (description is! String) _fail('$path.description');
    if (!toolMap.containsKey('inputSchema')) _fail('$path.inputSchema');
    final inputSchema = toolMap['inputSchema'];
    if (inputSchema != null && !isAgentContextJsonValue(inputSchema)) {
      _fail('$path.inputSchema');
    }
    tools.add(
      AgentContextViewTool(
        name: name as String,
        description: description,
        inputSchema: inputSchema,
      ),
    );
  }

  final messagesRaw = map['messages'];
  if (messagesRaw is! List) _fail('context.messages');
  final messages = <AgentContextViewMessage>[];
  for (var index = 0; index < messagesRaw.length; index++) {
    final path = 'context.messages[$index]';
    final entry = messagesRaw[index];
    if (!_isJsonObject(entry)) _fail('$path.role');
    final msgMap = entry! as Map<Object?, Object?>;
    final role = AgentContextViewMessageRole.fromWire(msgMap['role']);
    if (role == null) _fail('$path.role');
    final partsRaw = msgMap['parts'];
    if (partsRaw is! List) _fail('$path.parts');
    final parts = <AgentContextViewPart>[
      for (var partIndex = 0; partIndex < partsRaw.length; partIndex++)
        _parsePart(partsRaw[partIndex], '$path.parts[$partIndex]'),
    ];
    messages.add(
      AgentContextViewMessage(
        role: role,
        parts: List<AgentContextViewPart>.unmodifiable(parts),
      ),
    );
  }

  if (!map.containsKey('trigger')) _fail('context.trigger');
  AgentContextViewTrigger? trigger;
  final triggerRaw = map['trigger'];
  if (triggerRaw != null) {
    if (!_isJsonObject(triggerRaw)) _fail('context.trigger');
    final t = triggerRaw as Map<Object?, Object?>;
    final messageIndex = _readCount(t['messageIndex']);
    final partIndex = _readCount(t['partIndex']);
    if (messageIndex == null || partIndex == null) _fail('context.trigger');
    final toolUseId = _readNullableStringField(
      t,
      'toolUseId',
      'context.trigger.toolUseId',
    );
    if (messageIndex >= messages.length ||
        partIndex >= messages[messageIndex].parts.length) {
      _fail('context.trigger.partIndex');
    }
    final part = messages[messageIndex].parts[partIndex];
    if (part is! AgentContextViewToolUsePart) {
      _fail('context.trigger.partIndex');
    }
    if (toolUseId != null && part.toolUseId != toolUseId) {
      _fail('context.trigger.toolUseId');
    }
    trigger = AgentContextViewTrigger(
      messageIndex: messageIndex,
      partIndex: partIndex,
      toolUseId: toolUseId,
    );
  }

  final sourceRaw = map['source'];
  if (!_isJsonObject(sourceRaw)) _fail('context.source.kind');
  final sourceMap = sourceRaw! as Map<Object?, Object?>;
  final sourceKind = AgentContextViewSourceKind.fromWire(sourceMap['kind']);
  if (sourceKind == null) _fail('context.source.kind');
  final format = sourceMap['format'];
  if (!_isNonEmptyString(format)) _fail('context.source.format');
  final version = _readNullableStringField(
    sourceMap,
    'version',
    'context.source.version',
  );

  final compaction = _parseCompaction(map['compaction']);
  final redactions = _parseRedactions(map['redactions']);
  final verification = AgentContextViewVerification.fromWire(
    map['verification'],
  );

  return AgentContextView(
    runtime: runtime as String,
    model: model,
    sessionId: sessionId as String,
    requestAt: requestAt,
    messageId: messageId as String,
    tokens: AgentContextViewTokens(
      input: inputTokens,
      cacheRead: cacheReadTokens,
      total: totalTokens,
    ),
    system: List<AgentContextViewSystemBlock>.unmodifiable(system),
    tools: List<AgentContextViewTool>.unmodifiable(tools),
    messages: List<AgentContextViewMessage>.unmodifiable(messages),
    compaction: compaction,
    trigger: trigger,
    redactions: redactions,
    source: AgentContextViewSource(
      kind: sourceKind,
      format: format as String,
      version: version,
    ),
    verification: verification,
  );
}

/// Validates and parses a decoded JSON object into an [AgentContextView].
AgentContextViewParseResult parseAgentContextView(Object? raw) {
  try {
    return AgentContextViewParseOk(_parseContext(raw));
  } on _ParseFailure catch (failure) {
    return AgentContextViewParseError('invalid ${failure.path}');
  }
}

AgentContextViewNamed? _readNamed(Object? value) {
  if (!_isJsonObject(value)) return null;
  final map = value! as Map<Object?, Object?>;
  final id = map['id'];
  final name = map['name'];
  if (id is String && name is String) {
    return AgentContextViewNamed(id: id, name: name);
  }
  return null;
}

/// Parses the raw JSON text of `GET /api/agents/:id/messages/:messageId/context`
/// (`agentContextViewResult.ts`).
///
/// Malformed JSON, invalid view payloads, or unknown failure reasons return
/// [AgentContextViewAnswerFailed] with [AgentContextViewFailureReason.readFailed].
AgentContextViewAnswer parseAgentContextViewAnswer(String rawText) {
  Object? decoded;
  try {
    decoded = jsonDecode(rawText);
  } on FormatException {
    return _readFailedAnswer;
  }
  return readAgentContextViewAnswer(decoded);
}

/// Parses an already-decoded body of `GET /api/agents/:id/messages/:messageId/context`.
AgentContextViewAnswer readAgentContextViewAnswer(Object? decoded) {
  if (!_isJsonObject(decoded)) return _readFailedAnswer;
  final map = decoded! as Map<Object?, Object?>;
  final ok = map['ok'];
  if (ok == true) {
    final parsed = parseAgentContextView(map['context']);
    if (parsed is! AgentContextViewParseOk) return _readFailedAnswer;
    // Pretty-print raw context as received so unknown fields/kinds remain visible.
    return AgentContextViewAnswerOk(
      context: parsed.context,
      raw: _prettyJson.convert(map['context']),
    );
  }
  if (ok == false) {
    final reason = AgentContextViewFailureReason.fromWire(map['reason']);
    if (reason != null) {
      final tooLargeCause = reason == AgentContextViewFailureReason.tooLarge
          ? AgentContextViewTooLargeCause.fromWire(map['tooLargeCause'])
          : null;
      return AgentContextViewAnswerFailed(
        reason: reason,
        tooLargeCause: tooLargeCause,
        computer: _readNamed(map['computer']),
        computerOwner: _readNamed(map['computerOwner']),
      );
    }
  }
  return _readFailedAnswer;
}

/// Parses `GET /api/agents/:id/context-view/status` JSON; returns null if malformed.
AgentContextViewStatus? parseAgentContextViewStatus(Object? raw) {
  if (!_isJsonObject(raw)) return null;
  final map = raw! as Map<Object?, Object?>;
  final runtime = map['runtime'];
  if (!_isNonEmptyString(runtime)) return null;
  final state = map['state'];
  final computer = _readNamed(map['computer']);
  final computerOwner = _readNamed(map['computerOwner']);
  final retainedSince = map['retainedSince'] is String
      ? map['retainedSince']! as String
      : null;
  final retentionRaw = _readCount(map['retentionDays']);
  final retentionDays = retentionRaw != null && retentionRaw > 0
      ? retentionRaw
      : agentContextViewDefaultRetentionDays;
  if (state == 'available') {
    return AgentContextViewStatusAvailable(
      runtime: runtime as String,
      computer: computer,
      computerOwner: computerOwner,
      retainedSince: retainedSince,
      retentionDays: retentionDays,
    );
  }
  if (state == 'unavailable') {
    final rawReason = map['reason'];
    if (!_isNonEmptyString(rawReason)) return null;
    final known = AgentContextViewStatusReason.fromWire(rawReason);
    return AgentContextViewStatusUnavailable(
      runtime: runtime as String,
      computer: computer,
      computerOwner: computerOwner,
      retainedSince: retainedSince,
      retentionDays: retentionDays,
      reason: known ?? AgentContextViewStatusReason.unknown,
      rawReason: known == null ? rawReason as String : null,
    );
  }
  return null;
}

/// Parses `GET /api/agents/:id/context-views` JSON into audit records.
List<AgentContextViewRecord>? parseAgentContextViewRecords(Object? raw) {
  if (!_isJsonObject(raw)) return null;
  final views = (raw! as Map<Object?, Object?>)['views'];
  if (views is! List) return null;
  final out = <AgentContextViewRecord>[];
  for (final item in views) {
    if (!_isJsonObject(item)) continue;
    final map = item! as Map<Object?, Object?>;
    final at = map['at'];
    final rawOutcome = map['outcome'];
    if (at is! String || !_isNonEmptyString(rawOutcome)) continue;
    final outcome =
        AgentContextViewOutcome.fromWire(rawOutcome) ??
        AgentContextViewOutcome.unknown;
    AgentContextViewQueryRecord? query;
    final queryRaw = map['query'];
    if (_isJsonObject(queryRaw)) {
      final q = queryRaw! as Map<Object?, Object?>;
      if (q['mode'] == 'search' && q['query'] is String) {
        query = AgentContextViewSearchQueryRecord(
          query: q['query']! as String,
          matches: _readCount(q['matches']),
        );
      } else if (q['mode'] == 'read' && q['around'] is String) {
        query = AgentContextViewReadQueryRecord(around: q['around']! as String);
      }
    }
    AgentContextViewGrantRecord? grant;
    final grantRaw = map['grant'];
    if (_isJsonObject(grantRaw)) {
      final g = grantRaw! as Map<Object?, Object?>;
      if (g['id'] is String) {
        grant = AgentContextViewGrantRecord(
          id: g['id']! as String,
          granter: _readNamed(g['granter']),
        );
      }
    }
    out.add(
      AgentContextViewRecord(
        viewer: _readNamed(map['viewer']),
        at: at,
        outcome: outcome,
        isAgentViewer: map['viewerKind'] == 'agent',
        query: query,
        grant: grant,
      ),
    );
  }
  return List<AgentContextViewRecord>.unmodifiable(out);
}

bool _jsonDeepEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_jsonDeepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (!b.containsKey(entry.key) ||
          !_jsonDeepEquals(entry.value, b[entry.key])) {
        return false;
      }
    }
    return true;
  }
  return a == b;
}

int _jsonDeepHash(Object? value) {
  if (value is List) return Object.hashAll(value.map(_jsonDeepHash));
  if (value is Map) {
    return Object.hashAllUnordered(
      value.entries.map((e) => Object.hash(e.key, _jsonDeepHash(e.value))),
    );
  }
  return value.hashCode;
}
