({String path, Map<String, dynamic>? data}) taskStatusRequest(
  Map<String, dynamic> task,
  String status, {
  String reason = '',
}) {
  final id = task['id'];
  final unclaimed = switch (task['claimedById']) {
    null => true,
    final String value => value.isEmpty,
    _ => false,
  };
  if (status == 'in_progress' && task['status'] == 'todo' && unclaimed) {
    return (path: '/tasks/$id/claim', data: null);
  }
  return (
    path: '/tasks/$id/status',
    data: {
      'status': status,
      if (reason.trim().isNotEmpty) 'reason': reason.trim(),
    },
  );
}

Future<void> moveTaskStatus(
  Future<void> Function(
    String method,
    String path, {
    dynamic data,
    String? sourceScope,
  })
  command,
  Map<String, dynamic> task,
  String status,
  String scope,
) {
  final move = taskStatusRequest(task, status);
  return command('PATCH', move.path, data: move.data, sourceScope: scope);
}
