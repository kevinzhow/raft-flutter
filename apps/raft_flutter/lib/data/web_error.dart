import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'user_error.dart';

Future<T> withWebError<T>(
  String fallback,
  Future<T> Function() action, {
  bool serverText = true,
  String? where,
}) async {
  try {
    return await action();
  } on RaftUserError {
    rethrow;
  } on RaftApiException catch (e) {
    if (const [401, 403].contains(e.status)) rethrow;
    throw RaftUserError(
      serverText
          ? userErrorText(e, fallback: fallback, where: where)
          : _log(e, fallback, where),
    );
  } catch (e) {
    throw RaftUserError(
      serverText
          ? userErrorText(e, fallback: fallback, where: where)
          : _log(e, fallback, where),
    );
  }
}

String _log(Object e, String fallback, String? where) {
  logUserError(e, where: where);
  return fallback;
}
