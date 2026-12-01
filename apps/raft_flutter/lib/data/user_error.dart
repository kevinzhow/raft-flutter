import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

const _maxServerMessage = 300;

final _secret = RegExp(
  r'(bearer\s+[A-Za-z0-9._~+/-]+=*)|'
  r'((access_token|refresh_token|id_token|token|secret|password|code|key|'
  r'authorization|signature|sig)=[^&\s"]+)',
  caseSensitive: false,
);
final _url = RegExp(r'https?://[^\s"]+', caseSensitive: false);

String redactErrorText(String text) =>
    text.replaceAll(_secret, '[redacted]').replaceAllMapped(_url, (m) {
      final raw = m[0]!;
      final cut = raw.indexOf('?');
      return cut < 0 ? raw : '${raw.substring(0, cut)}?[redacted]';
    });

bool isDisplayableServerMessage(String message) {
  final text = message.trim();
  if (text.isEmpty || text.length > _maxServerMessage) return false;
  if (text.contains('\n') && text.split('\n').length > 3) return false;
  if (text.contains('<') && text.contains('>')) return false;
  if (RegExp(r'^\s*[{\[]').hasMatch(text)) return false;
  if (RegExp(r'(Exception|Error)\b.*:|\bat .*\.dart|#\d+\s')
      .hasMatch(text.split('\n').first)) {
    return false;
  }
  if (_secret.hasMatch(text)) return false;
  if (RegExp(r'https?://\S*\?', caseSensitive: false).hasMatch(text)) {
    return false;
  }
  return true;
}

String userErrorText(
  Object? error, {
  String? fallback,
  Map<String, String> codeText = const {},
  Map<int, String> statusText = const {},
  String? where,
}) {
  final shown = fallback ?? raftGenericErrorText;
  if (error == null) return shown;
  if (error is RaftUserError && isDisplayableServerMessage(error.message)) {
    return error.message.trim();
  }
  if (error is RaftApiException) {
    final code = error.details['code'];
    final byCode = code is String ? codeText[code] : null;
    if (byCode != null) return byCode;
    final byStatus = statusText[error.status];
    if (byStatus != null) return byStatus;
    final message = error.message.trim();
    // generated sentences ("Cannot connect to the Raft server.") are shown
    if ((error.structured || raftChinese.containsKey(message)) &&
        isDisplayableServerMessage(message)) {
      return message;
    }
  }
  logUserError(error, where: where);
  return shown;
}

void logUserError(Object? error, {StackTrace? stack, String? where}) {
  final buffer = StringBuffer('[error]');
  if (where != null) buffer.write(' $where');
  buffer.write(' ${error.runtimeType}');
  if (error is RaftApiException && error.status != null) {
    buffer.write(' status=${error.status}');
  }
  if (error != null) buffer.write(': ${redactErrorText('$error')}');
  debugPrint(buffer.toString());
  if (stack != null) debugPrint(redactErrorText('$stack'));
}

String raftAppErrorFormatter(Object error, {String? fallback}) =>
    userErrorText(error, fallback: fallback);

bool _rateLimited(Object e) => e is RaftApiException && e.rateLimited;

bool quietWorkspaceFailure(Object e) =>
    _rateLimited(e) || staleWorkspaceFailure(e);

bool staleWorkspaceFailure(Object e) => e is RaftApiException && e.staleScope;
