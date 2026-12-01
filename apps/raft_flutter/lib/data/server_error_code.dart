import 'package:raft_client/raft_client.dart';

bool serverErrorIs(Object? error, String code) =>
    error is RaftApiException && error.message == code;

String? serverErrorCode(Object? error) {
  if (error is! RaftApiException) return null;
  final code = error.details['code'];
  return code is String ? code : null;
}
